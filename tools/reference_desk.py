#!/usr/bin/env python3
"""Local-only reference desk for Pixel China. Python 3.9+, standard library."""
import argparse
from contextlib import closing
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import math
import mimetypes
from pathlib import Path
import re
import sqlite3
from urllib.parse import unquote, urlsplit
from urllib.request import urlopen
import uuid
import webbrowser

TOOL = Path(__file__).resolve().parent / "reference"
ROOT = TOOL.parents[1]
HOST = "127.0.0.1"
MAX_PHOTO = 20 * 1024 * 1024
STATIC = {"index.html", "app.js", "viewer.js", "style.css", "logo.svg"}


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def point(site, local):
    """Same Y-axis rotation as world/city_map.gd. X faces east, Z south."""
    x, y, z = local
    dx, dy, dz = site.get("origin", [0, 0, 0])
    angle = math.radians(site.get("yaw", 0))
    c, s = math.cos(angle), math.sin(angle)
    return [dx + x*c + z*s, dy + y, dz - x*s + z*c]


def catalog(root=ROOT, guide=None):
    city = read_json(root / "data/city.json")
    guide = read_json(TOOL / "guide.json") if guide is None else guide
    if city["id"] != guide["city"]:
        raise ValueError("请为当前城市配置对应的实景参考目录")
    shots = []
    sites = [read_json(root / "data/landmarks" / (key + ".json")) for key in city["landmarks"]]
    exterior_sites = [dict(site, views=site["exterior_views"], exterior=True)
                      for site in sites if site.get("exterior_views")]
    if "overview" in city:
        after = city["overview"].get("after")
        slot = city["landmarks"].index(after)+1 if after in city["landmarks"] else len(sites)
        sites.insert(slot, dict(id="overview", name="中山西路", subtitle="中华大街交叉口",
                                views=[city["overview"]]))
    # The 9-key tour is appended after the ordinary keyboard bookmarks.
    sites.extend(exterior_sites)
    for site in sites:
        group = guide["sites"].get(site["id"], {})
        for index, view in enumerate(site["views"]):
            if site.get("exterior"):
                preset = dict(group["exteriors"][view["id"]], id=view["id"], title=view["name"],
                              stills={site["id"]+"_"+view["id"]: "日景"}, exterior=True)
            else:
                entries = group.get("shots", [])
                preset = entries[index] if index < len(entries) else {
                    "id": f"view_{index+1}", "title": f'{site["name"]} {index+1}',
                    "checks": [], "stills": {}}
            eye, target = (point(site, view[key]) for key in ("eye", "target"))
            bearing = math.degrees(math.atan2(target[0]-eye[0], eye[2]-target[2])) % 360
            shots.append(dict(preset, key=site["id"]+"."+preset["id"], number=len(shots)+1,
                              site=site["id"], name=site["name"], subtitle=site.get("subtitle", ""),
                              camera=view, world={"eye": eye, "target": target}, bearing=bearing,
                              reference=site.get("scale_reference"), photos=group.get("photos", []),
                              tour=site.get("tour_key")))
    if len({shot["key"] for shot in shots}) != len(shots) or not shots:
        raise ValueError("重复的机位 ID 或空的机位目录")
    return dict(city=city["name"], id=city["id"], shots=shots, photos=guide["photos"],
                map=guide["map"], street=guide["street"], cc0=guide.get("cc0", []))


class Desk(ThreadingHTTPServer):
    def __init__(self, port, directory):
        self.data = catalog()
        self.keys = {s["key"] for s in self.data["shots"]}
        self.sites = {s["site"] for s in self.data["shots"]}
        self.stills = {key for s in self.data["shots"] for key in s["stills"]}
        self.db = directory.resolve() / (self.data["id"] + ".sqlite3")
        super().__init__((HOST, port), Request)
        self.host = f"{HOST}:{self.server_port}"
        self.url = "http://" + self.host
        with closing(self.connect()) as db:
            db.executescript("""
                CREATE TABLE IF NOT EXISTS records (
                    key TEXT PRIMARY KEY, revision INTEGER, body TEXT);
                CREATE TABLE IF NOT EXISTS photos (
                    id TEXT PRIMARY KEY, site TEXT, name TEXT, mime TEXT, data BLOB);
            """)

    def connect(self):
        return sqlite3.connect(self.db, isolation_level=None)


class Request(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        if args and str(args[0]).startswith(("4", "5")):
            super().log_message(fmt, *args)

    def reply(self, body, mime="application/json", code=200):
        if not isinstance(body, bytes):
            body = json.dumps(body, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-cache" if mime.startswith("image/") else "no-store")
        self.send_header("Cross-Origin-Resource-Policy", "same-origin")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("Content-Security-Policy",
                         "default-src 'self'; img-src 'self' blob:; frame-src https://map.baidu.com; "
                         "style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.headers.get("Host") != self.server.host:
            return self.send_error(403)
        path = urlsplit(self.path).path
        if path == "/api/desk":
            return self.reply(identity(self.server.db.parent))
        if path == "/api/catalog":
            with closing(self.server.connect()) as db:
                records = {k: dict(json.loads(body), revision=rev)
                           for k, rev, body in db.execute("SELECT * FROM records")}
                imports = [dict(id=i, site=s, name=n) for i, s, n in
                           db.execute("SELECT id,site,name FROM photos ORDER BY rowid")]
            return self.reply(dict(self.server.data, records=records, imports=imports))
        if path.startswith("/api/photo/"):
            with closing(self.server.connect()) as db:
                uid = path.removeprefix("/api/photo/")
                row = db.execute("SELECT data,mime FROM photos WHERE id=?", (uid,)).fetchone()
            return self.reply(*row) if row else self.send_error(404)
        name = path[1:] or "index.html"
        if name in STATIC:
            file = TOOL / name
        elif re.fullmatch(r"(stills|photos)/[a-z0-9_-]+\.jpg", name):
            kind, stem = name[:-4].split("/")
            if kind == "stills" and stem in self.server.stills:
                source = ROOT / "views" / (stem + ".png")
                file = source if source.is_file() else TOOL / name
            elif kind == "photos" and stem in self.server.data["photos"]:
                file = TOOL / name
            else:
                return self.send_error(404)
        else:
            return self.send_error(404)
        if not file.is_file() or file.is_symlink():
            return self.send_error(404)
        self.reply(file.read_bytes(), mimetypes.guess_type(str(file))[0])

    def do_POST(self):
        # Explicit local origin and custom header keep external pages read/write isolated.
        if (self.headers.get("Host") != self.server.host or
                self.headers.get("Origin") != self.server.url or
                self.headers.get("X-Reference-Desk") != "1"):
            return self.send_error(403)
        try:
            size = int(self.headers.get("Content-Length", "-1"))
            photo = self.path.startswith("/api/import/")
            if not 0 < size <= (MAX_PHOTO if photo else 256 * 1024):
                return self.send_error(413)
            body = self.rfile.read(size)
            if len(body) != size:
                return self.send_error(400)
            with closing(self.server.connect()) as db:
                if photo:
                    site = self.path.removeprefix("/api/import/")
                    if site not in self.server.sites:
                        return self.send_error(404)
                    if body.startswith(b"\xff\xd8\xff"):
                        mime = "image/jpeg"
                    elif body.startswith(b"\x89PNG\r\n\x1a\n"):
                        mime = "image/png"
                    elif body.startswith(b"RIFF") and body[8:12] == b"WEBP":
                        mime = "image/webp"
                    else:
                        return self.send_error(415)
                    uid = uuid.uuid4().hex
                    name = unquote(self.headers.get("X-Photo-Name", "实拍照片"))[:160]
                    db.execute("INSERT INTO photos VALUES (?,?,?,?,?)", (uid, site, name, mime, body))
                    return self.reply(dict(id=uid, site=site, name=name))
                if self.path.startswith("/api/remove/"):
                    uid = self.path.removeprefix("/api/remove/")
                    db.execute("BEGIN IMMEDIATE")
                    for (saved,) in db.execute("SELECT body FROM records"):
                        if any(p["asset"] == uid for p in json.loads(saved)["pins"]):
                            return self.reply({"error": "photo_in_use"}, code=409)
                    db.execute("DELETE FROM photos WHERE id=?", (uid,))
                    db.commit()
                    return self.reply({"removed": uid})
                key = self.path.removeprefix("/api/record/")
                if not self.path.startswith("/api/record/") or key not in self.server.keys:
                    return self.send_error(404)
                data = json.loads(body)
                if not isinstance(data, dict) or type(data.get("revision")) is not int:
                    return self.send_error(400)
                revision = data.pop("revision")
                if not 0 <= revision < 2**53 or not valid_record(data):
                    return self.send_error(400)
                params = (key, revision + 1, json.dumps(data, ensure_ascii=False))
                if revision == 0:
                    result = db.execute("INSERT OR IGNORE INTO records VALUES (?,?,?)", params)
                else:
                    result = db.execute("UPDATE records SET revision=?,body=? WHERE key=? AND revision=?",
                                        (revision+1, params[2], key, revision))
                if result.rowcount != 1:
                    return self.reply({"error": "conflict"}, code=409)
                return self.reply({"revision": revision+1})
        except (ValueError, UnicodeError):
            self.send_error(400)
        except sqlite3.Error:
            self.send_error(500, "Local database write failed")


def identity(directory):
    return {"project": str(ROOT), "tool": "pixel_china.reference", "storage": str(directory.resolve())}


def valid_record(data):
    if not isinstance(data.get("note"), str) or not isinstance(data.get("pins"), list):
        return False
    if not isinstance(data.get("done"), list) or not all(isinstance(v, str) for v in data["done"]):
        return False
    for pin in data["pins"]:
        if (not isinstance(pin, dict) or pin.get("side") not in ("real", "game")
                or not isinstance(pin.get("text"), str) or not isinstance(pin.get("asset"), str)
                or any(type(pin.get(k)) not in (int, float) or not 0 <= pin[k] <= 1 for k in ("x","y"))):
            return False
    return all(isinstance(data.get(k, ""), str) for k in ("street", "custom", "photo", "game"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--no-open", action="store_true")
    parser.add_argument("--storage", type=Path, default=Path.home()/".pixel_china"/"reference")
    args = parser.parse_args()
    args.storage.mkdir(mode=0o700, parents=True, exist_ok=True)
    try:
        server = Desk(args.port, args.storage)
    except OSError:
        url = f"http://{HOST}:{args.port}"
        try:
            with urlopen(url+"/api/desk", timeout=1) as info:
                if json.load(info) == identity(args.storage):
                    if not args.no_open:
                        webbrowser.open(url)
                    print("实景参考台已启动", url)
                    return
        except (OSError, ValueError):
            pass
        server = Desk(0, args.storage)
    with server:
        print(f"实景参考台  {server.url}\n本机资料  {server.db}\n按 Ctrl+C 关闭服务。", flush=True)
        if not args.no_open:
            webbrowser.open(server.url)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()

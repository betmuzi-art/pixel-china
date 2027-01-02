"""Exercise the offline desk, using only a temporary database and loopback."""
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import threading
import unittest
from urllib.error import HTTPError
from urllib.parse import quote
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from reference_desk import Desk, TOOL, catalog, point, read_json


class GuideTests(unittest.TestCase):
    def test_camera_order_and_coordinates(self):
        shots = catalog()["shots"]
        city = read_json(ROOT / "data/city.json")
        expected = [(key, view) for key in city["landmarks"]
                    for view in read_json(ROOT / f"data/landmarks/{key}.json")["views"]]
        overview_index = next(i for i,(key,view) in enumerate(expected) if key=="wanlimiao")
        self.assertEqual(overview_index,7)
        expected.insert(overview_index,("overview", city["overview"]))
        main_count=len(expected)
        expected.extend((key, view) for key in city["landmarks"]
                        for view in read_json(ROOT / f"data/landmarks/{key}.json").get("exterior_views", []))
        self.assertEqual([(s["site"], s["camera"]) for s in shots], expected)
        self.assertEqual([s["number"] for s in shots], list(range(1, len(shots)+1)))
        self.assertEqual(shots[overview_index]["world"]["eye"], city["overview"]["eye"])
        for shot in shots[main_count:]:
            self.assertTrue(shot["exterior"])
            self.assertEqual(shot["key"], shot["site"]+"."+shot["camera"]["id"])
            self.assertEqual(list(shot["stills"]), [shot["key"].replace(".", "_")])
        self.assertEqual(point({"origin": [4, 5, 6], "yaw": 90}, [2, 1, 3]), [7, 6, 4])
        for shot in shots:
            self.assertTrue(0 <= shot["bearing"] < 360)

    def test_packaged_assets_and_sources(self):
        data = catalog()
        for key, (name, date, author, source) in data["photos"].items():
            self.assertTrue(name and author and source.endswith(".jpg"))
            self.assertRegex(date, r"^\d{4}-\d{2}-\d{2}$")
            self.assertTrue((TOOL / f"photos/{key}.jpg").read_bytes().startswith(b"\xff\xd8"))
        for shot in data["shots"]:
            with self.subTest(shot=shot["key"]):
                if shot["site"]=="wanlimiao":
                    self.assertTrue(set(shot["photos"])<=set(data["cc0"]))
                    self.assertEqual(shot["tour"],"0")
                    self.assertEqual(shot["id"],shot["camera"]["id"])
                    self.assertIsNone(shot["street"])
                else:
                    self.assertIn(shot["street"], data["street"])
                self.assertTrue(shot["stills"] and shot["photos"])
                self.assertIn(shot.get("photo", shot["photos"][0]), shot["photos"])
                self.assertTrue(set(shot["photos"]) <= data["photos"].keys())
                for name in shot["stills"]:
                    self.assertTrue((TOOL / f"stills/{name}.jpg").read_bytes().startswith(b"\xff\xd8"))


class LocalServerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folder = TemporaryDirectory()
        cls.server = Desk(0, Path(cls.folder.name))
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.thread.join()
        cls.server.server_close()
        cls.folder.cleanup()

    def call(self, path, body=None, expected=200, **headers):
        if body is not None:
            headers.setdefault("Origin", self.server.url)
            headers["X-Reference-Desk"] = "1"
            if not isinstance(body, bytes):
                body = json.dumps(body).encode()
        req = Request(self.server.url+path, body, headers)
        try:
            response = urlopen(req, timeout=5)
        except HTTPError as exc:
            response = exc
        with response:
            self.assertEqual(response.status, expected)
            raw = response.read()
            return json.loads(raw) if response.headers.get_content_type() == "application/json" else raw

    def test_read_scope(self):
        self.assertIn("实景参考台".encode(), self.call("/"))
        self.assertIn(self.call("/stills/day.jpg")[:2], (b"\x89P", b"\xff\xd8"))
        for path in ("/../../README.md", "/photos/../app.js", "/stills/unknown.jpg", "/preview.gd"):
            self.call(path, expected=404)
        self.call("/api/catalog", expected=403, Host="example.org")

    def test_drafts_versioned_per_camera(self):
        url = "/api/record/mixc.plaza"
        entry = dict(revision=0, note="玻璃中庭", done=["入口"], pins=[])
        self.call(url, entry, 403, Origin="https://example.org")
        self.call("/api/record/not.a.camera", entry, 404)
        self.assertEqual(self.call(url, entry)["revision"], 1)
        self.call(url, dict(entry, note="旧窗口"), 409)
        self.assertEqual(self.call("/api/catalog")["records"]["mixc.plaza"]["note"], "玻璃中庭")
        self.assertEqual(self.call(url, dict(entry, revision=1, note="更正"))["revision"], 2)
        self.call(url, dict(entry, revision=2, pins=[{"x":9}]), 400)

    def test_import_and_pin_protection(self):
        source = self.call("/photos/xinbai-day.jpg")
        self.call("/api/import/xinbai", b"invalid", 415)
        name = "参考实拍.jpg"
        photo = self.call("/api/import/xinbai", source, **{"X-Photo-Name": quote(name)})
        uid = photo["id"]
        self.assertEqual(photo["name"], name)
        self.assertIn(photo, self.call("/api/catalog")["imports"])
        self.assertEqual(self.call("/api/photo/"+uid), source)
        pin = dict(side="real", x=.4, y=.5, asset=uid, text="转角")
        entry = dict(revision=0, note="", done=[], pins=[pin])
        self.call("/api/record/xinbai.plaza", entry)
        self.call("/api/remove/"+uid, {}, 409)
        self.call("/api/record/xinbai.plaza", dict(entry, pins=[], revision=1))
        self.call("/api/remove/"+uid, {})
        self.call("/api/photo/"+uid, expected=404)


if __name__ == "__main__":
    unittest.main()

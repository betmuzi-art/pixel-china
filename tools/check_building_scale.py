"""Measure registered landmarks from the flat GLBs exported by tools/mesh.py."""
import json
import math
import struct
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STRIP = 0.10  # metres, sampled at strip centres in the local XZ plane


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


class Model:
    """The project baker stores untransformed meshes and packed accessors."""
    def __init__(self, path):
        self.raw = path.read_bytes()
        magic, version, length, size, kind = struct.unpack_from("<4sIII4s", self.raw)
        if (magic, version, length, kind) != (b"glTF", 2, len(self.raw), b"JSON"):
            raise ValueError("GLB 文件头无效")
        self.data = json.loads(self.raw[20:20+size])
        self.start = 28 + size
        self.meshes = {}
        nodes = self.data["nodes"]
        for i in self.data["scenes"][self.data.get("scene", 0)]["nodes"]:
            node = nodes[i]
            if {"children", "matrix", "translation", "rotation", "scale"}.intersection(node):
                raise ValueError("请先把层级和变换烘焙进 GLB 顶点，避免重复缩放")
            mesh = self.data["meshes"][node["mesh"]]
            name = mesh["name"]
            if name in self.meshes:
                raise ValueError(f"网格重名 {name}")
            self.meshes[name] = mesh["primitives"]
        settings = path.with_suffix(".glb.import")
        if settings.exists():
            for line in settings.read_text().splitlines():
                key, _, value = line.partition("=")
                if key.strip() == "nodes/root_scale" and float(value) != 1.0:
                    raise ValueError("Godot 导入比例 nodes/root_scale 必须为 1")

    def values(self, index):
        acc = self.data["accessors"][index]
        view = self.data["bufferViews"][acc["bufferView"]]
        fmt = {(5126, "VEC3"): "<3f", (5126, "VEC2"): "<2f",
               (5125, "SCALAR"): "<I", (5123, "SCALAR"): "<H"}.get(
                   (acc["componentType"], acc["type"]))
        if not fmt or "sparse" in acc or view.get("buffer", 0) != 0:
            raise ValueError("请使用项目 GLB 生成器支持的顶点格式")
        start = self.start + view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        stride = view.get("byteStride", struct.calcsize(fmt))
        return [struct.unpack_from(fmt, self.raw, start + i*stride) for i in range(acc["count"])]

    def vertices(self, name, attribute="POSITION"):
        return self.values(self.meshes[name][0]["attributes"][attribute])


def footprint(triangles):
    """Union ground triangles by scanline. Count overlapping solids only once."""
    strips = defaultdict(list)
    for a, b, c in triangles:
        edges = ((a,b), (b,c), (c,a))
        lo, hi = min(a[0],b[0],c[0]), max(a[0],b[0],c[0])
        for j in range(math.ceil(lo/STRIP-.5), math.ceil(hi/STRIP-.5)):
            x = (j+.5)*STRIP
            cuts = [p[2]+(x-p[0])*(q[2]-p[2])/(q[0]-p[0]) for p,q in edges
                    if (p[0] <= x) != (q[0] <= x)]
            if len(cuts) == 2:
                strips[j].append((min(cuts), max(cuts)))
    total = 0.
    for spans in strips.values():
        end = -math.inf
        for lo, hi in sorted(spans):
            total += max(0., hi-max(lo, end))
            end = max(end, hi)
    return total*STRIP


def measure(model, ref, yaw):
    for key in ("height_groups", "footprint_groups"):
        names = ref.get(key)
        if not isinstance(names, list) or not names or not all(isinstance(n, str) and n for n in names):
            raise ValueError(f"请填写 scale_reference.{key}，使用双下划线前的分组名")
    high, base = set(ref["height_groups"]), set(ref["footprint_groups"])
    missing = (high | base) - {name.split("__")[0] for name in model.meshes}
    if missing:
        raise ValueError("GLB 缺少指定的建筑分组 " + ", ".join(sorted(missing)))
    top = 0.
    ground = []
    for name, primitives in model.meshes.items():
        group = name.split("__")[0]
        if group not in high | base:
            continue
        for prim in primitives:
            if prim.get("mode", 4) != 4:
                raise ValueError(f"{name} 需要三角面")
            pts = model.values(prim["attributes"]["POSITION"])
            indices = [i for i, in model.values(prim["indices"])]
            if group in high:
                top = max(top, max(pts[i][1] for i in indices))
            if group in base:
                for i in range(0, len(indices), 3):
                    tri = [pts[k] for k in indices[i:i+3]]
                    if all(abs(p[1]) < .001 for p in tri):
                        ground.append(tri)
    area = footprint(ground)
    if not area:
        raise ValueError("未找到有效首层底面，请核对 footprint_groups 和局部地面 Y=0")
    # The map reference is north-up. Rotate the actual outline, not its box.
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    east, south = zip(*((x*c+z*s, -x*s+z*c) for tri in ground for x,_,z in tri))
    return top, area, max(east)-min(east), max(south)-min(south)


def positive(n):
    return type(n) in (int, float) and math.isfinite(n) and n > 0


def check_site(site, policy, root=ROOT):
    ref = site.get("scale_reference")
    if not isinstance(ref, dict):
        raise ValueError("缺少 scale_reference，参见 docs/BUILDING_SCALE.md")
    for key in ("height_m", "footprint_m2"):
        if not positive(ref.get(key)):
            raise ValueError(f"scale_reference.{key} 需要正数")
    for key in ("height_source", "footprint_source"):
        if not isinstance(ref.get(key), str) or not ref[key].strip():
            raise ValueError(f"请记录 scale_reference.{key} 的来源或估算依据")
    model = Model(root / site["model"].removeprefix("res://"))
    height, area, width, depth = measure(model, ref, site.get("yaw", 0))
    metrics = [
        ("最高点", height, ref["height_m"], "m", policy["height_ratio"]),
        ("首层占地", area, ref["footprint_m2"], "m²", policy["footprint_ratio"]),
    ]
    if "span_m" in ref:
        spans = ref["span_m"]
        if not isinstance(spans, list) or len(spans) != 2 or not all(map(positive, spans)):
            raise ValueError("span_m 应为 [东西跨度, 南北跨度]，单位米")
        metrics.extend([("东西跨度", width, spans[0], "m", policy["span_ratio"]),
                        ("南北跨度", depth, spans[1], "m", policy["span_ratio"])])
    results, errors = [], []
    for label, actual, target, unit, limits in metrics:
        ratio = actual / target
        result = f"{label} {actual:.2f} / {target:g} {unit} ({ratio:.1%})"
        low, high = limits
        if not low-1e-6 <= ratio <= high+1e-6:
            exc = policy.get("height_exceptions", {}).get(site["id"])
            if (label == "最高点" and exc and exc["reference_m"] == target and
                    abs(exc["model_m"]-actual) < .001 and exc["reason"].strip()):
                result += " [已记录例外]"
            else:
                errors.append(f"{result}，应为 {low:.0%}–{high:.0%}")
        results.append(result)
    if errors:
        raise ValueError("，".join(errors))
    return "，".join(results)


def check_city(root=ROOT):
    policy = read_json(root / "data/building_scale.json")
    ids = read_json(root / "data/city.json")["landmarks"]
    folder = root / "data/landmarks"
    errors, report = [], []
    for path in sorted(folder.glob("*.json")):
        if path.stem not in ids:
            errors.append(f"{path.name} 尚未在 data/city.json 注册")
    for key in ids:
        try:
            site = read_json(folder / (key+".json"))
            if site["id"] != key:
                raise ValueError("地标 ID 与文件名不一致")
            report.append(f"{key}  {check_site(site, policy, root)}")
        except (ValueError, OSError, IndexError, KeyError, TypeError, struct.error) as error:
            errors.append(f"{key}  {error}")
    if errors:
        raise ValueError("\n".join(errors))
    return report


if __name__ == "__main__":
    try:
        print(*check_city(), sep="\n")
    except ValueError as err:
        sys.exit(f"建筑比例检查失败\n{err}")

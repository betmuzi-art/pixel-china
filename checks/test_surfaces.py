"""Regression checks for the overlapping coloured faces seen during a camera pan."""
import sys
import unittest
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import street
import xinbai
import district
from mesh import groups


class SurfaceTests(unittest.TestCase):
    def setUp(self):
        groups.clear()

    def check_visible_planes(self, part, materials, min_y):
        """Project co-directed coplanar faces onto their two remaining axes."""
        planes = defaultdict(list)
        for (group, material), blocks in groups.items():
            if group != part or material not in materials:
                continue
            for x, y, z, w, h, d, co, si, *rgb in blocks:
                self.assertEqual((co, si), (1, 0), "Check assumes axis-aligned blocks")
                if y + h / 2 < min_y:
                    continue
                for axis in range(3):
                    pos, size = [x, y, z], [w, h, d]
                    center, extent = pos.pop(axis), size.pop(axis) / 2
                    u, v = pos
                    a, b = size
                    for side in (-1, 1):
                        key = axis, side, round(center + side * extent, 5)
                        planes[key].append((u-a/2, u+a/2, v-b/2, v+b/2, (material, *rgb)))
        self.assertTrue(planes)
        for key, faces in planes.items():
            faces.sort()
            for i, (_, right, lo, hi, paint) in enumerate(faces):
                for j in range(i + 1, len(faces)):
                    left, _, bottom, top, other = faces[j]
                    if left >= right - 0.00001:
                        break
                    if paint != other and min(hi, top) > max(lo, bottom) + 0.00001:
                        self.fail(f"Overlapping {part} faces on plane {key}: {paint} and {other}")

    def test_foliage(self):
        street.streetscape()
        self.check_visible_planes("Planes", {"Leaf"}, 0)

    def test_instanced_canopies(self):
        for style in range(3):
            district.sprout(style)
            self.check_visible_planes(f"Canopy{style}", {"Leaf"}, 0)
            self.check_visible_planes(f"Distant{style}", {"Leaf"}, 0)
            groups.clear()

    def test_lift_crown(self):
        xinbai.tower()
        self.check_visible_planes("LiftTower", {"Solid", "Tower", "Rim"}, 32)

    def test_stepped_office(self):
        street.highrise(-31, -141, 25, 30, 21, 4)
        self.check_visible_planes("Skyline", {"Solid", "Windows"}, 0)


if __name__ == "__main__":
    unittest.main()

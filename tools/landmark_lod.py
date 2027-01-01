"""Small skyline and wet-street meshes. Keep the local origin of each full GLB."""
import json
from pathlib import Path

from mesh import ASSETS, ROOT, box, groups, place, save, span
import mixc
import xinbai


def keep_large(parts, threshold):
    """Retain the broad roof, structural masses and long window bands."""
    for key in list(groups):
        rows = [row for row in groups[key]
                if key[0] in parts and sorted(row[3:6])[1] >= threshold]
        if rows:
            groups[key] = rows
        else:
            del groups[key]


def north(_data):
    xinbai.rng.seed(531)
    xinbai.facade()
    xinbai.tower()
    keep_large({'Atrium', 'Returns', 'EastWing'}, 1.5)
    # Follow the same quarter-metre steps, merging coplanar runs of the arch.
    runs = []
    for x, z, angle, s in xinbai.contour():
        y = xinbai.bottom(s)
        if runs and [angle, y] == runs[-1][:2] and (z if angle == 0 else x) == runs[-1][2]:
            runs[-1][4] += .25
        else:
            runs.append([angle, y, z if angle == 0 else x, (x if angle == 0 else z) - .125, .25])
    for angle, y, cross, start, width in runs:
        mid = start + width / 2
        x, z = (mid, cross) if angle == 0 else (cross, mid)
        with place(x, 0, z, angle, 'OuterArch'):
            box(0, (34 + y) / 2, -.1, width, 34 - y, .75, 'd9dcd6')
            box(0, y / 2, -.78, width, y, 1.16, '47798d', 'Glass')
            box(0, y - .12, .37, width, .26, .32, 'ffd19b', 'ArchLight')
    with place(40.1, 0, -3.6, name='LiftTower'):
        for i, d in enumerate([5.5, 8.4, 9.5, 8.4, 5.5]):
            box((i - 2) * 1.9, 17.15, 0, 1.9, 34.3, d, '81a5b6', 'Tower')
            box((i - 2) * 1.9, 36.8, 0, 1.9, 5, d + .3, '548494')
            box((i - 2) * 1.9, 39.3, 0, 1.9, .23, d + .4, 'c8e4ea', 'Rim')
    # Keep the LED artwork. It is prominent on the wet roadway below the arch.
    xinbai.billboard()


def south(data):
    p = data['profile']
    mixc.towers(data)
    keep_large({'MixTowers'}, 4)
    mixc.facades.wing(p, mixc.rear, mixc.setback, far=True)
    mixc.facades.returns(p, mixc.setback, far=True)
    # Preserve the podium footprint, the main opening and the four roof heights.
    h = p['height']
    for u in range(p['start'], p['end']):
        x = u + .5
        front, back = -mixc.setback(x, p), -mixc.rear(x, p)
        with place(x, 0, 0, name='MixFacade'):
            span(-.5, 0, back, .5, h, front - 1, '4b545b')
            if abs(x) < 6:
                span(-.5, 0, front - 1, .5, h, front + .1, '41758d', 'Glass')
            else:
                span(-.5, 0, front - 1, .5, 7, front + .1, '405768', 'Glass')
                span(-.5, 7, front - 1, .5, h, front + .2, 'ddc8a4', 'Bronze')
            box(0, h - .35, front + .38, 1, .25, .3, 'ffe1ab', 'Rim')


def build():
    for key, draw in [('xinbai', north), ('mixc', south)]:
        data = json.loads((ROOT / 'data' / 'landmarks' / (key + '.json')).read_text())
        assert not groups
        draw(data)
        target = Path(data['lod_model'].removeprefix('res://assets/'))
        (ASSETS / target.parent).mkdir(exist_ok=True)
        save(str(target))


if __name__ == '__main__':
    build()

"""Exercise a third landmark without writing to the project or Godot user directory."""
import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'tools'))
from check_building_scale import check_city, footprint


def sample_glb(height=140., width=20., depth=10.):
    # A floor and a side. Keep the declared bounds fixed to catch checks that
    # only inspect metadata when the actual vertex positions change.
    points = [0,0,0, width,0,0, width,0,depth, 0,0,depth, 0,height,0]
    payload = struct.pack('<15f9I', *points, 0,1,2, 0,2,3, 0,4,1)
    data = {
        'asset': {'version':'2.0'}, 'nodes':[{'mesh':0}], 'scenes':[{'nodes':[0]}],
        'meshes':[{'name':'Body__Solid','primitives':[{'attributes':{'POSITION':0},'indices':1}]}],
        'accessors':[{'bufferView':0,'componentType':5126,'type':'VEC3','count':5,
                      'min':[0,0,0],'max':[20,140,10]},
                     {'bufferView':1,'componentType':5125,'type':'SCALAR','count':9}],
        'bufferViews':[{'buffer':0,'byteLength':60},{'buffer':0,'byteOffset':60,'byteLength':36}],
        'buffers':[{'byteLength':len(payload)}],
    }
    header = json.dumps(data).encode()
    header += b' '*(-len(header)%4)
    return (struct.pack('<4sIII4s', b'glTF',2,28+len(header)+len(payload),len(header),b'JSON')
            + header + struct.pack('<I4s',len(payload),b'BIN\0') + payload)


class ScaleChecks(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        data = self.root/'data'
        (data/'landmarks').mkdir(parents=True)
        (data/'building_scale.json').write_bytes((ROOT/'data/building_scale.json').read_bytes())
        (data/'city.json').write_text('{"landmarks":["sample"]}')
        self.config = data/'landmarks/sample.json'
        self.model = self.root/'sample.glb'
        self.site = {'id':'sample','model':'res://sample.glb','yaw':90,'scale_reference':{
            'height_m':140,'footprint_m2':200,'span_m':[10,20],
            'height_groups':['Body'],'footprint_groups':['Body'],
            'height_source':'测试立面图','footprint_source':'测试平面图'}}
        self.model.write_bytes(sample_glb())
        self.config.write_text(json.dumps(self.site))

    def test_third_landmark_and_rotated_axes(self):
        self.assertIn('sample', check_city(self.root)[0])
        self.model.write_bytes(sample_glb(height=70))
        with self.assertRaisesRegex(ValueError, 'sample.*最高点.*50.0%'):
            check_city(self.root)
        self.model.write_bytes(sample_glb(width=10,depth=20))
        with self.assertRaisesRegex(ValueError, '东西跨度'):
            check_city(self.root)

    def test_missing_evidence_and_import_scale(self):
        for key in ['height_source','footprint_m2','height_groups']:
            bad = json.loads(json.dumps(self.site))
            del bad['scale_reference'][key]
            self.config.write_text(json.dumps(bad))
            with self.assertRaisesRegex(ValueError,key):
                check_city(self.root)
        self.config.write_text(json.dumps(self.site))
        self.model.with_suffix('.glb.import').write_text('nodes/root_scale=0.5')
        with self.assertRaisesRegex(ValueError,'root_scale'):
            check_city(self.root)

    def test_overlap_and_small_footprint(self):
        triangle = [(0,0,0),(10,0,0),(0,0,10)]
        self.assertAlmostEqual(footprint([triangle, triangle]), 50)
        self.model.write_bytes(sample_glb(width=16))
        with self.assertRaisesRegex(ValueError,'首层占地.*80.0%'):
            check_city(self.root)

    def test_exception_is_not_inherited(self):
        self.site['scale_reference']['height_m'] = 38
        self.config.write_text(json.dumps(self.site))
        self.model.write_bytes(sample_glb(height=39.415))
        with self.assertRaisesRegex(ValueError,'最高点'):
            check_city(self.root)


if __name__ == '__main__':
    unittest.main()

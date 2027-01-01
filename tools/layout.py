"""Shared input for the asset pipeline and the Godot world loader."""
from pathlib import Path
import json
data=Path(__file__).resolve().parent.parent/'data'
city=json.loads((data/'city.json').read_text())
street=city['street']
traffic=json.loads((data/'transport.json').read_text())

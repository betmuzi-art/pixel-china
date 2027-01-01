"""Regenerate the landmarks, districts and shared meshes from the authoring scripts."""
import xinbai
import street
import life
import mixc
import landmark_lod
from check_building_scale import check_city

if __name__ == '__main__':
    xinbai.build()
    street.build()
    life.build()
    mixc.build()
    landmark_lod.build()
    print(*check_city(), sep="\n")

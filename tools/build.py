"""Regenerate the landmarks, districts and shared meshes from the authoring scripts."""
import xinbai
import street
import life
import footsteps
import mixc
import landmark_lod
import wanlimiao
from check_building_scale import check_city

if __name__ == '__main__':
    xinbai.build()
    street.build()
    life.build()
    footsteps.build()
    mixc.build()
    landmark_lod.build()
    wanlimiao.build()
    print(*check_city(), sep="\n")

"""Regenerate the landmarks, districts and shared meshes from the authoring scripts."""
import xinbai
import street
import life
import mixc

if __name__ == '__main__':
    xinbai.build()
    street.build()
    life.build()
    mixc.build()

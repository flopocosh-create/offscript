"""Put the Racketeer viewmodel into Racket's third-person hands."""
import math
import os

import bpy
from mathutils import Euler, Vector

ROOT = "/agent/repos/tmp-3ac4c92ce5ace168/assets/models"
VIEW = os.path.join(ROOT, "view_tommy.glb")
RACKET = os.path.join(ROOT, "racket.glb")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def main():
    reset()
    bpy.ops.import_scene.gltf(filepath=RACKET)
    held = bpy.data.objects.get("HeldGun")
    if held is None:
        raise RuntimeError("HeldGun missing")
    for child in list(held.children):
        bpy.data.objects.remove(child, do_unlink=True)

    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=VIEW)
    imported = [obj for obj in bpy.data.objects if obj not in before]
    view_root = next(obj for obj in imported if obj.name.startswith("ViewTommy"))
    for obj in list(imported):
        if obj.name.startswith("Hand"):
            bpy.data.objects.remove(obj, do_unlink=True)

    # Viewmodel faces Blender +Y. The held gun on ArmR points along local -Y.
    view_root.parent = held
    view_root.matrix_parent_inverse.identity()
    # Seat the pistol grip in the right glove and keep the barrel along HeldGun forward.
    view_root.location = Vector((0.02, 0.04, -0.02))
    view_root.rotation_euler = Euler((math.radians(0.0), math.radians(0.0), math.radians(180.0)))
    view_root.scale = Vector((1.25, 1.25, 1.25))

    muzzle = bpy.data.objects.get("Muzzle")
    if muzzle is None:
        muzzle = bpy.data.objects.new("Muzzle", None)
        bpy.context.scene.collection.objects.link(muzzle)
        muzzle.parent = held
        muzzle.location = Vector((0.0, -0.34, 0.02))

    bpy.ops.export_scene.gltf(filepath=RACKET, export_format="GLB", export_apply=True, export_yup=True)
    print("GRAFTED", RACKET, os.path.getsize(RACKET))


if __name__ == "__main__":
    main()

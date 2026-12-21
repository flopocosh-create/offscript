"""Replace the red cross on the existing Patch meshes with the OFFSCRIPT reel."""
import math
import os

import bpy
from mathutils import Vector

ROOT = "/agent/repos/tmp-3ac4c92ce5ace168/assets/models"


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, rough=0.55):
    material = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    material.name = name
    return material


def world_center(obj):
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for corner in obj.bound_box:
        world = obj.matrix_world @ Vector(corner)
        mins.x, mins.y, mins.z = min(mins.x, world.x), min(mins.y, world.y), min(mins.z, world.z)
        maxs.x, maxs.y, maxs.z = max(maxs.x, world.x), max(maxs.y, world.y), max(maxs.z, world.z)
    return (mins + maxs) * 0.5


def add_mesh(name, primitive, loc, scale, material, rot=(0, 0, 0)):
    if primitive == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=1.0, depth=1.0, location=loc)
    elif primitive == "torus":
        bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.16, major_segments=20, minor_segments=8, location=loc)
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler = rot
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    obj.data.materials.clear()
    obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def parent_keep(child, parent):
    bpy.context.view_layer.update()
    child.parent = parent
    child.matrix_parent_inverse = parent.matrix_world.inverted()


def add_reel(name, center, radius, parent, face_axis):
    cream = mat("Nurse", (0.94, 0.92, 0.88))
    ink = mat("Ink", (0.035, 0.03, 0.028))
    brass = mat("Brass", (0.66, 0.50, 0.22), 0.38)
    # Disk faces the same way the old cross faced.
    if face_axis == "y":
        rot = (math.radians(90), 0, 0)
        hole_shift = Vector((0, -radius * 0.08, 0))
    else:
        rot = (0, math.radians(90), 0)
        hole_shift = Vector((radius * 0.08, 0, 0))
    parts = []
    disk = add_mesh(name, "cyl", tuple(center), (radius, radius, radius * 0.18), cream, rot)
    parts.append(disk)
    rim = add_mesh(name + "Rim", "torus", tuple(center), (radius * 0.92, radius * 0.92, radius * 0.92), brass, rot)
    parts.append(rim)
    hub = add_mesh(name + "Hub", "cyl", tuple(center + hole_shift), (radius * 0.22, radius * 0.22, radius * 0.22), ink, rot)
    parts.append(hub)
    for i, (dx, dz) in enumerate(((0.42, 0.0), (-0.42, 0.0), (0.0, 0.42), (0.0, -0.42))):
        if face_axis == "y":
            hole_at = center + Vector((dx * radius, 0, dz * radius)) + hole_shift
        else:
            hole_at = center + Vector((0, dx * radius, dz * radius)) + hole_shift
        hole = add_mesh(name + "Hole%d" % i, "cyl", tuple(hole_at), (radius * 0.13, radius * 0.13, radius * 0.22), ink, rot)
        parts.append(hole)
    for part in parts:
        parent_keep(part, parent)
    return parts


def replace_file(path, jobs):
    reset()
    bpy.ops.import_scene.gltf(filepath=path)
    for names, reel_name, radius, face_axis in jobs:
        found = [bpy.data.objects.get(name) for name in names]
        found = [obj for obj in found if obj is not None]
        if not found:
            print("MISSING", names)
            continue
        center = Vector((0, 0, 0))
        for obj in found:
            center += world_center(obj)
        center /= len(found)
        parent = found[0].parent
        if parent is None:
            parent = bpy.context.scene.objects[0]
        for obj in found:
            bpy.data.objects.remove(obj, do_unlink=True)
        add_reel(reel_name, center, radius, parent, face_axis)
        print("REELED", reel_name, tuple(round(v, 3) for v in center))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    print("WROTE", path, os.path.getsize(path))


def main():
    replace_file(
        os.path.join(ROOT, "patch.glb"),
        [
            (("CapCrossH", "CapCrossV"), "CapReel", 0.046, "y"),
            (("CrossH.001", "CrossV.001"), "ChestReel", 0.062, "y"),
            (("ArmCrossH", "ArmCrossV"), "ArmReel", 0.028, "x"),
            (("CrossH", "CrossV", "Band"), "GunReel", 0.028, "y"),
        ],
    )
    replace_file(
        os.path.join(ROOT, "view_patch.glb"),
        [
            (("CrossH", "CrossV", "Band"), "GunReel", 0.028, "y"),
        ],
    )


if __name__ == "__main__":
    main()

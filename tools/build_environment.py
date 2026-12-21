"""Build Pleasantville landmark models in Blender and export GLB files.

Shapes follow the 1930s cartoon town sheet: suburb houses, diner, theatre,
factory, tunnel, square statue, water tower, and globe lamps. Materials are
named so Godot can apply the town textures.
"""

import math
import os

import bpy
from mathutils import Vector

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models")
FONT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "fonts", "Rye-Regular.ttf"))
os.makedirs(OUT, exist_ok=True)
_FONT = None


def reset():
    global _FONT
    _FONT = None
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.86
    material.name = name
    return material


def palette():
    return {
        "Wall": mat("Wall", (0.9, 0.84, 0.72)),
        "WallRose": mat("WallRose", (0.76, 0.55, 0.52)),
        "WallCool": mat("WallCool", (0.52, 0.62, 0.68)),
        "WallMustard": mat("WallMustard", (0.76, 0.64, 0.38)),
        "Brick": mat("Brick", (0.55, 0.32, 0.28)),
        "Roof": mat("Roof", (0.34, 0.28, 0.26)),
        "RoofSlate": mat("RoofSlate", (0.26, 0.28, 0.32)),
        "Trim": mat("Trim", (0.1, 0.09, 0.08)),
        "Wood": mat("Wood", (0.5, 0.34, 0.2)),
        "Glass": mat("Glass", (0.42, 0.58, 0.66)),
        "Metal": mat("Metal", (0.32, 0.31, 0.3)),
        "Glow": mat("Glow", (0.96, 0.86, 0.55)),
        "Accent": mat("Accent", (0.72, 0.28, 0.26)),
        "Truck": mat("Truck", (0.46, 0.16, 0.14)),
        "Stone": mat("Stone", (0.58, 0.54, 0.46)),
        "Leaf": mat("Leaf", (0.34, 0.42, 0.24)),
        "LeafCard": mat("LeafCard", (0.36, 0.46, 0.26)),
        "Cream": mat("Cream", (0.93, 0.88, 0.76)),
        "Ink": mat("Ink", (0.08, 0.06, 0.05)),
        "Letter": mat("Letter", (0.08, 0.06, 0.05)),
        "Water": mat("Water", (0.42, 0.58, 0.62)),
        "PosterMilk": mat("PosterMilk", (0.86, 0.8, 0.66)),
        "PosterBone": mat("PosterBone", (0.82, 0.74, 0.58)),
    }


def link(obj, material):
    if obj.data.materials:
        obj.data.materials[0] = material
    else:
        obj.data.materials.append(material)
    return obj


def unwrap(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


def bevel(obj, width=0.025):
    if width <= 0:
        return
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = 2
    mod.limit_method = "ANGLE"
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)


def box(name, loc, size, material, rot=(0, 0, 0), do_bevel=True):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0] * 0.5, size[1] * 0.5, size[2] * 0.5)
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    link(obj, material)
    if do_bevel:
        bevel(obj, min(0.035, min(size) * 0.14))
    unwrap(obj)
    return obj


def cyl(name, loc, radius, depth, material, rot=(0, 0, 0), verts=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    link(obj, material)
    unwrap(obj)
    bpy.ops.object.shade_smooth()
    return obj


def sphere(name, loc, radius, material, scale=(1, 1, 1), segments=18):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=max(10, segments // 2), radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    link(obj, material)
    unwrap(obj)
    bpy.ops.object.shade_smooth()
    return obj


def puff(name, loc, radius, material, scale=(1, 1, 1), rot=(0, 0, 0)):
    """Faceted leaf mass. Uneven scale and tilt keep a crown from reading as one ball."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=radius, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    link(obj, material)
    unwrap(obj)
    return obj


def cone(name, loc, radius, depth, material, verts=16):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=0.04, depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    link(obj, material)
    unwrap(obj)
    bpy.ops.object.shade_smooth()
    return obj


def mesh_from(name, verts, faces, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    link(obj, material)
    unwrap(obj)
    return obj


def empty(name):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    return obj


def parent(child, root):
    world = child.matrix_world.copy()
    child.parent = root
    child.matrix_world = world
    return child


def gable_roof(root, mats, width, depth, z0, rise, roof_key="RoofSlate", wall_key="Wall"):
    overhang = 0.38
    w = width * 0.5 + overhang
    d = depth * 0.5 + overhang
    verts = [
        (-w, -d, z0), (w, -d, z0), (w, d, z0), (-w, d, z0),
        (0.0, -d, z0 + rise), (0.0, d, z0 + rise),
    ]
    faces = [(0, 1, 4), (3, 5, 2), (0, 4, 5, 3), (1, 2, 5, 4)]
    parent(mesh_from("Roof", verts, faces, mats[roof_key]), root)
    parent(box("Ridge", (0, 0, z0 + rise + 0.05), (0.18, depth + overhang * 2.0, 0.1), mats["Trim"], do_bevel=False), root)
    parent(box("FasciaF", (0, -depth * 0.5 - 0.12, z0 - 0.05), (width + overhang * 2.0, 0.1, 0.16), mats["Wood"]), root)
    parent(box("FasciaB", (0, depth * 0.5 + 0.12, z0 - 0.05), (width + overhang * 2.0, 0.1, 0.16), mats["Wood"]), root)
    gable = [(-width * 0.5, -depth * 0.5 - 0.02, z0), (width * 0.5, -depth * 0.5 - 0.02, z0), (0.0, -depth * 0.5 - 0.02, z0 + rise - 0.06)]
    parent(mesh_from("GableF", gable, [(0, 1, 2)], mats[wall_key]), root)
    gable_b = [(-width * 0.5, depth * 0.5 + 0.02, z0), (0.0, depth * 0.5 + 0.02, z0 + rise - 0.06), (width * 0.5, depth * 0.5 + 0.02, z0)]
    parent(mesh_from("GableB", gable_b, [(0, 1, 2)], mats[wall_key]), root)


def window(root, mats, x, y, z, wide=1.05, tall=1.35):
    # Frame is four bars so the cream slab does not bury the glass.
    parent(box("FrameL", (x - wide * 0.5 - 0.05, y - 0.02, z), (0.1, 0.08, tall + 0.16), mats["Cream"]), root)
    parent(box("FrameR", (x + wide * 0.5 + 0.05, y - 0.02, z), (0.1, 0.08, tall + 0.16), mats["Cream"]), root)
    parent(box("FrameT", (x, y - 0.02, z + tall * 0.5 + 0.05), (wide + 0.2, 0.08, 0.1), mats["Cream"]), root)
    parent(box("FrameB", (x, y - 0.02, z - tall * 0.5 - 0.05), (wide + 0.2, 0.08, 0.1), mats["Cream"]), root)
    parent(box("Glass", (x, y - 0.07, z), (wide, 0.03, tall), mats["Glass"], do_bevel=False), root)
    parent(box("MullV", (x, y - 0.09, z), (0.045, 0.025, tall), mats["Trim"], do_bevel=False), root)
    parent(box("MullH", (x, y - 0.09, z), (wide, 0.025, 0.045), mats["Trim"], do_bevel=False), root)
    parent(box("Sill", (x, y - 0.1, z - tall * 0.5 - 0.1), (wide + 0.28, 0.16, 0.08), mats["Wood"]), root)
    parent(box("ShutterL", (x - wide * 0.5 - 0.22, y - 0.04, z), (0.26, 0.05, tall), mats["Accent"]), root)
    parent(box("ShutterR", (x + wide * 0.5 + 0.22, y - 0.04, z), (0.26, 0.05, tall), mats["Accent"]), root)
    for slat in range(4):
        sz = z - tall * 0.32 + slat * tall * 0.2
        parent(box("SlatL", (x - wide * 0.5 - 0.22, y - 0.07, sz), (0.2, 0.02, 0.035), mats["Trim"], do_bevel=False), root)
        parent(box("SlatR", (x + wide * 0.5 + 0.22, y - 0.07, sz), (0.2, 0.02, 0.035), mats["Trim"], do_bevel=False), root)


def _font():
    global _FONT
    if _FONT is None:
        _FONT = bpy.data.fonts.load(FONT)
    return _FONT


def lettering(root, text, loc, height, material, rot=(math.radians(90), 0.0, 0.0), max_width=None, line_gap=0.78, mirror=False):
    """Extrude period lettering. Default rotation faces Blender -Y, the street front."""
    curve = bpy.data.curves.new("Letters", "FONT")
    curve.body = text
    curve.font = _font()
    curve.size = height
    curve.extrude = max(0.012, height * 0.07)
    curve.resolution_u = 2
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    curve.space_line = line_gap
    obj = bpy.data.objects.new("Letters", curve)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    obj.rotation_euler = rot
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(rotation=True)
    if mirror:
        obj.scale.x *= -1.0
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.flip_normals()
        bpy.ops.object.mode_set(mode="OBJECT")
    if max_width and obj.dimensions.x > max_width and obj.dimensions.x > 0.001:
        scale = max_width / obj.dimensions.x
        obj.scale = (scale, scale, scale)
        bpy.ops.object.transform_apply(scale=True)
    obj.location = loc
    # Keep lettering on its own material so face ink does not join into the sign mesh.
    link(obj, material)
    unwrap(obj)
    parent(obj, root)
    return obj


def leaf_card(name, loc, size, rot, material):
    """Crossed foliage card with stable UVs. Godot cuts the leaf texture out of the quad."""
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0], size[1], 1.0)
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    link(obj, material)
    return obj


def poster_plane(name, loc, size, material):
    """Front-facing poster with stable 0-1 UVs so painted ads stay readable."""
    w, h = size
    x, y, z = loc
    verts = [
        (x - w * 0.5, y, z - h * 0.5),
        (x + w * 0.5, y, z - h * 0.5),
        (x + w * 0.5, y, z + h * 0.5),
        (x - w * 0.5, y, z + h * 0.5),
    ]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    uv = mesh.uv_layers.new(name="UVMap")
    for loop, coord in zip(mesh.loops, ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))):
        uv.data[loop.index].uv = coord
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    link(obj, material)
    return obj


def hose(root, name, start, end, radius, material, verts=12):
    """Rubber-hose limb: a cylinder aimed from start to end, with round joints."""
    start_v = Vector(start)
    end_v = Vector(end)
    delta = end_v - start_v
    length = max(delta.length, 0.02)
    mid = (start_v + end_v) * 0.5
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=length, location=mid)
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = delta.to_track_quat("Z", "Y")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(rotation=True)
    link(obj, material)
    unwrap(obj)
    bpy.ops.object.shade_smooth()
    parent(obj, root)
    parent(sphere(name + "A", tuple(start_v), radius * 1.08, material, segments=12), root)
    parent(sphere(name + "B", tuple(end_v), radius * 1.08, material, segments=12), root)
    return obj


def grin(root, mats, origin, width=0.42):
    """A row of small ink beads reads as a cartoon smile from gameplay distance."""
    ox, oy, oz = origin
    for i in range(7):
        t = (i / 6.0) * 2.0 - 1.0
        x = ox + t * width * 0.5
        z = oz + (t * t) * 0.08
        parent(sphere("Grin", (x, oy, z), 0.035, mats["Ink"], (1.1, 0.55, 0.8), 8), root)


def smile(root, mats, origin, width=0.62):
    """Wide dark grin, readable on the square statue."""
    ox, oy, oz = origin
    for i in range(13):
        t = (i / 12.0) * 2.0 - 1.0
        x = ox + t * width * 0.5
        z = oz + (t * t) * 0.18
        parent(sphere("Mouth", (x, oy, z), 0.05, mats["Ink"], (1.55, 0.4, 0.62), 8), root)
    for i in range(5):
        t = (i / 4.0) * 2.0 - 1.0
        x = ox + t * width * 0.28
        z = oz + 0.04 + (t * t) * 0.04
        parent(box("Tooth", (x, oy - 0.008, z), (0.05, 0.02, 0.055), mats["Cream"], do_bevel=False), root)


def pie_eye(root, mats, loc, scale=1.0):
    """Round cream eye with a small upper pie cut, facing the street (-Y)."""
    x, y, z = loc
    parent(sphere("Eye", (x, y, z), 0.2 * scale, mats["Cream"], (1.0, 0.24, 1.15), 16), root)
    verts = [(x + 0.04 * scale, y - 0.052 * scale, z + 0.06 * scale)]
    for i in range(5):
        ang = math.radians(40.0 + i * 16.0)
        verts.append((
            x + math.cos(ang) * 0.09 * scale,
            y - 0.056 * scale,
            z + math.sin(ang) * 0.1 * scale,
        ))
    faces = [(0, i, i + 1) for i in range(1, 5)]
    parent(mesh_from("Pie", verts, faces, mats["Ink"]), root)
    parent(sphere("Pupil", (x, y - 0.068 * scale, z - 0.02 * scale), 0.075 * scale, mats["Ink"], (0.95, 0.28, 1.1), 10), root)


def glove(root, mats, loc, scale=1.0, wave=False):
    x, y, z = loc
    parent(sphere("Palm", (x, y, z), 0.16 * scale, mats["Cream"], (1.15, 0.7, 0.95), 12), root)
    parent(sphere("Thumb", (x - 0.12 * scale, y - 0.04 * scale, z + 0.02 * scale), 0.055 * scale, mats["Cream"], (0.7, 0.65, 1.25), 8), root)
    spread = 0.07 * scale
    lift = 0.16 * scale if wave else 0.1 * scale
    for i, dx in enumerate((-spread, 0.0, spread)):
        parent(sphere("Finger", (x + dx, y - 0.02 * scale, z + lift), 0.045 * scale, mats["Cream"], (0.65, 0.55, 1.45), 8), root)


def join_by_material(root):
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    groups = {}
    for obj in meshes:
        key = obj.data.materials[0].name if obj.data.materials else "Trim"
        groups.setdefault(key, []).append(obj)
    for key, objs in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objs:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = key
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        if not key.startswith("Poster") and key != "LeafCard":
            unwrap(obj)
        parent(obj, root)


def export(name, root):
    join_by_material(root)
    path = os.path.abspath(os.path.join(OUT, name))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
    print("WROTE", path)


def build_house(variant=0):
    reset()
    mats = palette()
    root = empty("House")
    wall = ["Wall", "WallRose", "WallMustard"][variant]
    width = 7.6 + variant * 0.3
    depth = 6.4
    height = 5.5
    parent(box("Body", (0, 0, height * 0.5 + 0.28), (width, depth, height), mats[wall]), root)
    parent(box("Foundation", (0, 0, 0.2), (width + 0.3, depth + 0.3, 0.4), mats["Stone"]), root)
    parent(box("Belt", (0, 0, 3.05), (width + 0.08, depth + 0.08, 0.12), mats["Cream"]), root)
    for x in (-width * 0.5 + 0.08, width * 0.5 - 0.08):
        parent(box("Corner", (x, 0, height * 0.5 + 0.28), (0.14, depth + 0.06, height), mats["Cream"]), root)
    gable_roof(root, mats, width, depth, height + 0.28, 2.85, "RoofSlate", wall)
    parent(box("EaveTrim", (0, -depth * 0.5 - 0.42, height + 0.22), (width + 0.9, 0.12, 0.16), mats["Cream"], do_bevel=False), root)
    # Porch with a pitched roof so the street face is not a flat slab.
    y = -depth * 0.5
    parent(box("Deck", (0, y - 1.15, 0.28), (4.4, 2.2, 0.16), mats["Wood"]), root)
    parent(box("Step", (0, y - 2.4, 0.12), (1.6, 0.42, 0.16), mats["Stone"]), root)
    porch_y0 = y - 2.35
    porch_y1 = y + 0.05
    porch_verts = [
        (-2.45, porch_y0, 2.72), (2.45, porch_y0, 2.72), (2.45, porch_y1, 2.72), (-2.45, porch_y1, 2.72),
        (0.0, porch_y0, 3.55), (0.0, porch_y1, 3.55),
    ]
    porch_faces = [(0, 1, 4), (3, 5, 2), (0, 4, 5, 3), (1, 2, 5, 4)]
    parent(mesh_from("PorchRoof", porch_verts, porch_faces, mats["RoofSlate"]), root)
    gable = [(-2.35, porch_y0 - 0.02, 2.74), (2.35, porch_y0 - 0.02, 2.74), (0.0, porch_y0 - 0.02, 3.48)]
    parent(mesh_from("PorchGable", gable, [(0, 1, 2)], mats[wall]), root)
    parent(box("PorchPeak", (0, porch_y0 - 0.04, 3.12), (0.9, 0.1, 0.42), mats["Cream"]), root)
    for x in (-1.85, 1.85):
        parent(cyl("Post", (x, y - 2.05, 1.5), 0.1, 2.45, mats["Cream"], verts=12), root)
        parent(box("Rail", (x * 0.55, y - 2.05, 0.85), (1.5, 0.06, 0.06), mats["Wood"]), root)
        parent(box("Baluster", (x * 0.28, y - 2.05, 0.62), (0.05, 0.05, 0.55), mats["Cream"], do_bevel=False), root)
    parent(box("Door", (0, y - 0.04, 1.35), (1.05, 0.08, 2.15), mats["Wood"]), root)
    parent(box("DoorLite", (0, y - 0.08, 1.85), (0.55, 0.04, 0.7), mats["Glass"], do_bevel=False), root)
    parent(sphere("DoorKnob", (0.38, y - 0.1, 1.28), 0.045, mats["Metal"], segments=8), root)
    window(root, mats, -2.35, y - 0.02, 1.7)
    window(root, mats, 2.35, y - 0.02, 1.7)
    window(root, mats, -2.1, y - 0.02, 4.35, 0.95, 1.15)
    window(root, mats, 2.1, y - 0.02, 4.35, 0.95, 1.15)
    window(root, mats, 0.0, y - 0.02, 4.45, 0.8, 1.05)
    parent(box("Awning", (0, y - 2.15, 2.48), (3.8, 0.85, 0.08), mats["Accent"]), root)
    for i in range(7):
        parent(box("AwningStripe", (-1.62 + i * 0.54, y - 2.18, 2.43), (0.2, 0.78, 0.035), mats["Cream"], do_bevel=False), root)
    parent(box("AwningLip", (0, y - 2.55, 2.32), (3.85, 0.08, 0.16), mats["Accent"], do_bevel=False), root)
    # Dormer breaks the long roof so the house does not read as a plain box.
    dormer_x = -1.15 if variant != 1 else 1.2
    parent(box("Dormer", (dormer_x, y - 0.15, height + 1.35), (1.55, 1.05, 1.45), mats[wall]), root)
    parent(box("DormerRoof", (dormer_x, y - 0.35, height + 2.15), (1.85, 1.35, 0.14), mats["RoofSlate"]), root)
    parent(box("DormerCheek", (dormer_x, y - 0.55, height + 1.85), (1.7, 0.12, 0.55), mats[wall]), root)
    window(root, mats, dormer_x, y - 0.62, height + 1.35, 0.72, 0.82)
    if variant == 1:
        parent(box("Bay", (width * 0.5 + 0.35, -0.4, 1.85), (0.7, 1.7, 1.7), mats[wall]), root)
        parent(box("BayRoof", (width * 0.5 + 0.4, -0.4, 2.85), (0.95, 1.95, 0.12), mats["RoofSlate"]), root)
        parent(box("BayGlass", (width * 0.5 + 0.72, -0.4, 1.85), (0.05, 1.15, 1.15), mats["Glass"], do_bevel=False), root)
    elif variant == 2:
        parent(box("Wing", (-width * 0.5 - 0.85, 0.4, 1.7), (1.7, 3.4, 3.1), mats[wall]), root)
        parent(box("WingRoof", (-width * 0.5 - 0.85, 0.4, 3.4), (2.05, 3.7, 0.16), mats["RoofSlate"]), root)
        window(root, mats, -width * 0.5 - 0.85, y + 0.15, 1.85, 0.85, 1.05)
    parent(box("Chimney", (width * 0.28, 0.6, height + 1.5), (0.7, 0.7, 2.2), mats["Brick"]), root)
    parent(box("ChimCap", (width * 0.28, 0.6, height + 2.65), (0.88, 0.88, 0.12), mats["Stone"]), root)
    parent(box("NumberPlate", (1.15, y - 0.1, 2.35), (0.55, 0.05, 0.36), mats["Cream"], do_bevel=False), root)
    lettering(root, str(12 + variant * 4), (1.15, y - 0.16, 2.35), 0.26, mats["Letter"], max_width=0.42)
    # Side windows so the house still reads from the street corner.
    for side in (-1.0, 1.0):
        sx = side * (width * 0.5 + 0.02)
        parent(box("SideFrame", (sx, -0.6, 1.85), (0.08, 1.28, 1.55), mats["Cream"]), root)
        parent(box("SideGlass", (sx + side * 0.08, -0.6, 1.85), (0.03, 0.95, 1.2), mats["Glass"], do_bevel=False), root)
        parent(box("SideShutterL", (sx + side * 0.03, -1.28, 1.85), (0.05, 0.22, 1.2), mats["Accent"]), root)
        parent(box("SideShutterR", (sx + side * 0.03, 0.08, 1.85), (0.05, 0.22, 1.2), mats["Accent"]), root)
        parent(box("SideSill", (sx + side * 0.06, -0.6, 1.05), (0.12, 1.4, 0.08), mats["Wood"]), root)
        parent(box("SideFrame2", (sx, 1.3, 4.2), (0.08, 1.08, 1.28), mats["Cream"]), root)
        parent(box("SideGlass2", (sx + side * 0.08, 1.3, 4.2), (0.03, 0.78, 0.95), mats["Glass"], do_bevel=False), root)
        parent(box("SideShutter2L", (sx + side * 0.03, 0.72, 4.2), (0.05, 0.2, 0.95), mats["Accent"]), root)
        parent(box("SideShutter2R", (sx + side * 0.03, 1.88, 4.2), (0.05, 0.2, 0.95), mats["Accent"]), root)
    export("house_%d.glb" % variant, root)


def barrel_roof(root, mats, width, radius, z_base, segs=16):
    """Half cylinder roof. The flat chord sits on the wall top so the facade stays open."""
    verts = []
    faces = []
    x0 = -width * 0.5
    x1 = width * 0.5
    for x in (x0, x1):
        for i in range(segs + 1):
            ang = math.pi * i / segs
            verts.append((x, -math.cos(ang) * radius, z_base + math.sin(ang) * radius))
    ring = segs + 1
    for i in range(segs):
        faces.append((i, i + 1, ring + i + 1, ring + i))
    # End caps.
    faces.append(tuple(range(segs, -1, -1)))
    faces.append(tuple(range(ring, ring + segs + 1)))
    parent(mesh_from("BarrelRoof", verts, faces, mats["Metal"]), root)
    parent(box("RoofCap", (0, 0, z_base + radius + 0.04), (width + 0.08, 0.18, 0.08), mats["Trim"], do_bevel=False), root)
    parent(box("RoofBand", (0, -radius - 0.02, z_base + 0.08), (width + 0.06, 0.08, 0.1), mats["Cream"], do_bevel=False), root)


def build_diner():
    reset()
    mats = palette()
    root = empty("Diner")
    # Streamlined 1930s diner: ribbed ends, framed windows, slatted shutters, striped awning.
    parent(box("Body", (0, 0.1, 1.9), (9.6, 6.0, 3.4), mats["Cream"]), root)
    parent(cyl("EndL", (-4.8, 0.1, 1.9), 3.0, 3.4, mats["Cream"], verts=24), root)
    parent(cyl("EndR", (4.8, 0.1, 1.9), 3.0, 3.4, mats["Cream"], verts=24), root)
    parent(box("Base", (0, 0.1, 0.22), (11.2, 6.4, 0.44), mats["Stone"]), root)
    parent(box("Kick", (0, -2.95, 0.62), (10.6, 0.12, 0.36), mats["Accent"]), root)
    for z in (1.05, 2.55, 3.15):
        parent(box("Belt", (0, -2.98, z), (10.5, 0.1, 0.1), mats["Metal"], do_bevel=False), root)
    for side in (-1.0, 1.0):
        for i, z in enumerate((0.85, 1.25, 1.65, 2.05, 2.45, 2.85)):
            parent(cyl("Rib", (side * 4.8, 0.1, z), 3.06, 0.06, mats["Metal"], verts=24), root)
    barrel_roof(root, mats, 10.8, 3.05, 3.5)
    for i in range(7):
        ang = math.pi * (i + 1) / 8.0
        y = -math.cos(ang) * 3.08
        z = 3.5 + math.sin(ang) * 3.08
        parent(box("RoofRib", (0, y, z), (10.9, 0.08, 0.06), mats["Trim"], do_bevel=False), root)
    parent(box("Eave", (0, -3.15, 3.48), (10.9, 0.22, 0.12), mats["Cream"]), root)
    # Framed windows with glass and real shutters. The face lives on the wall, not on the shutters.
    for x in (-3.55, -1.85, 1.85, 3.55):
        parent(box("WinFrame", (x, -2.98, 1.95), (1.28, 0.1, 1.55), mats["Accent"]), root)
        parent(box("Win", (x, -3.05, 1.95), (1.02, 0.04, 1.28), mats["Glass"], do_bevel=False), root)
        parent(box("MullV", (x, -3.09, 1.95), (0.04, 0.03, 1.28), mats["Cream"], do_bevel=False), root)
        parent(box("MullH", (x, -3.09, 1.95), (1.02, 0.03, 0.04), mats["Cream"], do_bevel=False), root)
        parent(box("Sill", (x, -3.1, 1.12), (1.4, 0.16, 0.08), mats["Cream"]), root)
        for side in (-1.0, 1.0):
            sx = x + side * 0.82
            parent(box("Shutter", (sx, -3.02, 1.95), (0.28, 0.06, 1.32), mats["Accent"]), root)
            for slat in range(5):
                parent(box("Slat", (sx, -3.07, 1.48 + slat * 0.22), (0.22, 0.02, 0.035), mats["Trim"], do_bevel=False), root)
    parent(box("DoorFrame", (0, -2.98, 1.35), (1.35, 0.12, 2.3), mats["Accent"]), root)
    parent(box("Door", (0, -3.04, 1.28), (1.05, 0.08, 2.1), mats["Wood"]), root)
    parent(box("DoorGlass", (0, -3.1, 1.78), (0.62, 0.04, 0.72), mats["Glass"], do_bevel=False), root)
    parent(sphere("Knob", (0.36, -3.12, 1.2), 0.045, mats["Metal"], segments=8), root)
    parent(box("Awning", (0, -3.7, 2.95), (8.6, 1.15, 0.08), mats["Accent"]), root)
    for i in range(9):
        parent(box("Stripe", (-3.7 + i * 0.92, -3.74, 2.9), (0.34, 1.05, 0.03), mats["Cream"], do_bevel=False), root)
    for i in range(11):
        parent(sphere("Scallop", (-4.0 + i * 0.8, -4.22, 2.72), 0.16, mats["Accent"], (1.0, 0.45, 0.7), 8), root)
    parent(box("AwningLip", (0, -4.22, 2.86), (8.7, 0.08, 0.1), mats["Cream"], do_bevel=False), root)
    # Painted face on the rounded street end, matching the sheet diner mural.
    parent(sphere("Mural", (-4.55, -3.2, 2.4), 0.58, mats["Cream"], (1.0, 0.16, 1.05), 16), root)
    pie_eye(root, mats, (-4.74, -3.32, 2.56), 0.78)
    pie_eye(root, mats, (-4.36, -3.32, 2.56), 0.78)
    smile(root, mats, (-4.55, -3.34, 2.16), 0.34)
    parent(box("Sign", (0, -1.7, 6.7), (4.8, 0.18, 1.25), mats["Accent"]), root)
    parent(box("SignFace", (0, -1.82, 6.7), (4.4, 0.05, 0.98), mats["Cream"], do_bevel=False), root)
    lettering(root, "DINER", (0, -1.92, 6.72), 0.62, mats["Letter"], max_width=3.9)
    parent(cyl("SignPostL", (-1.6, -1.55, 5.55), 0.05, 1.35, mats["Trim"], verts=8), root)
    parent(cyl("SignPostR", (1.6, -1.55, 5.55), 0.05, 1.35, mats["Trim"], verts=8), root)
    parent(box("Neon", (0, -3.05, 3.28), (2.8, 0.05, 0.12), mats["Glow"], do_bevel=False), root)
    parent(cyl("Stack", (3.6, 1.2, 5.55), 0.2, 1.5, mats["Metal"], verts=12), root)
    parent(cyl("StackLip", (3.6, 1.2, 6.35), 0.28, 0.1, mats["Trim"], verts=12), root)
    parent(box("Step", (0, -3.45, 0.12), (2.0, 0.65, 0.18), mats["Stone"]), root)
    parent(box("StepHi", (0, -3.2, 0.28), (1.6, 0.4, 0.16), mats["Stone"]), root)
    export("diner.glb", root)


def build_theatre():
    reset()
    mats = palette()
    root = empty("Theatre")
    parent(box("Body", (0, 0.6, 4.5), (13.2, 9.0, 8.6), mats["WallMustard"]), root)
    parent(box("WingL", (-7.3, 1.1, 3.4), (2.2, 6.4, 6.4), mats["WallMustard"]), root)
    parent(box("WingR", (7.3, 1.1, 3.4), (2.2, 6.4, 6.4), mats["WallMustard"]), root)
    parent(box("Base", (0, 0.6, 0.22), (16.4, 9.4, 0.44), mats["Stone"]), root)
    parent(box("Facade", (0, -4.05, 4.7), (13.4, 0.5, 9.0), mats["Cream"]), root)
    parent(box("Parapet", (0, 0.6, 8.95), (13.6, 9.3, 0.45), mats["WallMustard"]), root)
    # Stepped crown sits on the street facade so the theatre silhouette reads from the square.
    parent(box("StepCap", (0, -4.05, 9.35), (9.4, 0.72, 0.62), mats["Cream"]), root)
    parent(box("StepCapMid", (0, -4.12, 9.95), (6.3, 0.66, 0.55), mats["WallMustard"]), root)
    parent(box("StepCapHi", (0, -4.18, 10.5), (3.5, 0.6, 0.5), mats["Accent"]), root)
    parent(box("Finial", (0, -4.22, 10.95), (0.28, 0.28, 0.42), mats["Glow"]), root)
    parent(box("Cornice", (0, -4.25, 8.55), (13.7, 0.28, 0.32), mats["Accent"]), root)
    parent(box("CorniceLo", (0, -4.28, 4.95), (13.5, 0.22, 0.18), mats["WallMustard"]), root)
    for x in (-6.2, -5.7, 5.7, 6.2):
        parent(box("Fin", (x, -4.28, 5.4), (0.16, 0.18, 6.4), mats["Accent"], do_bevel=False), root)
    parent(box("Roof", (0, 0.6, 8.55), (12.6, 8.4, 0.22), mats["RoofSlate"], do_bevel=False), root)
    for x in (-4.8, -2.6, 2.6, 4.8):
        parent(box("UpFrame", (x, -4.32, 6.85), (1.25, 0.1, 1.55), mats["WallMustard"]), root)
        parent(box("UpWin", (x, -4.38, 6.85), (1.02, 0.04, 1.28), mats["Glass"], do_bevel=False), root)
    parent(box("ArchL", (-1.85, -4.55, 2.05), (0.36, 0.22, 3.7), mats["Accent"]), root)
    parent(box("ArchR", (1.85, -4.55, 2.05), (0.36, 0.22, 3.7), mats["Accent"]), root)
    arch_verts = []
    arch_faces = []
    segs = 12
    for i in range(segs + 1):
        ang = math.pi * i / segs
        outer = 2.05
        inner = 1.62
        y0, y1 = -4.68, -4.42
        arch_verts.append((math.cos(ang) * outer, y0, 3.7 + math.sin(ang) * outer))
        arch_verts.append((math.cos(ang) * inner, y0, 3.7 + math.sin(ang) * inner))
        arch_verts.append((math.cos(ang) * outer, y1, 3.7 + math.sin(ang) * outer))
        arch_verts.append((math.cos(ang) * inner, y1, 3.7 + math.sin(ang) * inner))
    for i in range(segs):
        a = i * 4
        b = a + 4
        arch_faces.append((a, b, b + 2, a + 2))
        arch_faces.append((a + 1, a + 3, b + 3, b + 1))
        arch_faces.append((a, a + 1, b + 1, b))
        arch_faces.append((a + 2, b + 2, b + 3, a + 3))
    parent(mesh_from("ArchCurve", arch_verts, arch_faces, mats["Accent"]), root)
    parent(box("Door", (0, -4.42, 1.7), (2.15, 0.1, 3.05), mats["Wood"]), root)
    parent(box("DoorLiteL", (-0.48, -4.5, 2.05), (0.62, 0.04, 1.35), mats["Glass"], do_bevel=False), root)
    parent(box("DoorLiteR", (0.48, -4.5, 2.05), (0.62, 0.04, 1.35), mats["Glass"], do_bevel=False), root)
    parent(box("Marquee", (0, -5.7, 4.35), (10.4, 2.8, 0.32), mats["Accent"]), root)
    parent(box("MarqueeUnder", (0, -5.7, 4.12), (10.1, 2.5, 0.08), mats["Glow"], do_bevel=False), root)
    parent(box("MarqueeFace", (0, -7.05, 4.18), (10.1, 0.14, 0.78), mats["Cream"], do_bevel=False), root)
    lettering(root, "PLEASANTVILLE", (0, -7.18, 4.2), 0.46, mats["Letter"], max_width=8.8)
    parent(box("MarqueeLip", (0, -7.08, 3.7), (10.3, 0.18, 0.2), mats["Glow"], do_bevel=False), root)
    for i in range(11):
        parent(sphere("Bulb", (-4.5 + i * 0.9, -7.16, 3.7), 0.11, mats["Glow"], segments=8), root)
        parent(sphere("BulbTop", (-4.5 + i * 0.9, -7.16, 4.62), 0.1, mats["Glow"], segments=8), root)
    for x in (-5.55, 5.55):
        parent(box("PosterFrame", (x, -4.34, 2.35), (1.7, 0.1, 2.45), mats["Trim"]), root)
        parent(poster_plane("Poster", (x, -4.46, 2.35), (1.42, 2.15), mats["PosterMilk" if x < 0 else "PosterBone"]), root)
    for x in (-3.55, 3.55):
        parent(cyl("Column", (x, -4.7, 3.2), 0.26, 5.8, mats["Cream"], verts=14), root)
    parent(box("BladeArm", (6.55, -5.35, 7.55), (2.4, 0.12, 0.12), mats["Trim"], do_bevel=False), root)
    parent(box("Blade", (6.85, -6.15, 6.55), (1.15, 1.85, 6.4), mats["Accent"]), root)
    parent(box("BladeFace", (6.85, -7.12, 6.55), (0.92, 0.06, 5.9), mats["Glow"], do_bevel=False), root)
    lettering(root, "T\nH\nE\nA\nT\nR\nE", (6.85, -7.42, 6.55), 0.78, mats["Letter"], max_width=0.88, line_gap=0.7)
    parent(box("NameBoard", (0, -4.42, 8.05), (4.8, 0.12, 0.78), mats["Cream"]), root)
    lettering(root, "THEATRE", (0, -4.54, 8.05), 0.46, mats["Letter"], max_width=4.3)
    parent(box("Step", (0, -5.0, 0.1), (4.2, 1.1, 0.18), mats["Stone"]), root)
    export("theatre.glb", root)


def build_factory():
    reset()
    mats = palette()
    root = empty("Factory")
    parent(box("Body", (0, 0, 3.4), (14.5, 9.2, 6.4), mats["Brick"]), root)
    parent(box("Base", (0, 0, 0.22), (14.9, 9.6, 0.44), mats["Stone"]), root)
    # Sawtooth roof.
    for i in range(4):
        x = -5.2 + i * 3.4
        verts = [
            (x - 1.5, -4.8, 6.6), (x + 1.5, -4.8, 6.6), (x + 1.5, 4.8, 6.6), (x - 1.5, 4.8, 6.6),
            (x - 1.5, -4.8, 8.3), (x - 1.5, 4.8, 8.3),
        ]
        faces = [(0, 1, 4), (3, 5, 2), (1, 2, 5, 4), (0, 4, 5, 3)]
        parent(mesh_from("Saw", verts, faces, mats["RoofSlate"]), root)
        parent(box("SawGlass", (x - 1.42, 0, 7.4), (0.08, 8.6, 1.3), mats["Glass"], do_bevel=False), root)
    for x in (-4.6, -1.6, 1.6, 4.6):
        parent(box("Win", (x, -4.65, 3.3), (1.5, 0.08, 2.2), mats["Glass"], do_bevel=False), root)
        parent(box("WinFrame", (x, -4.6, 3.3), (1.75, 0.1, 2.45), mats["Cream"]), root)
        parent(box("MullV", (x, -4.7, 3.3), (0.06, 0.04, 2.2), mats["Trim"], do_bevel=False), root)
        parent(box("MullH", (x, -4.7, 3.3), (1.5, 0.04, 0.06), mats["Trim"], do_bevel=False), root)
    parent(box("Dock", (0, -4.72, 1.55), (3.4, 0.18, 2.7), mats["Wood"]), root)
    parent(box("DockFrame", (0, -4.68, 3.05), (3.8, 0.12, 0.22), mats["Cream"]), root)
    parent(box("Canopy", (0, -5.5, 3.35), (4.4, 1.5, 0.12), mats["RoofSlate"]), root)
    for x in (-6.4, 6.4):
        parent(cyl("Pipe", (x, -4.85, 3.4), 0.16, 5.4, mats["Metal"], verts=10), root)
    parent(box("Sign", (0, -4.85, 5.55), (5.4, 0.14, 1.15), mats["WallMustard"]), root)
    parent(box("SignFace", (0, -4.94, 5.55), (5.05, 0.04, 0.9), mats["Cream"], do_bevel=False), root)
    lettering(root, "FACTORY", (0, -5.04, 5.55), 0.52, mats["Letter"], max_width=4.6)
    # Cartoon mural on the street face, matching the sheet's painted factory wall.
    parent(sphere("MuralFace", (-5.55, -4.95, 4.15), 1.45, mats["Cream"], (1.05, 0.16, 1.12), 20), root)
    pie_eye(root, mats, (-6.0, -5.2, 4.45), 1.7)
    pie_eye(root, mats, (-5.1, -5.2, 4.45), 1.7)
    smile(root, mats, (-5.55, -5.22, 3.62), 1.15)
    parent(box("DockFace", (0, -4.86, 1.55), (2.6, 0.05, 2.2), mats["Wood"], do_bevel=False), root)
    for i in range(4):
        parent(box("DockSlat", (0, -4.84, 0.7 + i * 0.55), (3.1, 0.04, 0.08), mats["Trim"], do_bevel=False), root)
    parent(box("DockStep", (0, -5.15, 0.55), (3.6, 0.7, 0.9), mats["Stone"]), root)
    parent(box("DockRail", (-1.85, -5.05, 1.35), (0.1, 0.9, 0.9), mats["Metal"]), root)
    parent(box("DockRailR", (1.85, -5.05, 1.35), (0.1, 0.9, 0.9), mats["Metal"]), root)
    for i, x in enumerate((-4.8, 0.0, 4.8)):
        parent(cyl("Stack", (x, 2.6, 9.6 + i * 0.35), 0.62, 5.6, mats["Brick"], verts=16), root)
        parent(cyl("StackLip", (x, 2.6, 12.5 + i * 0.35), 0.78, 0.32, mats["Trim"], verts=16), root)
        parent(sphere("Smoke", (x, 2.6, 13.3 + i * 0.35), 0.7, mats["Cream"], (1.1, 1.1, 0.7), 12), root)
    export("factory.glb", root)


def _half_vault(outer, inner, length, base_z, y_center=0.0, segs=16):
    verts = []
    faces = []
    y0 = y_center - length * 0.5
    y1 = y_center + length * 0.5
    for y in (y0, y1):
        for radius in (outer, inner):
            for i in range(segs + 1):
                ang = math.pi * i / segs
                verts.append((math.cos(ang) * radius, y, base_z + math.sin(ang) * radius))
    ring = segs + 1
    # indices: y0 outer, y0 inner, y1 outer, y1 inner
    def idx(yi, ri, i):
        return yi * ring * 2 + ri * ring + i
    for i in range(segs):
        faces.append((idx(0, 0, i), idx(0, 0, i + 1), idx(1, 0, i + 1), idx(1, 0, i)))
        faces.append((idx(0, 1, i + 1), idx(0, 1, i), idx(1, 1, i), idx(1, 1, i + 1)))
        faces.append((idx(0, 0, i), idx(0, 1, i), idx(0, 1, i + 1), idx(0, 0, i + 1)))
        faces.append((idx(1, 0, i + 1), idx(1, 1, i + 1), idx(1, 1, i), idx(1, 0, i)))
    return verts, faces


def build_tunnel():
    reset()
    mats = palette()
    root = empty("Tunnel")
    length = 16.0
    parent(box("WallL", (-2.85, 0, 1.45), (0.7, length, 2.9), mats["Brick"]), root)
    parent(box("WallR", (2.85, 0, 1.45), (0.7, length, 2.9), mats["Brick"]), root)
    parent(box("Floor", (0, 0, 0.04), (5.0, length, 0.08), mats["Stone"], do_bevel=False), root)
    parent(mesh_from("Vault", *_half_vault(2.95, 2.4, length, 2.9), mats["Brick"]), root)
    for y in (-length * 0.5 - 0.15, length * 0.5 + 0.15):
        parent(box("PierL", (-2.9, y, 1.6), (0.85, 0.55, 3.2), mats["Brick"]), root)
        parent(box("PierR", (2.9, y, 1.6), (0.85, 0.55, 3.2), mats["Brick"]), root)
        parent(mesh_from("Mouth", *_half_vault(3.25, 2.45, 0.45, 2.9, y_center=y), mats["Brick"]), root)
        parent(box("Key", (0, y, 5.95), (0.7, 0.55, 0.7), mats["Stone"]), root)
        # Sign sits on the portal face and reads from the street, not edge-on.
        sign_y = y + (-0.28 if y < 0.0 else 0.28)
        parent(box("SignBoard", (0, sign_y, 6.62), (2.8, 0.14, 0.78), mats["Cream"]), root)
        if y < 0.0:
            lettering(root, "TUNNEL", (0, sign_y - 0.12, 6.62), 0.4, mats["Letter"], max_width=2.45)
        else:
            lettering(root, "TUNNEL", (0, sign_y + 0.12, 6.62), 0.4, mats["Letter"], rot=(math.radians(-90), 0.0, math.radians(180)), max_width=2.45)
    for i in range(5):
        y = -6.0 + i * 3.0
        parent(sphere("Lamp", (-2.35, y, 2.5), 0.12, mats["Glow"], segments=8), root)
        parent(sphere("LampR", (2.35, y, 2.5), 0.12, mats["Glow"], segments=8), root)
    export("tunnel.glb", root)


def build_statue():
    reset()
    mats = palette()
    root = empty("Statue")
    parent(cyl("Basin", (0, 0, 0.28), 2.7, 0.56, mats["Stone"], verts=32), root)
    parent(cyl("Rim", (0, 0, 0.58), 2.78, 0.12, mats["Cream"], verts=32), root)
    parent(cyl("Water", (0, 0, 0.52), 2.35, 0.06, mats["Water"], verts=28), root)
    parent(cyl("Step", (0, 0, 0.78), 1.55, 0.28, mats["Stone"], verts=24), root)
    parent(cyl("Plinth", (0, 0, 1.35), 0.78, 0.9, mats["Cream"], verts=20), root)
    parent(cyl("PlinthCap", (0, 0, 1.84), 0.98, 0.12, mats["Stone"], verts=20), root)
    parent(box("Plaque", (0, -0.8, 1.35), (0.78, 0.05, 0.34), mats["WallMustard"], do_bevel=False), root)
    lettering(root, "TOWN", (0, -0.9, 1.36), 0.22, mats["Letter"], max_width=0.68)
    # Rubber-hose town mascot: long shoes, hose legs, cream shorts, bow, big head, waving glove.
    for side, x, y in ((-1.0, -0.38, -0.42), (1.0, 0.4, -0.28)):
        parent(sphere("Shoe", (x, y, 2.08), 0.34, mats["Trim"], (1.15, 2.35, 0.62), 16), root)
        parent(sphere("Sole", (x, y, 1.9), 0.3, mats["Cream"], (1.25, 2.45, 0.18), 12), root)
        parent(sphere("Toe", (x, y - 0.48, 2.1), 0.2, mats["Trim"], (1.15, 1.15, 0.7), 12), root)
        parent(box("Heel", (x, y + 0.28, 2.02), (0.28, 0.16, 0.22), mats["Trim"], do_bevel=False), root)
    hose(root, "LegL", (-0.2, -0.08, 2.32), (-0.16, -0.02, 3.05), 0.1, mats["Trim"])
    hose(root, "LegR", (0.22, -0.04, 2.32), (0.18, 0.0, 3.05), 0.1, mats["Trim"])
    parent(sphere("Shorts", (0.02, 0.0, 3.22), 0.5, mats["Cream"], (1.35, 0.95, 0.72), 16), root)
    parent(sphere("ShortL", (-0.28, -0.02, 3.02), 0.22, mats["Cream"], (1.05, 0.9, 0.7), 12), root)
    parent(sphere("ShortR", (0.3, 0.0, 3.02), 0.22, mats["Cream"], (1.05, 0.9, 0.7), 12), root)
    parent(sphere("ButtonL", (-0.14, -0.42, 3.32), 0.045, mats["Ink"], segments=8), root)
    parent(sphere("ButtonR", (0.16, -0.42, 3.32), 0.045, mats["Ink"], segments=8), root)
    parent(sphere("Body", (0.0, 0.02, 3.95), 0.48, mats["Trim"], (0.78, 0.68, 1.45), 20), root)
    parent(sphere("Chest", (0.0, -0.22, 4.05), 0.22, mats["Trim"], (1.15, 0.55, 0.9), 12), root)
    parent(box("BowL", (-0.26, -0.48, 4.48), (0.36, 0.08, 0.2), mats["Accent"]), root)
    parent(box("BowR", (0.26, -0.48, 4.48), (0.36, 0.08, 0.2), mats["Accent"]), root)
    parent(sphere("BowKnot", (0.0, -0.54, 4.48), 0.1, mats["Accent"], segments=10), root)
    parent(cyl("Neck", (0.0, -0.02, 4.62), 0.13, 0.22, mats["Trim"], verts=12), root)
    parent(sphere("Head", (0.0, 0.06, 5.42), 1.12, mats["Trim"], (1.08, 0.98, 1.0), 24), root)
    parent(sphere("Face", (0.0, -0.62, 5.28), 0.82, mats["Cream"], (1.08, 0.55, 0.98), 20), root)
    parent(sphere("EarL", (-1.08, 0.04, 5.52), 0.26, mats["Trim"], (0.48, 0.9, 1.15), 12), root)
    parent(sphere("EarR", (1.08, 0.04, 5.52), 0.26, mats["Trim"], (0.48, 0.9, 1.15), 12), root)
    parent(cone("HornL", (-0.38, -0.02, 6.48), 0.13, 0.55, mats["Trim"], verts=10), root)
    parent(cone("HornR", (0.38, -0.02, 6.48), 0.13, 0.55, mats["Trim"], verts=10), root)
    pie_eye(root, mats, (-0.26, -1.18, 5.4), 1.2)
    pie_eye(root, mats, (0.28, -1.18, 5.4), 1.2)
    parent(sphere("Nose", (0.02, -1.22, 5.1), 0.09, mats["Ink"], (1.15, 0.65, 0.7), 10), root)
    smile(root, mats, (0.0, -1.2, 4.82), 0.72)
    parent(sphere("CheekL", (-0.48, -0.95, 5.0), 0.1, mats["WallRose"], (1.25, 0.3, 0.7), 8), root)
    parent(sphere("CheekR", (0.5, -0.95, 5.0), 0.1, mats["WallRose"], (1.25, 0.3, 0.7), 8), root)
    hose(root, "ArmL", (-0.42, -0.02, 4.15), (-0.95, -0.18, 3.55), 0.09, mats["Trim"])
    hose(root, "ArmL2", (-0.95, -0.18, 3.55), (-0.62, -0.42, 3.12), 0.085, mats["Trim"])
    parent(cyl("CuffL", (-0.62, -0.42, 3.12), 0.12, 0.08, mats["Cream"], verts=10), root)
    glove(root, mats, (-0.55, -0.55, 2.92), 1.55, wave=False)
    hose(root, "ArmR", (0.42, 0.0, 4.22), (1.05, -0.05, 4.95), 0.09, mats["Trim"])
    hose(root, "ArmR2", (1.05, -0.05, 4.95), (1.28, -0.22, 5.7), 0.085, mats["Trim"])
    parent(cyl("CuffR", (1.28, -0.22, 5.7), 0.13, 0.08, mats["Cream"], rot=(math.radians(70), 0, 0), verts=10), root)
    glove(root, mats, (1.42, -0.38, 6.05), 1.85, wave=True)
    export("fountain.glb", root)


def build_water_tower():
    reset()
    mats = palette()
    root = empty("WaterTower")
    for x, y in ((-1.55, -1.55), (1.55, -1.55), (-1.55, 1.55), (1.55, 1.55)):
        parent(cyl("Leg", (x, y, 4.2), 0.16, 8.4, mats["Wood"], rot=(math.radians(7 if y > 0 else -7), math.radians(-7 if x > 0 else 7), 0), verts=10), root)
        parent(box("Foot", (x, y, 0.12), (0.42, 0.42, 0.24), mats["Stone"]), root)
    for z in (2.2, 4.4, 6.4):
        parent(box("BraceA", (0, 0, z), (3.5, 0.1, 0.1), mats["Wood"]), root)
        parent(box("BraceB", (0, 0, z), (0.1, 3.5, 0.1), mats["Wood"]), root)
        hose(root, "DiagA", (-1.5, -1.5, z - 0.9), (1.5, -1.5, z + 0.9), 0.05, mats["Wood"], 8)
        hose(root, "DiagB", (-1.5, 1.5, z - 0.9), (1.5, 1.5, z + 0.9), 0.05, mats["Wood"], 8)
    parent(cyl("Tank", (0, 0, 9.3), 2.15, 2.8, mats["WallMustard"], verts=22), root)
    parent(cyl("Band", (0, 0, 8.55), 2.22, 0.14, mats["Trim"], verts=22), root)
    parent(cyl("BandHi", (0, 0, 10.15), 2.22, 0.14, mats["Trim"], verts=22), root)
    parent(sphere("Face", (0, -2.05, 9.4), 1.05, mats["Cream"], (1.05, 0.2, 1.02), 18), root)
    pie_eye(root, mats, (-0.32, -2.26, 9.58), 1.35)
    pie_eye(root, mats, (0.32, -2.26, 9.58), 1.35)
    smile(root, mats, (0, -2.28, 9.05), 0.78)
    parent(cone("Cap", (0, 0, 11.15), 2.35, 1.3, mats["RoofSlate"], verts=18), root)
    parent(cyl("Finial", (0, 0, 11.95), 0.08, 0.4, mats["Trim"], verts=8), root)
    parent(box("Catwalk", (0, 0, 7.85), (3.3, 3.3, 0.08), mats["Wood"]), root)
    parent(box("RailN", (0, -1.7, 8.28), (3.3, 0.06, 0.08), mats["Trim"], do_bevel=False), root)
    parent(box("RailS", (0, 1.7, 8.28), (3.3, 0.06, 0.08), mats["Trim"], do_bevel=False), root)
    parent(box("RailE", (1.7, 0, 8.28), (0.06, 3.3, 0.08), mats["Trim"], do_bevel=False), root)
    parent(box("RailW", (-1.7, 0, 8.28), (0.06, 3.3, 0.08), mats["Trim"], do_bevel=False), root)
    parent(box("CrossA", (0, 0, 5.4), (3.6, 0.08, 0.08), mats["Wood"]), root)
    parent(box("CrossB", (0, 0, 5.4), (0.08, 3.6, 0.08), mats["Wood"]), root)
    for z in (1.2, 2.4, 3.6, 4.8, 6.0, 7.2):
        parent(box("Rung", (0, -1.7, z), (0.7, 0.05, 0.05), mats["Metal"], do_bevel=False), root)
    parent(box("Sign", (0, -2.22, 8.15), (2.3, 0.08, 0.55), mats["Cream"], do_bevel=False), root)
    lettering(root, "WATER", (0, -2.3, 8.15), 0.32, mats["Letter"], max_width=2.05)
    export("water_tower.glb", root)


def build_lamp():
    reset()
    mats = palette()
    root = empty("Lamp")
    # Cast-iron street lamp: stepped foot, slim shaft, collars, and a glazed lantern.
    parent(cyl("Foot", (0, 0, 0.08), 0.34, 0.16, mats["Trim"], verts=8), root)
    parent(cyl("FootStep", (0, 0, 0.22), 0.24, 0.12, mats["Trim"], verts=8), root)
    parent(cyl("FootNeck", (0, 0, 0.38), 0.14, 0.2, mats["Trim"], verts=10), root)
    parent(cyl("Post", (0, 0, 2.15), 0.055, 3.4, mats["Trim"], verts=10), root)
    for z, radius in ((0.7, 0.09), (1.7, 0.085), (2.7, 0.08), (3.55, 0.1)):
        parent(cyl("Collar", (0, 0, z), radius, 0.08, mats["Metal"], verts=10), root)
    parent(cyl("Crown", (0, 0, 3.9), 0.16, 0.1, mats["Trim"], verts=10), root)
    parent(box("Lantern", (0, 0, 4.28), (0.42, 0.42, 0.52), mats["Glow"], do_bevel=False), root)
    for x, y in ((-0.2, -0.2), (0.2, -0.2), (-0.2, 0.2), (0.2, 0.2)):
        parent(box("Cage", (x, y, 4.28), (0.035, 0.035, 0.56), mats["Trim"], do_bevel=False), root)
    parent(box("PaneF", (0, -0.2, 4.28), (0.32, 0.02, 0.42), mats["Glow"], do_bevel=False), root)
    parent(box("PaneB", (0, 0.2, 4.28), (0.32, 0.02, 0.42), mats["Glow"], do_bevel=False), root)
    parent(cone("Hood", (0, 0, 4.68), 0.32, 0.28, mats["Trim"], verts=8), root)
    parent(cyl("HoodLip", (0, 0, 4.54), 0.3, 0.04, mats["Trim"], verts=8), root)
    parent(sphere("Finial", (0, 0, 4.88), 0.045, mats["Trim"], segments=8), root)
    parent(cyl("Spike", (0, 0, 5.0), 0.015, 0.16, mats["Trim"], verts=6), root)
    export("lamp.glb", root)


def build_bench():
    reset()
    mats = palette()
    root = empty("Bench")
    parent(box("Seat", (0, 0, 0.42), (1.7, 0.48, 0.08), mats["Wood"]), root)
    parent(box("Back", (0, 0.22, 0.78), (1.7, 0.08, 0.55), mats["Wood"]), root)
    for x in (-0.7, 0.7):
        parent(box("Leg", (x, 0, 0.2), (0.08, 0.42, 0.4), mats["Trim"]), root)
        parent(box("Arm", (x, 0.02, 0.62), (0.08, 0.4, 0.08), mats["Metal"]), root)
    export("bench.glb", root)


def build_fence():
    reset()
    mats = palette()
    root = empty("Fence")
    for i in range(7):
        x = -1.5 + i * 0.5
        parent(box("Pick", (x, 0, 0.55), (0.08, 0.06, 1.05), mats["Cream"]), root)
        parent(cone("Tip", (x, 0, 1.14), 0.07, 0.16, mats["Cream"], verts=4), root)
    parent(box("Rail", (0, 0, 0.78), (3.3, 0.05, 0.07), mats["Cream"]), root)
    parent(box("RailLo", (0, 0, 0.32), (3.3, 0.05, 0.07), mats["Cream"]), root)
    export("fence.glb", root)


def build_mailbox():
    reset()
    mats = palette()
    root = empty("Mailbox")
    parent(cyl("Post", (0, 0, 0.55), 0.05, 1.1, mats["Wood"], verts=8), root)
    parent(box("Box", (0, 0, 1.2), (0.28, 0.46, 0.28), mats["Accent"]), root)
    parent(cyl("Round", (0, 0.0, 1.34), 0.14, 0.46, mats["Accent"], rot=(math.radians(90), 0, 0), verts=12), root)
    parent(box("Flag", (0.16, 0.05, 1.38), (0.04, 0.16, 0.1), mats["Glow"], do_bevel=False), root)
    export("mailbox.glb", root)


def build_hydrant():
    reset()
    mats = palette()
    root = empty("Hydrant")
    parent(cyl("Body", (0, 0, 0.42), 0.16, 0.7, mats["Accent"], verts=12), root)
    parent(sphere("Cap", (0, 0, 0.82), 0.16, mats["Accent"]), root)
    parent(cyl("Side", (0.2, 0, 0.48), 0.07, 0.22, mats["Metal"], rot=(0, math.radians(90), 0), verts=10), root)
    export("hydrant.glb", root)


def build_car():
    reset()
    mats = palette()
    root = empty("Car")
    paint = mats["Truck"]
    # 1930s panel truck: long hood, rounded cab and roof, inset glass, fenders, whitewalls.
    parent(box("Chassis", (0.1, 0, 0.36), (4.3, 1.38, 0.14), mats["Trim"], do_bevel=False), root)
    parent(sphere("Hood", (-1.35, 0, 0.78), 0.5, paint, (2.15, 1.22, 0.72), 18), root)
    parent(sphere("Cowl", (-0.28, 0, 1.02), 0.46, paint, (0.85, 1.18, 0.9), 16), root)
    parent(sphere("Cab", (0.55, 0, 1.18), 0.72, paint, (1.12, 1.12, 1.05), 18), root)
    parent(sphere("CabRoof", (0.52, 0, 1.62), 0.7, mats["Cream"], (1.15, 1.08, 0.55), 16), root)
    parent(sphere("Panel", (1.95, 0, 1.12), 0.78, paint, (1.35, 1.02, 0.95), 16), root)
    parent(sphere("PanelRoof", (1.95, 0, 1.58), 0.62, mats["Cream"], (1.45, 1.05, 0.42), 14), root)
    parent(box("GlassF", (-0.18, 0, 1.36), (0.04, 0.78, 0.32), mats["Glass"], do_bevel=False), root)
    parent(box("GlassL", (0.52, 0.62, 1.36), (0.42, 0.03, 0.28), mats["Glass"], do_bevel=False), root)
    parent(box("GlassR", (0.52, -0.62, 1.36), (0.42, 0.03, 0.28), mats["Glass"], do_bevel=False), root)
    parent(box("BoardL", (0.15, 0.86, 0.4), (2.55, 0.14, 0.05), mats["Trim"], do_bevel=False), root)
    parent(box("BoardR", (0.15, -0.86, 0.4), (2.55, 0.14, 0.05), mats["Trim"], do_bevel=False), root)
    parent(sphere("Grille", (-2.38, 0, 0.7), 0.28, mats["Metal"], (0.35, 1.15, 0.95), 12), root)
    for z in (0.56, 0.7, 0.84):
        parent(box("GrilleBar", (-2.48, 0, z), (0.03, 0.5, 0.025), mats["Cream"], do_bevel=False), root)
    for x, y in ((-1.4, 0.9), (1.65, 0.9), (-1.4, -0.9), (1.65, -0.9)):
        parent(cyl("Wheel", (x, y, 0.38), 0.38, 0.16, mats["Trim"], rot=(math.radians(90), 0, 0), verts=18), root)
        parent(cyl("Whitewall", (x, y, 0.38), 0.28, 0.18, mats["Cream"], rot=(math.radians(90), 0, 0), verts=16), root)
        parent(cyl("Hub", (x, y, 0.38), 0.1, 0.2, mats["Metal"], rot=(math.radians(90), 0, 0), verts=12), root)
        parent(sphere("Fender", (x, y * 0.88, 0.72), 0.4, paint, (1.5, 0.48, 0.58), 14), root)
    parent(sphere("LampL", (-2.42, 0.4, 0.82), 0.13, mats["Glow"], segments=12), root)
    parent(sphere("LampR", (-2.42, -0.4, 0.82), 0.13, mats["Glow"], segments=12), root)
    parent(box("Bumper", (-2.55, 0, 0.34), (0.1, 1.55, 0.1), mats["Metal"]), root)
    parent(box("BumperR", (3.05, 0, 0.36), (0.1, 1.4, 0.1), mats["Metal"]), root)
    parent(cyl("Spare", (3.12, 0, 0.88), 0.32, 0.12, mats["Trim"], rot=(0, math.radians(90), 0), verts=14), root)
    parent(cyl("SpareHub", (3.2, 0, 0.88), 0.11, 0.06, mats["Cream"], rot=(0, math.radians(90), 0), verts=10), root)
    export("car.glb", root)


def build_arch():
    reset()
    mats = palette()
    root = empty("Arch")
    parent(cyl("PostL", (-3.1, 0, 2.4), 0.2, 4.8, mats["Wood"], verts=12), root)
    parent(cyl("PostR", (3.1, 0, 2.4), 0.2, 4.8, mats["Wood"], verts=12), root)
    parent(box("Beam", (0, 0, 4.95), (6.8, 0.36, 0.42), mats["Accent"]), root)
    parent(box("Sign", (0, -0.16, 5.05), (5.8, 0.1, 0.95), mats["Cream"], do_bevel=False), root)
    lettering(root, "PLEASANTVILLE", (0, -0.26, 5.05), 0.42, mats["Letter"], max_width=5.3)
    parent(sphere("StarL", (-2.55, -0.2, 5.05), 0.12, mats["Glow"], segments=8), root)
    parent(sphere("StarR", (2.55, -0.2, 5.05), 0.12, mats["Glow"], segments=8), root)
    parent(sphere("LampL", (-3.1, 0, 4.95), 0.16, mats["Glow"]), root)
    parent(sphere("LampR", (3.1, 0, 4.95), 0.16, mats["Glow"]), root)
    export("arch.glb", root)


def build_sky_house():
    reset()
    mats = palette()
    root = empty("Sky")
    parent(box("Body", (0, 0, 2.7), (6.4, 5.0, 5.2), mats["Wall"]), root)
    parent(box("Foundation", (0, 0, 0.18), (6.7, 5.3, 0.36), mats["Stone"]), root)
    gable_roof(root, mats, 6.4, 5.0, 5.3, 1.85, "RoofSlate", "Wall")
    parent(box("Door", (0, -2.54, 1.25), (0.9, 0.08, 2.0), mats["Wood"]), root)
    window(root, mats, -1.7, -2.52, 2.7, 0.9, 1.15)
    window(root, mats, 1.7, -2.52, 2.7, 0.9, 1.15)
    window(root, mats, 0.0, -2.52, 4.35, 0.75, 0.95)
    parent(box("Chimney", (1.6, 0.4, 6.3), (0.55, 0.55, 1.6), mats["Brick"]), root)
    export("sky_house.glb", root)


def build_crate():
    reset()
    mats = palette()
    root = empty("Crate")
    parent(box("Box", (0, 0, 0.4), (0.8, 0.8, 0.8), mats["Wood"]), root)
    for z in (0.18, 0.4, 0.62):
        parent(box("Slat", (0, -0.41, z), (0.78, 0.04, 0.06), mats["Trim"], do_bevel=False), root)
        parent(box("SlatB", (0, 0.41, z), (0.78, 0.04, 0.06), mats["Trim"], do_bevel=False), root)
    export("crate.glb", root)


def build_barrel():
    reset()
    mats = palette()
    root = empty("Barrel")
    parent(cyl("Body", (0, 0, 0.5), 0.36, 1.0, mats["Wood"], verts=14), root)
    parent(cyl("Band", (0, 0, 0.5), 0.38, 0.08, mats["Metal"], verts=14), root)
    export("barrel.glb", root)


def build_trash():
    reset()
    mats = palette()
    root = empty("Trash")
    parent(cyl("Can", (0, 0, 0.48), 0.28, 0.9, mats["Metal"], verts=14), root)
    parent(cyl("Lid", (0, 0, 0.96), 0.3, 0.08, mats["Trim"], verts=14), root)
    export("trash.glb", root)


def build_pole():
    reset()
    mats = palette()
    root = empty("Pole")
    parent(cyl("Post", (0, 0, 4.0), 0.12, 8.0, mats["Wood"], verts=10), root)
    parent(box("Cross", (0, 0, 7.4), (1.8, 0.1, 0.1), mats["Wood"]), root)
    export("pole.glb", root)


def build_planter():
    reset()
    mats = palette()
    root = empty("Planter")
    parent(box("Box", (0, 0, 0.28), (1.3, 0.55, 0.5), mats["Stone"]), root)
    parent(box("Dirt", (0, 0, 0.5), (1.1, 0.4, 0.08), mats["Wood"], do_bevel=False), root)
    for i, (loc, size, rot) in enumerate((
        ((-0.28, 0.0, 0.78), (0.42, 0.38), (1.2, 0.2, 0.3)),
        ((0.22, -0.02, 0.76), (0.4, 0.36), (1.1, -0.3, 1.1)),
        ((0.0, 0.04, 0.9), (0.36, 0.34), (0.9, 0.4, -0.4)),
        ((-0.05, -0.08, 0.7), (0.34, 0.3), (1.4, 0.1, 0.8)),
    )):
        parent(leaf_card("Leaf%d" % i, loc, size, rot, mats["LeafCard"]), root)
    parent(sphere("Bloom", (0.02, -0.12, 0.96), 0.06, mats["Accent"], segments=8), root)
    export("planter.glb", root)


def build_newsbox():
    reset()
    mats = palette()
    root = empty("News")
    parent(box("Body", (0, 0, 0.7), (0.48, 0.4, 1.1), mats["Accent"]), root)
    parent(box("Glass", (0, -0.18, 0.95), (0.34, 0.04, 0.36), mats["Glass"], do_bevel=False), root)
    export("newsbox.glb", root)


def build_wall():
    reset()
    mats = palette()
    root = empty("Wall")
    parent(box("Body", (0, 0, 0.52), (2.4, 0.42, 1.04), mats["Stone"]), root)
    parent(box("Cap", (0, 0, 1.08), (2.55, 0.52, 0.12), mats["Cream"]), root)
    parent(box("Foot", (0, 0, 0.08), (2.5, 0.5, 0.16), mats["Stone"]), root)
    export("low_wall.glb", root)


def build_yard():
    reset()
    mats = palette()
    root = empty("Yard")
    parent(box("Deck", (0, 0, 0.7), (8.0, 6.0, 1.4), mats["Stone"]), root)
    parent(box("Lip", (0, -3.05, 1.42), (8.1, 0.18, 0.12), mats["Cream"]), root)
    for x in (-3.6, -1.8, 0.0, 1.8, 3.6):
        parent(box("RailPost", (x, -2.9, 1.9), (0.1, 0.1, 0.9), mats["Metal"]), root)
    parent(box("Rail", (0, -2.9, 2.28), (7.6, 0.08, 0.08), mats["Metal"]), root)
    parent(box("StepA", (0, -3.7, 0.28), (2.4, 1.1, 0.55), mats["Stone"]), root)
    parent(box("StepB", (0, -3.35, 0.7), (2.2, 0.7, 0.4), mats["Stone"]), root)
    export("yard.glb", root)


def build_cartoon_tree(name, bare=False):
    reset()
    mats = palette()
    root = empty("Tree")
    hose(root, "Trunk", (0.0, 0.0, 0.1), (0.28, 0.1, 1.55), 0.26, mats["Wood"], 8)
    hose(root, "TrunkB", (0.28, 0.1, 1.55), (-0.22, -0.12, 3.05), 0.18, mats["Wood"], 8)
    hose(root, "TrunkC", (-0.22, -0.12, 3.05), (0.16, 0.18, 4.55), 0.12, mats["Wood"], 8)
    hose(root, "BranchL", (-0.08, 0.0, 2.55), (-1.85, 0.35, 3.45), 0.065, mats["Wood"], 7)
    hose(root, "BranchR", (0.1, 0.04, 2.95), (1.75, -0.4, 4.15), 0.065, mats["Wood"], 7)
    hose(root, "BranchF", (0.02, -0.06, 3.35), (0.2, -1.55, 4.25), 0.055, mats["Wood"], 7)
    hose(root, "BranchB", (0.0, 0.08, 3.7), (-0.25, 1.45, 4.7), 0.05, mats["Wood"], 7)
    if bare:
        hose(root, "TwigA", (-1.85, 0.35, 3.45), (-2.45, 0.7, 4.55), 0.03, mats["Wood"], 6)
        hose(root, "TwigB", (1.75, -0.4, 4.15), (2.4, -0.8, 5.25), 0.03, mats["Wood"], 6)
        hose(root, "TwigC", (0.16, 0.18, 4.55), (0.4, 0.5, 5.7), 0.028, mats["Wood"], 6)
        hose(root, "TwigD", (0.2, -1.55, 4.25), (-0.3, -2.15, 5.05), 0.028, mats["Wood"], 6)
        hose(root, "TwigE", (-0.25, 1.45, 4.7), (-0.7, 2.05, 5.45), 0.026, mats["Wood"], 6)
    else:
        # Leaf cards on the branch tips. Crossed quads break the silhouette instead of one ball.
        anchors = [
            (0.1, 0.05, 4.7, 1.15),
            (-1.45, 0.25, 3.7, 1.05),
            (1.4, -0.3, 4.25, 1.0),
            (0.15, -1.15, 4.45, 0.95),
            (-0.2, 1.05, 4.85, 0.95),
            (-0.35, 0.2, 5.45, 0.9),
            (0.55, -0.25, 5.35, 0.85),
            (0.1, 0.0, 6.05, 0.8),
            (-1.75, -0.1, 4.15, 0.7),
            (1.6, 0.15, 4.75, 0.7),
        ]
        card_i = 0
        for ax, ay, az, span in anchors:
            for k in range(7):
                ang = k * 1.256 + ax
                loc = (
                    ax + math.cos(ang) * span * 0.28,
                    ay + math.sin(ang) * span * 0.28,
                    az + ((k % 3) - 1) * 0.16,
                )
                rot = (1.15 + (k % 3) * 0.25, ang, k * 0.7)
                size = (span * 1.15, span * 1.05)
                parent(leaf_card("Card%d" % card_i, loc, size, rot, mats["LeafCard"]), root)
                card_i += 1
    export(name, root)


def build_cartoon_bush():
    reset()
    mats = palette()
    root = empty("Bush")
    stems = [
        ((0.0, 0.0, 0.08), (-0.15, 0.05, 0.55), 0.035),
        ((0.05, -0.04, 0.08), (0.35, -0.2, 0.48), 0.03),
        ((-0.04, 0.02, 0.08), (-0.4, 0.22, 0.42), 0.03),
        ((0.02, 0.0, 0.08), (0.1, 0.32, 0.5), 0.028),
    ]
    for i, (a, b, radius) in enumerate(stems):
        hose(root, "Stem%d" % i, a, b, radius, mats["Wood"], 6)
    card_i = 0
    for ring, (radius, z, scale) in enumerate(((0.18, 0.42, 0.55), (0.32, 0.32, 0.48), (0.08, 0.62, 0.42))):
        for k in range(6):
            ang = k * math.tau / 6.0 + ring * 0.4
            loc = (math.cos(ang) * radius, math.sin(ang) * radius, z + (k % 2) * 0.06)
            rot = (1.05, ang, k * 0.5)
            parent(leaf_card("Card%d" % card_i, loc, (scale, scale * 0.9), rot, mats["LeafCard"]), root)
            card_i += 1
    export("cartoon_bush.glb", root)


def build_billboard(index, lines):
    reset()
    mats = palette()
    root = empty("Billboard")
    parent(cyl("PostL", (-1.15, 0, 1.45), 0.08, 2.9, mats["Wood"], verts=8), root)
    parent(cyl("PostR", (1.15, 0, 1.45), 0.08, 2.9, mats["Wood"], verts=8), root)
    parent(box("Board", (0, 0, 3.15), (3.7, 0.16, 2.15), mats["Wood"]), root)
    parent(box("Face", (0, -0.1, 3.15), (3.42, 0.04, 1.88), mats["Cream"], do_bevel=False), root)
    parent(sphere("AdFace", (-1.05, -0.16, 3.22), 0.48, mats["Cream"], (1.0, 0.22, 1.05), 14), root)
    pie_eye(root, mats, (-1.2, -0.28, 3.34), 0.85)
    pie_eye(root, mats, (-0.9, -0.28, 3.34), 0.85)
    grin(root, mats, (-1.05, -0.3, 3.02), 0.38)
    lettering(root, "\n".join(lines), (0.55, -0.16, 3.15), 0.24, mats["Letter"], max_width=1.9, line_gap=0.88)
    export("billboard_%d.glb" % index, root)


def main():
    only = set(os.sys.argv[os.sys.argv.index("--") + 1 :]) if "--" in os.sys.argv else set()
    if only:
        builders = {
            "fountain": build_statue,
            "diner": build_diner,
            "theatre": build_theatre,
            "factory": build_factory,
            "planter": build_planter,
            "house0": lambda: build_house(0),
            "house1": lambda: build_house(1),
            "house2": lambda: build_house(2),
            "tree": lambda: build_cartoon_tree("cartoon_tree.glb", False),
            "tree_bare": lambda: build_cartoon_tree("cartoon_tree_bare.glb", True),
            "bush": build_cartoon_bush,
            "car": build_car,
            "lamp": build_lamp,
        }
        for name in only:
            builders[name]()
        return
    for variant in range(3):
        build_house(variant)
    build_diner()
    build_theatre()
    build_factory()
    build_tunnel()
    build_statue()
    build_water_tower()
    build_lamp()
    build_bench()
    build_fence()
    build_mailbox()
    build_hydrant()
    build_car()
    build_cartoon_bush()
    build_arch()
    build_sky_house()
    build_crate()
    build_barrel()
    build_trash()
    build_pole()
    build_planter()
    build_newsbox()
    build_wall()
    build_yard()
    build_billboard(0, ["NEIGHBORHOOD", "WATCH", "TONIGHT"])
    build_billboard(1, ["DIVORCE COURT", "FOR DOGS", "TUESDAYS"])
    build_billboard(2, ["FORTUNE", "TELLER", "MINOR WOES"])
    build_billboard(3, ["RESPAWN CO.", "OLD BODIES", "SOLD APART"])


if __name__ == "__main__":
    main()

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
        "PosterMascot": mat("PosterMascot", (0.9, 0.84, 0.72)),
        "NightWall": mat("NightWall", (0.16, 0.14, 0.15)),
        "Neon": mat("Neon", (0.72, 0.16, 0.18)),
        "Maroon": mat("Maroon", (0.28, 0.08, 0.09)),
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


def curved_shell(name, cx, cy, radius, a0, a1, z0, height, material, segs=18, thick=0.34):
    """Quarter-round wall. Angles are radians in the XY plane."""
    verts = []
    faces = []
    for i in range(segs + 1):
        ang = a0 + (a1 - a0) * i / segs
        ca, sa = math.cos(ang), math.sin(ang)
        outer = radius
        inner = max(0.05, radius - thick)
        verts.extend((
            (cx + ca * outer, cy + sa * outer, z0),
            (cx + ca * outer, cy + sa * outer, z0 + height),
            (cx + ca * inner, cy + sa * inner, z0 + height),
            (cx + ca * inner, cy + sa * inner, z0),
        ))
    for i in range(segs):
        b = i * 4
        n = b + 4
        faces.append((b, n, n + 1, b + 1))
        faces.append((b + 1, n + 1, n + 2, b + 2))
        faces.append((b + 2, n + 2, n + 3, b + 3))
        faces.append((b + 3, n + 3, n, b))
    faces.append((0, 3, 2, 1))
    last = segs * 4
    faces.append((last, last + 1, last + 2, last + 3))
    return mesh_from(name, verts, faces, material)


def along_arc(cx, cy, radius, ang):
    return (cx + math.cos(ang) * radius, cy + math.sin(ang) * radius, ang + math.pi * 0.5)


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
    parent(box("ShutterL", (x - wide * 0.5 - 0.22, y - 0.04, z), (0.26, 0.05, tall), mats["Trim"]), root)
    parent(box("ShutterR", (x + wide * 0.5 + 0.22, y - 0.04, z), (0.26, 0.05, tall), mats["Trim"]), root)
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


def poster_plane(name, loc, size, material, facing="-y", flip_v=False):
    """Painted card with stable 0-1 UVs. facing is the outward normal."""
    w, h = size
    x, y, z = loc
    if facing == "-x":
        verts = [
            (x, y + w * 0.5, z - h * 0.5),
            (x, y - w * 0.5, z - h * 0.5),
            (x, y - w * 0.5, z + h * 0.5),
            (x, y + w * 0.5, z + h * 0.5),
        ]
    else:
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
    coords = ((0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)) if flip_v else ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))
    for loop, coord in zip(mesh.loops, coords):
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
    wall = ["Wall", "WallCool", "WallRose"][variant]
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
    # Porch under a striped awning, the street face on the sheet.
    y = -depth * 0.5
    parent(box("Deck", (0, y - 1.15, 0.28), (4.4, 2.2, 0.16), mats["Wood"]), root)
    parent(box("Step", (0, y - 2.4, 0.12), (1.6, 0.42, 0.16), mats["Stone"]), root)
    for x in (-1.85, 1.85):
        parent(cyl("Post", (x, y - 2.05, 1.5), 0.1, 2.45, mats["Cream"], verts=12), root)
        parent(box("Rail", (x * 0.55, y - 2.05, 0.85), (1.5, 0.06, 0.06), mats["Cream"]), root)
        parent(box("Baluster", (x * 0.28, y - 2.05, 0.62), (0.05, 0.05, 0.55), mats["Cream"], do_bevel=False), root)
    parent(box("Door", (0, y - 0.04, 1.35), (1.05, 0.08, 2.15), mats["Accent"]), root)
    parent(box("DoorLite", (0, y - 0.08, 1.85), (0.55, 0.04, 0.7), mats["Glass"], do_bevel=False), root)
    parent(sphere("DoorKnob", (0.38, y - 0.1, 1.28), 0.045, mats["Metal"], segments=8), root)
    window(root, mats, -2.35, y - 0.02, 1.7)
    window(root, mats, 2.35, y - 0.02, 1.7)
    window(root, mats, -2.1, y - 0.02, 4.35, 0.95, 1.15)
    window(root, mats, 2.1, y - 0.02, 4.35, 0.95, 1.15)
    window(root, mats, 0.0, y - 0.02, 4.45, 0.8, 1.05)
    parent(box("Awning", (0, y - 1.85, 2.78), (4.7, 2.55, 0.08), mats["Cream"], rot=(math.radians(16), 0, 0)), root)
    for i in range(9):
        parent(box("AwningStripe", (-1.92 + i * 0.48, y - 1.9, 2.86), (0.28, 2.45, 0.04), mats["Accent"], rot=(math.radians(16), 0, 0), do_bevel=False), root)
    parent(box("AwningLip", (0, y - 3.05, 2.38), (4.75, 0.1, 0.28), mats["Cream"], do_bevel=False), root)
    for i in range(9):
        parent(box("Valance", (-2.05 + i * 0.51, y - 3.08, 2.18), (0.42, 0.05, 0.28), mats["Cream" if i % 2 == 0 else "Accent"], do_bevel=False), root)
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
    # Crooked corner diner: the street end curves, and the awning, glass, and checker follow it.
    cx, cy, radius = -2.35, -0.55, 2.55
    parent(box("Body", (1.55, 0.35, 2.55), (7.6, 5.9, 4.95), mats["Maroon"]), root)
    parent(curved_shell("Corner", cx, cy, radius, math.pi, math.pi * 1.5, 0.06, 5.05, mats["Maroon"], 22, 0.42), root)
    parent(box("Wing", (5.35, 0.55, 2.4), (2.15, 5.3, 4.55), mats["Maroon"]), root)
    parent(box("SideWall", (-2.2, 1.15, 2.45), (0.42, 4.3, 4.7), mats["Maroon"]), root)
    parent(box("Roof", (1.15, 0.25, 5.18), (9.4, 6.5, 0.24), mats["Ink"]), root)
    parent(curved_shell("RoofCurve", cx, cy, radius + 0.12, math.pi, math.pi * 1.5, 5.05, 0.22, mats["Ink"], 18, 0.85), root)
    parent(box("Cornice", (1.7, -2.72, 4.95), (7.4, 0.22, 0.18), mats["Cream"]), root)
    parent(curved_shell("CorniceCurve", cx, cy, radius + 0.06, math.pi, math.pi * 1.5, 4.86, 0.16, mats["Cream"], 16, 0.12), root)
    parent(box("Parapet", (1.4, -2.58, 5.72), (4.6, 0.18, 0.92), mats["Maroon"]), root)
    # Checker base follows the front and wraps the curve.
    for i in range(11):
        x = -1.85 + i * 0.72
        for row, z in enumerate((0.26, 0.68)):
            tile = mats["Cream"] if (i + row) % 2 == 0 else mats["Ink"]
            parent(box("Tile", (x, -2.68, z), (0.68, 0.08, 0.38), tile, do_bevel=False), root)
    for i in range(9):
        ang = math.pi + (math.pi * 0.5) * (i + 0.5) / 9.0
        x, y, yaw = along_arc(cx, cy, radius + 0.02, ang)
        for row, z in enumerate((0.26, 0.68)):
            tile = mats["Cream"] if (i + row) % 2 == 0 else mats["Ink"]
            parent(box("CurveTile", (x, y, z), (0.46, 0.08, 0.38), tile, rot=(0, 0, yaw), do_bevel=False), root)
    parent(box("Kick", (1.55, -2.64, 0.98), (7.5, 0.08, 0.12), mats["Accent"], do_bevel=False), root)
    parent(curved_shell("KickCurve", cx, cy, radius + 0.04, math.pi, math.pi * 1.5, 0.92, 0.12, mats["Accent"], 14, 0.08), root)
    # Front windows and a door, then glass set into the curve.
    for x in (-0.55, 1.15, 2.85, 4.35):
        parent(box("WinFrame", (x, -2.64, 2.35), (1.32, 0.1, 2.05), mats["Cream"]), root)
        parent(box("Win", (x, -2.72, 2.35), (1.06, 0.04, 1.75), mats["Glass"], do_bevel=False), root)
        parent(box("MullV", (x, -2.76, 2.35), (0.04, 0.03, 1.75), mats["Trim"], do_bevel=False), root)
        parent(box("MullH", (x, -2.76, 2.35), (1.06, 0.03, 0.04), mats["Trim"], do_bevel=False), root)
        parent(box("Sill", (x, -2.8, 1.32), (1.4, 0.14, 0.08), mats["Cream"]), root)
    parent(box("DoorFrame", (1.95, -2.66, 1.5), (1.08, 0.1, 2.45), mats["Cream"]), root)
    parent(box("Door", (1.95, -2.74, 1.42), (0.82, 0.06, 2.2), mats["Accent"]), root)
    parent(box("DoorGlass", (1.95, -2.8, 1.95), (0.46, 0.03, 0.72), mats["Glass"], do_bevel=False), root)
    for ang in (math.radians(200), math.radians(225), math.radians(250)):
        x, y, yaw = along_arc(cx, cy, radius - 0.02, ang)
        parent(box("CurveFrame", (x, y, 2.32), (1.28, 0.1, 2.08), mats["Cream"], rot=(0, 0, yaw)), root)
        gx, gy, _ = along_arc(cx, cy, radius + 0.04, ang)
        parent(box("CurveGlass", (gx, gy, 2.32), (1.02, 0.04, 1.78), mats["Glass"], rot=(0, 0, yaw), do_bevel=False), root)
    # Striped awning wraps the front and the curve. The hanging skirt is what the street camera sees.
    parent(box("Awning", (1.7, -3.55, 3.55), (7.2, 1.7, 0.1), mats["Cream"], rot=(math.radians(22), 0, 0)), root)
    for i in range(12):
        parent(box("Stripe", (-1.85 + i * 0.62, -3.7, 3.42), (0.28, 1.55, 0.04), mats["Accent"], rot=(math.radians(22), 0, 0), do_bevel=False), root)
    for i in range(13):
        parent(box("Valance", (-1.95 + i * 0.58, -4.35, 2.78), (0.5, 0.08, 0.55), mats["Cream" if i % 2 == 0 else "Accent"], do_bevel=False), root)
    for i in range(8):
        ang = math.pi + (math.pi * 0.5) * (i + 0.5) / 8.0
        x, y, yaw = along_arc(cx, cy, radius + 0.85, ang)
        parent(box("CurveAwning", (x, y, 3.28), (0.62, 1.15, 0.08), mats["Cream" if i % 2 == 0 else "Accent"], rot=(math.radians(16), 0, yaw), do_bevel=False), root)
        lx, ly, _ = along_arc(cx, cy, radius + 1.35, ang)
        parent(box("CurveValance", (lx, ly, 2.92), (0.42, 0.05, 0.28), mats["Accent" if i % 2 == 0 else "Cream"], rot=(0, 0, yaw), do_bevel=False), root)
    # Readable neon board, with the mascot leaning over the curved corner.
    parent(box("NeonBoard", (2.15, -2.82, 4.48), (4.5, 0.12, 1.22), mats["Ink"]), root)
    lettering(root, "PATCH'S", (1.35, -2.94, 4.64), 0.42, mats["Neon"], max_width=2.7)
    lettering(root, "DINER", (3.35, -2.94, 4.24), 0.3, mats["Cream"], max_width=1.8)
    hx, hy, hyaw = along_arc(cx, cy, radius + 0.35, math.radians(228))
    parent(sphere("Hair", (hx, hy, 5.22), 0.7, mats["Ink"], (1.05, 0.62, 0.92), 16), root)
    parent(sphere("MascotHead", (hx, hy - 0.18, 5.08), 0.52, mats["Cream"], (1.0, 0.5, 1.0), 16), root)
    parent(poster_plane("DinerFace", (hx, hy - 0.48, 5.04), (0.92, 0.84), mats["PosterMascot"]), root)
    parent(box("MascotBody", (hx + 0.12, hy + 0.02, 4.22), (0.78, 0.42, 0.95), mats["Cream"], rot=(0, 0, hyaw)), root)
    parent(box("MascotApron", (hx + 0.12, hy - 0.22, 4.05), (0.5, 0.06, 0.7), mats["Cream"], do_bevel=False), root)
    hose(root, "MascotArm", (hx + 0.38, hy - 0.08, 4.4), (hx + 1.25, hy - 0.42, 4.7), 0.1, mats["Cream"])
    glove(root, mats, (hx + 1.48, hy - 0.55, 4.82), 1.25, wave=True)
    hose(root, "MascotArmL", (hx - 0.28, hy - 0.02, 4.35), (hx - 0.55, hy - 0.28, 4.05), 0.09, mats["Cream"])
    # Sidewalk stools and the all-night board.
    for x, y in ((-0.15, -4.85), (1.35, -4.95), (2.85, -4.85)):
        parent(cyl("StoolPost", (x, y, 0.42), 0.055, 0.76, mats["Metal"], verts=8), root)
        parent(cyl("Stool", (x, y, 0.84), 0.26, 0.09, mats["Accent"], verts=14), root)
        parent(cyl("StoolRim", (x, y, 0.9), 0.28, 0.03, mats["Cream"], verts=14), root)
    parent(box("Board", (4.15, -4.55, 0.68), (0.68, 0.07, 1.12), mats["Ink"]), root)
    lettering(root, "OPEN\n24\nHOURS", (4.15, -4.62, 0.7), 0.15, mats["Cream"], max_width=0.56, line_gap=0.85)
    parent(cyl("Stack", (4.55, 1.55, 6.15), 0.15, 1.5, mats["Metal"], verts=12), root)
    parent(cyl("StackLip", (4.55, 1.55, 6.95), 0.22, 0.08, mats["Trim"], verts=12), root)
    parent(box("Step", (1.95, -3.2, 0.1), (1.55, 0.58, 0.16), mats["Stone"]), root)
    lean_meshes(0.04)
    export("diner.glb", root)


def build_theatre():
    reset()
    mats = palette()
    root = empty("Theatre")
    # Picture palace with a deep hall, a projecting marquee, and a readable letter board.
    parent(box("Hall", (0, 1.85, 5.05), (13.4, 10.6, 9.7), mats["NightWall"]), root)
    parent(box("WingL", (-7.7, 0.85, 3.55), (2.3, 7.4, 6.7), mats["NightWall"]), root)
    parent(box("WingR", (7.7, 0.85, 3.55), (2.3, 7.4, 6.7), mats["NightWall"]), root)
    parent(box("Base", (0, 1.0, 0.2), (16.6, 11.4, 0.4), mats["Stone"]), root)
    parent(box("Facade", (0, -3.95, 4.9), (14.0, 0.55, 9.4), mats["NightWall"]), root)
    parent(box("Cornice", (0, -4.15, 9.55), (14.6, 0.34, 0.26), mats["Cream"]), root)
    # Stepped art-deco crown. Wide cream courses, no thin rays.
    parent(box("CrownStep0", (0, -4.25, 10.1), (9.2, 0.9, 0.55), mats["Cream"]), root)
    parent(box("CrownStep1", (0, -4.35, 10.75), (6.8, 0.78, 0.62), mats["NightWall"]), root)
    parent(box("CrownStep2", (0, -4.42, 11.45), (4.4, 0.66, 0.62), mats["Cream"]), root)
    parent(box("CrownArch", (0, -4.5, 11.55), (2.4, 0.55, 0.55), mats["Cream"]), root)
    parent(box("CrownCap", (0, -4.55, 12.05), (0.7, 0.4, 0.32), mats["Glow"]), root)
    for x in (-4.3, 4.3):
        parent(box("CrownPier", (x, -4.4, 10.85), (0.42, 0.4, 1.5), mats["Cream"]), root)
    for x in (-6.35, 6.35):
        parent(box("Pilaster", (x, -4.2, 4.7), (0.42, 0.3, 8.4), mats["Cream"]), root)
        parent(box("PilasterCap", (x, -4.28, 9.05), (0.6, 0.34, 0.24), mats["Cream"]), root)
    for x in (-4.35, -2.35, 2.35, 4.35):
        night_arch_window(root, mats, x, -4.15, 7.35, 0.82, 1.4)
    # Recessed entrance so the front has depth behind the columns.
    parent(box("DoorReveal", (0, -3.55, 1.8), (3.5, 1.15, 3.45), mats["Ink"]), root)
    parent(box("DoorL", (-0.68, -4.15, 1.65), (1.1, 0.08, 2.95), mats["Accent"]), root)
    parent(box("DoorR", (0.68, -4.15, 1.65), (1.1, 0.08, 2.95), mats["Accent"]), root)
    parent(box("DoorLiteL", (-0.68, -4.22, 2.1), (0.58, 0.03, 1.15), mats["Glass"], do_bevel=False), root)
    parent(box("DoorLiteR", (0.68, -4.22, 2.1), (0.58, 0.03, 1.15), mats["Glass"], do_bevel=False), root)
    parent(box("CurtainL", (-2.15, -4.28, 2.2), (0.7, 0.14, 3.3), mats["Accent"]), root)
    parent(box("CurtainR", (2.15, -4.28, 2.2), (0.7, 0.14, 3.3), mats["Accent"]), root)
    for x in (-3.6, 3.6):
        parent(cyl("Column", (x, -4.85, 3.05), 0.28, 5.5, mats["Cream"], verts=16), root)
        parent(cyl("ColumnBase", (x, -4.85, 0.38), 0.4, 0.26, mats["Stone"], verts=14), root)
        parent(box("ColumnCap", (x, -4.85, 5.9), (0.7, 0.7, 0.2), mats["Cream"]), root)
    # Marquee projects toward the street. The orange underside is the depth cue from this camera.
    parent(box("Marquee", (0, -6.55, 5.05), (11.8, 4.1, 0.36), mats["Ink"]), root)
    parent(box("MarqueeUnder", (0, -6.55, 4.72), (11.3, 3.7, 0.16), mats["Glow"], do_bevel=False), root)
    parent(box("MarqueeCheekL", (-5.8, -6.55, 5.35), (0.2, 3.9, 1.05), mats["Ink"]), root)
    parent(box("MarqueeCheekR", (5.8, -6.55, 5.35), (0.2, 3.9, 1.05), mats["Ink"]), root)
    parent(box("MarqueeFace", (0, -8.35, 5.85), (11.2, 0.2, 1.45), mats["Ink"], do_bevel=False), root)
    lettering(root, "THE OFFSCRIPT", (0, -8.5, 6.12), 0.42, mats["Cream"], max_width=9.6)
    lettering(root, "PICTURE PALACE", (0, -8.5, 5.58), 0.28, mats["Neon"], max_width=8.4)
    parent(box("LetterBoard", (0, -8.28, 3.85), (9.2, 0.16, 1.85), mats["Cream"], do_bevel=False), root)
    lettering(root, "NOW SHOWING", (0, -8.42, 4.28), 0.28, mats["Letter"], max_width=5.4)
    lettering(root, "THE INK KING", (0, -8.42, 3.72), 0.34, mats["Letter"], max_width=6.4)
    for i in range(18):
        x = -5.5 + i * 0.65
        parent(sphere("Bulb", (x, -8.4, 2.82), 0.09, mats["Glow"], segments=8), root)
        parent(sphere("BulbTop", (x, -8.48, 6.62), 0.08, mats["Glow"], segments=8), root)
    # Crown mascot, waving, clear of the lettering.
    parent(sphere("CrownHair", (-0.15, -4.85, 11.85), 0.55, mats["Ink"], (1.05, 0.7, 0.9), 14), root)
    parent(sphere("CrownHead", (0.0, -5.05, 11.72), 0.42, mats["Cream"], (1.0, 0.5, 1.0), 14), root)
    parent(poster_plane("CrownFace", (0.0, -5.18, 11.7), (0.92, 0.84), mats["PosterMascot"]), root)
    parent(box("CrownBody", (0.0, -4.8, 10.95), (0.78, 0.36, 0.82), mats["Cream"]), root)
    hose(root, "CrownArm", (0.34, -4.9, 11.12), (1.05, -5.12, 11.62), 0.085, mats["Cream"])
    glove(root, mats, (1.22, -5.24, 11.78), 1.1, wave=True)
    for x in (-5.65, 5.65):
        parent(box("PosterFrame", (x, -4.22, 2.4), (1.48, 0.1, 2.25), mats["Cream"]), root)
        parent(poster_plane("Poster", (x, -4.32, 2.4), (1.22, 1.95), mats["PosterMilk" if x < 0 else "PosterBone"]), root)
    parent(box("Carpet", (0, -6.55, 0.05), (3.15, 4.5, 0.05), mats["Accent"], do_bevel=False), root)
    parent(box("Step", (0, -5.05, 0.12), (4.6, 1.15, 0.16), mats["Stone"]), root)
    parent(box("Step2", (0, -5.75, 0.22), (4.2, 0.7, 0.12), mats["Stone"]), root)
    for x in (-2.25, 2.25):
        for y in (-5.7, -7.55):
            parent(cyl("Stanchion", (x, y, 0.46), 0.045, 0.86, mats["Glow"], verts=10), root)
            parent(sphere("StanchionTop", (x, y, 0.92), 0.07, mats["Glow"], segments=8), root)
        hose(root, "Rope", (x, -5.7, 0.74), (x, -7.55, 0.74), 0.022, mats["Accent"], 8)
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
    # Round stone fountain. Height stays inside the statue camera.
    parent(cyl("Basin", (0, 0, 0.3), 3.05, 0.6, mats["Stone"], verts=40), root)
    parent(cyl("Rim", (0, 0, 0.62), 3.18, 0.12, mats["Stone"], verts=40), root)
    parent(cyl("Water", (0, 0, 0.56), 2.7, 0.05, mats["Water"], verts=32), root)
    parent(cyl("Step", (0, 0, 0.8), 1.55, 0.28, mats["Stone"], verts=28), root)
    parent(cyl("Plinth", (0, 0, 1.28), 0.82, 0.72, mats["Stone"], verts=22), root)
    parent(cyl("PlinthCap", (0, 0, 1.68), 1.0, 0.12, mats["Stone"], verts=22), root)
    parent(box("Plaque", (0, -0.84, 1.28), (0.78, 0.05, 0.32), mats["WallMustard"], do_bevel=False), root)
    lettering(root, "TOWN", (0, -0.94, 1.29), 0.22, mats["Letter"], max_width=0.66)
    # Waving fountain figure: tilted hat, turned body, open gloves, coat, and a pie.
    turn = math.radians(-16)
    for x, y, yaw in ((-0.32, -0.28, 22), (0.38, -0.02, -18)):
        parent(sphere("Shoe", (x, y, 1.98), 0.3, mats["Ink"], (1.25, 1.9, 0.52), 16), root)
        parent(sphere("Sole", (x, y, 1.84), 0.26, mats["Cream"], (1.15, 1.75, 0.14), 10), root)
    hose(root, "LegL", (-0.16, -0.08, 2.14), (-0.22, -0.04, 2.88), 0.11, mats["Ink"])
    hose(root, "LegR", (0.18, 0.04, 2.14), (0.28, 0.1, 2.82), 0.11, mats["Ink"])
    parent(box("Trouser", (0.02, 0.02, 3.06), (0.74, 0.44, 0.66), mats["Ink"], rot=(0, 0, turn)), root)
    parent(box("Coat", (0.0, 0.06, 3.76), (1.12, 0.58, 1.22), mats["Ink"], rot=(0, 0, turn)), root)
    parent(box("CoatTailL", (-0.32, 0.36, 3.12), (0.3, 0.12, 1.18), mats["Ink"], rot=(math.radians(10), 0, math.radians(14))), root)
    parent(box("CoatTailR", (0.4, 0.32, 3.08), (0.3, 0.12, 1.08), mats["Ink"], rot=(math.radians(-8), 0, math.radians(-18))), root)
    parent(box("Apron", (0.02, -0.3, 3.32), (0.58, 0.06, 1.12), mats["Cream"], rot=(0, 0, turn), do_bevel=False), root)
    parent(box("Shirt", (0.0, -0.28, 4.02), (0.38, 0.08, 0.58), mats["Cream"], rot=(0, 0, turn), do_bevel=False), root)
    parent(box("LapL", (-0.2, -0.3, 3.95), (0.16, 0.06, 0.68), mats["Ink"], rot=(0.0, 0.0, math.radians(8)), do_bevel=False), root)
    parent(box("LapR", (0.24, -0.28, 3.95), (0.16, 0.06, 0.68), mats["Ink"], rot=(0.0, 0.0, math.radians(-20)), do_bevel=False), root)
    parent(box("BowL", (-0.14, -0.36, 4.26), (0.22, 0.06, 0.12), mats["Accent"]), root)
    parent(box("BowR", (0.16, -0.36, 4.26), (0.22, 0.06, 0.12), mats["Accent"]), root)
    parent(sphere("BowKnot", (0.02, -0.4, 4.26), 0.07, mats["Accent"], segments=8), root)
    parent(cyl("Neck", (0.04, -0.02, 4.42), 0.12, 0.16, mats["Ink"], verts=10), root)
    parent(sphere("Head", (0.08, 0.02, 5.08), 0.74, mats["Ink"], (1.02, 0.9, 1.0), 26), root)
    parent(sphere("FacePad", (0.1, -0.46, 5.0), 0.58, mats["Cream"], (1.0, 0.3, 0.95), 20), root)
    parent(poster_plane("MascotFace", (0.1, -0.7, 4.98), (1.12, 1.02), mats["PosterMascot"]), root)
    # Hat sits tipped, with a wide brim.
    hat_rot = (math.radians(14), math.radians(-10), math.radians(18))
    parent(cyl("HatBrim", (0.02, 0.0, 5.68), 0.86, 0.06, mats["Ink"], rot=hat_rot, verts=22), root)
    parent(cyl("HatCrown", (0.1, 0.04, 6.08), 0.4, 0.7, mats["Ink"], rot=hat_rot, verts=18), root)
    parent(cyl("HatBand", (0.06, 0.02, 5.8), 0.43, 0.1, mats["Accent"], rot=hat_rot, verts=18), root)
    # Left arm out with an open glove and a pie. Right arm raised in a wave.
    hose(root, "ArmL", (-0.42, -0.02, 4.02), (-1.05, -0.22, 3.72), 0.09, mats["Ink"])
    hose(root, "ArmL2", (-1.05, -0.22, 3.72), (-1.28, -0.48, 3.55), 0.08, mats["Ink"])
    parent(cyl("CuffL", (-1.28, -0.48, 3.55), 0.1, 0.07, mats["Cream"], rot=(0, math.radians(75), 0), verts=10), root)
    glove(root, mats, (-1.42, -0.62, 3.48), 1.25, wave=False)
    parent(cyl("Pie", (-1.15, -0.82, 3.28), 0.36, 0.1, mats["Cream"], rot=(math.radians(72), 0, math.radians(-12)), verts=18), root)
    parent(cyl("PieFill", (-1.15, -0.88, 3.32), 0.24, 0.05, mats["Accent"], rot=(math.radians(72), 0, math.radians(-12)), verts=16), root)
    parent(cyl("PieCrust", (-1.15, -0.86, 3.3), 0.38, 0.04, mats["Wood"], rot=(math.radians(72), 0, math.radians(-12)), verts=18), root)
    hose(root, "ArmR", (0.42, 0.0, 4.08), (1.02, -0.1, 4.72), 0.09, mats["Ink"])
    hose(root, "ArmR2", (1.02, -0.1, 4.72), (1.18, -0.26, 5.28), 0.08, mats["Ink"])
    parent(cyl("CuffR", (1.18, -0.26, 5.28), 0.11, 0.07, mats["Cream"], rot=(math.radians(62), 0, 0), verts=10), root)
    glove(root, mats, (1.3, -0.42, 5.52), 1.5, wave=True)
    parent(cyl("Jet", (0.0, 0.0, 1.15), 0.06, 0.7, mats["Water"], verts=8), root)
    for x, y in ((1.7, 1.2), (-1.6, 1.3), (1.5, -1.4), (-1.4, -1.5)):
        parent(cyl("SideJet", (x, y, 0.95), 0.035, 0.7, mats["Water"], rot=(math.radians(16), 0, 0), verts=8), root)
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
    parent(cyl("Tank", (0, 0, 9.3), 2.35, 3.05, mats["WallMustard"], verts=24), root)
    parent(cyl("Band", (0, 0, 8.45), 2.44, 0.16, mats["Trim"], verts=24), root)
    parent(cyl("BandHi", (0, 0, 10.25), 2.44, 0.16, mats["Trim"], verts=24), root)
    parent(poster_plane("TowerFace", (0, -2.42, 9.45), (2.45, 2.25), mats["PosterMascot"]), root)
    parent(cone("Cap", (0, 0, 11.35), 2.55, 1.55, mats["RoofSlate"], verts=18), root)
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


def lean_meshes(angle):
    """Tip every mesh around Blender Y so a facade leans across the street."""
    cos_a = math.cos(angle)
    sin_a = math.sin(angle)
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            continue
        x, y, z = obj.location
        obj.location = (x * cos_a + z * sin_a, y, -x * sin_a + z * cos_a)
        obj.rotation_euler[1] += angle
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.transform_apply(rotation=True)
        obj.select_set(False)


def night_arch_window(root, mats, x, y, z, wide=0.92, tall=1.45):
    """Tall night window with a cream arch, warm glass, and a stone sill."""
    night_window(root, mats, x, y, z - tall * 0.08, wide, tall * 0.72)
    radius = wide * 0.52
    top = z + tall * 0.22
    for i in range(7):
        ang = math.pi * (i + 0.5) / 7.0
        parent(
            box(
                "Arch",
                (x + math.cos(ang) * radius, y - 0.05, top + math.sin(ang) * radius * 0.72),
                (0.14, 0.08, 0.14),
                mats["Cream"],
                do_bevel=False,
            ),
            root,
        )
    parent(box("Keystone", (x, y - 0.07, top + radius * 0.72), (0.16, 0.08, 0.2), mats["Cream"], do_bevel=False), root)


def night_bay(root, mats, x, y, z):
    """Projecting bay with three warm faces."""
    parent(box("Bay", (x, y - 0.42, z), (1.85, 0.85, 1.95), mats["NightWall"]), root)
    parent(box("BayCap", (x, y - 0.55, z + 1.12), (2.15, 1.1, 0.14), mats["RoofSlate"]), root)
    parent(box("BayBase", (x, y - 0.5, z - 1.05), (2.05, 1.0, 0.16), mats["Stone"]), root)
    night_arch_window(root, mats, x, y - 0.88, z, 0.72, 1.2)
    parent(box("BaySideL", (x - 0.95, y - 0.42, z), (0.05, 0.55, 0.95), mats["Glass"], do_bevel=False), root)
    parent(box("BaySideR", (x + 0.95, y - 0.42, z), (0.05, 0.55, 0.95), mats["Glass"], do_bevel=False), root)


def night_window(root, mats, x, y, z, wide=1.05, tall=1.45):
    """Recessed night window: ivory frame, warm glass, stone sill."""
    parent(box("Reveal", (x, y + 0.04, z), (wide + 0.22, 0.16, tall + 0.22), mats["NightWall"]), root)
    parent(box("Frame", (x, y - 0.02, z), (wide + 0.16, 0.08, tall + 0.16), mats["Cream"]), root)
    parent(box("Glass", (x, y - 0.08, z), (wide, 0.03, tall), mats["Glass"], do_bevel=False), root)
    parent(box("MullV", (x, y - 0.1, z), (0.04, 0.025, tall), mats["Trim"], do_bevel=False), root)
    parent(box("MullH", (x, y - 0.1, z), (wide, 0.025, 0.04), mats["Trim"], do_bevel=False), root)
    parent(box("Sill", (x, y - 0.12, z - tall * 0.5 - 0.08), (wide + 0.28, 0.16, 0.08), mats["Stone"]), root)


def night_side_window(root, mats, x, y, z, side):
    """Lit window on the end wall, so the street camera does not see a blank slab."""
    parent(box("SideFrame", (x, y, z), (0.1, 1.2, 1.45), mats["Cream"]), root)
    parent(box("SideGlass", (x + side * 0.06, y, z), (0.03, 0.92, 1.15), mats["Glass"], do_bevel=False), root)
    parent(box("SideMullV", (x + side * 0.08, y, z), (0.02, 0.04, 1.15), mats["Trim"], do_bevel=False), root)
    parent(box("SideMullH", (x + side * 0.08, y, z), (0.02, 0.92, 0.04), mats["Trim"], do_bevel=False), root)
    parent(box("SideSill", (x + side * 0.08, y, z - 0.72), (0.12, 1.35, 0.08), mats["Stone"]), root)


def build_night_facade(variant=0):
    """Uneven Victorian front: shop, bays, arched windows, turret or gable, visible lean."""
    reset()
    mats = palette()
    root = empty("Facade")
    width = 5.3 + variant * 0.28
    depth = 4.5
    height = 9.4 + variant * 0.85
    y = -depth * 0.5
    wall = mats["NightWall"]
    parent(box("Plinth", (0, 0, 0.34), (width + 0.5, depth + 0.4, 0.68), mats["Stone"]), root)
    parent(box("Shop", (0, 0.02, 1.9), (width, depth - 0.1, 3.15), wall), root)
    shift = -0.42 if variant != 1 else 0.46
    parent(box("Upper", (shift, 0.14, 3.5 + (height - 3.5) * 0.5), (width - 0.2, depth - 0.28, height - 3.5), wall), root)
    # A lower side mass keeps the silhouette from reading as one rectangle.
    wing_x = width * 0.46 if variant != 2 else -width * 0.46
    parent(box("Wing", (wing_x, 0.6, 4.15), (1.85, depth - 0.7, 5.4), wall), root)
    parent(box("Cornice", (shift, y - 0.16, height + 0.08), (width + 0.25, 0.36, 0.22), mats["Cream"]), root)
    parent(box("Belt", (0, y - 0.12, 3.52), (width + 0.28, 0.16, 0.14), mats["Cream"], do_bevel=False), root)
    for x in (-width * 0.5 + 0.14, width * 0.5 - 0.14):
        parent(box("Quoin", (x, y - 0.06, height * 0.5), (0.22, 0.16, height - 0.45), mats["Stone"]), root)
    # Broken shop front, not one blank pane.
    parent(box("ShopGlass", (-1.35, y - 0.08, 1.72), (1.15, 0.05, 1.7), mats["Glass"], do_bevel=False), root)
    parent(box("ShopFrame", (-1.35, y - 0.02, 1.72), (1.38, 0.1, 1.95), mats["Cream"]), root)
    parent(box("ShopGlassR", (0.15, y - 0.08, 1.72), (0.95, 0.05, 1.7), mats["Glass"], do_bevel=False), root)
    parent(box("ShopFrameR", (0.15, y - 0.02, 1.72), (1.15, 0.1, 1.95), mats["Cream"]), root)
    parent(box("Door", (1.85, y - 0.06, 1.42), (0.9, 0.08, 2.3), mats["Accent"]), root)
    parent(box("DoorLite", (1.85, y - 0.12, 1.9), (0.46, 0.03, 0.68), mats["Glass"], do_bevel=False), root)
    parent(box("Awning", (0, y - 0.98, 3.1), (width - 0.25, 1.35, 0.08), mats["Cream"], rot=(math.radians(16), 0, 0)), root)
    for i in range(8):
        parent(box("Stripe", (-width * 0.38 + i * 0.58, y - 1.04, 3.02), (0.22, 1.2, 0.03), mats["Accent"], rot=(math.radians(16), 0, 0), do_bevel=False), root)
    for i in range(9):
        parent(box("Valance", (-width * 0.4 + i * 0.56, y - 1.52, 2.7), (0.38, 0.05, 0.26), mats["Cream" if i % 2 == 0 else "Accent"], do_bevel=False), root)
    parent(box("SignArm", (width * 0.36, y - 0.48, 3.75), (0.07, 0.85, 0.07), mats["Trim"], do_bevel=False), root)
    parent(box("HangSign", (width * 0.36, y - 0.98, 3.4), (0.7, 0.06, 0.68), mats["Accent"], do_bevel=False), root)
    night_bay(root, mats, shift + (-1.05 if variant != 1 else 1.0), y, 5.6)
    for z in (5.15, 7.15, 8.95):
        if z > height - 0.4:
            continue
        for x in (-1.65, 1.65):
            if abs(x - (shift + (-1.05 if variant != 1 else 1.0))) < 1.25 and abs(z - 5.6) < 1.15:
                continue
            night_arch_window(root, mats, x + shift * 0.2, y - 0.14, z, 0.74, 1.32)
    for side, x in ((-1.0, -width * 0.5 - 0.02), (1.0, width * 0.5 + 0.02)):
        for z in (2.0, 5.2, 7.4):
            if z < height - 0.3:
                night_side_window(root, mats, x, -0.15, z, side)
    rise = 3.2 + variant * 0.22
    gable_roof(root, mats, width - 0.1, depth - 0.1, height + 0.18, rise, "RoofSlate", "NightWall")
    dormer_x = -1.2 if variant != 2 else 1.25
    parent(box("Dormer", (dormer_x, y - 0.04, height + 1.3), (1.45, 1.25, 1.55), wall), root)
    parent(box("DormerRoof", (dormer_x, y - 0.3, height + 2.22), (1.8, 1.5, 0.12), mats["RoofSlate"], rot=(math.radians(20), 0, 0)), root)
    night_arch_window(root, mats, dormer_x, y - 0.75, height + 1.28, 0.6, 0.9)
    parent(box("Chimney", (width * 0.16, 0.65, height + 2.7), (0.6, 0.6, 2.5), wall), root)
    parent(box("ChimCap", (width * 0.16, 0.65, height + 4.0), (0.8, 0.8, 0.12), mats["Stone"]), root)
    parent(cyl("Pot", (width * 0.16, 0.65, height + 4.28), 0.16, 0.38, mats["Accent"], verts=10), root)
    if variant != 2:
        # Turret sits on the street front so the player camera can see the cone.
        turret_x = -width * 0.28 if variant == 0 else width * 0.26
        parent(cyl("Turret", (turret_x, y + 0.15, height - 0.15), 1.15, 4.4, wall, verts=16), root)
        parent(cone("TurretCap", (turret_x, y + 0.15, height + 2.45), 1.55, 2.15, mats["RoofSlate"], verts=16), root)
        parent(cone("TurretCapBand", (turret_x, y + 0.15, height + 1.55), 1.62, 0.28, mats["Cream"], verts=16), root)
        parent(cyl("TurretBand", (turret_x, y + 0.15, height + 0.85), 1.2, 0.12, mats["Cream"], verts=16), root)
        night_arch_window(root, mats, turret_x, y - 0.95, height - 0.35, 0.58, 1.05)
        night_arch_window(root, mats, turret_x, y - 0.95, height + 1.15, 0.52, 0.9)
    else:
        parent(box("GablePeak", (0.15, y - 0.04, height + 1.95), (1.9, 0.2, 2.15), wall), root)
        night_arch_window(root, mats, 0.15, y - 0.2, height + 1.8, 0.55, 0.88)
        parent(box("GableTrim", (0.15, y - 0.12, height + 3.1), (2.15, 0.1, 0.12), mats["Cream"], do_bevel=False), root)
    lean = 0.115 if variant == 0 else (-0.095 if variant == 1 else 0.08)
    lean_meshes(lean)
    export("night_facade_%d.glb" % variant, root)


def build_lamp():
    reset()
    mats = palette()
    root = empty("Lamp")
    # Twin-globe cast lamp from the night sheet: heavy foot, fluted post, curved arms.
    parent(cyl("Foot", (0, 0, 0.1), 0.38, 0.2, mats["Trim"], verts=16), root)
    parent(cyl("FootStep", (0, 0, 0.28), 0.24, 0.16, mats["Trim"], verts=14), root)
    parent(sphere("FootBulb", (0, 0, 0.52), 0.16, mats["Trim"], (1.0, 1.0, 0.7), 12), root)
    parent(cyl("Post", (0, 0, 2.35), 0.07, 3.5, mats["Trim"], verts=12), root)
    for z, radius in ((0.85, 0.11), (1.7, 0.095), (2.7, 0.09), (3.7, 0.11)):
        parent(cyl("Collar", (0, 0, z), radius, 0.07, mats["Metal"], verts=12), root)
    parent(cyl("Neck", (0, 0, 4.15), 0.1, 0.18, mats["Trim"], verts=12), root)
    parent(box("Cross", (0, 0, 4.28), (1.55, 0.08, 0.08), mats["Trim"], do_bevel=False), root)
    for side in (-1.0, 1.0):
        hose(root, "Arm", (side * 0.12, 0, 4.22), (side * 0.72, 0, 4.55), 0.035, mats["Trim"], 8)
        parent(cyl("Cup", (side * 0.78, 0, 4.42), 0.16, 0.08, mats["Trim"], verts=12), root)
        parent(sphere("Globe", (side * 0.78, 0, 4.68), 0.24, mats["Glow"], segments=16), root)
        parent(cone("Cap", (side * 0.78, 0, 4.96), 0.14, 0.16, mats["Trim"], verts=10), root)
    parent(sphere("Finial", (0, 0, 4.48), 0.07, mats["Trim"], segments=8), root)
    export("lamp.glb", root)


def build_bench():
    reset()
    mats = palette()
    root = empty("Bench")
    # Cast-iron park bench: scrolled ends, slatted seat, dark frame.
    for i in range(5):
        parent(box("Slat", (0, -0.16 + i * 0.08, 0.46), (1.85, 0.06, 0.035), mats["Wood"], do_bevel=False), root)
    for i in range(4):
        parent(box("BackSlat", (0, 0.2, 0.62 + i * 0.12), (1.85, 0.04, 0.05), mats["Wood"], do_bevel=False), root)
    for x in (-0.82, 0.82):
        parent(box("Leg", (x, -0.12, 0.22), (0.06, 0.06, 0.42), mats["Trim"], do_bevel=False), root)
        parent(box("LegBack", (x, 0.18, 0.28), (0.06, 0.06, 0.52), mats["Trim"], do_bevel=False), root)
        hose(root, "Scroll", (x, -0.16, 0.5), (x, 0.22, 0.78), 0.03, mats["Trim"], 8)
        parent(sphere("ScrollEnd", (x, 0.24, 0.86), 0.06, mats["Trim"], segments=8), root)
        parent(box("Arm", (x, 0.0, 0.68), (0.05, 0.42, 0.04), mats["Trim"], do_bevel=False), root)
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
    # Rounded 1930s panel van, the vehicle parked by the fountain on the sheet.
    parent(box("Chassis", (0.05, 0, 0.28), (4.4, 1.62, 0.14), mats["Ink"], do_bevel=False), root)
    parent(box("Hood", (-1.45, 0, 0.78), (1.55, 1.42, 0.62), paint), root)
    parent(sphere("Nose", (-2.28, 0, 0.7), 0.36, paint, (0.7, 1.35, 0.72), 16), root)
    parent(box("Cowl", (-0.55, 0, 1.05), (0.28, 1.4, 0.55), paint), root)
    parent(box("Cab", (0.28, 0, 1.22), (1.35, 1.48, 1.15), paint), root)
    parent(box("CabRoof", (0.28, 0, 1.86), (1.42, 1.42, 0.12), mats["Cream"]), root)
    parent(box("Cargo", (1.95, 0, 1.18), (1.9, 1.5, 1.22), paint), root)
    parent(box("CargoRoof", (1.95, 0, 1.86), (1.98, 1.44, 0.1), mats["Cream"]), root)
    parent(box("Belt", (0.4, 0, 0.95), (3.6, 1.54, 0.06), mats["Cream"], do_bevel=False), root)
    parent(box("PanelL", (1.95, 0.76, 1.18), (1.4, 0.03, 0.62), mats["Cream"], do_bevel=False), root)
    parent(box("PanelR", (1.95, -0.76, 1.18), (1.4, 0.03, 0.62), mats["Cream"], do_bevel=False), root)
    parent(box("GlassF", (-0.38, 0, 1.48), (0.04, 1.08, 0.5), mats["Glass"], do_bevel=False), root)
    parent(box("GlassSplit", (-0.4, 0, 1.48), (0.025, 0.035, 0.5), mats["Ink"], do_bevel=False), root)
    parent(box("GlassL", (0.28, 0.75, 1.46), (0.78, 0.03, 0.42), mats["Glass"], do_bevel=False), root)
    parent(box("GlassR", (0.28, -0.75, 1.46), (0.78, 0.03, 0.42), mats["Glass"], do_bevel=False), root)
    parent(box("BoardL", (0.2, 0.84, 0.38), (3.1, 0.08, 0.05), mats["Ink"], do_bevel=False), root)
    parent(box("BoardR", (0.2, -0.84, 0.38), (3.1, 0.08, 0.05), mats["Ink"], do_bevel=False), root)
    parent(box("Grille", (-2.52, 0, 0.68), (0.06, 0.7, 0.42), mats["Metal"], do_bevel=False), root)
    for z in (0.56, 0.68, 0.8):
        parent(box("GrilleBar", (-2.56, 0, z), (0.02, 0.58, 0.018), mats["Cream"], do_bevel=False), root)
    for x, y in ((-1.35, 0.9), (1.7, 0.9), (-1.35, -0.9), (1.7, -0.9)):
        parent(cyl("Wheel", (x, y, 0.36), 0.36, 0.18, mats["Ink"], rot=(math.radians(90), 0, 0), verts=20), root)
        parent(cyl("Whitewall", (x, y * 1.02, 0.36), 0.24, 0.07, mats["Cream"], rot=(math.radians(90), 0, 0), verts=16), root)
        parent(cyl("Hub", (x, y * 1.04, 0.36), 0.08, 0.05, mats["Metal"], rot=(math.radians(90), 0, 0), verts=12), root)
        parent(box("Fender", (x, y * 0.9, 0.68), (0.78, 0.2, 0.22), paint), root)
    parent(sphere("LampL", (-2.5, 0.4, 0.84), 0.11, mats["Glow"], segments=12), root)
    parent(sphere("LampR", (-2.5, -0.4, 0.84), 0.11, mats["Glow"], segments=12), root)
    parent(box("Bumper", (-2.66, 0, 0.28), (0.08, 1.58, 0.1), mats["Metal"]), root)
    parent(box("BumperR", (2.98, 0, 0.3), (0.08, 1.5, 0.1), mats["Metal"]), root)
    export("car.glb", root)


def build_arch():
    reset()
    mats = palette()
    root = empty("Arch")
    for x in (-3.4, 3.4):
        parent(cyl("Foot", (x, 0, 0.18), 0.38, 0.36, mats["Stone"], verts=14), root)
        parent(cyl("Post", (x, 0, 2.55), 0.18, 4.7, mats["Trim"], verts=14), root)
        parent(cyl("BandLo", (x, 0, 1.35), 0.24, 0.1, mats["Cream"], verts=14), root)
        parent(cyl("BandHi", (x, 0, 3.7), 0.24, 0.1, mats["Cream"], verts=14), root)
        parent(sphere("PostCap", (x, 0, 5.0), 0.22, mats["Trim"], segments=12), root)
        parent(sphere("PostLamp", (x, 0, 5.28), 0.16, mats["Glow"], segments=12), root)
    # Curved crown so the gate is not a flat beam.
    for i in range(13):
        t = (i / 12.0) * 2.0 - 1.0
        z = 5.15 + (1.0 - t * t) * 1.15
        parent(box("Crown", (t * 3.15, 0, z), (0.62, 0.26, 0.26), mats["Cream"], rot=(0.0, math.atan2(t * 1.15, 1.6), 0.0), do_bevel=False), root)
        parent(sphere("Bulb", (t * 3.15, -0.2, z - 0.22), 0.08, mats["Glow"], segments=8), root)
    for i in range(11):
        ang = math.pi * i / 10.0
        parent(box("InnerArch", (math.cos(ang) * 2.55, -0.05, 3.55 + math.sin(ang) * 1.35), (0.28, 0.18, 0.22), mats["Trim"], do_bevel=False), root)
    parent(box("Sign", (0, -0.18, 4.72), (4.6, 0.1, 0.62), mats["Trim"], do_bevel=False), root)
    parent(box("SignFace", (0, -0.26, 4.72), (4.3, 0.04, 0.46), mats["Cream"], do_bevel=False), root)
    lettering(root, "PLEASANTVILLE", (0, -0.32, 4.72), 0.28, mats["Letter"], max_width=4.0)
    parent(cyl("Clock", (0, -0.22, 5.72), 0.28, 0.08, mats["Cream"], rot=(math.radians(90), 0, 0), verts=20), root)
    parent(box("HandH", (0.06, -0.28, 5.72), (0.16, 0.03, 0.03), mats["Ink"], do_bevel=False), root)
    parent(box("HandM", (0, -0.28, 5.82), (0.03, 0.03, 0.16), mats["Ink"], do_bevel=False), root)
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
    parent(box("Awning", (0, -3.15, 2.55), (4.2, 1.1, 0.07), mats["Cream"], rot=(math.radians(12), 0, 0)), root)
    for i in range(7):
        parent(box("Stripe", (-1.5 + i * 0.5, -3.18, 2.5), (0.18, 1.0, 0.025), mats["Accent"], do_bevel=False), root)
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
    parent(cyl("Post", (0, 0, 4.0), 0.11, 8.0, mats["Trim"], verts=10), root)
    parent(box("Cross", (0, 0, 7.4), (1.8, 0.1, 0.1), mats["Trim"]), root)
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
    hose(root, "Trunk", (0.0, 0.0, 0.1), (0.18, 0.06, 1.7), 0.28, mats["Wood"], 10)
    hose(root, "TrunkB", (0.18, 0.06, 1.7), (-0.12, -0.08, 3.15), 0.2, mats["Wood"], 8)
    hose(root, "TrunkC", (-0.12, -0.08, 3.15), (0.08, 0.1, 4.35), 0.13, mats["Wood"], 8)
    hose(root, "BranchL", (-0.05, 0.0, 2.7), (-1.55, 0.25, 3.55), 0.07, mats["Wood"], 7)
    hose(root, "BranchR", (0.08, 0.02, 3.05), (1.45, -0.3, 3.85), 0.07, mats["Wood"], 7)
    if bare:
        hose(root, "TwigA", (-1.55, 0.25, 3.55), (-2.15, 0.55, 4.45), 0.03, mats["Wood"], 6)
        hose(root, "TwigB", (1.45, -0.3, 3.85), (2.05, -0.65, 4.75), 0.03, mats["Wood"], 6)
        hose(root, "TwigC", (0.08, 0.1, 4.35), (0.28, 0.4, 5.35), 0.028, mats["Wood"], 6)
        hose(root, "TwigD", (0.1, -0.2, 3.6), (-0.2, -1.35, 4.35), 0.026, mats["Wood"], 6)
    else:
        # Rounded painted crown. The sheet trees are full masses, not bare sticks.
        crowns = [
            ((0.05, 0.0, 5.15), 1.55, (1.15, 1.05, 0.95)),
            ((-1.15, 0.2, 4.35), 1.15, (1.05, 0.95, 0.9)),
            ((1.1, -0.25, 4.55), 1.1, (1.0, 0.95, 0.88)),
            ((0.15, -0.85, 4.7), 0.95, (1.0, 0.9, 0.85)),
            ((-0.2, 0.9, 4.9), 0.95, (0.95, 0.9, 0.85)),
            ((-0.35, 0.1, 6.15), 0.9, (1.0, 0.9, 0.8)),
            ((0.55, -0.15, 6.05), 0.75, (0.95, 0.9, 0.8)),
        ]
        for i, (loc, radius, scale) in enumerate(crowns):
            parent(puff("Crown%d" % i, loc, radius, mats["Leaf"], scale, (0.2 * i, 0.4 * i, 0.1 * i)), root)
            parent(sphere("CrownHi%d" % i, (loc[0], loc[1] - 0.08, loc[2] + radius * 0.25), radius * 0.55, mats["Leaf"], scale, 10), root)
        card_i = 0
        for ax, ay, az, span in (
            (0.1, 0.0, 6.3, 0.7),
            (-1.4, 0.15, 4.7, 0.65),
            (1.35, -0.2, 4.9, 0.62),
            (0.2, -1.05, 4.85, 0.58),
            (-0.3, 1.05, 5.05, 0.55),
        ):
            for k in range(4):
                ang = k * 1.4 + ax
                loc = (ax + math.cos(ang) * span * 0.4, ay + math.sin(ang) * span * 0.4, az)
                parent(leaf_card("Card%d" % card_i, loc, (span, span * 0.9), (1.1, ang, k * 0.5), mats["LeafCard"]), root)
                card_i += 1
    export(name, root)


def build_cartoon_bush():
    reset()
    mats = palette()
    root = empty("Bush")
    clumps = [
        ((0.0, 0.0, 0.42), 0.55, (1.15, 1.0, 0.8)),
        ((0.38, -0.12, 0.34), 0.4, (1.05, 0.95, 0.75)),
        ((-0.34, 0.16, 0.36), 0.42, (1.0, 1.0, 0.78)),
        ((0.08, 0.28, 0.55), 0.34, (1.0, 0.9, 0.75)),
        ((-0.1, -0.26, 0.5), 0.32, (0.95, 0.9, 0.7)),
    ]
    for i, (loc, radius, scale) in enumerate(clumps):
        parent(puff("Clump%d" % i, loc, radius, mats["Leaf"], scale, (0.3 * i, 0.5, 0.2 * i)), root)
    for i, (loc, size, rot) in enumerate((
        ((0.15, -0.2, 0.7), (0.55, 0.48), (1.1, 0.3, 0.2)),
        ((-0.22, 0.1, 0.66), (0.5, 0.44), (1.0, -0.4, 0.8)),
        ((0.28, 0.18, 0.58), (0.46, 0.4), (0.9, 0.6, -0.3)),
    )):
        parent(leaf_card("Card%d" % i, loc, size, rot, mats["LeafCard"]), root)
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
            "arch": build_arch,
            "facade0": lambda: build_night_facade(0),
            "facade1": lambda: build_night_facade(1),
            "facade2": lambda: build_night_facade(2),
            "bench": build_bench,
            "tower": build_water_tower,
            "sky": build_sky_house,
            "pole": build_pole,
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

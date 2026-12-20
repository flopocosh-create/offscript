"""Build detailed original Pleasantville models in Blender and export GLB files."""

import math
import os

import bpy
from mathutils import Vector

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models")
os.makedirs(OUT, exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, roughness=0.82):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    material.name = name
    return material


def palette():
    return {
        "Wall": mat("Wall", (0.86, 0.8, 0.68)),
        "WallWarm": mat("WallWarm", (0.86, 0.62, 0.48)),
        "WallCool": mat("WallCool", (0.62, 0.74, 0.7)),
        "WallRose": mat("WallRose", (0.8, 0.58, 0.58)),
        "Brick": mat("Brick", (0.62, 0.32, 0.26)),
        "Roof": mat("Roof", (0.42, 0.18, 0.16)),
        "RoofSlate": mat("RoofSlate", (0.28, 0.32, 0.34)),
        "RoofGreen": mat("RoofGreen", (0.22, 0.34, 0.28)),
        "Trim": mat("Trim", (0.12, 0.11, 0.1)),
        "Wood": mat("Wood", (0.46, 0.3, 0.18)),
        "Glass": mat("Glass", (0.45, 0.62, 0.7), 0.2),
        "Metal": mat("Metal", (0.28, 0.28, 0.3)),
        "Glow": mat("Glow", (0.96, 0.88, 0.62)),
        "Leaf": mat("Leaf", (0.28, 0.5, 0.26)),
        "LeafDark": mat("LeafDark", (0.16, 0.34, 0.2)),
        "Grass": mat("Grass", (0.32, 0.5, 0.24)),
        "Accent": mat("Accent", (0.72, 0.22, 0.18)),
        "Water": mat("Water", (0.28, 0.48, 0.58), 0.15),
        "Stone": mat("Stone", (0.62, 0.58, 0.52)),
        "Dirt": mat("Dirt", (0.42, 0.34, 0.24)),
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


def bevel(obj, width=0.02):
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
        bevel(obj, min(0.03, min(size) * 0.12))
    unwrap(obj)
    return obj


def cyl(name, loc, radius, depth, material, rot=(0, 0, 0), verts=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    link(obj, material)
    unwrap(obj)
    bpy.ops.object.shade_smooth()
    return obj


def sphere(name, loc, radius, material, scale=(1, 1, 1), segments=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=max(8, segments // 2), radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    link(obj, material)
    unwrap(obj)
    bpy.ops.object.shade_smooth()
    return obj


def cone(name, loc, radius, depth, material, verts=12):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=0.02, depth=depth, location=loc)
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


def empty(name, loc=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    return obj


def parent(child, root):
    world = child.matrix_world.copy()
    child.parent = root
    child.matrix_world = world
    return child


def gable_roof(root, mats, width, depth, z0, rise, roof_key, trim_key="Trim", overhang=0.42):
    w = width * 0.5 + overhang
    d = depth * 0.5 + overhang
    verts = [
        (-w, -d, z0),
        (w, -d, z0),
        (w, d, z0),
        (-w, d, z0),
        (0.0, -d, z0 + rise),
        (0.0, d, z0 + rise),
    ]
    faces = [(0, 1, 4), (3, 5, 2), (0, 4, 5, 3), (1, 2, 5, 4)]
    parent(mesh_from("Roof", verts, faces, mats[roof_key]), root)
    parent(box("Ridge", (0, 0, z0 + rise + 0.04), (0.16, depth + overhang * 2, 0.1), mats[trim_key], do_bevel=False), root)
    parent(box("FasciaF", (0, -depth * 0.5 - 0.08, z0 - 0.06), (width + overhang * 2, 0.1, 0.14), mats["Wood"]), root)
    parent(box("FasciaB", (0, depth * 0.5 + 0.08, z0 - 0.06), (width + overhang * 2, 0.1, 0.14), mats["Wood"]), root)
    # Gable boards.
    gable = [
        (-width * 0.5, -depth * 0.5 - 0.01, z0),
        (width * 0.5, -depth * 0.5 - 0.01, z0),
        (0.0, -depth * 0.5 - 0.01, z0 + rise - 0.08),
    ]
    parent(mesh_from("GableF", gable, [(0, 1, 2)], mats["Wall"]), root)


def window(root, mats, x, y, z, facing="front", shutter="Wood"):
    if facing == "front":
        parent(box("Frame", (x, y, z), (1.18, 0.1, 1.42), mats["Trim"]), root)
        parent(box("Glass", (x, y - 0.04, z), (0.92, 0.04, 1.14), mats["Glass"], do_bevel=False), root)
        parent(box("MullionV", (x, y - 0.06, z), (0.05, 0.03, 1.14), mats["Trim"], do_bevel=False), root)
        parent(box("MullionH", (x, y - 0.06, z), (0.92, 0.03, 0.05), mats["Trim"], do_bevel=False), root)
        parent(box("Sill", (x, y - 0.1, z - 0.78), (1.32, 0.16, 0.08), mats["Wood"]), root)
        parent(box("ShutterL", (x - 0.78, y - 0.02, z), (0.28, 0.06, 1.36), mats[shutter]), root)
        parent(box("ShutterR", (x + 0.78, y - 0.02, z), (0.28, 0.06, 1.36), mats[shutter]), root)
        parent(box("Flower", (x, y - 0.18, z - 0.92), (0.9, 0.22, 0.16), mats["Wood"]), root)
        parent(sphere("Bloom", (x, y - 0.18, z - 0.78), 0.1, mats["Accent"], (1.4, 0.7, 0.7), 10), root)
    elif facing == "back":
        parent(box("FrameB", (x, y, z), (1.1, 0.1, 1.3), mats["Trim"]), root)
        parent(box("GlassB", (x, y + 0.04, z), (0.86, 0.04, 1.04), mats["Glass"], do_bevel=False), root)
    else:
        sign = 1 if x > 0 else -1
        parent(box("FrameS", (x, y, z), (0.1, 1.1, 1.3), mats["Trim"]), root)
        parent(box("GlassS", (x + sign * 0.04, y, z), (0.04, 0.86, 1.04), mats["Glass"], do_bevel=False), root)
        parent(box("SillS", (x + sign * 0.1, y, z - 0.72), (0.16, 1.22, 0.08), mats["Wood"]), root)


def porch(root, mats, width, depth, wall_h):
    y = -depth * 0.5
    parent(box("PorchDeck", (0, y - 1.15, 0.18), (min(width - 0.4, 4.6), 2.2, 0.16), mats["Wood"]), root)
    parent(box("StepA", (0, y - 2.35, 0.1), (1.5, 0.4, 0.12), mats["Stone"]), root)
    parent(box("StepB", (0, y - 2.7, 0.04), (1.7, 0.32, 0.08), mats["Stone"]), root)
    parent(box("PorchRoof", (0, y - 1.05, 2.72), (min(width - 0.2, 4.9), 2.3, 0.12), mats["Roof"]), root)
    parent(box("PorchBeam", (0, y - 2.1, 2.52), (min(width - 0.3, 4.7), 0.12, 0.12), mats["Wood"]), root)
    for x in (-1.9, 1.9):
        parent(cyl("PorchPost", (x, y - 2.05, 1.35), 0.1, 2.5, mats["Trim"], verts=10), root)
        parent(box("PostCap", (x, y - 2.05, 2.58), (0.22, 0.22, 0.08), mats["Wood"]), root)
        parent(box("Rail", (x, y - 1.15, 0.78), (0.08, 1.7, 0.08), mats["Wood"]), root)
    parent(box("RailF", (0, y - 2.15, 0.78), (3.7, 0.08, 0.08), mats["Wood"]), root)
    for i in range(7):
        parent(box("Baluster", (-1.5 + i * 0.5, y - 2.15, 0.48), (0.05, 0.05, 0.52), mats["Trim"], do_bevel=False), root)


def chimney(root, mats, x, y, z):
    parent(box("Chimney", (x, y, z), (0.72, 0.72, 2.3), mats["Brick"]), root)
    parent(box("ChimneyCap", (x, y, z + 1.22), (0.9, 0.9, 0.12), mats["Stone"]), root)
    parent(cyl("Pot", (x, y, z + 1.48), 0.12, 0.28, mats["Accent"], verts=10), root)


def join_by_material(root):
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    groups = {}
    for obj in meshes:
        key = obj.data.materials[0].name if obj.data.materials else "Trim"
        groups.setdefault(key, []).append(obj)
    joined = []
    for key, objs in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objs:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = key
        unwrap(obj)
        parent(obj, root)
        joined.append(obj)
    return joined


def export(name, root):
    join_by_material(root)
    path = os.path.abspath(os.path.join(OUT, name))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
    print("WROTE", path)


def build_house(variant=0):
    reset()
    mats = palette()
    root = empty("House")
    wall = ["Wall", "WallWarm", "WallCool"][variant]
    roof = ["Roof", "RoofGreen", "RoofSlate"][variant]
    shutter = ["Wood", "Accent", "RoofGreen"][variant]
    width = 8.2 + variant * 0.35
    depth = 6.8
    height = 4.7 + (0.7 if variant == 1 else 0.0)
    parent(box("Body", (0, 0, height * 0.5 + 0.28), (width, depth, height), mats[wall]), root)
    parent(box("Foundation", (0, 0, 0.22), (width + 0.28, depth + 0.28, 0.44), mats["Stone"]), root)
    parent(box("WaterTable", (0, 0, 0.5), (width + 0.08, depth + 0.08, 0.12), mats["Trim"]), root)
    for x, y in ((-width * 0.5, -depth * 0.5), (width * 0.5, -depth * 0.5), (-width * 0.5, depth * 0.5), (width * 0.5, depth * 0.5)):
        parent(box("Corner", (x, y, height * 0.5 + 0.28), (0.16, 0.16, height), mats["Trim"]), root)
    parent(box("Belt", (0, -depth * 0.5 - 0.03, 2.55), (width + 0.06, 0.08, 0.1), mats["Wood"]), root)
    gable_roof(root, mats, width, depth, height + 0.28, 1.85 + variant * 0.08, roof)
    # Restore wall color on gable after roof helper.
    porch(root, mats, width, depth, height)
    parent(box("DoorFrame", (0, -depth * 0.5 - 0.02, 1.38), (1.35, 0.12, 2.35), mats["Wood"]), root)
    parent(box("Door", (0, -depth * 0.5 - 0.08, 1.28), (1.05, 0.08, 2.1), mats["Trim"]), root)
    parent(sphere("Knob", (0.38, -depth * 0.5 - 0.16, 1.2), 0.06, mats["Glow"], segments=10), root)
    parent(box("DoorLite", (0, -depth * 0.5 - 0.1, 1.85), (0.42, 0.03, 0.42), mats["Glass"], do_bevel=False), root)
    window(root, mats, -2.35, -depth * 0.5 - 0.02, 2.15, shutter=shutter)
    window(root, mats, 2.35, -depth * 0.5 - 0.02, 2.15, shutter=shutter)
    if variant != 2:
        window(root, mats, -2.2, -depth * 0.5 - 0.02, 4.15, shutter=shutter)
        window(root, mats, 2.2, -depth * 0.5 - 0.02, 4.15, shutter=shutter)
    window(root, mats, -width * 0.5 - 0.02, -0.8, 2.3, facing="side")
    window(root, mats, width * 0.5 + 0.02, 0.7, 2.3, facing="side")
    window(root, mats, -1.6, depth * 0.5 + 0.02, 2.3, facing="back")
    window(root, mats, 1.6, depth * 0.5 + 0.02, 2.3, facing="back")
    chimney(root, mats, width * 0.28, 0.6, height + 1.55)
    if variant == 1:
        parent(box("Dormer", (0, -depth * 0.5 + 0.35, height + 1.15), (1.5, 1.2, 1.15), mats[wall]), root)
        parent(box("DormerRoof", (0, -depth * 0.5 + 0.2, height + 1.85), (1.8, 1.4, 0.12), mats[roof]), root)
        window(root, mats, 0, -depth * 0.5 - 0.35, height + 1.15, shutter=shutter)
    if variant == 2:
        parent(box("SideWing", (width * 0.5 + 1.3, 0.4, 1.7), (2.4, 4.2, 3.2), mats[wall]), root)
        parent(box("WingRoof", (width * 0.5 + 1.3, 0.4, 3.45), (2.7, 4.5, 0.16), mats[roof]), root)
        window(root, mats, width * 0.5 + 1.3, -1.75, 1.9, facing="front", shutter=shutter)
    # Recolor gable to match walls.
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH" and obj.name.startswith("Gable"):
            obj.data.materials[0] = mats[wall]
    export("house_%d.glb" % variant, root)


def build_shop():
    reset()
    mats = palette()
    root = empty("Shop")
    parent(box("Body", (0, 0, 3.3), (7.4, 6.2, 6.4), mats["Brick"]), root)
    parent(box("Cornice", (0, -3.2, 6.55), (7.7, 0.28, 0.28), mats["Trim"]), root)
    parent(box("Parapet", (0, 0, 6.85), (7.6, 6.4, 0.28), mats["Brick"]), root)
    parent(box("Roof", (0, 0, 6.55), (7.3, 6.1, 0.18), mats["RoofSlate"]), root)
    parent(box("SignBoard", (0, -3.28, 5.55), (4.4, 0.12, 0.7), mats["Accent"]), root)
    parent(box("Awning", (0, -3.85, 3.55), (5.6, 1.3, 0.1), mats["Accent"]), root)
    parent(box("Door", (0, -3.18, 1.3), (1.2, 0.1, 2.3), mats["Wood"]), root)
    window(root, mats, -2.2, -3.18, 1.7, shutter="Trim")
    window(root, mats, 2.2, -3.18, 1.7, shutter="Trim")
    window(root, mats, -2.2, -3.18, 4.35, shutter="Trim")
    window(root, mats, 2.2, -3.18, 4.35, shutter="Trim")
    parent(box("Step", (0, -3.7, 0.1), (1.8, 0.5, 0.16), mats["Stone"]), root)
    export("shop.glb", root)


def build_church():
    reset()
    mats = palette()
    root = empty("Church")
    parent(box("Nave", (0, 0.6, 4.4), (11.4, 10.2, 8.4), mats["Wall"]), root)
    parent(box("Foundation", (0, 0.6, 0.28), (11.8, 10.6, 0.56), mats["Stone"]), root)
    gable_roof(root, mats, 11.4, 10.2, 8.6, 2.8, "RoofSlate", overhang=0.55)
    parent(box("Tower", (0, -5.0, 8.0), (3.6, 3.6, 15.6), mats["Wall"]), root)
    parent(box("TowerBase", (0, -5.0, 0.3), (4.0, 4.0, 0.6), mats["Stone"]), root)
    parent(box("Belfry", (0, -5.0, 16.3), (3.9, 3.9, 1.3), mats["Trim"]), root)
    parent(box("BelfryOpen", (0, -6.85, 16.3), (1.4, 0.08, 0.9), mats["Glass"], do_bevel=False), root)
    parent(cone("Steeple", (0, -5.0, 18.6), 1.7, 3.4, mats["RoofSlate"], verts=8), root)
    parent(box("CrossV", (0, -5.0, 20.7), (0.12, 0.12, 1.3), mats["Trim"]), root)
    parent(box("CrossH", (0, -5.0, 20.95), (0.9, 0.12, 0.12), mats["Trim"]), root)
    parent(box("DoorFrame", (0, -6.85, 1.7), (2.1, 0.16, 3.2), mats["Wood"]), root)
    parent(box("Door", (0, -6.95, 1.55), (1.6, 0.1, 2.8), mats["Wood"]), root)
    parent(box("DoorArch", (0, -6.95, 3.2), (2.2, 0.18, 0.28), mats["Trim"]), root)
    for z in (5.0, 8.2, 11.4):
        parent(box("TowerWin", (0, -6.85, z), (0.7, 0.08, 1.3), mats["Glass"], do_bevel=False), root)
        parent(box("TowerFrame", (0, -6.8, z), (0.95, 0.08, 1.55), mats["Trim"]), root)
    for x in (-3.4, 3.4):
        parent(box("NaveWin", (x, -4.55, 4.6), (1.0, 0.08, 2.6), mats["Glass"], do_bevel=False), root)
        parent(box("NaveFrame", (x, -4.5, 4.6), (1.3, 0.1, 2.95), mats["Trim"]), root)
        parent(box("Buttress", (x * 1.55, -2.2, 2.4), (0.7, 1.4, 4.6), mats["Stone"]), root)
    parent(box("StepsA", (0, -7.5, 0.16), (3.6, 0.7, 0.28), mats["Stone"]), root)
    parent(box("StepsB", (0, -8.05, 0.08), (4.0, 0.5, 0.14), mats["Stone"]), root)
    parent(cyl("Clock", (0, -6.9, 13.6), 0.7, 0.1, mats["Glow"], rot=(math.radians(90), 0, 0), verts=20), root)
    parent(box("ClockHand", (0, -6.96, 13.6), (0.06, 0.04, 0.42), mats["Trim"], do_bevel=False), root)
    parent(cyl("Rose", (0, -4.55, 6.7), 0.85, 0.1, mats["Glass"], rot=(math.radians(90), 0, 0), verts=16), root)
    parent(cyl("RoseFrame", (0, -4.5, 6.7), 1.02, 0.08, mats["Trim"], rot=(math.radians(90), 0, 0), verts=16), root)
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH" and obj.name.startswith("Gable"):
            obj.data.materials[0] = mats["Wall"]
    export("church.glb", root)


def build_market():
    reset()
    mats = palette()
    root = empty("Market")
    parent(box("Back", (0, 4.7, 2.85), (15.2, 0.36, 5.5), mats["Brick"]), root)
    parent(box("Left", (-7.5, 0, 2.85), (0.36, 9.4, 5.5), mats["Brick"]), root)
    parent(box("Right", (7.5, 0, 2.85), (0.36, 9.4, 5.5), mats["Brick"]), root)
    parent(box("FrontL", (-4.5, -4.7, 2.85), (6.2, 0.36, 5.5), mats["Brick"]), root)
    parent(box("FrontR", (4.5, -4.7, 2.85), (6.2, 0.36, 5.5), mats["Brick"]), root)
    parent(box("Lintel", (0, -4.7, 4.7), (3.4, 0.4, 1.3), mats["Brick"]), root)
    parent(box("Roof", (0, 0, 5.7), (16.0, 10.2, 0.28), mats["Roof"]), root)
    parent(box("Parapet", (0, -4.95, 6.15), (16.0, 0.22, 0.7), mats["Trim"]), root)
    parent(box("Sign", (0, -5.15, 5.45), (6.4, 0.14, 0.9), mats["Accent"]), root)
    parent(box("Awning", (0, -5.7, 3.85), (4.6, 1.5, 0.1), mats["Accent"]), root)
    for i in range(6):
        parent(box("Stripe", (-1.9 + i * 0.76, -5.7, 3.78), (0.28, 1.48, 0.04), mats["Wall" if i % 2 == 0 else "Accent"], do_bevel=False), root)
    parent(box("ColumnL", (-1.7, -5.15, 2.3), (0.28, 0.28, 4.4), mats["Trim"]), root)
    parent(box("ColumnR", (1.7, -5.15, 2.3), (0.28, 0.28, 4.4), mats["Trim"]), root)
    parent(box("DoorGlass", (0, -4.95, 1.75), (2.2, 0.06, 2.9), mats["Glass"], do_bevel=False), root)
    parent(box("Step", (0, -5.6, 0.12), (3.2, 0.7, 0.2), mats["Stone"]), root)
    for x in (-5.4, 5.4):
        parent(box("ShopWin", (x, -4.95, 2.7), (2.8, 0.06, 2.4), mats["Glass"], do_bevel=False), root)
        parent(box("ShopFrame", (x, -4.88, 2.7), (3.1, 0.1, 2.7), mats["Trim"]), root)
        parent(box("Sill", (x, -5.05, 1.4), (3.2, 0.22, 0.1), mats["Wood"]), root)
    for x in (-3.4, 0.0, 3.4):
        parent(box("Shelf", (x, 1.6, 1.15), (2.5, 0.7, 2.1), mats["Wood"]), root)
        parent(box("Goods", (x, 1.6, 1.85), (2.1, 0.5, 0.28), mats["Accent"]), root)
        parent(box("Goods2", (x, 1.6, 2.35), (2.0, 0.46, 0.22), mats["Leaf"]), root)
    parent(box("Counter", (0, -1.2, 0.6), (4.2, 0.8, 1.15), mats["Wood"]), root)
    parent(box("Crate", (-6.2, -3.2, 0.42), (0.9, 0.8, 0.8), mats["Wood"]), root)
    parent(box("Crate2", (-6.2, -3.2, 1.15), (0.76, 0.68, 0.62), mats["Wood"]), root)
    parent(box("Produce", (-6.2, -3.2, 1.52), (0.6, 0.52, 0.16), mats["Leaf"]), root)
    parent(box("Floor", (0, 0, 0.04), (14.6, 8.8, 0.08), mats["Wood"], do_bevel=False), root)
    export("market.glb", root)


def build_fountain():
    reset()
    mats = palette()
    root = empty("Fountain")
    parent(cyl("Plaza", (0, 0, 0.06), 3.3, 0.12, mats["Stone"], verts=28), root)
    parent(cyl("Basin", (0, 0, 0.48), 2.45, 0.84, mats["Stone"], verts=28), root)
    parent(cyl("Rim", (0, 0, 0.92), 2.58, 0.12, mats["Trim"], verts=28), root)
    parent(cyl("Pool", (0, 0, 0.74), 2.15, 0.1, mats["Water"], verts=28), root)
    parent(cyl("Pedestal", (0, 0, 1.45), 0.46, 1.2, mats["Stone"]), root)
    parent(cyl("Bowl", (0, 0, 2.15), 0.95, 0.18, mats["Stone"], verts=20), root)
    parent(sphere("Drop", (0, 0, 2.85), 0.55, mats["Water"], (1.05, 0.95, 1.25), 16), root)
    parent(sphere("EyeL", (-0.16, -0.42, 2.95), 0.08, mats["Trim"], segments=10), root)
    parent(sphere("EyeR", (0.16, -0.42, 2.95), 0.08, mats["Trim"], segments=10), root)
    parent(box("Smile", (0, -0.5, 2.68), (0.28, 0.04, 0.05), mats["Trim"], do_bevel=False), root)
    parent(cyl("Spout", (0, 0, 3.55), 0.08, 0.5, mats["Metal"]), root)
    parent(sphere("Jet", (0, 0, 3.9), 0.12, mats["Water"], segments=10), root)
    export("fountain.glb", root)


def build_tree(kind="round"):
    reset()
    mats = palette()
    root = empty("Tree")
    if kind == "pine":
        parent(cyl("Trunk", (0, 0, 1.3), 0.2, 2.6, mats["Wood"], verts=8), root)
        parent(cone("TierA", (0, 0, 2.6), 1.55, 2.1, mats["LeafDark"], verts=10), root)
        parent(cone("TierB", (0.05, 0, 3.7), 1.2, 1.8, mats["Leaf"], verts=10), root)
        parent(cone("TierC", (-0.04, 0, 4.7), 0.8, 1.5, mats["LeafDark"], verts=10), root)
        export("tree_pine.glb", root)
        return
    parent(cyl("Trunk", (0, 0, 1.7), 0.26, 3.4, mats["Wood"], verts=10), root)
    parent(cyl("Root", (0, 0, 0.16), 0.42, 0.28, mats["Dirt"], verts=10), root)
    parent(sphere("CrownA", (0.1, 0, 4.0), 1.55, mats["Leaf"], (1.2, 1.05, 0.95), 12), root)
    parent(sphere("CrownB", (0.95, 0.28, 4.35), 0.95, mats["LeafDark"], segments=10), root)
    parent(sphere("CrownC", (-0.85, -0.4, 4.2), 0.9, mats["Leaf"], (1.05, 0.9, 1.15), 10), root)
    parent(sphere("CrownD", (0.1, 0.35, 5.05), 0.72, mats["LeafDark"], segments=10), root)
    parent(sphere("CrownE", (-0.2, -0.7, 3.7), 0.7, mats["Leaf"], segments=10), root)
    export("tree.glb" if kind == "round" else "tree_wide.glb", root)


def build_bush():
    reset()
    mats = palette()
    root = empty("Bush")
    parent(sphere("A", (0, 0, 0.45), 0.5, mats["Leaf"], (1.2, 1.0, 0.85), 10), root)
    parent(sphere("B", (0.32, 0.1, 0.4), 0.34, mats["LeafDark"], segments=8), root)
    parent(sphere("C", (-0.28, -0.12, 0.38), 0.3, mats["Leaf"], segments=8), root)
    parent(sphere("Bloom", (0.1, -0.2, 0.7), 0.08, mats["Accent"], segments=8), root)
    export("bush.glb", root)


def build_hedge():
    reset()
    mats = palette()
    root = empty("Hedge")
    parent(box("Body", (0, 0, 0.55), (3.4, 0.7, 1.1), mats["Leaf"]), root)
    parent(sphere("TopA", (-1.0, 0, 1.1), 0.38, mats["LeafDark"], segments=8), root)
    parent(sphere("TopB", (0.1, 0, 1.15), 0.4, mats["Leaf"], segments=8), root)
    parent(sphere("TopC", (1.05, 0, 1.08), 0.36, mats["LeafDark"], segments=8), root)
    export("hedge.glb", root)


def build_grass():
    reset()
    mats = palette()
    root = empty("Grass")
    for i, (x, y) in enumerate(((-0.12, 0.05), (0.1, -0.08), (0.02, 0.14), (-0.04, -0.12))):
        parent(cone("Blade", (x, y, 0.22), 0.05, 0.44, mats["Grass" if i % 2 == 0 else "Leaf"], verts=5), root)
    export("grass_tuft.glb", root)


def build_lamp():
    reset()
    mats = palette()
    root = empty("Lamp")
    parent(cyl("Base", (0, 0, 0.18), 0.28, 0.36, mats["Metal"], verts=12), root)
    parent(cyl("Pole", (0, 0, 2.4), 0.08, 4.5, mats["Trim"], verts=10), root)
    parent(box("Arm", (0.5, 0, 4.5), (1.05, 0.08, 0.08), mats["Trim"]), root)
    parent(cyl("Cage", (1.0, 0, 4.15), 0.22, 0.5, mats["Metal"], verts=10), root)
    parent(sphere("Glow", (1.0, 0, 4.15), 0.15, mats["Glow"], segments=10), root)
    parent(cone("Cap", (1.0, 0, 4.5), 0.28, 0.22, mats["Trim"], verts=10), root)
    parent(box("Finial", (0, 0, 4.75), (0.08, 0.08, 0.18), mats["Metal"]), root)
    export("lamp.glb", root)


def build_fence():
    reset()
    mats = palette()
    root = empty("Fence")
    for i in range(9):
        x = -2.2 + i * 0.55
        parent(box("Pick", (x, 0, 0.78), (0.1, 0.06, 1.45), mats["Wood"]), root)
        parent(cone("Tip", (x, 0, 1.58), 0.08, 0.18, mats["Wood"], verts=4), root)
    parent(box("Rail", (0, 0, 1.15), (4.6, 0.07, 0.08), mats["Wood"]), root)
    parent(box("RailLow", (0, 0, 0.4), (4.6, 0.07, 0.08), mats["Wood"]), root)
    parent(box("PostL", (-2.35, 0, 0.85), (0.14, 0.14, 1.7), mats["Trim"]), root)
    parent(box("PostR", (2.35, 0, 0.85), (0.14, 0.14, 1.7), mats["Trim"]), root)
    export("fence.glb", root)


def build_mailbox():
    reset()
    mats = palette()
    root = empty("Mailbox")
    parent(cyl("Post", (0, 0, 0.55), 0.06, 1.1, mats["Trim"], verts=8), root)
    parent(box("Box", (0, 0, 1.22), (0.62, 0.34, 0.32), mats["Metal"]), root)
    parent(cyl("Lid", (0, 0, 1.4), 0.18, 0.62, mats["Accent"], rot=(0, math.radians(90), 0), verts=10), root)
    parent(box("Flag", (0.28, 0, 1.42), (0.06, 0.03, 0.22), mats["Accent"]), root)
    export("mailbox.glb", root)


def build_car():
    reset()
    mats = palette()
    root = empty("Car")
    parent(box("Body", (0, 0, 0.62), (3.6, 1.55, 0.7), mats["Accent"]), root)
    parent(box("Cabin", (-0.2, 0, 1.2), (1.9, 1.4, 0.7), mats["Glass"]), root)
    parent(box("Roof", (-0.2, 0, 1.58), (2.05, 1.48, 0.1), mats["Trim"]), root)
    parent(box("Hood", (1.2, 0, 0.9), (1.15, 1.45, 0.22), mats["Accent"]), root)
    parent(box("Grille", (1.78, 0, 0.62), (0.08, 0.9, 0.4), mats["Metal"]), root)
    parent(box("BumperF", (1.9, 0, 0.38), (0.12, 1.6, 0.16), mats["Metal"]), root)
    parent(box("BumperR", (-1.9, 0, 0.38), (0.12, 1.6, 0.16), mats["Metal"]), root)
    parent(sphere("LampL", (1.82, -0.48, 0.68), 0.12, mats["Glow"], segments=10), root)
    parent(sphere("LampR", (1.82, 0.48, 0.68), 0.12, mats["Glow"], segments=10), root)
    parent(box("Plate", (-1.82, 0, 0.55), (0.04, 0.4, 0.16), mats["Wall"]), root)
    for x in (-1.15, 1.15):
        for y in (-0.78, 0.78):
            parent(cyl("Wheel", (x, y, 0.34), 0.34, 0.2, mats["Trim"], rot=(math.radians(90), 0, 0), verts=14), root)
            parent(cyl("Hub", (x, y, 0.34), 0.13, 0.22, mats["Metal"], rot=(math.radians(90), 0, 0), verts=10), root)
            parent(cyl("Whitewall", (x, y, 0.34), 0.24, 0.21, mats["Wall"], rot=(math.radians(90), 0, 0), verts=12), root)
    export("car.glb", root)


def build_pole():
    reset()
    mats = palette()
    root = empty("Pole")
    parent(cyl("Shaft", (0, 0, 4.3), 0.14, 8.6, mats["Wood"], verts=10), root)
    parent(box("Cross", (0, 0, 7.7), (2.6, 0.12, 0.12), mats["Wood"]), root)
    parent(box("Cross2", (0, 0, 7.0), (2.0, 0.1, 0.1), mats["Wood"]), root)
    parent(box("Brace", (0.4, 0, 7.35), (0.08, 0.08, 0.8), mats["Wood"], rot=(0, math.radians(28), 0)), root)
    for x in (-1.15, 0.0, 1.15):
        parent(cyl("Insulator", (x, 0, 7.92), 0.07, 0.18, mats["Glow"], verts=8), root)
    export("pole.glb", root)


def build_bench():
    reset()
    mats = palette()
    root = empty("Bench")
    parent(box("Seat", (0, 0, 0.48), (1.8, 0.55, 0.08), mats["Wood"]), root)
    parent(box("Back", (0, 0.24, 0.86), (1.8, 0.08, 0.5), mats["Wood"]), root)
    parent(box("ArmL", (-0.9, 0, 0.68), (0.08, 0.5, 0.08), mats["Trim"]), root)
    parent(box("ArmR", (0.9, 0, 0.68), (0.08, 0.5, 0.08), mats["Trim"]), root)
    for x in (-0.75, 0.75):
        parent(box("Leg", (x, 0, 0.24), (0.08, 0.48, 0.46), mats["Trim"]), root)
    export("bench.glb", root)


def build_hydrant():
    reset()
    mats = palette()
    root = empty("Hydrant")
    parent(cyl("Body", (0, 0, 0.42), 0.16, 0.7, mats["Accent"], verts=12), root)
    parent(cyl("Cap", (0, 0, 0.82), 0.18, 0.12, mats["Accent"], verts=12), root)
    parent(sphere("Dome", (0, 0, 0.94), 0.14, mats["Accent"], segments=10), root)
    parent(cyl("SideL", (-0.2, 0, 0.48), 0.07, 0.16, mats["Metal"], rot=(0, math.radians(90), 0), verts=8), root)
    parent(cyl("SideR", (0.2, 0, 0.48), 0.07, 0.16, mats["Metal"], rot=(0, math.radians(90), 0), verts=8), root)
    parent(cyl("Foot", (0, 0, 0.08), 0.2, 0.12, mats["Metal"], verts=10), root)
    export("hydrant.glb", root)


def build_crate():
    reset()
    mats = palette()
    root = empty("Crate")
    parent(box("Box", (0, 0, 0.4), (0.8, 0.8, 0.8), mats["Wood"]), root)
    parent(box("Band", (0, 0, 0.4), (0.84, 0.1, 0.1), mats["Trim"]), root)
    export("crate.glb", root)


def build_barrel():
    reset()
    mats = palette()
    root = empty("Barrel")
    parent(cyl("Body", (0, 0, 0.5), 0.34, 1.0, mats["Wood"], verts=12), root)
    parent(cyl("HoopA", (0, 0, 0.22), 0.36, 0.06, mats["Metal"], verts=12), root)
    parent(cyl("HoopB", (0, 0, 0.78), 0.36, 0.06, mats["Metal"], verts=12), root)
    export("barrel.glb", root)


def build_planter():
    reset()
    mats = palette()
    root = empty("Planter")
    parent(box("Box", (0, 0, 0.28), (1.3, 0.55, 0.55), mats["Stone"]), root)
    parent(box("Soil", (0, 0, 0.5), (1.15, 0.42, 0.1), mats["Dirt"]), root)
    parent(sphere("Bush", (0, 0, 0.78), 0.32, mats["Leaf"], (1.4, 0.8, 0.8), 10), root)
    parent(sphere("Bloom", (0.2, 0, 0.95), 0.08, mats["Accent"], segments=8), root)
    export("planter.glb", root)


def build_trash():
    reset()
    mats = palette()
    root = empty("Trash")
    parent(cyl("Can", (0, 0, 0.48), 0.28, 0.9, mats["Metal"], verts=12), root)
    parent(cyl("Lid", (0, 0, 0.96), 0.3, 0.08, mats["Trim"], verts=12), root)
    export("trash.glb", root)


def build_newsbox():
    reset()
    mats = palette()
    root = empty("News")
    parent(box("Body", (0, 0, 0.7), (0.5, 0.42, 1.15), mats["Accent"]), root)
    parent(box("Window", (0, -0.2, 0.95), (0.36, 0.04, 0.4), mats["Glass"], do_bevel=False), root)
    parent(box("Leg", (0, 0, 0.12), (0.36, 0.3, 0.2), mats["Metal"]), root)
    export("newsbox.glb", root)


def build_sky_house():
    reset()
    mats = palette()
    root = empty("SkyHouse")
    parent(box("Body", (0, 0, 3.2), (7.0, 5.4, 6.2), mats["Wall"]), root)
    gable_roof(root, mats, 7.0, 5.4, 6.3, 1.8, "Roof")
    parent(box("WinA", (-1.6, -2.75, 3.4), (1.0, 0.08, 1.3), mats["Glass"], do_bevel=False), root)
    parent(box("WinB", (1.6, -2.75, 3.4), (1.0, 0.08, 1.3), mats["Glass"], do_bevel=False), root)
    parent(box("Door", (0, -2.75, 1.3), (1.0, 0.08, 2.2), mats["Trim"]), root)
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH" and obj.name.startswith("Gable"):
            obj.data.materials[0] = mats["Wall"]
    export("sky_house.glb", root)


def build_arch():
    reset()
    mats = palette()
    root = empty("Arch")
    parent(box("PostL", (-2.4, 0, 2.3), (0.45, 0.45, 4.6), mats["Stone"]), root)
    parent(box("PostR", (2.4, 0, 2.3), (0.45, 0.45, 4.6), mats["Stone"]), root)
    parent(box("Beam", (0, 0, 4.7), (5.4, 0.5, 0.4), mats["Wood"]), root)
    parent(box("Cap", (0, 0, 5.05), (5.8, 0.6, 0.18), mats["Trim"]), root)
    parent(box("LampL", (-2.4, 0, 4.85), (0.28, 0.28, 0.28), mats["Glow"]), root)
    parent(box("LampR", (2.4, 0, 4.85), (0.28, 0.28, 0.28), mats["Glow"]), root)
    export("arch.glb", root)


def main():
    for variant in range(3):
        build_house(variant)
    build_shop()
    build_church()
    build_market()
    build_fountain()
    build_tree("round")
    build_tree("pine")
    build_bush()
    build_hedge()
    build_grass()
    build_lamp()
    build_fence()
    build_mailbox()
    build_car()
    build_pole()
    build_bench()
    build_hydrant()
    build_crate()
    build_barrel()
    build_planter()
    build_trash()
    build_newsbox()
    build_sky_house()
    build_arch()


if __name__ == "__main__":
    main()

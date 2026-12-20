"""Build stylised OFFSCRIPT models in Blender and export GLB files."""

import math
import os

import bpy

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models")
os.makedirs(OUT, exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.82
    material.name = name
    return material


def link(obj, material):
    if obj.data.materials:
        obj.data.materials[0] = material
    else:
        obj.data.materials.append(material)
    return obj


def unwrap(obj):
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def bevel(obj, width=0.02):
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = 2
    mod.limit_method = "ANGLE"
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def cube(name, loc, scale, material, rot=(0, 0, 0), do_bevel=True):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    link(obj, material)
    if do_bevel:
        bevel(obj, 0.018)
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


def sphere(name, loc, radius, material, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    link(obj, material)
    unwrap(obj)
    bpy.ops.object.shade_smooth()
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


def export(name):
    path = os.path.abspath(os.path.join(OUT, name))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
    print("WROTE", path)


def palette():
    return {
        "wall": mat("Wall", (0.78, 0.74, 0.66)),
        "roof": mat("Roof", (0.16, 0.15, 0.14)),
        "trim": mat("Trim", (0.07, 0.07, 0.07)),
        "wood": mat("Wood", (0.38, 0.28, 0.18)),
        "glass": mat("Glass", (0.42, 0.44, 0.46)),
        "metal": mat("Metal", (0.18, 0.18, 0.17)),
        "glow": mat("Glow", (0.92, 0.88, 0.74)),
        "leaf": mat("Leaf", (0.28, 0.28, 0.26)),
        "accent": mat("Accent", (0.48, 0.14, 0.12)),
        "suit": mat("Suit", (0.1, 0.1, 0.11)),
        "skin": mat("Skin", (0.86, 0.82, 0.74)),
    }


def window(root, mats, x, y, z, facing="front"):
    # Frame, glass, sill, and a pair of shutters.
    if facing == "front":
        parent(cube("Frame", (x, y, z), (0.62, 0.06, 0.78), mats["trim"]), root)
        parent(cube("Glass", (x, y - 0.02, z), (0.46, 0.03, 0.58), mats["glass"], do_bevel=False), root)
        parent(cube("MullionV", (x, y - 0.04, z), (0.03, 0.02, 0.58), mats["trim"], do_bevel=False), root)
        parent(cube("MullionH", (x, y - 0.04, z), (0.46, 0.02, 0.03), mats["trim"], do_bevel=False), root)
        parent(cube("Sill", (x, y - 0.08, z - 0.72), (0.72, 0.1, 0.05), mats["wood"]), root)
        parent(cube("ShutterL", (x - 0.78, y - 0.02, z), (0.16, 0.04, 0.74), mats["wood"]), root)
        parent(cube("ShutterR", (x + 0.78, y - 0.02, z), (0.16, 0.04, 0.74), mats["wood"]), root)
    else:
        parent(cube("FrameS", (x, y, z), (0.06, 0.62, 0.78), mats["trim"]), root)
        parent(cube("GlassS", (x, y, z), (0.03, 0.46, 0.58), mats["glass"], do_bevel=False), root)


def build_house(variant=0):
    reset()
    mats = palette()
    root = empty("House")
    width = 4.3 + variant * 0.25
    depth = 3.5
    height = 2.35 + (0.35 if variant == 2 else 0.0)
    parent(cube("Body", (0, 0, height), (width, depth, height), mats["wall"]), root)
    parent(cube("Foundation", (0, 0, 0.18), (width + 0.12, depth + 0.12, 0.18), mats["trim"]), root)
    parent(cube("CornerFL", (-width, -depth, height), (0.08, 0.08, height), mats["trim"]), root)
    parent(cube("CornerFR", (width, -depth, height), (0.08, 0.08, height), mats["trim"]), root)
    parent(cube("CornerBL", (-width, depth, height), (0.08, 0.08, height), mats["trim"]), root)
    parent(cube("CornerBR", (width, depth, height), (0.08, 0.08, height), mats["trim"]), root)
    parent(cube("Belt", (0, -depth - 0.02, height), (width + 0.04, 0.05, 0.06), mats["wood"]), root)
    # Slightly crooked gable.
    tilt = 30 + variant * 2
    parent(cube("RoofL", (-width * 0.28, 0, height * 2 + 0.35), (width * 0.62, depth + 0.45, 0.16), mats["roof"], rot=(0, math.radians(tilt), 0)), root)
    parent(cube("RoofR", (width * 0.28, 0, height * 2 + 0.32), (width * 0.62, depth + 0.45, 0.16), mats["roof"], rot=(0, math.radians(-tilt - 2), 0)), root)
    parent(cube("Ridge", (0, 0, height * 2 + 1.05), (0.12, depth + 0.5, 0.08), mats["trim"]), root)
    parent(cube("EaveF", (0, -depth - 0.15, height * 2 - 0.15), (width + 0.35, 0.18, 0.08), mats["wood"]), root)
    parent(cube("Gutter", (0, -depth - 0.28, height * 2 - 0.28), (width + 0.4, 0.06, 0.06), mats["metal"], do_bevel=False), root)
    # Porch
    parent(cube("PorchDeck", (0, -depth - 1.15, 0.16), (2.4, 1.15, 0.16), mats["wood"]), root)
    parent(cube("Step", (0, -depth - 2.35, 0.08), (1.15, 0.38, 0.08), mats["wood"]), root)
    parent(cube("PorchRoof", (0, -depth - 1.05, 2.55), (2.55, 1.2, 0.08), mats["roof"]), root)
    for x in (-1.85, 1.85):
        parent(cyl("PorchPost", (x, -depth - 1.9, 1.3), 0.09, 2.3, mats["trim"]), root)
    parent(cube("RailL", (-1.85, -depth - 1.15, 0.72), (0.05, 1.05, 0.05), mats["wood"]), root)
    parent(cube("RailR", (1.85, -depth - 1.15, 0.72), (0.05, 1.05, 0.05), mats["wood"]), root)
    parent(cube("RailF", (0, -depth - 2.15, 0.72), (1.85, 0.05, 0.05), mats["wood"]), root)
    parent(cube("FlowerL", (-2.15, -depth - 0.28, 1.55), (0.42, 0.16, 0.12), mats["wood"]), root)
    parent(cube("BloomL", (-2.15, -depth - 0.28, 1.72), (0.34, 0.1, 0.08), mats["accent"]), root)
    parent(cube("FlowerR", (2.15, -depth - 0.28, 1.55), (0.42, 0.16, 0.12), mats["wood"]), root)
    parent(cube("BloomR", (2.15, -depth - 0.28, 1.72), (0.34, 0.1, 0.08), mats["leaf"]), root)
    if variant == 2:
        window(root, mats, -1.4, -depth - 0.02, 3.55)
        window(root, mats, 1.4, -depth - 0.02, 3.55)
    parent(cube("DoorFrame", (0, -depth - 0.02, 1.2), (0.78, 0.08, 1.25), mats["wood"]), root)
    parent(cube("Door", (0, -depth - 0.06, 1.15), (0.58, 0.05, 1.08), mats["trim"]), root)
    parent(sphere("Knob", (0.38, -depth - 0.12, 1.1), 0.05, mats["metal"]), root)
    window(root, mats, -2.15, -depth - 0.02, 2.45)
    window(root, mats, 2.15, -depth - 0.02, 2.45)
    window(root, mats, -width - 0.02, -0.8, 2.4, facing="side")
    window(root, mats, width + 0.02, 0.6, 2.4, facing="side")
    parent(cube("Chimney", (width * 0.55, 0.7, height * 2 + 1.15), (0.38, 0.38, 1.15), mats["roof"]), root)
    parent(cube("ChimneyCap", (width * 0.55, 0.7, height * 2 + 2.3), (0.48, 0.48, 0.08), mats["trim"]), root)
    if variant == 1:
        parent(cube("Dormer", (0, -depth + 0.2, height * 2 + 0.55), (0.7, 0.55, 0.55), mats["wall"]), root)
        window(root, mats, 0, -depth - 0.4, height * 2 + 0.55)
    export("house_%d.glb" % variant)


def build_church():
    reset()
    mats = palette()
    root = empty("Church")
    parent(cube("Nave", (0, 0.4, 4.3), (5.8, 5.2, 4.3), mats["wall"]), root)
    parent(cube("RoofL", (-1.7, 0.4, 9.0), (3.6, 5.6, 0.16), mats["roof"], rot=(0, math.radians(34), 0)), root)
    parent(cube("RoofR", (1.7, 0.4, 9.0), (3.6, 5.6, 0.16), mats["roof"], rot=(0, math.radians(-34), 0)), root)
    parent(cube("Tower", (0, -4.4, 7.2), (1.7, 1.7, 7.2), mats["wall"]), root)
    parent(cube("Belfry", (0, -4.4, 13.6), (1.9, 1.9, 0.7), mats["trim"]), root)
    parent(cube("Steeple", (0, -4.4, 15.3), (0.22, 0.22, 1.5), mats["trim"]), root)
    parent(cube("CrossV", (0, -4.4, 16.7), (0.08, 0.08, 0.75), mats["trim"]), root)
    parent(cube("CrossH", (0, -4.4, 16.85), (0.55, 0.08, 0.08), mats["trim"]), root)
    parent(cube("Door", (0, -6.15, 1.55), (0.9, 0.08, 1.5), mats["wood"]), root)
    parent(cube("DoorArch", (0, -6.12, 3.15), (1.15, 0.1, 0.28), mats["trim"]), root)
    for z in (4.2, 6.6, 9.2):
        parent(cube("TowerWin", (0, -6.15, z), (0.38, 0.05, 0.7), mats["glass"], do_bevel=False), root)
    for x in (-3.2, 3.2):
        parent(cube("NaveWin", (x, -4.85, 4.4), (0.45, 0.05, 1.3), mats["glass"], do_bevel=False), root)
        parent(cube("NaveFrame", (x, -4.8, 4.4), (0.62, 0.06, 1.5), mats["trim"]), root)
    parent(cube("Steps", (0, -6.7, 0.18), (2.0, 0.7, 0.18), mats["wood"]), root)
    parent(cyl("Clock", (0, -6.2, 11.4), 0.55, 0.08, mats["glow"], rot=(math.radians(90), 0, 0), verts=20), root)
    parent(cube("ButtressL", (-5.4, -1.2, 2.2), (0.35, 0.7, 2.2), mats["wall"]), root)
    parent(cube("ButtressR", (5.4, -1.2, 2.2), (0.35, 0.7, 2.2), mats["wall"]), root)
    parent(cube("Rose", (0, -4.9, 6.4), (0.7, 0.06, 0.7), mats["glass"], do_bevel=False), root)
    parent(cube("RoseFrame", (0, -4.84, 6.4), (0.86, 0.05, 0.86), mats["trim"]), root)
    export("church.glb")


def build_market():
    reset()
    mats = palette()
    root = empty("Market")
    parent(cube("Back", (0, 4.7, 2.7), (7.6, 0.18, 2.7), mats["wall"]), root)
    parent(cube("Left", (-7.5, 0, 2.7), (0.18, 4.7, 2.7), mats["wall"]), root)
    parent(cube("Right", (7.5, 0, 2.7), (0.18, 4.7, 2.7), mats["wall"]), root)
    parent(cube("FrontL", (-4.5, -4.7, 2.7), (3.1, 0.18, 2.7), mats["wall"]), root)
    parent(cube("FrontR", (4.5, -4.7, 2.7), (3.1, 0.18, 2.7), mats["wall"]), root)
    parent(cube("Lintel", (0, -4.7, 4.35), (1.7, 0.22, 0.7), mats["wall"]), root)
    parent(cube("Roof", (0, 0, 5.5), (8.0, 5.1, 0.18), mats["roof"]), root)
    parent(cube("Parapet", (0, -4.85, 5.85), (8.0, 0.12, 0.35), mats["trim"]), root)
    parent(cube("Sign", (0, -5.05, 5.15), (3.4, 0.08, 0.5), mats["accent"]), root)
    parent(cube("Awning", (0, -5.5, 3.7), (2.2, 0.8, 0.06), mats["accent"]), root)
    parent(cube("ColumnL", (-1.7, -5.05, 2.2), (0.16, 0.16, 2.2), mats["trim"]), root)
    parent(cube("ColumnR", (1.7, -5.05, 2.2), (0.16, 0.16, 2.2), mats["trim"]), root)
    parent(cube("DoorGlass", (0, -4.92, 1.7), (1.15, 0.04, 1.45), mats["glass"], do_bevel=False), root)
    parent(cube("Step", (0, -5.5, 0.12), (1.8, 0.45, 0.12), mats["wood"]), root)
    parent(cube("Crate", (-6.2, -3.2, 0.4), (0.45, 0.4, 0.4), mats["wood"]), root)
    parent(cube("Crate2", (-6.2, -3.2, 1.15), (0.38, 0.34, 0.32), mats["wood"]), root)
    for x in (-5.4, 5.4):
        parent(cube("ShopWin", (x, -4.92, 2.6), (1.5, 0.04, 1.3), mats["glass"], do_bevel=False), root)
        parent(cube("ShopFrame", (x, -4.86, 2.6), (1.7, 0.06, 1.5), mats["trim"]), root)
    for x in (-3.4, 0.0, 3.4):
        parent(cube("Shelf", (x, 1.6, 1.1), (1.35, 0.38, 1.1), mats["wood"]), root)
        parent(cube("Goods", (x, 1.6, 1.7), (1.1, 0.28, 0.18), mats["accent"]), root)
    parent(cube("Counter", (0, -1.2, 0.55), (2.2, 0.4, 0.55), mats["wood"]), root)
    export("market.glb")


def build_lamp():
    reset()
    mats = palette()
    root = empty("Lamp")
    parent(cyl("Base", (0, 0, 0.16), 0.22, 0.32, mats["metal"]), root)
    parent(cyl("Pole", (0, 0, 2.3), 0.07, 4.3, mats["trim"]), root)
    parent(cube("Arm", (0.42, 0, 4.35), (0.48, 0.05, 0.05), mats["trim"]), root)
    parent(cyl("Cage", (0.85, 0, 4.05), 0.2, 0.42, mats["metal"], verts=10), root)
    parent(sphere("Glow", (0.85, 0, 4.05), 0.14, mats["glow"]), root)
    parent(cube("Cap", (0.85, 0, 4.32), (0.24, 0.24, 0.05), mats["trim"]), root)
    export("lamp.glb")


def build_tree():
    reset()
    mats = palette()
    root = empty("Tree")
    parent(cyl("Trunk", (0, 0, 1.6), 0.22, 3.2, mats["wood"], verts=10), root)
    parent(sphere("CrownA", (0.1, 0, 3.8), 1.35, mats["leaf"], (1.15, 1.0, 0.9)), root)
    parent(sphere("CrownB", (0.85, 0.25, 4.15), 0.85, mats["leaf"]), root)
    parent(sphere("CrownC", (-0.7, -0.35, 4.05), 0.8, mats["leaf"], (1.0, 0.9, 1.1)), root)
    parent(sphere("CrownD", (0.15, 0.4, 4.7), 0.62, mats["leaf"]), root)
    export("tree.glb")


def build_fountain():
    reset()
    mats = palette()
    root = empty("Fountain")
    parent(cyl("Basin", (0, 0, 0.42), 2.45, 0.84, mats["wall"], verts=28), root)
    parent(cyl("Rim", (0, 0, 0.86), 2.55, 0.1, mats["trim"], verts=28), root)
    parent(cyl("Pool", (0, 0, 0.7), 2.05, 0.08, mats["glass"], verts=28), root)
    parent(cyl("Pedestal", (0, 0, 1.35), 0.42, 1.15, mats["wall"]), root)
    parent(cyl("Bowl", (0, 0, 2.05), 0.85, 0.16, mats["wall"], verts=20), root)
    parent(sphere("Head", (0, 0, 2.55), 0.48, mats["wall"], (1.05, 0.9, 1.1)), root)
    parent(sphere("Snout", (0, -0.42, 2.42), 0.16, mats["wall"], (1.3, 1.0, 0.7)), root)
    parent(cyl("Spout", (0, 0, 3.15), 0.08, 0.45, mats["metal"]), root)
    export("fountain.glb")


def build_fence():
    reset()
    mats = palette()
    root = empty("Fence")
    for i in range(8):
        x = -2.1 + i * 0.6
        parent(cube("Pick", (x, 0, 0.72), (0.055, 0.035, 0.72), mats["wood"]), root)
        parent(cube("Tip", (x, 0, 1.48), (0.055, 0.035, 0.08), mats["wood"], rot=(0, 0, math.radians(45))), root)
    parent(cube("Rail", (0, 0, 1.12), (2.25, 0.04, 0.05), mats["wood"]), root)
    parent(cube("RailLow", (0, 0, 0.38), (2.25, 0.04, 0.05), mats["wood"]), root)
    parent(cube("PostL", (-2.25, 0, 0.8), (0.08, 0.08, 0.8), mats["trim"]), root)
    parent(cube("PostR", (2.25, 0, 0.8), (0.08, 0.08, 0.8), mats["trim"]), root)
    export("fence.glb")


def build_mailbox():
    reset()
    mats = palette()
    root = empty("Mailbox")
    parent(cyl("Post", (0, 0, 0.55), 0.05, 1.1, mats["trim"]), root)
    parent(cube("Box", (0, 0, 1.22), (0.32, 0.18, 0.16), mats["metal"]), root)
    parent(cube("Flag", (0.28, 0, 1.38), (0.04, 0.02, 0.12), mats["accent"]), root)
    export("mailbox.glb")


def build_car():
    reset()
    mats = palette()
    root = empty("Car")
    parent(cube("Body", (0, 0, 0.58), (1.85, 0.78, 0.36), mats["trim"]), root)
    parent(cube("Cabin", (-0.15, 0, 1.12), (0.95, 0.7, 0.34), mats["glass"]), root)
    parent(cube("Hood", (1.15, 0, 0.82), (0.55, 0.72, 0.12), mats["trim"]), root)
    parent(cube("BumperF", (1.9, 0, 0.38), (0.08, 0.8, 0.1), mats["metal"]), root)
    parent(cube("BumperR", (-1.9, 0, 0.38), (0.08, 0.8, 0.1), mats["metal"]), root)
    parent(sphere("LampL", (1.85, -0.45, 0.62), 0.1, mats["glow"]), root)
    parent(sphere("LampR", (1.85, 0.45, 0.62), 0.1, mats["glow"]), root)
    for x in (-1.15, 1.15):
        for y in (-0.78, 0.78):
            parent(cyl("Wheel", (x, y, 0.34), 0.34, 0.18, mats["trim"], rot=(math.radians(90), 0, 0), verts=14), root)
            parent(cyl("Hub", (x, y, 0.34), 0.12, 0.2, mats["metal"], rot=(math.radians(90), 0, 0), verts=10), root)
    export("car.glb")


def build_pole():
    reset()
    mats = palette()
    root = empty("Pole")
    parent(cyl("Shaft", (0, 0, 4.2), 0.12, 8.4, mats["wood"], verts=10), root)
    parent(cube("Cross", (0, 0, 7.6), (1.3, 0.08, 0.08), mats["wood"]), root)
    parent(cube("Cross2", (0, 0, 6.9), (1.0, 0.07, 0.07), mats["wood"]), root)
    for x in (-1.1, 0.0, 1.1):
        parent(cyl("Insulator", (x, 0, 7.78), 0.06, 0.16, mats["glow"], verts=8), root)
    export("pole.glb")


def build_bench():
    reset()
    mats = palette()
    root = empty("Bench")
    parent(cube("Seat", (0, 0, 0.48), (0.9, 0.32, 0.05), mats["wood"]), root)
    parent(cube("Back", (0, 0.28, 0.78), (0.9, 0.04, 0.28), mats["wood"]), root)
    for x in (-0.7, 0.7):
        parent(cube("Leg", (x, 0, 0.24), (0.05, 0.28, 0.24), mats["trim"]), root)
    export("bench.glb")


def hero_colors(hero):
    mats = palette()
    return mats


def build_hero(hero):
    reset()
    mats = palette()
    root = empty(hero)
    # Shared rubber-hose skeleton. Proportions change by hero.
    bulk = 1.0
    height = 1.0
    head_r = 0.38
    if hero == "Brute":
        bulk = 1.45
        head_r = 0.32
    elif hero == "Boiler":
        bulk = 1.3
    elif hero == "Hush":
        height = 1.18
        bulk = 0.82
    elif hero == "Smudge":
        height = 0.86
        bulk = 1.1
    elif hero == "Static":
        height = 1.08
    torso_z = 1.18 * height
    torso = sphere("Torso", (0, 0, torso_z), 0.4 * bulk, mats["suit"], (1.05, 0.78, 1.28))
    parent(torso, root)
    parent(cube("LapelL", (-0.12 * bulk, -0.28 * bulk, torso_z + 0.12), (0.08, 0.04, 0.28), mats["trim"]), root)
    parent(cube("LapelR", (0.12 * bulk, -0.28 * bulk, torso_z + 0.12), (0.08, 0.04, 0.28), mats["trim"]), root)
    parent(cube("Tie", (0, -0.32 * bulk, torso_z - 0.02), (0.045, 0.03, 0.28), mats["accent"]), root)
    head_z = 1.92 * height
    head = sphere("Head", (0, 0, head_z), head_r, mats["skin"], (1.08, 0.96, 1.02))
    parent(head, root)
    parent(sphere("Snout", (0, -head_r * 0.85, head_z - 0.08), 0.14, mats["skin"], (1.4, 1.05, 0.72)), root)
    eye_y = -head_r * 0.78
    parent(sphere("EyeL", (-0.13, eye_y, head_z + 0.06), 0.075, mats["trim"], (1.0, 0.5, 1.2)), root)
    parent(sphere("EyeR", (0.13, eye_y, head_z + 0.06), 0.075, mats["trim"], (1.0, 0.5, 1.2)), root)
    parent(sphere("PupilL", (-0.13, eye_y - 0.04, head_z + 0.06), 0.032, mats["skin"]), root)
    parent(sphere("PupilR", (0.13, eye_y - 0.04, head_z + 0.06), 0.032, mats["skin"]), root)
    parent(cube("BrowL", (-0.14, eye_y, head_z + 0.16), (0.11, 0.03, 0.025), mats["trim"], rot=(0, 0, math.radians(14))), root)
    parent(cube("BrowR", (0.14, eye_y, head_z + 0.16), (0.11, 0.03, 0.025), mats["trim"], rot=(0, 0, math.radians(-14))), root)
    parent(cube("Grin", (0, eye_y - 0.02, head_z - 0.16), (0.14, 0.02, 0.03), mats["trim"]), root)

    if hero == "Racket":
        parent(cyl("HatBrim", (0, 0, head_z + 0.28), 0.5, 0.045, mats["trim"], verts=20), root)
        parent(cyl("HatCrown", (0, 0, head_z + 0.46), 0.28, 0.3, mats["trim"], verts=18), root)
        parent(cyl("HatBand", (0, 0, head_z + 0.32), 0.295, 0.05, mats["accent"], verts=18), root)
    elif hero == "Brute":
        parent(cube("ShoulderL", (-0.55, 0, torso_z + 0.28), (0.28, 0.28, 0.16), mats["suit"]), root)
        parent(cube("ShoulderR", (0.55, 0, torso_z + 0.28), (0.28, 0.28, 0.16), mats["suit"]), root)
        parent(cube("Cap", (0, 0, head_z + 0.28), (0.28, 0.3, 0.08), mats["trim"]), root)
    elif hero == "Boiler":
        parent(cyl("Tank", (0, 0.15, torso_z), 0.42, 0.9, mats["metal"], verts=14), root)
        parent(cyl("Stack", (0, 0.15, torso_z + 0.7), 0.1, 0.45, mats["metal"]), root)
    elif hero == "Smudge":
        parent(sphere("Blot", (0.2, 0.1, torso_z), 0.28, mats["trim"]), root)
    elif hero == "Hush":
        parent(cube("Coat", (0, 0.05, torso_z - 0.15), (0.42, 0.28, 0.7), mats["suit"]), root)
        parent(cyl("Hood", (0, 0, head_z + 0.05), 0.42, 0.2, mats["trim"], verts=14), root)
    elif hero == "Jinx":
        parent(sphere("Hair", (0, 0.05, head_z + 0.28), 0.28, mats["trim"], (1.2, 1.0, 0.7)), root)
        parent(cube("Scarf", (0, -0.2, torso_z + 0.3), (0.22, 0.08, 0.08), mats["accent"]), root)
    elif hero == "Patch":
        parent(cube("Apron", (0, -0.28, torso_z - 0.1), (0.28, 0.04, 0.42), mats["skin"]), root)
        parent(cube("CrossV", (0, -0.34, torso_z), (0.04, 0.02, 0.12), mats["accent"]), root)
        parent(cube("CrossH", (0, -0.34, torso_z), (0.12, 0.02, 0.04), mats["accent"]), root)
    elif hero == "Hex":
        parent(cyl("WitchBrim", (0, 0, head_z + 0.26), 0.55, 0.04, mats["trim"], verts=18), root)
        parent(cyl("WitchCrown", (0, 0, head_z + 0.62), 0.16, 0.7, mats["trim"], verts=12), root)
    elif hero == "Static":
        parent(cyl("Antenna", (0.16, 0, head_z + 0.45), 0.025, 0.55, mats["metal"]), root)
        parent(sphere("AntennaTip", (0.16, 0, head_z + 0.75), 0.06, mats["glow"]), root)
        parent(cube("Visor", (0, eye_y - 0.02, head_z + 0.06), (0.28, 0.04, 0.08), mats["glass"]), root)
        parent(cube("Radio", (0, 0.32, torso_z), (0.22, 0.12, 0.28), mats["metal"]), root)
        parent(cyl("Dial", (0, 0.46, torso_z + 0.08), 0.05, 0.03, mats["glow"], rot=(math.radians(90), 0, 0), verts=10), root)
    if hero == "Brute":
        parent(cube("SuspenderL", (-0.16, -0.3, torso_z), (0.04, 0.03, 0.42), mats["trim"]), root)
        parent(cube("SuspenderR", (0.16, -0.3, torso_z), (0.04, 0.03, 0.42), mats["trim"]), root)
    if hero == "Boiler":
        parent(cyl("Pipe", (0.28, 0.05, torso_z + 0.15), 0.05, 0.7, mats["metal"], rot=(0, 0, math.radians(18))), root)
        parent(sphere("Gauge", (0.22, -0.28, torso_z + 0.2), 0.08, mats["glow"]), root)
    if hero == "Hush":
        parent(cube("CoatTail", (0, 0.18, torso_z - 0.55), (0.34, 0.08, 0.38), mats["suit"]), root)
    if hero == "Racket":
        parent(cube("CoatTail", (0, 0.22, torso_z - 0.42), (0.28, 0.06, 0.32), mats["suit"]), root)

    glove = 0.16 if hero == "Racket" else 0.13
    for side, name in ((-1, "ArmL"), (1, "ArmR")):
        arm = empty(name, (side * 0.46 * bulk, 0, torso_z + 0.18))
        arm.parent = root
        upper = cyl("Upper", (0, 0, -0.22), 0.09 * bulk, 0.42, mats["suit"])
        upper.parent = arm
        hand = sphere("Hand", (0, -0.02, -0.5), glove, mats["skin"] if hero != "Racket" else mats["skin"], (1.15, 0.9, 0.85))
        hand.parent = arm
        if hero == "Racket":
            cuff = cyl("Cuff", (0, 0, -0.4), 0.1, 0.06, mats["skin"])
            cuff.parent = arm
    for side, name in ((-1, "LegL"), (1, "LegR")):
        leg = empty(name, (side * 0.18 * bulk, 0, 0.78 * height))
        leg.parent = root
        limb = cyl("Limb", (0, 0, -0.28), 0.11 * bulk, 0.55, mats["suit"])
        limb.parent = leg
        shoe = sphere("Shoe", (0, -0.1, -0.62), 0.14, mats["trim"], (1.05, 1.55, 0.55))
        shoe.parent = leg
    export("%s.glb" % hero.lower())


def build_gun(name, kind):
    reset()
    mats = palette()
    root = empty(name)
    if kind == "tommy":
        parent(cube("Receiver", (0, 0.02, 0), (0.045, 0.26, 0.07), mats["metal"]), root)
        parent(cyl("Barrel", (0, -0.42, 0.015), 0.022, 0.42, mats["metal"], rot=(math.radians(90), 0, 0), verts=12), root)
        parent(cyl("Jacket", (0, -0.28, 0.015), 0.038, 0.22, mats["metal"], rot=(math.radians(90), 0, 0), verts=12), root)
        for i in range(5):
            parent(cyl("Fin", (0, -0.18 - i * 0.035, 0.015), 0.046, 0.012, mats["trim"], rot=(math.radians(90), 0, 0), verts=12), root)
        parent(cyl("Drum", (0, -0.02, -0.12), 0.11, 0.08, mats["metal"], rot=(0, math.radians(90), 0), verts=20), root)
        parent(cube("Grip", (0, 0.14, -0.13), (0.028, 0.045, 0.13), mats["wood"], rot=(math.radians(16), 0, 0)), root)
        parent(cube("Stock", (0, 0.34, -0.01), (0.032, 0.18, 0.055), mats["wood"]), root)
        parent(cube("Sight", (0, -0.2, 0.09), (0.01, 0.03, 0.035), mats["trim"]), root)
        parent(cube("Trigger", (0, 0.08, -0.08), (0.012, 0.02, 0.04), mats["trim"]), root)
        parent(cube("Guard", (0, 0.08, -0.12), (0.016, 0.05, 0.012), mats["metal"]), root)
    elif kind == "scatter":
        parent(cube("Receiver", (0, 0.0, 0), (0.05, 0.22, 0.07), mats["metal"]), root)
        parent(cyl("Barrel", (0, -0.4, 0.02), 0.035, 0.46, mats["metal"], rot=(math.radians(90), 0, 0), verts=12), root)
        parent(cube("Pump", (0, -0.18, -0.04), (0.04, 0.12, 0.04), mats["wood"]), root)
        parent(cube("Stock", (0, 0.28, -0.02), (0.04, 0.2, 0.07), mats["wood"]), root)
        parent(cube("Grip", (0, 0.1, -0.12), (0.03, 0.04, 0.12), mats["wood"]), root)
    elif kind == "needle":
        parent(cube("Receiver", (0, 0.04, 0), (0.035, 0.24, 0.055), mats["metal"]), root)
        parent(cyl("Barrel", (0, -0.5, 0.01), 0.016, 0.62, mats["metal"], rot=(math.radians(90), 0, 0), verts=10), root)
        parent(cube("Scope", (0, -0.05, 0.1), (0.03, 0.12, 0.03), mats["trim"]), root)
        parent(cube("Stock", (0, 0.32, -0.02), (0.03, 0.2, 0.05), mats["wood"]), root)
        parent(cube("Mag", (0, 0.02, -0.1), (0.025, 0.04, 0.1), mats["metal"]), root)
    else:
        parent(cube("Receiver", (0, 0.0, 0), (0.05, 0.2, 0.08), mats["metal"]), root)
        parent(cyl("Barrel", (0, -0.32, 0.02), 0.03, 0.3, mats["metal"], rot=(math.radians(90), 0, 0)), root)
        parent(cube("Stock", (0, 0.24, -0.02), (0.04, 0.16, 0.06), mats["wood"]), root)
        parent(cube("Tank", (0, -0.02, -0.1), (0.05, 0.08, 0.08), mats["accent"]), root)
    # Cartoon gloves locked to the gun.
    parent(sphere("HandR", (0.07, 0.12, -0.1), 0.07, mats["skin"], (1.1, 0.8, 0.9)), root)
    parent(sphere("HandL", (-0.06, -0.12, -0.06), 0.065, mats["skin"], (1.05, 0.85, 0.8)), root)
    export(name + ".glb")


def main():
    for variant in range(3):
        build_house(variant)
    build_church()
    build_market()
    build_lamp()
    build_tree()
    build_fountain()
    build_fence()
    build_mailbox()
    build_car()
    build_pole()
    build_bench()
    for hero in ["Racket", "Brute", "Boiler", "Smudge", "Hush", "Jinx", "Patch", "Hex", "Static"]:
        build_hero(hero)
    build_gun("tommy", "tommy")
    build_gun("scatter", "scatter")
    build_gun("needle", "needle")
    build_gun("sprayer", "sprayer")


if __name__ == "__main__":
    main()

"""Build Pleasantville landmark models in Blender and export GLB files.

Shapes follow the 1930s cartoon town sheet: suburb houses, diner, theatre,
factory, tunnel, square statue, water tower, and globe lamps. Materials are
named so Godot can apply the town textures.
"""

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
        "Stone": mat("Stone", (0.58, 0.54, 0.46)),
        "Leaf": mat("Leaf", (0.34, 0.42, 0.24)),
        "Cream": mat("Cream", (0.93, 0.88, 0.76)),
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
    parent(box("Frame", (x, y, z), (wide + 0.16, 0.1, tall + 0.16), mats["Cream"]), root)
    parent(box("Glass", (x, y - 0.03, z), (wide, 0.04, tall), mats["Glass"], do_bevel=False), root)
    parent(box("MullV", (x, y - 0.05, z), (0.045, 0.03, tall), mats["Trim"], do_bevel=False), root)
    parent(box("MullH", (x, y - 0.05, z), (wide, 0.03, 0.045), mats["Trim"], do_bevel=False), root)
    parent(box("Sill", (x, y - 0.08, z - tall * 0.5 - 0.08), (wide + 0.28, 0.16, 0.08), mats["Wood"]), root)
    parent(box("ShutterL", (x - wide * 0.5 - 0.2, y - 0.02, z), (0.22, 0.05, tall), mats["Accent"]), root)
    parent(box("ShutterR", (x + wide * 0.5 + 0.2, y - 0.02, z), (0.22, 0.05, tall), mats["Accent"]), root)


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
    gable_roof(root, mats, width, depth, height + 0.28, 2.15, "RoofSlate", wall)
    # Porch
    y = -depth * 0.5
    parent(box("Deck", (0, y - 1.15, 0.28), (4.4, 2.2, 0.16), mats["Wood"]), root)
    parent(box("Step", (0, y - 2.4, 0.12), (1.6, 0.42, 0.16), mats["Stone"]), root)
    parent(box("PorchRoof", (0, y - 1.05, 2.85), (4.7, 2.3, 0.12), mats["RoofSlate"]), root)
    for x in (-1.85, 1.85):
        parent(cyl("Post", (x, y - 2.05, 1.5), 0.09, 2.45, mats["Cream"], verts=12), root)
        parent(box("Rail", (x * 0.55, y - 2.05, 0.85), (1.5, 0.06, 0.06), mats["Wood"]), root)
    parent(box("Door", (0, y - 0.04, 1.35), (1.05, 0.08, 2.15), mats["Wood"]), root)
    parent(box("DoorLite", (0, y - 0.08, 1.85), (0.55, 0.04, 0.7), mats["Glass"], do_bevel=False), root)
    window(root, mats, -2.35, y - 0.02, 1.7)
    window(root, mats, 2.35, y - 0.02, 1.7)
    window(root, mats, -2.1, y - 0.02, 4.35, 0.95, 1.15)
    window(root, mats, 2.1, y - 0.02, 4.35, 0.95, 1.15)
    window(root, mats, 0.0, y - 0.02, 4.45, 0.8, 1.05)
    parent(box("Awning", (0, y - 1.35, 2.55), (3.6, 1.15, 0.08), mats["Accent"]), root)
    for i in range(6):
        parent(box("AwningStripe", (-1.5 + i * 0.6, y - 1.38, 2.5), (0.22, 1.05, 0.03), mats["Cream"], do_bevel=False), root)
    parent(box("Chimney", (width * 0.28, 0.6, height + 1.5), (0.7, 0.7, 2.2), mats["Brick"]), root)
    parent(box("ChimCap", (width * 0.28, 0.6, height + 2.65), (0.88, 0.88, 0.12), mats["Stone"]), root)
    # Side windows so the house still reads from the street corner.
    for side in (-1.0, 1.0):
        sx = side * (width * 0.5 + 0.02)
        parent(box("SideFrame", (sx, -0.6, 1.85), (0.08, 1.15, 1.45), mats["Cream"]), root)
        parent(box("SideGlass", (sx + side * 0.03, -0.6, 1.85), (0.04, 0.95, 1.2), mats["Glass"], do_bevel=False), root)
        parent(box("SideFrame2", (sx, 1.3, 4.2), (0.08, 0.95, 1.15), mats["Cream"]), root)
        parent(box("SideGlass2", (sx + side * 0.03, 1.3, 4.2), (0.04, 0.78, 0.95), mats["Glass"], do_bevel=False), root)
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
    parent(box("Body", (0, 0.15, 1.85), (11.2, 6.2, 3.3), mats["WallRose"]), root)
    parent(box("Base", (0, 0.15, 0.2), (11.5, 6.5, 0.4), mats["Cream"]), root)
    parent(box("Belt", (0, -3.05, 3.15), (11.25, 0.16, 0.28), mats["Cream"]), root)
    parent(box("Chrome", (0, -3.12, 0.72), (11.25, 0.12, 0.18), mats["Metal"]), root)
    barrel_roof(root, mats, 11.35, 3.15, 3.45)
    parent(box("Eave", (0, -3.2, 3.42), (11.4, 0.28, 0.12), mats["Cream"]), root)
    for x in (-3.85, -2.15, 2.15, 3.85):
        parent(box("WinFrame", (x, -3.08, 1.95), (1.45, 0.1, 1.7), mats["Cream"]), root)
        parent(box("Win", (x, -3.14, 1.95), (1.22, 0.04, 1.42), mats["Glass"], do_bevel=False), root)
        parent(box("Mull", (x, -3.17, 1.95), (0.045, 0.03, 1.42), mats["Trim"], do_bevel=False), root)
        parent(box("Sill", (x, -3.18, 1.08), (1.5, 0.14, 0.08), mats["Cream"]), root)
    parent(box("Door", (0, -3.08, 1.25), (1.2, 0.1, 2.15), mats["Wood"]), root)
    parent(box("DoorGlass", (0, -3.14, 1.7), (0.7, 0.04, 0.85), mats["Glass"], do_bevel=False), root)
    parent(box("Awning", (0.1, -3.85, 2.95), (9.4, 1.35, 0.08), mats["Accent"]), root)
    for i in range(10):
        parent(box("Stripe", (-4.2 + i * 0.95, -3.9, 2.9), (0.38, 1.22, 0.03), mats["Cream"], do_bevel=False), root)
    parent(box("Sign", (0, -1.4, 6.85), (4.6, 0.16, 1.15), mats["Accent"]), root)
    parent(box("SignFace", (0, -1.5, 6.85), (4.15, 0.05, 0.85), mats["Cream"], do_bevel=False), root)
    parent(cyl("SignPostL", (-1.7, -1.25, 5.85), 0.055, 1.15, mats["Trim"], verts=8), root)
    parent(cyl("SignPostR", (1.7, -1.25, 5.85), 0.055, 1.15, mats["Trim"], verts=8), root)
    parent(cyl("Stack", (4.3, 1.4, 5.3), 0.22, 1.6, mats["Metal"], verts=12), root)
    parent(box("Step", (0, -3.55, 0.1), (2.2, 0.7, 0.16), mats["Stone"]), root)
    export("diner.glb", root)


def build_theatre():
    reset()
    mats = palette()
    root = empty("Theatre")
    parent(box("Body", (0, 0.6, 4.5), (13.2, 9.0, 8.6), mats["WallMustard"]), root)
    parent(box("Base", (0, 0.6, 0.22), (13.6, 9.4, 0.44), mats["Stone"]), root)
    parent(box("Facade", (0, -4.05, 4.7), (13.4, 0.5, 9.0), mats["Cream"]), root)
    parent(box("Parapet", (0, 0.6, 8.95), (13.6, 9.3, 0.45), mats["WallMustard"]), root)
    parent(box("Cornice", (0, -4.25, 8.55), (13.7, 0.28, 0.32), mats["Accent"]), root)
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
    parent(box("Marquee", (0, -5.7, 4.35), (10.2, 2.6, 0.28), mats["Accent"]), root)
    parent(box("MarqueeFace", (0, -6.95, 4.15), (10.0, 0.12, 0.7), mats["Cream"], do_bevel=False), root)
    parent(box("MarqueeLip", (0, -6.95, 3.72), (10.2, 0.16, 0.18), mats["Glow"], do_bevel=False), root)
    for i in range(9):
        parent(sphere("Bulb", (-4.0 + i * 1.0, -7.05, 3.72), 0.09, mats["Glow"], segments=8), root)
        parent(sphere("BulbTop", (-4.0 + i * 1.0, -7.05, 4.55), 0.08, mats["Glow"], segments=8), root)
    for x in (-5.1, 5.1):
        parent(box("Poster", (x, -4.34, 2.35), (1.35, 0.08, 2.15), mats["WallRose"]), root)
        parent(box("PosterFrame", (x, -4.3, 2.35), (1.55, 0.08, 2.35), mats["Trim"]), root)
        parent(cyl("Column", (x, -4.7, 3.2), 0.28, 5.8, mats["Cream"], verts=14), root)
    parent(box("Blade", (6.55, -3.4, 6.4), (0.28, 1.7, 5.6), mats["Accent"]), root)
    parent(box("BladeFace", (6.55, -4.3, 6.4), (0.08, 1.4, 5.1), mats["Glow"], do_bevel=False), root)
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
    parent(box("Sign", (0, -4.85, 5.55), (4.6, 0.12, 0.9), mats["WallMustard"]), root)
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
    for i in range(5):
        y = -6.0 + i * 3.0
        parent(sphere("Lamp", (-2.35, y, 2.5), 0.12, mats["Glow"], segments=8), root)
        parent(sphere("LampR", (2.35, y, 2.5), 0.12, mats["Glow"], segments=8), root)
    export("tunnel.glb", root)


def build_statue():
    reset()
    mats = palette()
    root = empty("Statue")
    parent(cyl("Basin", (0, 0, 0.32), 2.45, 0.64, mats["Stone"], verts=28), root)
    parent(cyl("Rim", (0, 0, 0.66), 2.5, 0.1, mats["Cream"], verts=28), root)
    parent(cyl("Plinth", (0, 0, 1.15), 0.78, 0.95, mats["Cream"], verts=20), root)
    parent(cyl("PlinthCap", (0, 0, 1.68), 0.95, 0.12, mats["Stone"], verts=20), root)
    # Original rubber-hose townsfolk: cap, pie eyes, bow tie, and gloves. Not a studio character.
    parent(sphere("ShoeL", (-0.26, -0.08, 1.88), 0.24, mats["Trim"], (1.15, 1.7, 0.62)), root)
    parent(sphere("ShoeR", (0.26, -0.08, 1.88), 0.24, mats["Trim"], (1.15, 1.7, 0.62)), root)
    parent(cyl("LegL", (-0.2, 0, 2.28), 0.11, 0.72, mats["Trim"], verts=12), root)
    parent(cyl("LegR", (0.2, 0, 2.28), 0.11, 0.72, mats["Trim"], verts=12), root)
    parent(sphere("Body", (0, 0, 2.95), 0.52, mats["WallCool"], (1.0, 0.78, 1.05)), root)
    parent(box("Bow", (0, -0.38, 3.28), (0.42, 0.08, 0.16), mats["Accent"], do_bevel=False), root)
    parent(sphere("Head", (0, -0.04, 3.95), 0.7, mats["Cream"], (1.05, 0.95, 1.0)), root)
    parent(sphere("EarL", (-0.62, 0.08, 4.05), 0.2, mats["Cream"], (0.7, 1.15, 1.25)), root)
    parent(sphere("EarR", (0.62, 0.08, 4.05), 0.2, mats["Cream"], (0.7, 1.15, 1.25)), root)
    parent(cyl("Cap", (0, 0.02, 4.52), 0.62, 0.22, mats["WallRose"], verts=16), root)
    parent(box("Brim", (0, -0.42, 4.42), (0.95, 0.42, 0.06), mats["WallRose"], do_bevel=False), root)
    parent(sphere("EyeL", (-0.2, -0.58, 4.02), 0.2, mats["Cream"], (0.7, 0.28, 1.35)), root)
    parent(sphere("EyeR", (0.2, -0.58, 4.02), 0.2, mats["Cream"], (0.7, 0.28, 1.35)), root)
    parent(sphere("PupilL", (-0.2, -0.7, 3.96), 0.07, mats["Trim"]), root)
    parent(sphere("PupilR", (0.2, -0.7, 3.96), 0.07, mats["Trim"]), root)
    parent(sphere("Nose", (0, -0.66, 3.78), 0.09, mats["Trim"], (1.0, 0.8, 0.8)), root)
    parent(box("Smile", (0, -0.62, 3.58), (0.34, 0.04, 0.05), mats["Trim"], do_bevel=False), root)
    parent(cyl("ArmL", (-0.7, -0.02, 2.95), 0.09, 0.9, mats["WallCool"], rot=(0, math.radians(78), 0), verts=10), root)
    parent(cyl("ArmR", (0.62, -0.22, 3.25), 0.09, 0.95, mats["WallCool"], rot=(math.radians(28), math.radians(-62), 0), verts=10), root)
    parent(sphere("GloveL", (-1.12, -0.02, 2.72), 0.18, mats["Cream"], (1.15, 0.7, 0.85)), root)
    parent(sphere("GloveR", (1.05, -0.48, 3.72), 0.18, mats["Cream"], (1.15, 0.7, 0.9)), root)
    parent(cyl("Stem", (1.18, -0.55, 4.15), 0.025, 0.65, mats["Leaf"], verts=8), root)
    parent(sphere("Bloom", (1.18, -0.55, 4.52), 0.13, mats["Accent"]), root)
    export("fountain.glb", root)


def build_water_tower():
    reset()
    mats = palette()
    root = empty("WaterTower")
    for x, y in ((-1.5, -1.5), (1.5, -1.5), (-1.5, 1.5), (1.5, 1.5)):
        parent(cyl("Leg", (x, y, 4.2), 0.12, 8.4, mats["Wood"], rot=(math.radians(6 if y > 0 else -6), math.radians(-6 if x > 0 else 6), 0), verts=10), root)
    parent(box("BraceA", (0, 0, 3.2), (3.4, 0.1, 0.1), mats["Wood"]), root)
    parent(box("BraceB", (0, 0, 3.2), (0.1, 3.4, 0.1), mats["Wood"]), root)
    parent(cyl("Tank", (0, 0, 9.3), 2.15, 2.8, mats["WallMustard"], verts=22), root)
    parent(cyl("Band", (0, 0, 9.3), 2.22, 0.16, mats["Trim"], verts=22), root)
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
    parent(box("Sign", (0, -2.2, 9.3), (1.6, 0.06, 0.55), mats["Cream"], do_bevel=False), root)
    export("water_tower.glb", root)


def build_lamp():
    reset()
    mats = palette()
    root = empty("Lamp")
    parent(cyl("Base", (0, 0, 0.12), 0.28, 0.24, mats["Trim"], verts=12), root)
    parent(cyl("Post", (0, 0, 2.15), 0.07, 4.1, mats["Trim"], verts=12), root)
    parent(cyl("Collar", (0, 0, 4.15), 0.14, 0.12, mats["Metal"], verts=12), root)
    parent(sphere("Globe", (0, 0, 4.48), 0.28, mats["Glow"], segments=16), root)
    parent(cone("Cap", (0, 0, 4.78), 0.22, 0.22, mats["Trim"], verts=12), root)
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
    parent(box("Body", (0, 0, 0.62), (3.6, 1.6, 0.7), mats["Accent"]), root)
    parent(box("Cabin", (0.15, 0, 1.15), (1.8, 1.45, 0.7), mats["WallRose"]), root)
    parent(box("Glass", (0.15, 0, 1.18), (1.55, 1.48, 0.42), mats["Glass"], do_bevel=False), root)
    parent(cyl("Nose", (-1.7, 0, 0.62), 0.42, 1.5, mats["Accent"], rot=(math.radians(90), 0, 0), verts=16), root)
    for x, y in ((-1.15, 0.78), (1.15, 0.78), (-1.15, -0.78), (1.15, -0.78)):
        parent(cyl("Wheel", (x, y, 0.32), 0.32, 0.18, mats["Trim"], rot=(math.radians(90), 0, 0), verts=14), root)
    parent(sphere("LampL", (-1.85, 0.42, 0.62), 0.1, mats["Glow"]), root)
    parent(sphere("LampR", (-1.85, -0.42, 0.62), 0.1, mats["Glow"]), root)
    export("car.glb", root)


def build_arch():
    reset()
    mats = palette()
    root = empty("Arch")
    parent(box("PostL", (-3.1, 0, 2.4), (0.38, 0.38, 4.8), mats["Wood"]), root)
    parent(box("PostR", (3.1, 0, 2.4), (0.38, 0.38, 4.8), mats["Wood"]), root)
    parent(box("Beam", (0, 0, 4.85), (6.6, 0.32, 0.55), mats["Accent"]), root)
    parent(box("Sign", (0, -0.12, 4.85), (5.4, 0.08, 0.7), mats["Cream"], do_bevel=False), root)
    parent(sphere("LampL", (-3.1, 0, 4.95), 0.16, mats["Glow"]), root)
    parent(sphere("LampR", (3.1, 0, 4.95), 0.16, mats["Glow"]), root)
    export("arch.glb", root)


def build_sky_house():
    reset()
    mats = palette()
    root = empty("Sky")
    parent(box("Body", (0, 0, 2.6), (6.2, 4.8, 5.0), mats["Wall"]), root)
    gable_roof(root, mats, 6.2, 4.8, 5.1, 1.6, "RoofSlate", "Wall")
    parent(box("Win", (-1.3, -2.45, 2.8), (0.8, 0.06, 1.0), mats["Glass"], do_bevel=False), root)
    parent(box("Win2", (1.3, -2.45, 2.8), (0.8, 0.06, 1.0), mats["Glass"], do_bevel=False), root)
    export("sky_house.glb", root)


def build_crate():
    reset()
    mats = palette()
    root = empty("Crate")
    parent(box("Box", (0, 0, 0.4), (0.8, 0.8, 0.8), mats["Wood"]), root)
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
    parent(sphere("Bush", (0, 0, 0.78), 0.38, mats["Leaf"], (1.3, 0.8, 0.7)), root)
    export("planter.glb", root)


def build_newsbox():
    reset()
    mats = palette()
    root = empty("News")
    parent(box("Body", (0, 0, 0.7), (0.48, 0.4, 1.1), mats["Accent"]), root)
    parent(box("Glass", (0, -0.18, 0.95), (0.34, 0.04, 0.36), mats["Glass"], do_bevel=False), root)
    export("newsbox.glb", root)


def main():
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
    build_arch()
    build_sky_house()
    build_crate()
    build_barrel()
    build_trash()
    build_pole()
    build_planter()
    build_newsbox()


if __name__ == "__main__":
    main()

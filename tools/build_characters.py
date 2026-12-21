"""Original OFFSCRIPT rubber-hose heroes and period viewmodels.

Built in Blender to follow the studio concept sheets. Downloaded packs were
inspected and not shipped: they are realistic or modern, not this cast.
Run: blender --background --python tools/build_characters.py
"""

import math
import os

import bpy
from mathutils import Vector

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models"))
os.makedirs(OUT, exist_ok=True)

HEROES = ["Racket", "Brute", "Boiler", "Smudge", "Hush", "Jinx", "Patch", "Hex", "Static"]
GUNS = ["tommy", "scatter", "needle", "sprayer"]


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, rough=0.78):
    material = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    material.name = name
    return material


def palette():
    return {
        "skin": mat("Skin", (0.93, 0.88, 0.78)),
        "skinwarm": mat("SkinWarm", (0.86, 0.70, 0.54)),
        "ink": mat("Ink", (0.035, 0.03, 0.028)),
        "hair": mat("Hair", (0.045, 0.038, 0.034)),
        "eye": mat("EyeWhite", (0.97, 0.95, 0.90)),
        "tooth": mat("Tooth", (0.96, 0.94, 0.88)),
        "glove": mat("Glove", (0.95, 0.93, 0.86)),
        "shirt": mat("Shirt", (0.90, 0.86, 0.76)),
        "overall": mat("Overall", (0.045, 0.04, 0.038)),
        "overallbrown": mat("OverallBrown", (0.30, 0.22, 0.15)),
        "suit": mat("Suit", (0.08, 0.08, 0.09)),
        "cape": mat("Cape", (0.09, 0.08, 0.075)),
        "boot": mat("Boot", (0.04, 0.035, 0.032)),
        "cream": mat("Cream", (0.88, 0.82, 0.68)),
        "brass": mat("Brass", (0.66, 0.50, 0.22), 0.38),
        "metal": mat("Metal", (0.16, 0.15, 0.14), 0.36),
        "wood": mat("Wood", (0.38, 0.22, 0.11)),
        "accent": mat("Accent", (0.55, 0.12, 0.12)),
        "glow": mat("Glow", (0.96, 0.70, 0.22), 0.32),
        "glass": mat("Glass", (0.42, 0.50, 0.46), 0.18),
        "copper": mat("Copper", (0.50, 0.28, 0.14), 0.4),
        "patch": mat("PatchCloth", (0.74, 0.66, 0.50)),
        "leaf": mat("Leaf", (0.32, 0.46, 0.20)),
        "trim": mat("Trim", (0.05, 0.045, 0.04)),
        "stripe": mat("Stripe", (0.92, 0.90, 0.84)),
        "sock": mat("Sock", (0.12, 0.10, 0.09)),
        "cross": mat("Cross", (0.72, 0.10, 0.12)),
        "hexglow": mat("HexGlow", (0.62, 0.28, 0.82), 0.28),
        "volt": mat("Volt", (0.95, 0.78, 0.18), 0.3),
        "robot": mat("Robot", (0.78, 0.74, 0.66)),
        "nurse": mat("Nurse", (0.94, 0.92, 0.88)),
    }


def link(obj, material):
    if obj.data.materials:
        obj.data.materials[0] = material
    else:
        obj.data.materials.append(material)


def smooth(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.shade_smooth()
    obj.select_set(False)


def apply_mods(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    for mod in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)


def empty(name, loc=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.empty_display_size = 0.05
    return obj


def parent_local(child, root):
    child.parent = root
    return child


def sphere(name, loc, radius, material, scale=(1, 1, 1), segs=22, rings=14):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    link(obj, material)
    smooth(obj)
    return obj


def box(name, loc, size, material, rot=(0, 0, 0), bevel=0.008):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0] * 0.5, size[1] * 0.5, size[2] * 0.5)
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = min(bevel, min(size) * 0.35)
        mod.segments = 2
        apply_mods(obj)
    link(obj, material)
    smooth(obj)
    return obj


def cyl(name, loc, radius, depth, material, rot=(0, 0, 0), verts=18):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(rotation=True)
    link(obj, material)
    smooth(obj)
    return obj


def cone(name, loc, r1, r2, depth, material, rot=(0, 0, 0), verts=18):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(rotation=True)
    link(obj, material)
    smooth(obj)
    return obj


def reel(name, loc, radius, mats, parent, rot=(math.radians(90), 0, 0)):
    """OFFSCRIPT film-reel insignia. Replaces the old red cross."""
    parent_local(cyl(name, loc, radius, radius * 0.18, mats["nurse"], rot=rot, verts=20), parent)
    parent_local(torus(name + "Rim", loc, radius * 0.92, radius * 0.08, mats["brass"], rot=rot), parent)
    parent_local(cyl(name + "Hub", loc, radius * 0.22, radius * 0.22, mats["ink"], rot=rot, verts=12), parent)
    axis = 1 if abs(rot[0]) > 1.0 else 0
    for i, (dx, dz) in enumerate(((0.42, 0.0), (-0.42, 0.0), (0.0, 0.42), (0.0, -0.42))):
        if axis == 1:
            hole = (loc[0] + dx * radius, loc[1], loc[2] + dz * radius)
        else:
            hole = (loc[0], loc[1] + dx * radius, loc[2] + dz * radius)
        parent_local(cyl(name + "Hole%d" % i, hole, radius * 0.13, radius * 0.22, mats["ink"], rot=rot, verts=10), parent)


def torus(name, loc, major, minor, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(
        location=loc, rotation=rot, major_radius=major, minor_radius=minor, major_segments=20, minor_segments=10
    )
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(rotation=True)
    link(obj, material)
    smooth(obj)
    return obj


def hose(name, points, radius, material):
    curve = bpy.data.curves.new(name + "Curve", "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 10
    curve.bevel_depth = radius
    curve.bevel_resolution = 5
    curve.use_fill_caps = True
    spline = curve.splines.new("NURBS")
    spline.points.add(len(points) - 1)
    for i, point in enumerate(points):
        spline.points[i].co = (point[0], point[1], point[2], 1.0)
    spline.order_u = min(4, len(points))
    spline.use_endpoint_u = True
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    obj.name = name
    link(obj, material)
    smooth(obj)
    obj.select_set(False)
    return obj


def blob(name, elements, material, resolution=0.035):
    metaball = bpy.data.metaballs.new(name)
    metaball.resolution = resolution
    metaball.render_resolution = resolution
    obj = bpy.data.objects.new(name, metaball)
    bpy.context.collection.objects.link(obj)
    for loc, radius in elements:
        element = metaball.elements.new()
        element.co = loc
        element.radius = radius
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    obj.name = name
    link(obj, material)
    smooth(obj)
    obj.select_set(False)
    return obj


def disc(name, loc, radius, material, squash=1.25):
    bpy.ops.mesh.primitive_circle_add(vertices=28, radius=radius, fill_type="NGON", location=loc, rotation=(math.radians(90), 0, 0))
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (1.0, squash, 1.0)
    bpy.ops.object.transform_apply(scale=True)
    link(obj, material)
    return obj


def pie_wedge(name, radius, material):
    mesh = bpy.data.meshes.new(name)
    verts = [(0.0, 0.0, 0.0)]
    steps = 8
    start = math.radians(18)
    end = math.radians(78)
    for i in range(steps + 1):
        ang = start + (end - start) * i / steps
        verts.append((math.cos(ang) * radius, 0.0, math.sin(ang) * radius))
    faces = [(0, i, i + 1) for i in range(1, steps + 1)]
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    link(obj, material)
    return obj


def glove(parent, scale, material, cuff):
    palm = sphere("Palm", (0, -0.01 * scale, -0.02 * scale), 0.11 * scale, material, (1.25, 0.85, 1.05), segs=16, rings=10)
    parent_local(palm, parent)
    spreads = (-0.055, -0.018, 0.018, 0.055)
    for i, x in enumerate(spreads):
        finger = sphere(
            "Finger%d" % i,
            (x * scale, -0.03 * scale, -0.15 * scale),
            0.032 * scale,
            material,
            (0.8, 0.7, 2.15),
            segs=12,
            rings=8,
        )
        parent_local(finger, parent)
    thumb = sphere("Thumb", (0.09 * scale, -0.03 * scale, -0.02 * scale), 0.036 * scale, material, (1.35, 0.8, 0.9), segs=12, rings=8)
    parent_local(thumb, parent)
    band = torus("Cuff", (0, 0.0, 0.08 * scale), 0.075 * scale, 0.018 * scale, cuff, rot=(math.radians(90), 0, 0))
    parent_local(band, parent)


def shoe(parent, boot, sole, toe_mat, scale=1.0, heel=False):
    body = sphere("Shoe", (0, -0.05 * scale, 0.02 * scale), 0.10 * scale, boot, (1.15, 1.85, 0.72), segs=16, rings=10)
    parent_local(body, parent)
    bottom = sphere("Sole", (0, -0.06 * scale, -0.045 * scale), 0.09 * scale, sole, (1.2, 1.9, 0.28), segs=14, rings=8)
    parent_local(bottom, parent)
    toe = sphere("Toe", (0, -0.18 * scale, 0.01 * scale), 0.075 * scale, toe_mat, (1.15, 0.85, 0.7), segs=14, rings=8)
    parent_local(toe, parent)
    if heel:
        heel_obj = cyl("Heel", (0, 0.08 * scale, -0.06 * scale), 0.028 * scale, 0.12 * scale, boot, verts=10)
        parent_local(heel_obj, parent)


def face(head, mats, hero, skin):
    female = hero in ("Jinx", "Hush", "Patch")
    ink = mats["ink"]
    eye = mats["eye"]
    head_scale = {"Brute": 1.08, "Boiler": 1.04, "Hush": 0.96, "Jinx": 1.02, "Smudge": 1.0}.get(hero, 1.0)
    parent_local(sphere("Skull", (0, 0.01, 0.0), 0.31 * head_scale, skin, (1.04, 0.94, 1.08), segs=28, rings=18), head)
    parent_local(sphere("CheekL", (-0.17 * head_scale, -0.16, -0.08), 0.10, skin, (1.15, 0.72, 0.85), segs=14, rings=10), head)
    parent_local(sphere("CheekR", (0.17 * head_scale, -0.16, -0.08), 0.10, skin, (1.15, 0.72, 0.85), segs=14, rings=10), head)
    if hero != "Hush":
        parent_local(sphere("EarL", (-0.30 * head_scale, 0.0, 0.0), 0.065, skin, (0.42, 0.72, 1.05), segs=12, rings=8), head)
        parent_local(sphere("EarR", (0.30 * head_scale, 0.0, 0.0), 0.065, skin, (0.42, 0.72, 1.05), segs=12, rings=8), head)

    for side, tag in ((-1, "L"), (1, "R")):
        parent_local(disc("Eye" + tag, (side * 0.115, -0.292, 0.055), 0.105, eye, 1.35), head)
        parent_local(disc("Pupil" + tag, (side * 0.115, -0.300, 0.048), 0.055, ink, 1.35), head)
        wedge = pie_wedge("Pie" + tag, 0.07, eye)
        wedge.location = (side * 0.115, -0.306, 0.048)
        wedge.rotation_euler = (math.radians(90), 0, math.radians(-25) if side > 0 else math.radians(200))
        parent_local(wedge, head)
        parent_local(sphere("Spec" + tag, (side * 0.09, -0.312, 0.09), 0.014, eye, segs=8, rings=6), head)
        if female:
            parent_local(
                hose(
                    "Lash" + tag,
                    [(side * 0.05, -0.30, 0.14), (side * 0.12, -0.315, 0.155), (side * 0.18, -0.29, 0.13)],
                    0.008,
                    ink,
                ),
                head,
            )
        brow = {"Racket": -18, "Brute": 16, "Boiler": 10, "Smudge": -12, "Hush": 8, "Jinx": -22, "Patch": 6, "Hex": -6, "Static": 4}[hero]
        parent_local(
            hose(
                "Brow" + tag,
                [
                    (side * 0.04, -0.28, 0.17),
                    (side * 0.12, -0.30, 0.185 + brow * 0.0004),
                    (side * 0.20, -0.27, 0.16 - brow * 0.0008),
                ],
                0.012,
                ink,
            ),
            head,
        )

    parent_local(sphere("Nose", (0, -0.31, -0.015), 0.048, skin, (0.75, 1.35, 0.72), segs=12, rings=8), head)

    mouth = {
        "Racket": "grin",
        "Brute": "cigar",
        "Boiler": "cigar",
        "Smudge": "grin",
        "Hush": "smirk",
        "Jinx": "grin",
        "Patch": "smile",
        "Hex": "smirk",
        "Static": "grin",
    }[hero]
    if mouth == "grin":
        parent_local(sphere("Mouth", (0, -0.255, -0.15), 0.105, ink, (1.55, 0.32, 0.72), segs=16, rings=10), head)
        parent_local(sphere("Teeth", (0, -0.292, -0.128), 0.078, mats["tooth"], (1.45, 0.22, 0.38), segs=12, rings=8), head)
        parent_local(sphere("Tongue", (0, -0.29, -0.175), 0.04, mats["accent"], (1.3, 0.35, 0.55), segs=10, rings=6), head)
    elif mouth == "cigar":
        parent_local(sphere("Mouth", (0.01, -0.27, -0.14), 0.055, ink, (1.3, 0.4, 0.55), segs=12, rings=8), head)
        parent_local(cyl("Cigar", (0.09, -0.38, -0.145), 0.016, 0.18, mats["overallbrown"], rot=(math.radians(82), 0, math.radians(16)), verts=10), head)
        parent_local(cyl("Band", (0.07, -0.34, -0.142), 0.018, 0.02, mats["brass"], rot=(math.radians(82), 0, math.radians(16)), verts=10), head)
        parent_local(sphere("Ash", (0.13, -0.46, -0.15), 0.014, mats["cream"], segs=8, rings=6), head)
    elif mouth == "smirk":
        parent_local(hose("Mouth", [(-0.06, -0.29, -0.14), (0.0, -0.30, -0.155), (0.07, -0.29, -0.13)], 0.01, ink), head)
    elif mouth == "smile":
        parent_local(hose("Mouth", [(-0.07, -0.29, -0.13), (0.0, -0.305, -0.155), (0.07, -0.29, -0.13)], 0.01, ink), head)
    else:
        parent_local(hose("Mouth", [(-0.05, -0.29, -0.14), (0.05, -0.29, -0.14)], 0.008, ink), head)

    if hero == "Brute":
        parent_local(sphere("Jaw", (0, -0.10, -0.20), 0.16, skin, (1.15, 0.85, 0.7), segs=14, rings=10), head)
    if hero == "Jinx":
        parent_local(torus("EarringL", (-0.30, -0.02, -0.10), 0.048, 0.01, mats["brass"], rot=(0, math.radians(90), 0)), head)
        parent_local(torus("EarringR", (0.30, -0.02, -0.10), 0.048, 0.01, mats["brass"], rot=(0, math.radians(90), 0)), head)
        for i, loc in enumerate(((-0.15, -0.27, -0.02), (-0.12, -0.28, -0.05), (0.15, -0.27, -0.02), (0.12, -0.28, -0.05))):
            parent_local(sphere("Freckle%d" % i, loc, 0.01, mats["overallbrown"], segs=8, rings=6), head)
        parent_local(cyl("Cigarette", (0.18, -0.34, -0.12), 0.008, 0.11, mats["cream"], rot=(math.radians(78), 0, math.radians(24)), verts=8), head)
    if hero == "Hush":
        parent_local(sphere("Beauty", (0.16, -0.25, -0.07), 0.011, ink, segs=8, rings=6), head)
    if hero == "Patch":
        parent_local(hose("Stitch", [(-0.18, -0.27, -0.02), (-0.16, -0.28, -0.08)], 0.006, mats["accent"]), head)
    if hero == "Hex":
        parent_local(sphere("Beauty", (-0.16, -0.25, -0.06), 0.01, ink, segs=8, rings=6), head)


def hair(head, mats, hero):
    ink = mats["hair"]
    if hero == "Jinx":
        curls = (
            (-0.18, 0.02, 0.16), (0.18, 0.02, 0.16), (0.0, 0.06, 0.24), (-0.24, -0.02, 0.04),
            (0.24, -0.02, 0.04), (-0.12, -0.10, 0.22), (0.12, -0.08, 0.22), (0.0, 0.12, 0.10),
            (-0.20, 0.08, 0.08), (0.20, 0.08, 0.08), (-0.08, 0.0, 0.28), (0.10, 0.02, 0.27),
            (-0.26, 0.02, -0.04), (0.26, 0.02, -0.04), (0.0, -0.12, 0.18),
        )
        for i, loc in enumerate(curls):
            parent_local(sphere("Curl%d" % i, loc, 0.105, ink, (1.05, 0.9, 0.95), segs=12, rings=8), head)
        parent_local(sphere("CloverA", (0.18, -0.08, 0.26), 0.04, mats["leaf"], (1.3, 0.35, 1.0), segs=10, rings=8), head)
        parent_local(sphere("CloverB", (0.22, -0.05, 0.28), 0.035, mats["leaf"], (1.0, 0.35, 1.2), segs=10, rings=8), head)
    elif hero == "Hush":
        waves = (
            (-0.16, 0.02, 0.10), (0.18, 0.0, 0.12), (-0.20, -0.04, -0.04), (0.22, -0.06, -0.02),
            (-0.10, 0.08, 0.18), (0.08, 0.06, 0.20), (0.0, 0.10, 0.08), (-0.18, 0.06, 0.02),
            (0.16, -0.10, 0.06), (-0.06, -0.02, 0.22),
        )
        for i, loc in enumerate(waves):
            parent_local(sphere("Wave%d" % i, loc, 0.11, ink, (1.0, 0.82, 1.2), segs=12, rings=8), head)
    elif hero == "Smudge":
        spikes = (
            (-0.12, 0.02, 0.20), (0.10, 0.0, 0.24), (0.0, 0.08, 0.18), (-0.20, 0.0, 0.08),
            (0.20, -0.02, 0.10), (0.04, -0.08, 0.26), (-0.06, 0.10, 0.12), (0.16, 0.08, 0.16),
        )
        for i, loc in enumerate(spikes):
            parent_local(sphere("Spike%d" % i, loc, 0.085, ink, (0.75, 0.7, 1.45), segs=10, rings=8), head)
    elif hero == "Racket":
        parent_local(sphere("HairCap", (0, 0.02, 0.08), 0.30, ink, (1.08, 0.95, 0.72), segs=16, rings=10), head)
        parent_local(sphere("Swoop", (0.16, -0.12, 0.16), 0.10, ink, (1.3, 0.7, 0.7), segs=12, rings=8), head)
    elif hero == "Patch":
        curls = ((-0.18, 0.02, 0.12), (0.18, 0.0, 0.12), (-0.22, -0.04, -0.02), (0.22, -0.02, 0.0), (0, 0.08, 0.16), (-0.1, 0.06, 0.2), (0.12, 0.04, 0.18))
        for i, loc in enumerate(curls):
            parent_local(sphere("Curl%d" % i, loc, 0.11, ink, (1.05, 0.88, 1.05), segs=12, rings=8), head)
    elif hero == "Hex":
        waves = ((-0.16, 0.04, 0.08), (0.18, 0.02, 0.1), (-0.2, 0.0, -0.06), (0.2, -0.02, -0.04), (0, 0.1, 0.12), (-0.08, -0.08, 0.16), (0.1, -0.06, 0.14))
        for i, loc in enumerate(waves):
            parent_local(sphere("Wave%d" % i, loc, 0.12, ink, (1.0, 0.8, 1.25), segs=12, rings=8), head)
    elif hero == "Static":
        parent_local(cyl("AntennaL", (-0.12, 0.02, 0.28), 0.012, 0.16, mats["metal"], verts=8), head)
        parent_local(cyl("AntennaR", (0.12, 0.02, 0.28), 0.012, 0.16, mats["metal"], verts=8), head)
        parent_local(sphere("BallL", (-0.12, 0.02, 0.38), 0.035, mats["volt"], segs=10, rings=8), head)
        parent_local(sphere("BallR", (0.12, 0.02, 0.38), 0.035, mats["volt"], segs=10, rings=8), head)
        parent_local(torus("GoggleL", (-0.115, -0.30, 0.12), 0.07, 0.012, mats["brass"], rot=(math.radians(78), 0, 0)), head)
        parent_local(torus("GoggleR", (0.115, -0.30, 0.12), 0.07, 0.012, mats["brass"], rot=(math.radians(78), 0, 0)), head)
    else:
        parent_local(sphere("HairCap", (0, 0.03, 0.10), 0.29, ink, (1.05, 0.92, 0.68), segs=16, rings=10), head)


def arm(root, name, side, bulk, sleeve, glove_mat, cuff, length=1.0):
    pivot = empty(name, (side * 0.30 * bulk, 0.0, 1.18))
    pivot.parent = root
    limb = hose(
        "Hose",
        [
            (0, 0, 0),
            (side * 0.05, -0.02, -0.18 * length),
            (side * 0.03, -0.06, -0.38 * length),
            (side * 0.01, -0.04, -0.56 * length),
        ],
        0.048 * bulk,
        sleeve,
    )
    parent_local(limb, pivot)
    hand = empty("Hand", (side * 0.01, -0.05, -0.64 * length))
    parent_local(hand, pivot)
    glove(hand, 1.15 if bulk < 1.25 else 1.45, glove_mat, cuff)
    return pivot


def leg(root, name, side, bulk, cloth, boot, toe, scale=1.2, heel=False):
    pivot = empty(name, (side * 0.13 * min(bulk, 1.25), 0.0, 0.70))
    pivot.parent = root
    limb = hose(
        "Hose",
        [(0, 0.0, 0), (side * 0.01, 0.02, -0.18), (0, 0.0, -0.36), (0, -0.02, -0.50)],
        0.062 * bulk,
        cloth,
    )
    parent_local(limb, pivot)
    foot = empty("Foot", (0, -0.02, -0.58))
    parent_local(foot, pivot)
    shoe(foot, boot, mats_sole(boot), toe, scale, heel)
    return pivot


def mats_sole(boot):
    return boot


def fedora(root, mats, z):
    parent_local(cyl("HatBrim", (0, -0.03, z), 0.40, 0.028, mats["ink"], verts=28), root)
    parent_local(cone("HatCrown", (0, 0.0, z + 0.13), 0.20, 0.17, 0.22, mats["ink"], verts=22), root)
    parent_local(cyl("HatBand", (0, 0.0, z + 0.04), 0.205, 0.04, mats["cream"], verts=22), root)
    parent_local(sphere("HatDent", (0, 0.0, z + 0.23), 0.08, mats["ink"], (1.3, 1.0, 0.35), segs=12, rings=8), root)


def cap(root, mats, z, bill=True):
    parent_local(sphere("Cap", (0, 0.0, z), 0.24, mats["ink"], (1.05, 1.0, 0.55), segs=16, rings=10), root)
    if bill:
        parent_local(sphere("Bill", (0, -0.20, z - 0.04), 0.12, mats["ink"], (1.3, 1.1, 0.22), segs=12, rings=8), root)


def build_hero(hero):
    reset()
    mats = palette()
    root = empty(hero)
    skin = mats["robot"] if hero == "Static" else (mats["skinwarm"] if hero in ("Brute", "Boiler", "Smudge") else mats["skin"])
    bulk = {
        "Brute": 1.62, "Boiler": 1.42, "Smudge": 1.02, "Hush": 0.86, "Jinx": 0.92,
        "Patch": 0.92, "Hex": 0.90, "Static": 1.38, "Racket": 1.0,
    }[hero]
    tall = {"Hush": 1.06, "Brute": 1.02, "Boiler": 1.0, "Smudge": 0.94}.get(hero, 1.0)

    torso_r = 0.20 * bulk
    parent_local(sphere("Torso", (0, 0.0, 1.08 * tall), torso_r, mats["shirt"], (1.15, 0.78, 1.2), segs=18, rings=12), root)
    parent_local(sphere("Hips", (0, 0.02, 0.78 * tall), 0.18 * bulk, mats["overall"], (1.25, 0.85, 0.7), segs=16, rings=10), root)

    if hero == "Racket":
        parent_local(sphere("ShirtFront", (0, -0.08, 1.12), 0.20, mats["shirt"], (1.05, 0.55, 1.05), segs=14, rings=10), root)
        parent_local(hose("SuspenderL", [(-0.09, -0.12, 1.28), (-0.10, -0.14, 1.08), (-0.08, -0.10, 0.86)], 0.016, mats["ink"]), root)
        parent_local(hose("SuspenderR", [(0.09, -0.12, 1.28), (0.10, -0.14, 1.08), (0.08, -0.10, 0.86)], 0.016, mats["ink"]), root)
        parent_local(sphere("Pants", (0, 0.0, 0.62), 0.24, mats["overall"], (1.35, 0.95, 1.15), segs=16, rings=10), root)
        parent_local(sphere("PantL", (-0.13, 0.0, 0.42), 0.16, mats["overall"], (1.05, 0.95, 1.35), segs=14, rings=10), root)
        parent_local(sphere("PantR", (0.13, 0.0, 0.42), 0.16, mats["overall"], (1.05, 0.95, 1.35), segs=14, rings=10), root)
        parent_local(sphere("KneePatch", (0.14, -0.18, 0.46), 0.07, mats["patch"], (1.1, 0.35, 1.0), segs=10, rings=8), root)
        parent_local(hose("Chain", [(0.12, -0.12, 0.78), (0.22, -0.16, 0.62), (0.10, -0.10, 0.50)], 0.012, mats["brass"]), root)
        parent_local(sphere("Tie", (0, -0.16, 1.20), 0.05, mats["ink"], (0.45, 0.3, 1.6), segs=10, rings=8), root)
    elif hero == "Brute":
        parent_local(sphere("Tank", (0, -0.06, 1.16), 0.26, mats["shirt"], (1.2, 0.7, 0.9), segs=14, rings=10), root)
        parent_local(blob("Overalls", [((0, 0.0, 0.72), 0.34), ((-0.18, 0.0, 0.48), 0.26), ((0.18, 0.0, 0.48), 0.26), ((0, -0.04, 0.96), 0.30)], mats["overallbrown"]), root)
        parent_local(hose("StrapL", [(-0.14, -0.14, 1.28), (-0.16, -0.18, 1.08), (-0.12, -0.12, 0.90)], 0.022, mats["ink"]), root)
        parent_local(hose("StrapR", [(0.14, -0.14, 1.28), (0.16, -0.18, 1.08), (0.12, -0.12, 0.90)], 0.022, mats["ink"]), root)
        parent_local(torus("Belt", (0, 0.0, 0.90), 0.28, 0.025, mats["ink"], rot=(math.radians(90), 0, 0)), root)
        parent_local(sphere("Buckle", (0, -0.28, 0.90), 0.045, mats["brass"], (1.1, 0.4, 0.8), segs=10, rings=8), root)
        parent_local(sphere("Anchor", (-0.28, -0.18, 1.22), 0.04, mats["ink"], (0.7, 0.3, 1.1), segs=8, rings=6), root)
        parent_local(sphere("KneePatch", (0.20, -0.22, 0.48), 0.08, mats["patch"], (1.1, 0.3, 1.0), segs=10, rings=8), root)
    elif hero == "Boiler":
        parent_local(blob("Overalls", [((0, 0.0, 0.78), 0.32), ((-0.16, 0.0, 0.50), 0.24), ((0.16, 0.0, 0.50), 0.24), ((0, -0.02, 1.02), 0.28)], mats["overall"]), root)
        parent_local(cyl("BoilerTank", (0, 0.28, 1.22), 0.26, 0.50, mats["copper"], verts=22), root)
        parent_local(sphere("TankCap", (0, 0.28, 1.48), 0.26, mats["copper"], (1, 1, 0.35), segs=16, rings=8), root)
        parent_local(cyl("Firebox", (0, 0.30, 1.02), 0.20, 0.16, mats["metal"], verts=16), root)
        for i in range(4):
            parent_local(sphere("Slit%d" % i, (-0.09 + i * 0.06, 0.48, 1.04), 0.025, mats["glow"], (0.45, 0.3, 1.6), segs=8, rings=6), root)
        parent_local(cyl("Stack", (0.0, 0.28, 1.64), 0.045, 0.24, mats["metal"], verts=12), root)
        parent_local(sphere("Smoke", (0.02, 0.28, 1.80), 0.07, mats["cream"], (1.1, 1.0, 0.7), segs=10, rings=8), root)
        parent_local(sphere("Gauge", (0.18, 0.42, 1.46), 0.065, mats["brass"], segs=12, rings=8), root)
        parent_local(sphere("GaugeFace", (0.18, 0.47, 1.46), 0.045, mats["cream"], (1, 0.3, 1), segs=10, rings=8), root)
        parent_local(torus("Valve", (0.26, 0.28, 1.18), 0.055, 0.012, mats["brass"], rot=(0, math.radians(90), 0)), root)
        parent_local(hose("HosePipe", [(0.16, 0.20, 1.10), (0.28, 0.05, 0.95), (0.22, -0.08, 0.82)], 0.018, mats["metal"]), root)
    elif hero == "Smudge":
        parent_local(sphere("Tank", (0, -0.04, 1.14), 0.18, mats["shirt"], (1.05, 0.6, 0.95), segs=14, rings=10), root)
        parent_local(blob("Overalls", [((0, 0.0, 0.70), 0.26), ((-0.13, 0.0, 0.46), 0.20), ((0.13, 0.0, 0.46), 0.20)], mats["overallbrown"]), root)
        parent_local(sphere("PatchChest", (-0.10, -0.16, 0.98), 0.06, mats["patch"], (1.1, 0.3, 1.0), segs=10, rings=8), root)
        parent_local(hose("Wrench", [(0.18, -0.10, 0.86), (0.22, -0.12, 1.02)], 0.016, mats["metal"]), root)
        parent_local(torus("Goggles", (0, -0.16, 1.70), 0.15, 0.028, mats["brass"], rot=(math.radians(68), 0, 0)), root)
        parent_local(sphere("LensL", (-0.07, -0.26, 1.70), 0.045, mats["glass"], (1, 0.4, 1), segs=10, rings=8), root)
        parent_local(sphere("LensR", (0.07, -0.26, 1.70), 0.045, mats["glass"], (1, 0.4, 1), segs=10, rings=8), root)
    elif hero == "Hush":
        parent_local(sphere("Bodysuit", (0, -0.02, 1.02), 0.16, mats["ink"], (1.0, 0.7, 1.35), segs=14, rings=10), root)
        parent_local(sphere("Cape", (0, 0.10, 0.92), 0.28, mats["cape"], (1.15, 0.28, 1.7), segs=16, rings=10), root)
        parent_local(sphere("Hood", (0, 0.04, 1.58), 0.34, mats["cape"], (1.05, 0.95, 0.85), segs=16, rings=12), root)
        parent_local(sphere("Scarf", (0, -0.14, 1.40), 0.14, mats["cape"], (1.2, 0.55, 0.55), segs=12, rings=8), root)
        parent_local(torus("Belt", (0, 0.0, 1.02), 0.16, 0.016, mats["boot"], rot=(math.radians(90), 0, 0)), root)
        parent_local(sphere("Buckle", (0, -0.16, 1.02), 0.03, mats["brass"], (1.2, 0.4, 0.8), segs=8, rings=6), root)
        parent_local(hose("DaggerL", [(-0.14, -0.06, 0.78), (-0.16, -0.08, 0.62)], 0.012, mats["metal"]), root)
        parent_local(hose("DaggerR", [(0.14, -0.06, 0.78), (0.16, -0.08, 0.62)], 0.012, mats["metal"]), root)
        parent_local(torus("StrapL", (-0.10, 0.0, 0.72), 0.07, 0.012, mats["ink"], rot=(math.radians(90), 0, 0)), root)
        parent_local(torus("StrapR", (0.10, 0.0, 0.72), 0.07, 0.012, mats["ink"], rot=(math.radians(90), 0, 0)), root)
    elif hero == "Jinx":
        parent_local(sphere("Tank", (0, -0.06, 1.16), 0.16, mats["cream"], (1.05, 0.6, 0.95), segs=14, rings=10), root)
        parent_local(blob("Overalls", [((0, 0.0, 0.66), 0.26), ((-0.14, 0.0, 0.42), 0.22), ((0.14, 0.0, 0.42), 0.22), ((0, 0.02, 0.82), 0.22)], mats["overallbrown"]), root)
        parent_local(hose("StrapL", [(-0.08, -0.10, 1.26), (-0.09, -0.12, 1.08), (-0.07, -0.08, 0.90)], 0.014, mats["overallbrown"]), root)
        parent_local(hose("StrapR", [(0.08, -0.10, 1.26), (0.09, -0.12, 1.08), (0.07, -0.08, 0.90)], 0.014, mats["overallbrown"]), root)
        parent_local(sphere("Spade", (0.12, -0.20, 0.62), 0.05, mats["cream"], (0.8, 0.25, 1.0), segs=8, rings=6), root)
        parent_local(sphere("Star", (-0.12, -0.20, 0.52), 0.045, mats["cream"], (1.0, 0.25, 1.0), segs=8, rings=6), root)
        parent_local(torus("Watch", (0.18, -0.08, 0.78), 0.045, 0.01, mats["brass"], rot=(math.radians(80), 0, 0)), root)
        parent_local(sphere("Dice", (-0.16, -0.10, 0.80), 0.03, mats["cream"], segs=8, rings=6), root)
    elif hero == "Patch":
        parent_local(sphere("Dress", (0, -0.02, 0.98), 0.20, mats["ink"], (1.05, 0.72, 1.15), segs=16, rings=10), root)
        parent_local(sphere("Skirt", (0, -0.02, 0.72), 0.22, mats["ink"], (1.2, 0.85, 0.7), segs=16, rings=10), root)
        parent_local(sphere("Collar", (0, -0.10, 1.20), 0.12, mats["nurse"], (1.3, 0.45, 0.45), segs=12, rings=8), root)
        reel("ChestReel", (0, -0.18, 1.02), 0.062, mats, root)
        parent_local(sphere("Armband", (-0.22, -0.02, 1.12), 0.06, mats["nurse"], (0.7, 0.7, 1.1), segs=10, rings=8), root)
        reel("ArmReel", (-0.26, -0.04, 1.12), 0.028, mats, root, rot=(0, math.radians(90), 0))
    elif hero == "Hex":
        parent_local(sphere("Bodice", (0, -0.02, 1.08), 0.16, mats["ink"], (1.0, 0.7, 1.15), segs=14, rings=10), root)
        parent_local(sphere("Gown", (0, 0.0, 0.72), 0.22, mats["ink"], (1.05, 0.8, 1.45), segs=16, rings=10), root)
        parent_local(sphere("Cape", (0, 0.10, 0.95), 0.26, mats["suit"], (1.2, 0.28, 1.55), segs=14, rings=10), root)
        parent_local(sphere("Lining", (0, 0.06, 0.78), 0.18, mats["accent"], (1.05, 0.18, 1.2), segs=12, rings=8), root)
        parent_local(torus("Brooch", (0, -0.14, 1.22), 0.035, 0.01, mats["brass"], rot=(math.radians(90), 0, 0)), root)
        parent_local(sphere("Gem", (0, -0.16, 1.22), 0.018, mats["hexglow"], segs=8, rings=6), root)
        parent_local(sphere("Cards", (-0.16, -0.08, 0.95), 0.05, mats["cream"], (0.7, 0.15, 1.0), segs=8, rings=6), root)
    else:
        parent_local(sphere("Chest", (0, -0.02, 1.10), 0.24, mats["overall"], (1.15, 0.8, 1.05), segs=16, rings=10), root)
        parent_local(sphere("BoltV", (0, -0.20, 1.12), 0.07, mats["volt"], (0.35, 0.2, 1.4), segs=8, rings=6), root)
        parent_local(sphere("BoltH", (0.02, -0.20, 1.08), 0.05, mats["volt"], (1.1, 0.2, 0.35), segs=8, rings=6), root)
        parent_local(hose("SuspenderL", [(-0.10, -0.12, 1.28), (-0.12, -0.16, 1.08), (-0.08, -0.10, 0.88)], 0.018, mats["ink"]), root)
        parent_local(hose("SuspenderR", [(0.10, -0.12, 1.28), (0.12, -0.16, 1.08), (0.08, -0.10, 0.88)], 0.018, mats["ink"]), root)
        parent_local(sphere("Pack", (0, 0.22, 1.16), 0.16, mats["metal"], (1.15, 0.7, 1.2), segs=12, rings=8), root)
        parent_local(sphere("PackBolt", (0, 0.32, 1.16), 0.05, mats["volt"], (0.4, 0.25, 1.2), segs=8, rings=6), root)
        parent_local(hose("Cable", [(0.12, 0.18, 1.05), (0.22, 0.05, 0.85), (0.16, -0.08, 0.72)], 0.016, mats["ink"]), root)
        parent_local(torus("Belt", (0, 0.0, 0.88), 0.22, 0.02, mats["ink"], rot=(math.radians(90), 0, 0)), root)

    head_z = 1.48 * tall
    if hero == "Hush":
        head_z = 1.52
    head = empty("Head", (0, 0, head_z))
    head.parent = root
    face(head, mats, hero, skin)
    hair(head, mats, hero)

    if hero == "Racket":
        fedora(root, mats, head_z + 0.22)
    elif hero in ("Brute", "Boiler"):
        cap(root, mats, head_z + 0.22)
    elif hero == "Smudge":
        cap(root, mats, head_z + 0.20)
    elif hero == "Patch":
        parent_local(sphere("NurseCap", (0, -0.02, head_z + 0.24), 0.18, mats["nurse"], (1.15, 0.85, 0.42), segs=14, rings=8), root)
        reel("CapReel", (0, -0.16, head_z + 0.26), 0.046, mats, root)
        parent_local(torus("EarringL", (-0.30, -0.02, head_z - 0.08), 0.04, 0.009, mats["brass"], rot=(0, math.radians(90), 0)), root)
        parent_local(torus("EarringR", (0.30, -0.02, head_z - 0.08), 0.04, 0.009, mats["brass"], rot=(0, math.radians(90), 0)), root)
    elif hero == "Hex":
        parent_local(cyl("HatBrim", (0, -0.02, head_z + 0.20), 0.40, 0.03, mats["ink"], verts=24), root)
        parent_local(cone("HatCone", (0, 0.02, head_z + 0.42), 0.20, 0.02, 0.42, mats["ink"], rot=(math.radians(-8), 0, 0), verts=18), root)
        parent_local(cyl("HatBand", (0, 0.0, head_z + 0.24), 0.18, 0.035, mats["accent"], verts=18), root)
        parent_local(torus("EarringL", (-0.28, -0.02, head_z - 0.06), 0.038, 0.008, mats["brass"], rot=(0, math.radians(90), 0)), root)
        parent_local(torus("EarringR", (0.28, -0.02, head_z - 0.06), 0.038, 0.008, mats["brass"], rot=(0, math.radians(90), 0)), root)
    elif hero == "Static":
        parent_local(sphere("Cap", (0, 0.0, head_z + 0.20), 0.22, mats["ink"], (1.05, 1.0, 0.5), segs=14, rings=8), root)

    sleeve = mats["shirt"]
    if hero in ("Hush", "Hex"):
        sleeve = mats["ink"]
    if hero == "Patch":
        sleeve = mats["nurse"]
    if hero == "Static":
        sleeve = mats["shirt"]
    if hero == "Jinx":
        sleeve = mats["cream"]
    if hero == "Boiler":
        sleeve = mats["shirt"]
    cuff = mats["ink"]
    shoe_scale = 1.45 if hero in ("Racket", "Brute", "Boiler", "Smudge", "Jinx", "Static") else 1.05
    heel = hero in ("Hush", "Patch", "Hex")
    toe = mats["stripe"] if hero in ("Racket", "Jinx", "Smudge", "Brute", "Static") else mats["boot"]
    arm(root, "ArmL", -1, bulk, sleeve, mats["glove"], cuff)
    arm_r = arm(root, "ArmR", 1, bulk, sleeve, mats["glove"], cuff)
    cloth = mats["overall"]
    if hero in ("Brute", "Smudge", "Jinx"):
        cloth = mats["overallbrown"]
    if hero in ("Hush", "Hex", "Patch"):
        cloth = mats["ink"]
    if hero == "Static":
        cloth = mats["overall"]
    leg(root, "LegL", -1, bulk, cloth, mats["boot"], toe, shoe_scale, heel)
    leg(root, "LegR", 1, bulk, cloth, mats["boot"], toe, shoe_scale, heel)

    if hero == "Jinx":
        for side, tag in ((-1, "L"), (1, "R")):
            sock = leg_sock(root, tag, side, mats)
            parent_local(sock, root)

    gun = empty("HeldGun", (0.28, -0.22, 0.92))
    gun.parent = root
    kind = {
        "Racket": "tommy", "Smudge": "tommy", "Jinx": "tommy", "Brute": "scatter",
        "Boiler": "sprayer", "Hex": "arccaster", "Hush": "needle", "Patch": "medgun", "Static": "voltcannon",
    }[hero]
    add_gun(gun, mats, kind, view=False, scale=0.85)
    # Keep the held gun with the firing arm so third-person aim still reads.
    gun.parent = arm_r
    gun.location = (0.0, -0.10, -0.55)
    gun.rotation_euler = (0.0, 0.0, math.radians(180))

    export("%s.glb" % hero.lower())
    print_bounds(hero)


def leg_sock(root, tag, side, mats):
    sock = empty("Sock" + tag, (side * 0.12, 0.0, 0.28))
    parent_local(cyl("SockBody", (0, 0, 0), 0.055, 0.16, mats["sock"], verts=12), sock)
    parent_local(torus("StripeA", (0, 0, 0.04), 0.058, 0.012, mats["stripe"], rot=(math.radians(90), 0, 0)), sock)
    parent_local(torus("StripeB", (0, 0, -0.02), 0.058, 0.012, mats["stripe"], rot=(math.radians(90), 0, 0)), sock)
    return sock


def add_gun(root, mats, kind, view=False, scale=1.0):
    s = 1.0 if view else -1.0

    def y(v):
        return v * s * scale

    def z(v):
        return v * scale

    def sc(v):
        return v * scale

    def put(obj):
        parent_local(obj, root)
        return obj

    if kind == "tommy":
        put(box("Receiver", (0, y(-0.02), z(0.02)), (sc(0.07), sc(0.34), sc(0.10)), mats["metal"], bevel=0.01))
        put(cyl("Barrel", (0, y(-0.40), z(0.04)), sc(0.016), sc(0.32), mats["metal"], rot=(math.radians(90), 0, 0), verts=14))
        put(cyl("Jacket", (0, y(-0.26), z(0.04)), sc(0.030), sc(0.18), mats["metal"], rot=(math.radians(90), 0, 0), verts=16))
        for i in range(6):
            put(torus("Fin%d" % i, (0, y(-0.18 - i * 0.024), z(0.04)), sc(0.034), sc(0.006), mats["trim"], rot=(math.radians(90), 0, 0)))
        drum = empty("Drum", (sc(0.07), y(-0.04), z(-0.02)))
        parent_local(drum, root)
        parent_local(cyl("DrumBody", (0, 0, 0), sc(0.085), sc(0.05), mats["metal"], rot=(0, math.radians(90), 0), verts=20), drum)
        parent_local(cyl("DrumHub", (sc(0.028), 0, 0), sc(0.026), sc(0.056), mats["brass"], rot=(0, math.radians(90), 0), verts=12), drum)
        put(box("Stock", (0, y(0.28), z(-0.01)), (sc(0.05), sc(0.24), sc(0.09)), mats["wood"], bevel=0.012))
        put(box("Grip", (0, y(0.10), z(-0.12)), (sc(0.04), sc(0.05), sc(0.14)), mats["wood"], rot=(math.radians(-18), 0, 0), bevel=0.008))
        put(box("Foregrip", (0, y(-0.16), z(-0.07)), (sc(0.03), sc(0.04), sc(0.10)), mats["wood"], bevel=0.006))
        put(box("Sight", (0, y(-0.50), z(0.07)), (sc(0.012), sc(0.02), sc(0.04)), mats["trim"], bevel=0.002))
        put(box("Guard", (0, y(0.02), z(-0.04)), (sc(0.03), sc(0.08), sc(0.012)), mats["trim"], bevel=0.002))
        bolt = empty("Bolt", (sc(0.045), y(-0.02), z(0.05)))
        parent_local(bolt, root)
        parent_local(box("BoltBody", (0, 0, 0), (sc(0.016), sc(0.08), sc(0.016)), mats["brass"], bevel=0.002), bolt)
    elif kind == "scatter":
        put(box("Receiver", (0, y(0.0), z(0.02)), (sc(0.07), sc(0.28), sc(0.10)), mats["metal"], bevel=0.01))
        put(cyl("Barrel", (0, y(-0.40), z(0.045)), sc(0.024), sc(0.44), mats["metal"], rot=(math.radians(90), 0, 0), verts=14))
        put(cyl("Tube", (0, y(-0.30), z(-0.005)), sc(0.016), sc(0.30), mats["metal"], rot=(math.radians(90), 0, 0), verts=12))
        pump = empty("Pump", (0, y(-0.18), z(-0.01)))
        parent_local(pump, root)
        parent_local(box("PumpBody", (0, 0, 0), (sc(0.07), sc(0.14), sc(0.06)), mats["wood"], bevel=0.01), pump)
        put(box("Stock", (0, y(0.26), z(-0.02)), (sc(0.05), sc(0.24), sc(0.09)), mats["wood"], bevel=0.012))
        put(box("Grip", (0, y(0.10), z(-0.12)), (sc(0.038), sc(0.05), sc(0.13)), mats["wood"], bevel=0.008))
        mag = empty("Mag", (0, y(-0.28), z(-0.04)))
        parent_local(mag, root)
        parent_local(cyl("Shell", (0, 0, 0), sc(0.012), sc(0.05), mats["accent"], rot=(math.radians(90), 0, 0), verts=8), mag)
    elif kind == "needle":
        put(box("Receiver", (0, y(0.0), z(0.02)), (sc(0.045), sc(0.30), sc(0.07)), mats["metal"], bevel=0.008))
        put(cyl("Barrel", (0, y(-0.46), z(0.03)), sc(0.012), sc(0.54), mats["metal"], rot=(math.radians(90), 0, 0), verts=12))
        put(cyl("Scope", (0, y(-0.02), z(0.09)), sc(0.02), sc(0.16), mats["trim"], rot=(math.radians(90), 0, 0), verts=12))
        put(cyl("Lens", (0, y(-0.11), z(0.09)), sc(0.018), sc(0.012), mats["glass"], rot=(math.radians(90), 0, 0), verts=10))
        put(box("Stock", (0, y(0.28), z(-0.01)), (sc(0.04), sc(0.24), sc(0.07)), mats["wood"], bevel=0.01))
        mag = empty("Mag", (0, y(0.0), z(-0.10)))
        parent_local(mag, root)
        parent_local(box("MagBody", (0, 0, 0), (sc(0.028), sc(0.05), sc(0.12)), mats["metal"], bevel=0.004), mag)
        bolt = empty("Bolt", (sc(0.032), y(0.02), z(0.04)))
        parent_local(bolt, root)
        parent_local(box("BoltBody", (0, 0, 0), (sc(0.014), sc(0.08), sc(0.014)), mats["brass"], bevel=0.002), bolt)
    elif kind == "sprayer":
        put(box("Receiver", (0, y(0.0), z(0.02)), (sc(0.08), sc(0.24), sc(0.11)), mats["metal"], bevel=0.01))
        put(cyl("Barrel", (0, y(-0.30), z(0.04)), sc(0.032), sc(0.28), mats["copper"], rot=(math.radians(90), 0, 0), verts=16))
        put(cyl("Nozzle", (0, y(-0.46), z(0.04)), sc(0.042), sc(0.08), mats["brass"], rot=(math.radians(90), 0, 0), verts=14))
        for i in range(4):
            put(torus("Ring%d" % i, (0, y(-0.22 - i * 0.04), z(0.04)), sc(0.036), sc(0.006), mats["brass"], rot=(math.radians(90), 0, 0)))
        tank = empty("Tank", (0, y(0.02), z(-0.12)))
        parent_local(tank, root)
        parent_local(cyl("TankBody", (0, 0, 0), sc(0.05), sc(0.16), mats["accent"], rot=(math.radians(90), 0, 0), verts=14), tank)
        put(sphere("Gauge", (sc(0.055), y(0.04), z(0.09)), sc(0.03), mats["brass"], segs=10, rings=8))
        put(box("Stock", (0, y(0.22), z(-0.01)), (sc(0.05), sc(0.16), sc(0.08)), mats["wood"], bevel=0.01))
        put(box("Grip", (0, y(0.09), z(-0.11)), (sc(0.036), sc(0.045), sc(0.12)), mats["wood"], bevel=0.006))
        bolt = empty("Bolt", (sc(0.048), y(-0.02), z(0.06)))
        parent_local(bolt, root)
        parent_local(box("Lever", (0, 0, 0), (sc(0.014), sc(0.08), sc(0.014)), mats["brass"], bevel=0.002), bolt)
    elif kind == "medgun":
        put(box("Receiver", (0, y(0.0), z(0.02)), (sc(0.07), sc(0.26), sc(0.09)), mats["metal"], bevel=0.01))
        put(cyl("Barrel", (0, y(-0.28), z(0.03)), sc(0.026), sc(0.22), mats["nurse"], rot=(math.radians(90), 0, 0), verts=14))
        put(cyl("Band", (0, y(-0.20), z(0.03)), sc(0.032), sc(0.035), mats["brass"], rot=(math.radians(90), 0, 0), verts=14))
        reel("GunReel", (0, y(-0.20), z(0.07)), sc(0.028), mats, root)
        tank = empty("Tank", (0, y(0.02), z(0.10)))
        parent_local(tank, root)
        parent_local(cyl("Vial", (0, 0, 0), sc(0.026), sc(0.14), mats["cross"], rot=(math.radians(90), 0, 0), verts=12), tank)
        parent_local(cyl("VialCap", (0, y(-0.08), 0), sc(0.028), sc(0.02), mats["brass"], rot=(math.radians(90), 0, 0), verts=10), tank)
        put(box("Stock", (0, y(0.20), z(-0.01)), (sc(0.04), sc(0.16), sc(0.07)), mats["wood"], bevel=0.01))
        put(box("Grip", (0, y(0.08), z(-0.11)), (sc(0.034), sc(0.045), sc(0.12)), mats["wood"], bevel=0.006))
        mag = empty("Mag", (0, y(0.0), z(-0.10)))
        parent_local(mag, root)
        parent_local(cyl("Canister", (0, 0, 0), sc(0.024), sc(0.10), mats["nurse"], verts=10), mag)
        put(cyl("NeedleTip", (0, y(-0.42), z(0.03)), sc(0.007), sc(0.08), mats["metal"], rot=(math.radians(90), 0, 0), verts=8))
    elif kind == "arccaster":
        put(box("Receiver", (0, y(0.0), z(0.02)), (sc(0.06), sc(0.20), sc(0.08)), mats["ink"], bevel=0.01))
        put(cyl("Barrel", (0, y(-0.26), z(0.035)), sc(0.02), sc(0.24), mats["metal"], rot=(math.radians(90), 0, 0), verts=14))
        for i in range(3):
            put(torus("Coil%d" % i, (0, y(-0.16 - i * 0.045), z(0.035)), sc(0.032), sc(0.007), mats["brass"], rot=(math.radians(90), 0, 0)))
        put(sphere("Eye", (0, y(-0.40), z(0.035)), sc(0.034), mats["hexglow"], segs=12, rings=8))
        put(torus("EyeRing", (0, y(-0.38), z(0.035)), sc(0.038), sc(0.007), mats["brass"], rot=(math.radians(90), 0, 0)))
        put(box("Grip", (0, y(0.08), z(-0.12)), (sc(0.034), sc(0.045), sc(0.13)), mats["wood"], rot=(math.radians(-16), 0, 0), bevel=0.006))
        put(box("Stock", (0, y(0.16), z(-0.02)), (sc(0.035), sc(0.10), sc(0.06)), mats["ink"], bevel=0.008))
        drum = empty("Drum", (0, y(-0.02), z(-0.01)))
        parent_local(drum, root)
        parent_local(cyl("Cylinder", (0, 0, 0), sc(0.042), sc(0.055), mats["metal"], rot=(0, math.radians(90), 0), verts=12), drum)
    else:
        put(box("Receiver", (0, y(0.0), z(0.02)), (sc(0.09), sc(0.26), sc(0.12)), mats["metal"], bevel=0.012))
        put(cyl("Barrel", (0, y(-0.32), z(0.04)), sc(0.04), sc(0.30), mats["metal"], rot=(math.radians(90), 0, 0), verts=16))
        put(cyl("MuzzleRing", (0, y(-0.48), z(0.04)), sc(0.05), sc(0.05), mats["brass"], rot=(math.radians(90), 0, 0), verts=16))
        put(box("BoltMark", (sc(0.05), y(-0.02), z(0.04)), (sc(0.012), sc(0.05), sc(0.07)), mats["volt"], bevel=0.002))
        tank = empty("Tank", (0, y(0.02), z(-0.12)))
        parent_local(tank, root)
        parent_local(cyl("Cell", (0, 0, 0), sc(0.045), sc(0.14), mats["volt"], rot=(math.radians(90), 0, 0), verts=12), tank)
        put(box("Stock", (0, y(0.22), z(-0.01)), (sc(0.05), sc(0.16), sc(0.08)), mats["ink"], bevel=0.01))
        put(box("Grip", (0, y(0.08), z(-0.12)), (sc(0.036), sc(0.045), sc(0.13)), mats["ink"], bevel=0.006))
        put(torus("Handle", (0, y(0.0), z(0.12)), sc(0.05), sc(0.01), mats["brass"], rot=(0, math.radians(90), 0)))

    muzzle_y = -0.58
    if kind == "needle":
        muzzle_y = -0.70
    elif kind == "medgun":
        muzzle_y = -0.48
    elif kind == "arccaster":
        muzzle_y = -0.46
    elif kind == "voltcannon":
        muzzle_y = -0.52
    muzzle = empty("Muzzle", (0, y(muzzle_y), z(0.035)))
    parent_local(muzzle, root)


def add_view_hand(root, name, loc, mats, mirror=1.0):
    hand = empty(name, loc)
    parent_local(hand, root)
    glove(hand, 0.62, mats["glove"], mats["ink"])
    parent_local(hose("Sleeve", [(0.0, 0.05, 0.02), (0.03 * mirror, 0.12, -0.01), (0.04 * mirror, 0.20, -0.04)], 0.028, mats["overall"]), hand)
    return hand


def build_world_gun(kind):
    reset()
    mats = palette()
    root = empty(kind)
    add_gun(root, mats, kind, view=False, scale=1.0)
    export(kind + ".glb")


def build_view_gun(kind, filename=None):
    reset()
    mats = palette()
    root = empty("View" + kind.capitalize())
    add_gun(root, mats, kind, view=True, scale=1.0)
    add_view_hand(root, "HandR", (0.03, 0.10, -0.10), mats, 1.0)
    add_view_hand(root, "HandL", (-0.03, -0.14, -0.05), mats, -1.0)
    export((filename or ("view_%s" % kind)) + ".glb")


def print_bounds(label):
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        for corner in obj.bound_box:
            world = obj.matrix_world @ Vector(corner)
            mins.x, mins.y, mins.z = min(mins.x, world.x), min(mins.y, world.y), min(mins.z, world.z)
            maxs.x, maxs.y, maxs.z = max(maxs.x, world.x), max(maxs.y, world.y), max(maxs.z, world.z)
    print("BOUNDS", label, "z", round(mins.z, 3), round(maxs.z, 3), "height", round(maxs.z - mins.z, 3))


def export(name):
    path = os.path.join(OUT, name)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    print("WROTE", path, os.path.getsize(path))


def main():
    only = os.environ.get("OFFSCRIPT_ONLY", "")
    heroes = [only] if only in HEROES else HEROES
    for hero in heroes:
        build_hero(hero)
    if only:
        return
    for gun in GUNS:
        build_world_gun(gun)
        build_view_gun(gun)
    build_view_gun("medgun", "view_patch")
    build_view_gun("arccaster", "view_hex")
    build_view_gun("voltcannon", "view_static")
    build_view_gun("needle", "view_hush")


if __name__ == "__main__":
    main()

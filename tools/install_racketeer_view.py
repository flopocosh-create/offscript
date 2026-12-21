"""Install The Racketeer as the first-person tommy viewmodel."""
import math
import os

import bmesh
import bpy
from mathutils import Vector

SRC = "/tmp/racketeer-raw.glb"
GRADED = "/tmp/racketeer-albedo-graded.jpg"
OUT = "/agent/repos/tmp-3ac4c92ce5ace168/assets/models/view_tommy.glb"
SLEEVE = "/tmp/racketeer-sleeve.png"
TARGET_LENGTH = 0.52
# Godot maps Blender +Y to camera-forward -Z. A positive Y shift moves the
# stock away from the near plane so the butt plate stays in frame.
SHIFT = Vector((-0.05, 0.12, 0.07))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, rough=0.55):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    m.diffuse_color = (*color, 1.0)
    return m


def image_mat(name, path, rough=0.45):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    links = m.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(path)
    links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    return m


def empty(name, loc=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    obj.location = loc
    bpy.context.scene.collection.objects.link(obj)
    return obj


def parent_keep(child, parent):
    bpy.context.view_layer.update()
    child.parent = parent
    child.matrix_parent_inverse = parent.matrix_world.inverted()


def mesh_bounds(obj):
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for c in obj.bound_box:
        w = obj.matrix_world @ Vector(c)
        mins.x, mins.y, mins.z = min(mins.x, w.x), min(mins.y, w.y), min(mins.z, w.z)
        maxs.x, maxs.y, maxs.z = max(maxs.x, w.x), max(maxs.y, w.y), max(maxs.z, w.z)
    return mins, maxs


def apply_transforms(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)


def add_mesh(name, primitive, loc, scale, material, rot=(0, 0, 0), verts=16):
    if primitive == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=1.0, location=loc)
    elif primitive == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=1.0, depth=1.0, location=loc)
    elif primitive == "torus":
        bpy.ops.mesh.primitive_torus_add(
            major_radius=1.0, minor_radius=0.07, major_segments=verts, minor_segments=10, location=loc
        )
    else:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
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


def write_drum_texture(path):
    import struct
    import zlib

    w = h = 256
    rows = []
    for y in range(h):
        row = bytearray([0])
        for x in range(w):
            u = (x + 0.5) / w
            v = (y + 0.5) / h
            ring = abs(((u * 18.0) % 1.0) - 0.5)
            shade = 16 + int(10 * ring) + int(6 * abs(v - 0.5))
            row += bytes((shade, max(0, shade - 1), max(0, shade - 3)))
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    open(path, "wb").write(png)


def write_gold_texture(path):
    import struct
    import zlib

    w = h = 64
    rows = []
    for y in range(h):
        row = bytearray([0])
        for x in range(w):
            shade = 196 + ((x * 3 + y * 5) % 18)
            row += bytes((shade, int(shade * 0.72), int(shade * 0.28)))
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    open(path, "wb").write(png)


def paint_ivory_grips(gun, ivory):
    image = bpy.data.images.load(GRADED)
    width, height = image.size
    pixels = list(image.pixels)
    mesh = gun.data
    mesh.calc_loop_triangles()
    uv_layer = mesh.uv_layers.active
    if uv_layer is None:
        print("NO_UV")
        return
    if len(mesh.materials) < 2:
        mesh.materials.append(ivory)
    ivory_index = list(mesh.materials).index(ivory)
    painted = 0
    for poly in mesh.polygons:
        center = gun.matrix_world @ poly.center
        grip = SHIFT.y - 0.16 < center.y < SHIFT.y - 0.04 and center.z < SHIFT.z + 0.02
        fore = SHIFT.y + 0.05 < center.y < SHIFT.y + 0.16 and center.z < SHIFT.z + 0.03
        if not (grip or fore):
            continue
        u = v = 0.0
        for loop_index in poly.loop_indices:
            uv = uv_layer.data[loop_index].uv
            u += uv.x
            v += uv.y
        u /= len(poly.loop_indices)
        v /= len(poly.loop_indices)
        x = min(width - 1, max(0, int(u * width)))
        y = min(height - 1, max(0, int(v * height)))
        i = (y * width + x) * 4
        luma = 0.299 * pixels[i] + 0.587 * pixels[i + 1] + 0.114 * pixels[i + 2]
        if luma > 0.38:
            poly.material_index = ivory_index
            painted += 1
    print("IVORY_FACES", painted)


def replace_gun_albedo(gun):
    image = bpy.data.images.load(GRADED)
    for slot in gun.material_slots:
        material = slot.material
        if material is None or not material.use_nodes:
            continue
        for node in material.node_tree.nodes:
            if node.type == "TEX_IMAGE":
                node.image = image


def cut_spoked_drum(gun):
    bm = bmesh.new()
    bm.from_mesh(gun.data)
    bm.faces.ensure_lookup_table()
    kill = []
    for face in bm.faces:
        c = face.calc_center_median()
        if abs(c.x) > 0.025 and -0.048 < c.y < 0.065 and c.z < 0.026:
            kill.append(face)
    print("CUT_DRUM_FACES", len(kill))
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bm.to_mesh(gun.data)
    bm.free()
    gun.data.update()


def region_center(gun, pred):
    pts = []
    for vert in gun.data.vertices:
        world = gun.matrix_world @ vert.co
        if pred(world):
            pts.append(world)
    if not pts:
        return None
    acc = Vector((0, 0, 0))
    for p in pts:
        acc += p
    return acc / len(pts), len(pts)


def add_hand(name, loc, mirror, glove, sleeve, cuff):
    root = empty(name, loc)
    ox, oy, oz = loc

    def at(dx, dy, dz):
        return (ox + dx * mirror, oy + dy, oz + dz)

    palm = add_mesh(name + "Palm", "sphere", at(0.0, 0.0, 0.0), (0.020, 0.016, 0.028), glove)
    parent_keep(palm, root)
    # Fingers curl across the ivory grip so the hand reads as a hold.
    for i, z in enumerate((0.012, 0.004, -0.004, -0.012)):
        base = add_mesh(
            f"{name}Finger{i}",
            "sphere",
            at(0.010, -0.010, z),
            (0.007, 0.008, 0.008),
            glove,
        )
        parent_keep(base, root)
        tip = add_mesh(
            f"{name}Tip{i}",
            "sphere",
            at(0.016, 0.002, z - 0.001),
            (0.006, 0.007, 0.007),
            glove,
        )
        parent_keep(tip, root)
    thumb = add_mesh(name + "Thumb", "sphere", at(-0.004, -0.012, 0.014), (0.007, 0.008, 0.011), glove)
    parent_keep(thumb, root)
    wrist = add_mesh(name + "Wrist", "sphere", at(0.0, 0.004, -0.022), (0.018, 0.016, 0.016), glove)
    parent_keep(wrist, root)
    cuff_obj = add_mesh(
        name + "Cuff",
        "cyl",
        at(0.0, 0.008, -0.034),
        (0.020, 0.020, 0.018),
        cuff,
        rot=(math.radians(82), 0, 0),
    )
    parent_keep(cuff_obj, root)
    sleeve_obj = add_mesh(
        name + "Sleeve",
        "cyl",
        at(0.0, 0.004, -0.030),
        (0.020, 0.020, 0.055),
        sleeve,
        rot=(math.radians(82), 0, math.radians(3 * mirror)),
    )
    parent_keep(sleeve_obj, root)
    return root


def main():
    reset()
    bpy.ops.import_scene.gltf(filepath=SRC)
    gun = [o for o in bpy.data.objects if o.type == "MESH"][0]
    gun.name = "Racketeer"
    replace_gun_albedo(gun)
    mins, maxs = mesh_bounds(gun)
    scale = TARGET_LENGTH / (maxs.y - mins.y)
    gun.scale = (scale, scale, scale)
    apply_transforms(gun)
    mins, maxs = mesh_bounds(gun)
    gun.location -= (mins + maxs) * 0.5
    apply_transforms(gun)
    cut_spoked_drum(gun)
    gun.location = SHIFT
    apply_transforms(gun)
    ivory = mat("Ivory", (0.86, 0.80, 0.68), 0.48)
    paint_ivory_grips(gun, ivory)
    mins, maxs = mesh_bounds(gun)
    print("FIT", tuple(round(v, 4) for v in mins), tuple(round(v, 4) for v in maxs))

    drum_hit = region_center(gun, lambda p: abs(p.x) < 0.02 and SHIFT.y - 0.04 < p.y < SHIFT.y + 0.05 and p.z < SHIFT.z - 0.02)
    grip_hit = region_center(
        gun,
        lambda p: SHIFT.y - 0.16 < p.y < SHIFT.y - 0.05 and p.z < SHIFT.z - 0.01,
    )
    fore_hit = region_center(
        gun,
        lambda p: SHIFT.y + 0.04 < p.y < SHIFT.y + 0.14 and p.z < SHIFT.z + 0.01,
    )
    print("DRUM_HINT", drum_hit)
    print("GRIP_HINT", grip_hit)
    print("FORE_HINT", fore_hit)

    root = empty("ViewTommy")
    parent_keep(gun, root)

    write_drum_texture("/tmp/racketeer-drum.png")
    write_gold_texture("/tmp/racketeer-gold.png")
    drum_mat = image_mat("RacketeerDrum", "/tmp/racketeer-drum.png", 0.5)
    gold = image_mat("RacketeerGold", "/tmp/racketeer-gold.png", 0.32)
    # Original drum center after the same fit, then the framing shift.
    drum_at = Vector((0.0, 0.016 * scale, 0.088 * scale - 0.1236 * scale)) + SHIFT
    print("DRUM_AT", tuple(round(v, 4) for v in drum_at))
    drum = empty("Drum", tuple(drum_at))
    parent_keep(drum, root)
    radius = 0.044
    half_w = 0.040
    body = add_mesh(
        "DrumBody",
        "cyl",
        tuple(drum_at),
        (radius, radius, half_w * 2.0),
        drum_mat,
        rot=(0, math.radians(90), 0),
        verts=48,
    )
    parent_keep(body, drum)
    for side, sign in (("L", -1.0), ("R", 1.0)):
        face = add_mesh(
            "DrumFace" + side,
            "cyl",
            (drum_at.x + sign * (half_w - 0.002), drum_at.y, drum_at.z),
            (radius - 0.006, radius - 0.006, 0.004),
            drum_mat,
            rot=(0, math.radians(90), 0),
            verts=48,
        )
        parent_keep(face, drum)
        rim = add_mesh(
            "DrumRim" + side,
            "torus",
            (drum_at.x + sign * half_w, drum_at.y, drum_at.z),
            (radius - 0.002, radius - 0.002, radius - 0.002),
            gold,
            rot=(0, math.radians(90), 0),
            verts=48,
        )
        parent_keep(rim, drum)
    hub = add_mesh(
        "DrumHub",
        "cyl",
        (drum_at.x - half_w - 0.003, drum_at.y, drum_at.z),
        (0.012, 0.012, 0.008),
        gold,
        rot=(0, math.radians(90), 0),
        verts=20,
    )
    parent_keep(hub, drum)
    axle = add_mesh(
        "DrumAxle",
        "cyl",
        (drum_at.x - half_w - 0.006, drum_at.y, drum_at.z),
        (0.005, 0.005, 0.01),
        gold,
        rot=(0, math.radians(90), 0),
        verts=12,
    )
    parent_keep(axle, drum)

    muzzle = empty("Muzzle", (SHIFT.x, maxs.y + 0.002, maxs.z - 0.012))
    parent_keep(muzzle, root)

    glove = mat("Glove", (0.90, 0.86, 0.76), 0.58)
    sleeve = image_mat("Suit", SLEEVE, 0.7)
    cuff = mat("Shirt", (0.88, 0.84, 0.74), 0.55)

    grip = grip_hit[0] if grip_hit else Vector((SHIFT.x, SHIFT.y - 0.10, SHIFT.z - 0.04))
    fore = fore_hit[0] if fore_hit else Vector((SHIFT.x, SHIFT.y + 0.09, SHIFT.z - 0.02))
    # Sit the palm on the camera side of each ivory grip, at grip height.
    # Keep the right glove on the camera side of the pistol grip, below the receiver.
    # Godot shows the -X side. Keep the right glove on that face of the pistol grip.
    hand_r = add_hand("HandR", (grip.x - 0.032, grip.y + 0.028, grip.z - 0.002), 1.0, glove, sleeve, cuff)
    parent_keep(hand_r, root)
    # Foregrip sits ahead of the drum. Keep the left hand on that ivory, above the drum face.
    hand_l = add_hand("HandL", (fore.x - 0.022, fore.y - 0.012, fore.z + 0.008), -1.0, glove, sleeve, cuff)
    parent_keep(hand_l, root)

    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True)
    print("EXPORTED", OUT, os.path.getsize(OUT))


if __name__ == "__main__":
    main()

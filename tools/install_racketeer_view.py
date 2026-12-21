"""Install The Racketeer as the first-person tommy viewmodel."""
import math
import os

import bmesh
import bpy
from mathutils import Vector

SRC = "/tmp/racketeer-raw.glb"
GRADED = "/tmp/racketeer-albedo-graded.jpg"
IVORY_ALBEDO = "/tmp/racketeer-albedo-ivory.jpg"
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
            major_radius=1.0, minor_radius=0.028, major_segments=verts, minor_segments=8, location=loc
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


def write_ivory_texture(path):
    import struct
    import zlib

    w = h = 64
    rows = []
    for y in range(h):
        row = bytearray([0])
        for x in range(w):
            wave = int(6 * abs(((x * 0.17 + y * 0.11) % 1.0) - 0.5))
            row += bytes((248 - wave, 242 - wave, 226 - wave))
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    open(path, "wb").write(png)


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
            shade = 8 + int(4 * ring)
            row += bytes((shade, shade, max(0, shade - 1)))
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
            shade = 168 + ((x * 3 + y * 5) % 14)
            row += bytes((shade, int(shade * 0.74), int(shade * 0.30)))
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    open(path, "wb").write(png)


def _grip_face(center):
    # Only the hanging ivory. A taller box eats the stock and the receiver.
    pistol = -0.004 < center.y < 0.090 and 0.006 < center.z < 0.078 and abs(center.x - SHIFT.x) < 0.016
    fore = 0.180 < center.y < 0.256 and 0.014 < center.z < 0.078 and abs(center.x - SHIFT.x) < 0.016
    return pistol or fore


def paint_ivory_grips(gun):
    """Recolor the tan grip islands to pale ivory. The viewmodel shader grades
    the gun from one albedo, so a second material never reaches the camera."""
    image = bpy.data.images.load(GRADED)
    width, height = image.size
    pixels = list(image.pixels)
    mesh = gun.data
    uv_layer = mesh.uv_layers.active
    if uv_layer is None:
        print("NO_UV")
        return
    mesh.calc_loop_triangles()
    mask = bytearray(width * height)
    marked = 0
    for tri in mesh.loop_triangles:
        poly = mesh.polygons[tri.polygon_index]
        center = gun.matrix_world @ poly.center
        if not _grip_face(center):
            continue
        uvs = [uv_layer.data[i].uv for i in tri.loops]
        xs = [uv.x * width for uv in uvs]
        ys = [uv.y * height for uv in uvs]
        min_x = max(0, int(min(xs)) - 1)
        max_x = min(width - 1, int(max(xs)) + 1)
        min_y = max(0, int(min(ys)) - 1)
        max_y = min(height - 1, int(max(ys)) + 1)
        ax, ay = xs[0], ys[0]
        bx, by = xs[1], ys[1]
        cx, cy = xs[2], ys[2]
        denom = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(denom) < 1e-8:
            continue
        for py in range(min_y, max_y + 1):
            for px in range(min_x, max_x + 1):
                w1 = ((by - cy) * (px + 0.5 - cx) + (cx - bx) * (py + 0.5 - cy)) / denom
                w2 = ((cy - ay) * (px + 0.5 - cx) + (ax - cx) * (py + 0.5 - cy)) / denom
                w3 = 1.0 - w1 - w2
                if w1 < -0.08 or w2 < -0.08 or w3 < -0.08:
                    continue
                mask[py * width + px] = 1
                marked += 1
    # Cover island edges the triangle walk can miss.
    dilated = bytearray(mask)
    for y in range(1, height - 1):
        row = y * width
        for x in range(1, width - 1):
            if mask[row + x]:
                continue
            if (
                mask[row + x - 1]
                or mask[row + x + 1]
                or mask[row - width + x]
                or mask[row + width + x]
            ):
                dilated[row + x] = 1
    mask = dilated
    recolored = 0
    for index, bit in enumerate(mask):
        if not bit:
            continue
        i = index * 4
        r, g, b = pixels[i], pixels[i + 1], pixels[i + 2]
        # Only the warm grip leather/ivory. Leave black metal and gold alone.
        if not (r > 0.28 and r > g and g >= b - 0.02 and (r - b) > 0.06):
            continue
        luma = 0.299 * r + 0.587 * g + 0.114 * b
        # Keep the engraved scroll as a darker ivory line, not a brown stain.
        shade = max(0.0, min(1.0, (luma - 0.16) / 0.58))
        pixels[i] = 0.78 + 0.20 * shade
        pixels[i + 1] = 0.74 + 0.22 * shade
        pixels[i + 2] = 0.64 + 0.28 * shade
        recolored += 1
    image.pixels = pixels
    image.filepath_raw = IVORY_ALBEDO
    image.file_format = "JPEG"
    image.save()
    print("IVORY_TEXELS", recolored, "RASTER", marked)


def extract_ivory_grips(gun, ivory):
    """Pull the grip faces onto their own mesh so they stay ivory.

    The viewmodel shader grades one albedo for the whole gun mesh, so a second
    material on that mesh never reaches the camera.
    """
    image = bpy.data.images.load(GRADED)
    width, height = image.size
    pixels = list(image.pixels)
    mesh = gun.data
    uv_layer = mesh.uv_layers.active
    chosen = set()
    for poly in mesh.polygons:
        center = gun.matrix_world @ poly.center
        if uv_layer is None or not _grip_face(center):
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
        r, g, b = pixels[i], pixels[i + 1], pixels[i + 2]
        # The grip boxes are tight. Take every face in them so no tan shell stays in front.
        chosen.add(poly.index)
    print("IVORY_GRIP_FACES", len(chosen), "OF", len(mesh.polygons))
    if not chosen or len(chosen) > 12000:
        print("IVORY_GRIP_ABORT")
        return None

    src = bmesh.new()
    src.from_mesh(mesh)
    src.faces.ensure_lookup_table()
    src.normal_update()
    grip_bm = bmesh.new()
    uv_src = src.loops.layers.uv.active
    uv_dst = grip_bm.loops.layers.uv.new("UVMap")
    vert_map = {}
    for face in src.faces:
        if face.index not in chosen:
            continue
        new_verts = []
        for vert in face.verts:
            if vert.index not in vert_map:
                # Sit a hair outside the old grip so leftover tan faces cannot show through.
                vert_map[vert.index] = grip_bm.verts.new(vert.co + vert.normal * 0.0006)
            new_verts.append(vert_map[vert.index])
        new_face = grip_bm.faces.new(new_verts)
        new_face.smooth = True
        if uv_src is not None:
            for loop, new_loop in zip(face.loops, new_face.loops):
                new_loop[uv_dst].uv = loop[uv_src].uv
    grip_mesh = bpy.data.meshes.new("IvoryGrips")
    grip_bm.to_mesh(grip_mesh)
    grip_bm.free()
    grip = bpy.data.objects.new("IvoryGrips", grip_mesh)
    bpy.context.scene.collection.objects.link(grip)
    grip.matrix_world = gun.matrix_world.copy()
    grip_mesh.materials.append(ivory)

    kill = [face for face in src.faces if face.index in chosen]
    bmesh.ops.delete(src, geom=kill, context="FACES")
    src.to_mesh(mesh)
    src.free()
    mesh.update()
    print("GUN_FACES_LEFT", len(mesh.polygons))
    return grip


def replace_gun_albedo(gun, path=GRADED):
    image = bpy.data.images.load(path)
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


def add_hand(name, grip, mirror, glove, sleeve, cuff):
    """Wrap a white glove around a vertical ivory grip.

    The camera sees the -X side. The palm sits on that side, fingers curl
    around the front and onto the far side, and the thumb locks the near edge.
    """
    gx, gy, gz = grip
    root = empty(name, (gx, gy, gz))

    def place(dx, dy, dz):
        return (gx + dx, gy + dy, gz + dz)

    # Palm sits just off the camera side. Fingers cross the ivory face so the hold reads.
    palm = add_mesh(name + "Palm", "sphere", place(-0.016 * mirror, -0.004, -0.004), (0.011, 0.013, 0.020), glove)
    parent_keep(palm, root)
    for i, z in enumerate((0.015, 0.005, -0.005, -0.015)):
        knuckle = add_mesh(
            f"{name}Finger{i}",
            "sphere",
            place(-0.010 * mirror, 0.004, z),
            (0.006, 0.007, 0.006),
            glove,
        )
        parent_keep(knuckle, root)
        mid = add_mesh(
            f"{name}Mid{i}",
            "sphere",
            place(0.002 * mirror, 0.012, z),
            (0.006, 0.007, 0.006),
            glove,
        )
        parent_keep(mid, root)
        tip = add_mesh(
            f"{name}Tip{i}",
            "sphere",
            place(0.012 * mirror, 0.002, z - 0.001),
            (0.0055, 0.006, 0.0055),
            glove,
        )
        parent_keep(tip, root)
    thumb = add_mesh(
        name + "Thumb",
        "sphere",
        place(-0.006 * mirror, -0.012, 0.016),
        (0.0065, 0.007, 0.010),
        glove,
    )
    parent_keep(thumb, root)
    wrist = add_mesh(name + "Wrist", "sphere", place(-0.016 * mirror, -0.006, -0.030), (0.014, 0.014, 0.014), glove)
    parent_keep(wrist, root)
    # Cuff overlaps the wrist so the glove and sleeve read as one arm.
    cuff_obj = add_mesh(
        name + "Cuff",
        "cyl",
        place(-0.018 * mirror, -0.004, -0.048),
        (0.018, 0.018, 0.028),
        cuff,
        rot=(math.radians(6), 0, math.radians(-4 * mirror)),
    )
    parent_keep(cuff_obj, root)
    # Long sleeve starts inside the cuff and runs off the bottom of the frame.
    sleeve_obj = add_mesh(
        name + "Sleeve",
        "cyl",
        place(-0.022 * mirror, 0.002, -0.168),
        (0.020, 0.020, 0.26),
        sleeve,
        rot=(math.radians(8), math.radians(3 * mirror), math.radians(-6 * mirror)),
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
    drum_pts = []
    for vert in gun.data.vertices:
        world = gun.matrix_world @ vert.co
        if abs(world.x) > 0.018 and -0.04 < world.y < 0.06 and world.z < 0.03:
            drum_pts.append(world.copy())
    if drum_pts:
        drum_local = sum(drum_pts, Vector()) / len(drum_pts)
        drum_radius = 0.5 * max(
            max(p.y for p in drum_pts) - min(p.y for p in drum_pts),
            max(p.z for p in drum_pts) - min(p.z for p in drum_pts),
        )
        drum_half = 0.5 * (max(p.x for p in drum_pts) - min(p.x for p in drum_pts))
    else:
        drum_local = Vector((0.0, 0.016, -0.036))
        drum_radius = 0.048
        drum_half = 0.042
    print("DRUM_LOCAL", tuple(round(v, 4) for v in drum_local), round(drum_radius, 4), round(drum_half, 4), len(drum_pts))
    cut_spoked_drum(gun)
    gun.location = SHIFT
    apply_transforms(gun)
    paint_ivory_grips(gun)
    replace_gun_albedo(gun, IVORY_ALBEDO)
    write_ivory_texture("/tmp/racketeer-ivory.png")
    ivory = image_mat("Ivory", "/tmp/racketeer-ivory.png", 0.42)
    grips = extract_ivory_grips(gun, ivory)
    mins, maxs = mesh_bounds(gun)
    print("FIT", tuple(round(v, 4) for v in mins), tuple(round(v, 4) for v in maxs))

    grip_hit = region_center(
        gun,
        lambda p: -0.005 < p.y < 0.082 and p.z < 0.055,
    )
    fore_hit = region_center(
        gun,
        lambda p: 0.188 < p.y < 0.250 and p.z < 0.062,
    )
    print("GRIP_HINT", grip_hit)
    print("FORE_HINT", fore_hit)

    root = empty("ViewTommy")
    parent_keep(gun, root)
    if grips is not None:
        parent_keep(grips, root)

    write_drum_texture("/tmp/racketeer-drum.png")
    write_gold_texture("/tmp/racketeer-gold.png")
    drum_mat = image_mat("RacketeerDrum", "/tmp/racketeer-drum.png", 0.55)
    gold = image_mat("RacketeerGold", "/tmp/racketeer-gold.png", 0.28)
    drum_at = drum_local + SHIFT
    print("DRUM_AT", tuple(round(v, 4) for v in drum_at))
    drum = empty("Drum", tuple(drum_at))
    parent_keep(drum, root)
    # Match the measured sheet drum: solid black face, thin gold rim, small hub.
    radius = max(0.046, min(0.052, drum_radius))
    half_w = max(0.036, min(0.046, drum_half))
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
            (drum_at.x + sign * (half_w - 0.001), drum_at.y, drum_at.z),
            (radius - 0.004, radius - 0.004, 0.003),
            drum_mat,
            rot=(0, math.radians(90), 0),
            verts=48,
        )
        parent_keep(face, drum)
        rim = add_mesh(
            "DrumRim" + side,
            "torus",
            (drum_at.x + sign * (half_w + 0.001), drum_at.y, drum_at.z),
            (radius - 0.001, radius - 0.001, radius - 0.001),
            gold,
            rot=(0, math.radians(90), 0),
            verts=48,
        )
        parent_keep(rim, drum)
    hub = add_mesh(
        "DrumHub",
        "cyl",
        (drum_at.x - half_w - 0.002, drum_at.y, drum_at.z),
        (0.009, 0.009, 0.006),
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

    grip = grip_hit[0] if grip_hit else Vector((SHIFT.x, 0.04, 0.034))
    fore = fore_hit[0] if fore_hit else Vector((SHIFT.x, 0.22, 0.042))
    print("HAND_R", tuple(round(v, 4) for v in grip))
    print("HAND_L", tuple(round(v, 4) for v in fore))
    # Nudge each glove onto the ivory so the fingers cross the grip instead of sitting beside it.
    hand_r = add_hand("HandR", (grip.x + 0.006, grip.y + 0.004, grip.z), 1.0, glove, sleeve, cuff)
    parent_keep(hand_r, root)
    hand_l = add_hand("HandL", (fore.x + 0.004, fore.y - 0.002, fore.z - 0.004), -1.0, glove, sleeve, cuff)
    parent_keep(hand_l, root)

    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True)
    print("EXPORTED", OUT, os.path.getsize(OUT))


if __name__ == "__main__":
    main()

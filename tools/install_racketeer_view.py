"""Install The Racketeer as the first-person tommy viewmodel."""
import math
import os

import bmesh
import bpy
from mathutils import Vector

SRC = "/tmp/racketeer-raw.glb"
OUT = "/agent/repos/tmp-3ac4c92ce5ace168/assets/models/view_tommy.glb"
TARGET_LENGTH = 0.56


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


def image_mat(name, path):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    links = m.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(path)
    links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.45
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
        bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=10, radius=1.0, location=loc)
    elif primitive == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=1.0, depth=1.0, location=loc)
    elif primitive == "torus":
        bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.08, major_segments=verts, minor_segments=10, location=loc)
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
            # cylinder side uses u around, v along height. Keep dark metal with a gold rim band.
            # Keep the face dark. Gold is a separate rim mesh.
            shade = 22 + int(8 * abs(u - 0.5))
            row += bytes((shade, max(0, shade - 2), max(0, shade - 4)))
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    open(path, "wb").write(png)


def cut_spoked_drum(gun):
    bm = bmesh.new()
    bm.from_mesh(gun.data)
    bm.faces.ensure_lookup_table()
    kill = []
    for face in bm.faces:
        c = face.calc_center_median()
        # Fitted drum occupies the wide, low mass under the receiver.
        if abs(c.x) > 0.027 and -0.05 < c.y < 0.07 and c.z < 0.028:
            kill.append(face)
    print("CUT_DRUM_FACES", len(kill))
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bm.to_mesh(gun.data)
    bm.free()
    gun.data.update()


def add_hand(name, loc, mirror, glove, sleeve, cuff):
    root = empty(name, loc)
    ox, oy, oz = loc

    def at(dx, dy, dz):
        return (ox + dx * mirror, oy + dy, oz + dz)

    palm = add_mesh(name + "Palm", "sphere", at(0.0, 0.0, 0.0), (0.024, 0.018, 0.030), glove)
    parent_keep(palm, root)
    # Fingers wrap the front of the ivory grip.
    for i, z in enumerate((0.010, 0.002, -0.006, -0.014)):
        finger = add_mesh(
            f"{name}Finger{i}",
            "cyl",
            at(-0.016, -0.006, z),
            (0.007, 0.007, 0.022),
            glove,
            rot=(math.radians(82), 0, math.radians(12 * mirror)),
        )
        parent_keep(finger, root)
    thumb = add_mesh(
        name + "Thumb",
        "cyl",
        at(0.012, 0.002, 0.008),
        (0.006, 0.006, 0.016),
        glove,
        rot=(math.radians(50), math.radians(18 * mirror), math.radians(-30 * mirror)),
    )
    parent_keep(thumb, root)
    cuff_obj = add_mesh(
        name + "Cuff",
        "cyl",
        at(0.004, 0.012, -0.018),
        (0.020, 0.020, 0.014),
        cuff,
        rot=(math.radians(68), 0, 0),
    )
    parent_keep(cuff_obj, root)
    sleeve_obj = add_mesh(
        name + "Sleeve",
        "cyl",
        at(0.008, 0.028, -0.042),
        (0.026, 0.026, 0.06),
        sleeve,
        rot=(math.radians(58), 0, math.radians(4 * mirror)),
    )
    parent_keep(sleeve_obj, root)
    return root


def main():
    reset()
    bpy.ops.import_scene.gltf(filepath=SRC)
    gun = [o for o in bpy.data.objects if o.type == "MESH"][0]
    gun.name = "Racketeer"
    mins, maxs = mesh_bounds(gun)
    scale = TARGET_LENGTH / (maxs.y - mins.y)
    gun.scale = (scale, scale, scale)
    apply_transforms(gun)
    mins, maxs = mesh_bounds(gun)
    gun.location -= (mins + maxs) * 0.5
    apply_transforms(gun)
    cut_spoked_drum(gun)
    mins, maxs = mesh_bounds(gun)
    print("FIT", tuple(round(v, 4) for v in mins), tuple(round(v, 4) for v in maxs))

    # Pull the gun left and up in its own space so the locked camera shows
    # the stock, receiver, drum, and muzzle instead of a cropped right edge.
    gun.location = (-0.13, -0.02, 0.11)
    apply_transforms(gun)
    mins, maxs = mesh_bounds(gun)

    root = empty("ViewTommy")
    parent_keep(gun, root)

    write_drum_texture("/tmp/racketeer-drum.png")
    drum_mat = image_mat("RacketeerDrum", "/tmp/racketeer-drum.png")
    gold = mat("Brass", (0.72, 0.54, 0.22), 0.32)
    drum_at = (-0.13, -0.008, 0.078)
    drum = empty("Drum", drum_at)
    parent_keep(drum, root)
    body = add_mesh("DrumBody", "cyl", drum_at, (0.050, 0.050, 0.028), drum_mat, rot=(0, math.radians(90), 0), verts=40)
    parent_keep(body, drum)
    rim_l = add_mesh("DrumRimL", "torus", (drum_at[0] - 0.027, drum_at[1], drum_at[2]), (0.048, 0.048, 0.048), gold, rot=(0, math.radians(90), 0), verts=40)
    parent_keep(rim_l, drum)
    rim_r = add_mesh("DrumRimR", "torus", (drum_at[0] + 0.027, drum_at[1], drum_at[2]), (0.048, 0.048, 0.048), gold, rot=(0, math.radians(90), 0), verts=40)
    parent_keep(rim_r, drum)
    hub = add_mesh("DrumHub", "cyl", (drum_at[0] - 0.028, drum_at[1], drum_at[2]), (0.011, 0.011, 0.005), gold, rot=(0, math.radians(90), 0), verts=16)
    parent_keep(hub, drum)

    muzzle = empty("Muzzle", (-0.13, maxs.y + 0.002, maxs.z - 0.015))
    parent_keep(muzzle, root)

    glove = mat("Ink", (0.06, 0.05, 0.045), 0.62)
    sleeve = mat("Suit", (0.07, 0.07, 0.08), 0.7)
    cuff = mat("Shirt", (0.86, 0.82, 0.72), 0.55)

    # Rear ivory grip and forward ivory grip after the framing shift.
    hand_r = add_hand("HandR", (-0.118, -0.108, 0.076), 1.0, glove, sleeve, cuff)
    parent_keep(hand_r, root)
    hand_l = add_hand("HandL", (-0.102, 0.100, 0.092), -1.0, glove, sleeve, cuff)
    parent_keep(hand_l, root)

    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True)
    print("EXPORTED", OUT, os.path.getsize(OUT))


if __name__ == "__main__":
    main()

"""Shrink Quaternius nature GLBs for the Compatibility slice.

The Standard pack embeds 2K bark maps and normal maps. Pleasantville only needs
the colour maps, so this rewrite drops normals and stores 512 px bark.
"""

import os

import bpy

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models")
MODELS = [
    "tree.glb",
    "tree_b.glb",
    "tree_pine.glb",
    "tree_bare.glb",
    "bush.glb",
    "grass_tuft.glb",
    "rock.glb",
]


def retint_autumn():
    """Twisted-tree colour maps ship as autumn red. Pull opaque pixels toward town olive."""
    for image in bpy.data.images:
        name = image.name.lower()
        if "twisted" not in name and "leaves_twisted" not in name:
            continue
        pixels = list(image.pixels)
        for i in range(0, len(pixels), 4):
            if pixels[i + 3] < 0.03:
                continue
            luma = 0.299 * pixels[i] + 0.587 * pixels[i + 1] + 0.114 * pixels[i + 2]
            pixels[i] = min(1.0, (92 + luma * 62) / 255.0)
            pixels[i + 1] = min(1.0, (118 + luma * 58) / 255.0)
            pixels[i + 2] = min(1.0, (48 + luma * 28) / 255.0)
        image.pixels = pixels
        image.pack()


def shrink_images():
    for image in bpy.data.images:
        if image.size[0] <= 0 or not image.has_data:
            continue
        name = image.name.lower()
        limit = 512
        if "leaf" in name or "leaves" in name or "grass" in name:
            limit = 512
        if image.size[0] > limit or image.size[1] > limit:
            image.scale(min(limit, image.size[0]), min(limit, image.size[1]))
        image.pack()


def drop_normals():
    for material in bpy.data.materials:
        if not material.use_nodes:
            continue
        tree = material.node_tree
        for node in list(tree.nodes):
            if node.type == "NORMAL_MAP":
                tree.nodes.remove(node)
        principled = tree.nodes.get("Principled BSDF")
        if principled and "Normal" in principled.inputs:
            for link in list(principled.inputs["Normal"].links):
                tree.links.remove(link)


def main():
    for name in MODELS:
        path = os.path.abspath(os.path.join(OUT, name))
        if not os.path.exists(path):
            print("MISSING", path)
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        drop_normals()
        retint_autumn()
        shrink_images()
        bpy.ops.export_scene.gltf(
            filepath=path,
            export_format="GLB",
            export_apply=True,
            export_image_format="AUTO",
        )
        print("WROTE", path, os.path.getsize(path))


if __name__ == "__main__":
    main()

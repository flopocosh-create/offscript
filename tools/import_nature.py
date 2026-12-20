"""Pack selected Quaternius Stylized Nature MegaKit glTF models as GLB files.

Source zip licence file: CC0 1.0. Only the models Pleasantville uses are exported.
"""

import os

import bpy

SRC = "/tmp/offscript-packs/nature/glTF"
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models")

EXPORTS = {
    "CommonTree_1.gltf": "tree.glb",
    "CommonTree_3.gltf": "tree_b.glb",
    "Pine_2.gltf": "tree_pine.glb",
    "TwistedTree_2.gltf": "tree_bare.glb",
    "Bush_Common.gltf": "bush.glb",
    "Grass_Common_Tall.gltf": "grass_tuft.glb",
    "Rock_Medium_1.gltf": "rock.glb",
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for src_name, dest_name in EXPORTS.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, src_name))
        path = os.path.abspath(os.path.join(OUT, dest_name))
        bpy.ops.export_scene.gltf(
            filepath=path,
            export_format="GLB",
            export_apply=True,
            export_image_format="AUTO",
        )
        print("WROTE", path)


if __name__ == "__main__":
    main()

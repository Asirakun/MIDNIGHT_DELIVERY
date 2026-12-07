from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import material_library
from lobby_config import ROOT


def run():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    mats = material_library()
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 1
    bake = scene.render.bake
    bake.use_pass_direct = bake.use_pass_indirect = False
    bake.use_pass_color = True
    bpy.ops.mesh.primitive_plane_add(size=2.8)
    plane = bpy.context.object
    output = ROOT / "textures"
    output.mkdir(exist_ok=True)
    for name in ("Concrete", "Navy", "WeatheredSteel", "Terrazzo", "WetRoad", "Wood", "Canvas", "Box"):
        material = mats[name]
        plane.data.materials.clear()
        plane.data.materials.append(material)
        node = material.node_tree.nodes.new("ShaderNodeTexImage")
        for kind, bake_type in (("BaseColor", "DIFFUSE"), ("Roughness", "ROUGHNESS"), ("Normal", "NORMAL")):
            size = 1024 if name in {"Concrete", "Terrazzo", "WetRoad", "Navy"} else 512
            image = bpy.data.images.new("TEX_Lobby_" + name + "_" + kind, width=size, height=size)
            image.colorspace_settings.name = "sRGB" if kind == "BaseColor" else "Non-Color"
            node.image = image
            material.node_tree.nodes.active = node
            bpy.ops.object.bake(type=bake_type)
            image.filepath_raw = str(output / (image.name + ".png"))
            image.file_format = "PNG"
            image.save()
            bpy.data.images.remove(image)
        material.node_tree.nodes.remove(node)
    print("TEXTURES READY: 24 tiles", flush=True)


if __name__ == "__main__":
    run()

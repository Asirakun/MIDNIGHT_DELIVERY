from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import save, write_json
from export_assets import export_file
from lobby_config import ROOT, STUD


def groups():
    return (
        "01_EXTERIOR", "02_ARCHITECTURE", "Roof_And_Ceilings", "03_RECEPTION",
        "04_DISPATCH_CORRIDOR", "Bay_01", "Bay_02", "Bay_03", "Bay_04",
        "06_VEHICLES", "07_SUPPLY_STORE", "08_LOCKER_ROOM", "09_EVIDENCE_ARCHIVE",
        "10_CONTROL_ROOM", "11_TRAINING_BOOTH", "13_PROPS", "16_COLLISION", "19_EXPORT",
    )


def run():
    output = ROOT / "exports"
    output.mkdir(exist_ok=True)
    items = []
    lobby = bpy.data.scenes["Night Shift Terminal"]
    bpy.context.window.scene = lobby
    for name in groups():
        bpy.data.collections[name].hide_viewport = False
    for name in groups():
        group = bpy.data.collections[name]
        members = [obj for obj in group.objects if obj.type in {"MESH", "FONT"}]
        result = export_file(output / (name + ".fbx"), members, source=name)
        if result:
            items.append(result)
    library = bpy.data.scenes["NØX Terminal Asset Library"]
    bpy.context.window.scene = library
    for obj in sorted(library.objects, key=lambda item: item.name):
        if obj.type == "MESH" and obj.name.startswith("SM_Kit_"):
            items.append(export_file(output / (obj.name + ".fbx"), [obj], obj.location.copy(), source="Reusable Props"))
    van = [x for x in bpy.data.collections["Modular Van"].objects if x.type == "MESH"]
    van_origin = next(obj for obj in van if obj.name == "SM_Van_Chassis").location.copy()
    items.append(export_file(output / "NOX_EXPRESS_MODULAR_VAN.fbx", van, van_origin, source="Modular Van"))
    textures = sorted(p.relative_to(ROOT.parents[1]).as_posix() for p in (ROOT / "textures").glob("*.png"))
    write_json(ROOT / "metadata" / "lobby_asset_manifest.json", {
        "lobby": "NØX EXPRESS — Night Shift Terminal", "meters_per_stud": STUD,
        "assets": items, "textures": textures,
    })
    print(f"FBX READY: {len(items)} files", flush=True)

    # Persist a real editable scene as the asset library, with stand-alone data.
    for scene in list(bpy.data.scenes):
        if scene != library:
            bpy.data.scenes.remove(scene)
    bpy.data.orphans_purge(do_recursive=True)
    library.render.engine = "CYCLES"
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.overlay.show_extras = False
                area.spaces.active.region_3d.view_perspective = "CAMERA"
    save(ROOT / "asset_library" / "NOX_EXPRESS_LOBBY_ASSET_LIBRARY.blend")


if __name__ == "__main__":
    run()

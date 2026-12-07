import argparse
from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from architecture import exterior, facade_and_roof, outline
from cameras import create
from common import LobbyKit, collection, frame, material_library, projected_uv, save, write_json
from delivery_bays import build
from lighting import lighting, PRESETS
from lobby_config import ROOT, ROOMS, STUD
from props import catalogue
from rooms import archive, control, dispatch, lockers, reception, supply, training
from vehicles import make_van


COLLECTIONS = (
    "00_REFERENCES", "01_EXTERIOR", "02_ARCHITECTURE", "03_RECEPTION",
    "04_DISPATCH_CORRIDOR", "05_DELIVERY_BAYS", "06_VEHICLES", "07_SUPPLY_STORE",
    "08_LOCKER_ROOM", "09_EVIDENCE_ARCHIVE", "10_CONTROL_ROOM", "11_TRAINING_BOOTH",
    "12_FURNITURE", "13_PROPS", "14_SIGNAGE", "15_GAMEPLAY_ANCHORS",
    "16_COLLISION", "17_LIGHTING", "18_CAMERAS", "19_EXPORT",
)


def studio_primitives(kit):
    produce = []
    for p in kit.primitives:
        long = sorted(p["size"], reverse=True)
        # Retain the authored silhouettes and surfaces. Very small keys, vents
        # and fasteners stay in the FBX rather than becoming thousands of Parts.
        if not (p["collision"] or long[0] >= .5 or long[0] * long[1] * long[2] >= .008):
            continue
        produce.append(p)
    return produce


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--checkpoints", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])

    def checkpoint(stage):
        if args.checkpoints:
            bpy.context.view_layer.update()
            save(args.checkpoints.resolve() / (stage + ".blend"))

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.name = "Night Shift Terminal"
    scene.unit_settings.system = "METRIC"
    scene["meters_per_roblox_stud"] = STUD
    kit = LobbyKit(material_library())
    root = collection("NOX_EXPRESS_LOBBY", scene.collection)
    groups = {name[3:]: collection(name, root) for name in COLLECTIONS}
    groups["Roof"] = collection("Roof_And_Ceilings", groups["ARCHITECTURE"])
    bays = [collection(f"Bay_{n:02}", groups["DELIVERY_BAYS"]) for n in range(1, 5)]
    print("PHASE 1–2: architectural footprint and doors", flush=True)
    checkpoint("01_Audit_And_Layout")
    outline(kit, groups)
    cameras = create(groups["CAMERAS"])
    scene.camera = cameras["02_Overview"]
    save(ROOT / "scenes" / "NOX_EXPRESS_LOBBY_BLOCKOUT.blend")

    print("PHASE 3–9: original lobby props, rooms, van parts, and signage", flush=True)
    library = bpy.data.scenes.new("NØX Terminal Asset Library")
    library.unit_settings.system = "METRIC"
    catalogue_group = collection("Reusable Props", library.collection)
    service = collection("Modular Van", library.collection)
    templates = catalogue(kit, catalogue_group)
    van = make_van(kit, service)
    for component, _, _ in van:
        component.location.y += 6.65
    library.collection.objects.link(cameras["18_Asset_Library"])
    library.camera = cameras["18_Asset_Library"]
    library.world = bpy.data.worlds.new("Lobby Asset Studio")
    library.world.use_nodes = True
    shade = library.world.node_tree.nodes.get("Background")
    shade.inputs["Color"].default_value = (.11, .14, .17, 1)
    shade.inputs["Strength"].default_value = .64
    presentation = kit.segment(studio=False)
    presentation.box((0, 0, -.21), (32, 20, .41), "Deck")
    presentation.finish(catalogue_group, "SM_LibraryPresentationFloor")
    library_lights = collection("Studio Lights", library.collection)
    kit.area(library_lights, "LGT_Kit_Key", (2.2, -5.5, 12), (0, 0, 0), 8000, (1, .83, .67), 9.5)
    kit.area(library_lights, "LGT_Kit_Fill", (-8, 7.1, 10), (0, 0, 0), 7000, (.75, .86, 1), 10)
    # Library lamps do not belong to the runtime lobby snapshot.
    kit.lamps.clear()

    facade_and_roof(kit, groups)
    exterior(kit, groups["EXTERIOR"])
    checkpoint("03_Modular_Architecture")
    anchor_group = groups["GAMEPLAY_ANCHORS"]
    reception(kit, groups["RECEPTION"], anchor_group, templates)
    dispatch(kit, groups["DISPATCH_CORRIDOR"], templates)
    checkpoint("04_Reception_And_Dispatch")
    sequence = build(kit, bays, anchor_group, groups["VEHICLES"], van)
    checkpoint("05_Delivery_Garages")
    supply(kit, groups["SUPPLY_STORE"], anchor_group, templates)
    lockers(kit, groups["LOCKER_ROOM"], anchor_group, templates)
    checkpoint("06_Employee_Spaces")
    archive(kit, groups["EVIDENCE_ARCHIVE"], anchor_group, templates)
    control(kit, groups["CONTROL_ROOM"], anchor_group, templates)
    checkpoint("07_Archive_And_Control")
    training(kit, groups["TRAINING_BOOTH"], anchor_group, templates)
    checkpoint("08_Training")

    print("PHASE 10–11: lamps, collision, and editor anchors", flush=True)
    lighting(kit, scene, groups["LIGHTING"], groups["PROPS"])
    checkpoint("10_Lighting")
    for name in ("SM_Concourse_Foundation", "SM_BayAccessGates_Structure",
                 "SM_WestCorridorDoors_Structure", "SM_EastCorridorDoors_Structure",
                 "SM_SouthFacade_Structure", "SM_NorthTruckFacade_Structure",
                 "SM_Training_Entry_Structure", "SM_GarageDivider_1_Structure",
                 "SM_GarageDivider_2_Structure", "SM_GarageDivider_3_Structure"):
        source = bpy.data.objects[name]
        obj = bpy.data.objects.new(name.replace("SM_", "COL_", 1), source.data)
        obj.matrix_world = source.matrix_world
        obj.display_type = "WIRE"
        groups["COLLISION"].objects.link(obj)
    mannequin = kit.segment(studio=False)
    mannequin.box((0, 0, .96), (.57, .32, .57), "MutedCyan")
    mannequin.cylinder((0, 0, 1.28), (0, 0, 1.61), .145, .155, "WeatheredSteel", 10)
    for side in (-1, 1):
        mannequin.box((side * .13, 0, .29), (.19, .25, .58), "MutedCyan")
        mannequin.box((side * .382, 0, .93), (.16, .24, .58), "WeatheredSteel")
    mannequin.finish(groups["REFERENCES"], "SM_R15_ScaleMannequin", frame((-.9, -23.37, 0)))
    reference = kit.segment(studio=False)
    reference.box((0, 0, 1.4), (2.8, 2.8, 2.8), "SafetyYellow")
    reference.finish(groups["EXPORT"], "SM_Lobby_Calibration_10_Studs", frame((39, -24, 0)))
    for key in ("COLLISION", "REFERENCES", "EXPORT"):
        groups[key].hide_viewport = True
        groups[key].hide_render = True
    for mesh in bpy.data.meshes:
        projected_uv(mesh)

    scene.camera = cameras["04_Reception_Entrance"]
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
    for screen in bpy.data.screens:
        for editor in screen.areas:
            if editor.type == "VIEW_3D":
                editor.spaces.active.overlay.show_extras = False
                editor.spaces.active.region_3d.view_perspective = "CAMERA"
                editor.spaces.active.shading.color_type = "MATERIAL"
    bpy.context.view_layer.update()

    metadata = ROOT / "metadata"
    write_json(metadata / "lobby_gameplay_anchors.json", {"meters_per_stud": STUD, "items": kit.anchors})
    write_json(metadata / "lobby_screen_surfaces.json", {"items": kit.screens})
    write_json(metadata / "lobby_departure_sequence.json", {"bay_paths": sequence, "lighting_presets": PRESETS})
    write_json(metadata / "studio_layout.json", {
        "meters_per_stud": STUD, "primitives": studio_primitives(kit), "signs": kit.signs,
        "lights": kit.lamps, "anchors": kit.anchors, "rooms_m": ROOMS,
    })
    save(ROOT / "scenes" / "NOX_EXPRESS_LOBBY_MASTER.blend")
    print("MASTER READY", flush=True)


if __name__ == "__main__":
    main()

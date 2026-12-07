import argparse
from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import collection, text
from lighting import set_preset
from lobby_config import ROOT


def floor_plan(scene):
    notes = collection("PlanLabels", scene.collection)
    material = bpy.data.materials["MAT_Terminal_Cream"]
    for name, label, x, y, size in (
        ("Title", "NØX EXPRESS   /   NIGHT SHIFT TERMINAL", 0, 29.21, 1.37),
        ("Dimensions", "240 × 180 STUDS  /  NORTH ↑", 0, 27.11, .76),
        ("Reception", "RECEPTION HALL", 0, -19.28, 1.16),
        ("Dispatch", "DISPATCH", 0, -.15, 1.05),
        ("Supply", "SUPPLY", -21.3, -5.38, .93),
        ("Locker", "LOCKER ROOM", -22.0, 2.2, .90),
        ("Archive", "EVIDENCE ARCHIVE", 22.4, -5.75, .79),
        ("Control", "CONTROL ROOM", 21.1, .29, .87),
        ("Training", "TRAINING", -27.35, -18.48, .79),
        *[(f"Bay{i:02}", f"BAY {i:02}", x, 11.02, .85)
          for i, x in enumerate((-25.2, -8.4, 8.4, 25.2), 1)]
    ):
        text(notes, name, label, (x, y, 3.92 if name in {"Title", "Dimensions"} else 3.2),
             size, material, floor=True)
    notes.hide_render = True
    return notes


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--shots", nargs="*", default=[])
    parser.add_argument("--width", type=int, default=1920)
    parser.add_argument("--samples", type=int, default=18)
    parser.add_argument("--device", choices=("CPU", "OPTIX", "CUDA"), default="OPTIX")
    parser.add_argument("--output", type=Path, default=ROOT / "renders")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    prefs = bpy.context.preferences.addons["cycles"].preferences
    if args.device != "CPU":
        prefs.compute_device_type = args.device
        devices = prefs.get_devices_for_type(args.device)
        if not any(d.type == args.device for d in devices):
            raise RuntimeError("Selected Cycles GPU device not found")
        for device in devices:
            device.use = device.type == args.device
    lobby = bpy.data.scenes["Night Shift Terminal"]
    notes = floor_plan(lobby)
    names = {"01": "NOX_EXPRESS_LOBBY_RENDER", "02": "NOX_EXPRESS_LOBBY_OVERVIEW",
             "03": "NOX_EXPRESS_LOBBY_BLUEPRINT"}
    for camera in sorted((o for o in lobby.objects if o.type == "CAMERA"), key=lambda o: o.name):
        prefix = camera.name.split("_", 1)[0]
        if args.shots and prefix not in args.shots:
            continue
        scene = lobby if prefix != "18" else bpy.data.scenes["NØX Terminal Asset Library"]
        bpy.context.window.scene = scene
        scene.camera = camera
        bpy.data.collections["Roof_And_Ceilings"].hide_render = prefix in {"02", "03", "07"}
        notes.hide_render = prefix != "03"
        if scene == lobby:
            set_preset(scene, "Departure Sequence" if prefix == "17" else
                       ("Promotional Cinematic" if prefix in {"01", "02", "03"} else "Normal Lobby"))
            lobby.node_tree.nodes["Terminal Haze"].inputs[1].default_value = .02 if prefix in {"02", "03"} else (.16 if prefix == "01" else .07)
        scene.render.engine = "CYCLES"
        scene.cycles.device = "GPU" if args.device != "CPU" else "CPU"
        scene.cycles.samples = args.samples
        scene.cycles.use_denoising = True
        scene.render.resolution_x = args.width
        scene.render.resolution_y = round(args.width * (.73 if prefix == "03" else .5625))
        scene.render.resolution_percentage = 100
        scene.render.image_settings.file_format = "PNG"
        scene.render.filepath = str(output / (names.get(prefix, camera.name) + ".png"))
        print("RENDER " + camera.name, flush=True)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()

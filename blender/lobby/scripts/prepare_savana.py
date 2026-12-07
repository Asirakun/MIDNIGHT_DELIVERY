"""Prepare the licensed GMC Savana source for Delivery Bay boarding and Studio import."""

import json
import math
import re
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector


ROOT = Path(__file__).resolve().parents[3]
ARGS = sys.argv[sys.argv.index("--") + 1:]
CHAPTER = "--chapter" in ARGS
DEST = ROOT / ("build/chapter01-savana" if CHAPTER else "blender/lobby/vehicles")
SOURCE = Path(ARGS[0])
METRES_PER_STUD = 0.28
DOOR_ANGLE = math.radians(104)
REAR = {"RearRight": ({160, 161, 164}, (.803, 2.620, .72), -DOOR_ANGLE),
        "RearLeft": ({168, 169, 170}, (-.800, 2.620, .72), DOOR_ANGLE)}
DOORS = {**REAR, **({
    "FrontLeft": (set(range(180, 188)), (.90, -1.48, 1.09), -DOOR_ANGLE),
    "FrontRight": (set(range(191, 199)), (-.90, -1.48, 1.09), DOOR_ANGLE),
    "SideFront": ({202, 203, 204}, (-.97, -.42, .97), DOOR_ANGLE),
    "SideRear": ({208, 209, 210}, (-.97, 1.00, .97), -DOOR_ANGLE),
} if CHAPTER else {})}
WHEELS = {
    "WheelFrontLeft": ({244, 245}, (-.844, 1.874, .374)),
    "WheelRearLeft": ({248, 249}, (-.844, -1.661, .374)),
    "WheelRearRight": ({252, 253}, (.835, -1.660, .374)),
    "WheelFrontRight": ({256, 257}, (.835, 1.874, .374)),
} if CHAPTER else {}
BADGES = {123, 126, 173, 176, 266}
SOURCE_URL = "https://sketchfab.com/3d-models/gmc-savana-2003-4edcc45eed78406b8cbc1bc734f68cdc"


def select_only(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def empty(name, point=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    obj.location = point
    bpy.context.collection.objects.link(obj)
    return obj


def material(name, color, roughness, metalness=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metalness
    return mat


def box(name, point, size, mat=None, bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=point)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat:
        obj.data.materials.append(mat)
    if bevel:
        modifier = obj.modifiers.new("Soft mount edges", "BEVEL")
        modifier.width, modifier.segments = bevel, 3
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        obj.modifiers.new("Weighted seat normals", "WEIGHTED_NORMAL")
    return obj


def optimize(obj, target):
    if len(obj.data.polygons) <= target:
        return
    select_only([obj])
    modifier = obj.modifiers.new("Runtime triangle budget", "DECIMATE")
    modifier.ratio = target / len(obj.data.polygons)
    modifier.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def configure_preview():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = 1100, 750, 100
    scene.world = bpy.data.worlds.new("Night bay")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.16, .19, .22, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = .30
    box("Render floor", (0, 0, -.12), (38, 38, .22), material("Wet bay cement", (.06, .069, .071), .36))
    for name, point, target, energy, color, size in (
        ("Overhead softbox", (-3, -2, 5), (0, 0, 0), 700, (.82, .89, 1), 5),
        ("Rear bay lamp", (3.5, -5, 3.2), (0, -1.4, 1), 420, (1, .82, .65), 3.5),
        ("Front fill", (2, 4, 4), (0, 0, 1), 420, (.70, .80, 1), 4),
    ):
        light = bpy.data.lights.new(name, "AREA")
        light.energy, light.color, light.shape, light.size = energy, color, "DISK", size
        obj = bpy.data.objects.new(name, light)
        bpy.context.collection.objects.link(obj)
        obj.location = point
        obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()
    camera = bpy.data.cameras.new("Model inspection")
    obj = bpy.data.objects.new("Model inspection", camera)
    bpy.context.collection.objects.link(obj)
    scene.camera = obj
    return scene, obj


def capture(scene, camera, name, point, target, lens):
    camera.location = point
    camera.rotation_euler = (Vector(target) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = lens
    scene.render.filepath = str(DEST / f"{name}.png")
    bpy.ops.render.render(write_still=True)


def main():
    DEST.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE))
    bpy.context.view_layer.update()
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    imported = {int(re.search(r"\d+$", obj.name).group()): obj for obj in meshes}
    assert len(imported) == 118 and all(ids <= imported.keys() for ids, _, _ in DOORS.values()), "Unexpected source topology"
    source_triangles = sum(len(obj.data.polygons) for obj in meshes)
    for number in BADGES:
        bpy.data.objects.remove(imported.pop(number), do_unlink=True)
    meshes = list(imported.values())
    rotate = Matrix.Rotation(math.pi, 4, "Z")
    for obj in meshes:
        world = obj.matrix_world.copy()
        obj.parent = None
        obj.data.transform(rotate @ world)
        obj.matrix_world = Matrix.Identity(4)
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH":
            bpy.data.objects.remove(obj, do_unlink=True)
    for number, obj in imported.items():
        target = 1700 if obj.data.materials[0].name == "Tire" else 820 if number in {61, 64, 50} else 4200
        optimize(obj, target)
    fabric = material("NOX cargo seat canvas", (.092, .111, .108), .87)
    frames = material("NOX cargo seat frame", (.035, .040, .038), .48, .32)
    seat_points = [(.475, -1.00, .93), (-.475, -1.00, .93), (.48, .84, .91), (-.48, .84, .91)]
    extras = []
    for x, y, z in seat_points[2:]:
        extras += [
            box("Cargo seat cushion", (-x, -y, z - .076), (.54, .54, .145), fabric, .035),
            box("Cargo seat back", (-x, -y - .24, z + .229), (.54, .14, .58), fabric, .047),
            box("Cargo seat foot", (-x, -y, .735), (.40, .40, .18), frames, .02),
        ]
    grouped = {}
    door_names = {number: name for name, (ids, _, _) in DOORS.items() for number in ids}
    door_names.update({number: name for name, (ids, _) in WHEELS.items() for number in ids})
    for number, obj in list(imported.items()) + [(None, obj) for obj in extras]:
        key = door_names.get(number, "Body"), obj.data.materials[0].name
        grouped.setdefault(key, []).append(obj)
    root = empty("Savana_Bay")
    root["Source"] = SOURCE_URL
    root["Author"] = "geyges"
    root["Source license"] = "Sketchfab Standard"
    doors = {}
    for name, (_, hinge, angle) in DOORS.items():
        root_node = empty(name, rotate @ Vector(hinge))
        root_node.parent = root
        doors[name] = root_node
    for name, (_, center) in WHEELS.items():
        root_node = empty(name, center)
        root_node.parent = root
        doors[name] = root_node
    parts = []
    for (group, name), objects in grouped.items():
        select_only(objects)
        bpy.ops.object.join()
        obj = bpy.context.object
        obj.name = f"{group}_{re.sub('[^a-zA-Z0-9]+', '_', name)}"
        obj.data.name = obj.name
        obj.parent = doors.get(group, root)
        if group in doors:
            offset = doors[group].location
            obj.data.transform(Matrix.Translation(-offset))
        assert len(obj.data.polygons) < 20000, obj.name
        parts.append(obj)
    markers = {
        "CalOrigin": (0, 0, 0), "CalRight": (1, 0, 0), "CalFront": (0, 1, 0),
        **{f"Cal{name}": tuple(node.location) for name, node in doors.items()},
    }
    calibrators = [box(name, point, (.035, .035, .035)) for name, point in markers.items()]
    for obj in calibrators:
        obj.data.name = obj.name
        obj.parent = root
    colors = {}
    for obj in parts:
        mat = obj.data.materials[0]
        shader = mat.node_tree.nodes.get("Principled BSDF")
        rgba = list(shader.inputs["Base Color"].default_value)
        colors[obj.name] = {
            "rgb": [round((12.92 * c if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055) * 255) for c in rgba[:3]],
            "alpha": float(shader.inputs["Alpha"].default_value),
            "metallic": float(shader.inputs["Metallic"].default_value),
            "triangles": len(obj.data.polygons),
        }
        shader.inputs["Emission Strength"].default_value = 0
    select_only([root, *doors.values(), *parts, *calibrators])
    stem = "NOX_SAVANA_CHAPTER01" if CHAPTER else "NOX_SAVANA_BAY"
    bpy.ops.export_scene.gltf(filepath=str(DEST / f"{stem}.glb"), export_format="GLB",
                              use_selection=True, export_apply=True)
    (DEST / "savana-metadata.json").write_text(json.dumps({
        "source": SOURCE_URL, "author": "geyges", "license": "Sketchfab Standard",
        "mPerStud": METRES_PER_STUD, "sourceTriangles": source_triangles, "materials": colors,
        "seats": [[-x / METRES_PER_STUD, z / METRES_PER_STUD, y / METRES_PER_STUD] for x, y, z in seat_points],
        "doors": {name: math.degrees(angle) for name, (_, _, angle) in DOORS.items()},
        "pivots": {name: list(node.location) for name, node in doors.items()},
    }, indent=2) + "\n", encoding="utf-8")
    for obj in calibrators:
        obj.hide_render = True
        obj.hide_set(True)
    scene, camera = configure_preview()
    capture(scene, camera, "savana-front", (-4.8, 6.7, 3.5), (0, 0, .93), 46)
    for name, (_, _, angle) in DOORS.items():
        doors[name].rotation_euler.z = angle
    capture(scene, camera, "savana-boarding", (2.1, -7.3, 2.90), (0, -1.10, 1.01), 46)
    if CHAPTER:
        capture(scene, camera, "savana-side-doors", (5.1, 2.1, 2.85), (0, .2, .95), 42)
    bpy.ops.wm.save_as_mainfile(filepath=str(DEST / f"{stem}.blend"))
    print(f"SAVANA: {source_triangles} to {sum(c['triangles'] for c in colors.values())} triangles in {len(parts)} groups")


if __name__ == "__main__":
    main()

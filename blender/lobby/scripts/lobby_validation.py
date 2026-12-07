import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import write_json
from lobby_config import BAY_AISLE_Y, BAY_CENTERS, BAY_GATE_Y, ROOT


def check_bay_floor_seams():
    layout = json.loads((ROOT / "metadata" / "studio_layout.json").read_text(encoding="utf-8"))
    surfaces = []
    for part in layout["primitives"]:
        name = part["name"]
        if name != "SM_Concourse_Foundation" and not (name.startswith("SM_Bay") and name.endswith("_PlatformAndDesk")):
            continue
        x, y, z = part["p"]
        width, depth, thickness = part["size"]
        if abs(z + thickness / 2) < .0001 and thickness <= .08:
            surfaces.append((name, x - width / 2, x + width / 2, y - depth / 2, y + depth / 2))
    for index, (name, left, right, front, back) in enumerate(surfaces):
        for other, x0, x1, y0, y1 in surfaces[:index]:
            width = min(right, x1) - max(left, x0)
            depth = min(back, y1) - max(front, y0)
            assert width < .0001 or depth < .0001, f"{name} and {other} share {width * depth:.3f} m² of floor"
    return len(surfaces)


def solid_mesh(objects):
    vertices, faces, owners = [], [], []
    for obj in objects:
        offset = len(vertices)
        vertices += [tuple(obj.matrix_world @ v.co) for v in obj.data.vertices]
        for poly in obj.data.polygons:
            faces.append(tuple(offset + i for i in poly.vertices))
            owners.append(obj.name)
    return BVHTree.FromPolygons(vertices, faces), owners


def clearance(scene):
    guide_objects = {obj for name in ("00_REFERENCES", "16_COLLISION", "19_EXPORT")
                     for obj in bpy.data.collections[name].all_objects}
    included = [obj for obj in scene.objects if obj.type == "MESH" and obj not in guide_objects
                and not obj.name.startswith(("COL_", "SM_BackdropPine_", "SM_Kit_", "SM_Lobby_Calibration"))]
    tree, owners = solid_mesh(included)
    tests = [
        ("Public entrance", (0, -27.9), (0, -22.6), .52, 1.82),
        ("Reception to dispatch", (-.6, -22.13), (-.6, 7.6), .45, 1.82),
        ("Supply door", (-8.8, -5.85), (-12.75, -5.85), .47, 1.82),
        ("Locker door", (-8.8, 2.50), (-12.75, 2.50), .47, 1.82),
        ("Archive door", (8.8, -5.85), (12.75, -5.85), .47, 1.82),
        ("Control door", (8.8, 2.50), (12.75, 2.50), .47, 1.82),
        ("Training door", (-19.0, -18.40), (-23.50, -18.40), .47, 1.82),
        ("Wide aisle to Bay 01", (0, BAY_AISLE_Y), (-25.2, BAY_AISLE_Y), 1.48, 2.05),
        ("Wide aisle to Bay 04", (0, BAY_AISLE_Y), (25.2, BAY_AISLE_Y), 1.48, 2.05),
    ]
    for i, x in enumerate(BAY_CENTERS, 1):
        tests.append((f"Bay {i:02} pedestrian gate", (x, BAY_GATE_Y - 1.6),
                      (x, BAY_GATE_Y + 1.55), 2.93 if i in (1, 4) else 1.0, 1.82))
        tests.append((f"Bay {i:02} departure", (x, 21.21), (x, 27.65), 1.24, 2.52))
    results = []
    for name, start, end, width, height in tests:
        direction = (Vector(end) - Vector(start)).normalized()
        perp = (-direction.y, direction.x)
        rows = (.22, .84, 1.37, height)
        hits = []
        for lateral in (-width, 0, width):
            for z in rows:
                origin = Vector((start[0] + perp[0] * lateral, start[1] + perp[1] * lateral, z))
                target = Vector((end[0] + perp[0] * lateral, end[1] + perp[1] * lateral, z))
                hit, _, index, distance = tree.ray_cast(origin, (target - origin).normalized(), (target - origin).length)
                if hit is not None:
                    hits.append({"object": owners[index], "distance_m": round(distance, 3), "height_m": z})
        results.append({"path": name, "rays": len(rows) * 3, "hits": hits})
    return results


def verify():
    scene = bpy.data.scenes["Night Shift Terminal"]
    names = [obj.name for obj in scene.objects]
    assert len(names) == len(set(names))
    assert all(math.isfinite(n) for obj in scene.objects for row in obj.matrix_world for n in row)
    rays = clearance(scene)
    floor_surfaces = check_bay_floor_seams()
    meshes = {obj.data for obj in scene.objects if obj.type == "MESH"}
    triangles = {mesh.name: (mesh.calc_loop_triangles() or len(mesh.loop_triangles)) for mesh in meshes}
    payload = json.loads((ROOT / "metadata" / "lobby_gameplay_anchors.json").read_text(encoding="utf-8"))["items"]
    groups = {item["id"]: item for item in payload}
    assert len(groups) == len(payload)
    for i in range(1, 5):
        assert sum(1 for item in payload if item["bay"] == i and item["category"] == "seat") == 4
        assert f"Bay{i:02}_DoorClosed" in groups and f"Bay{i:02}_DoorOpen" in groups
    missing = [image.name for image in bpy.data.images if image.source == "FILE" and not image.packed_file
               and not Path(bpy.path.abspath(image.filepath)).is_file()]
    external = [library.filepath for library in bpy.data.libraries]
    emission = [material.name for material in bpy.data.materials if material.use_nodes
                and any(n.type == "EMISSION" or (n.type == "BSDF_PRINCIPLED" and
                        n.inputs["Emission Strength"].default_value > .001) for n in material.node_tree.nodes)]
    assert not missing and not external and not emission
    write_json(ROOT / "metadata" / "lobby_quality.json", {
        "objects": len(scene.objects), "unique_meshes": len(meshes),
        "triangles_unique": sum(triangles.values()),
        "triangles_with_instances": sum(triangles[obj.data.name] for obj in scene.objects if obj.type == "MESH"),
        "materials": len({mat for mesh in meshes for mat in mesh.materials if mat}),
        "anchor_count": len(groups), "camera_count": sum(obj.type == "CAMERA" for obj in scene.objects),
        "screens": len([name for name in names if name.startswith("SCREEN_")]),
        "missing_textures": missing, "external_libraries": external, "emissive_materials": emission,
        "largest_meshes": sorted(triangles.items(), key=lambda pair: pair[1], reverse=True)[:10],
        "clearance": rays,
        "coplanar_floor_surfaces_checked": floor_surfaces,
    })
    print("LOBBY CLEARANCE", {x["path"]: len(x["hits"]) for x in rays}, flush=True)


if __name__ == "__main__":
    verify()

import json
import sys

import bpy
from mathutils import Matrix, Vector

from lobby_config import CHAPTER, PALETTE, STUD

sys.path.insert(1, str(CHAPTER / "scripts"))
from modeling import Assembly, collection, frame, materials, mesh_obj, rgb, save, text


def material_library():
    shared = materials()
    library = dict(shared)
    prototypes = {
        "Midnight": "BlackSteel", "Navy": "MetalPaint", "WeatheredSteel": "Steel",
        "Amber": "PaintRed", "MutedCyan": "SidingBlue", "EmergencyRed": "PaintRed",
        "SafetyYellow": "RoadOchre", "Cream": "RoadWhite", "Deck": "ConcreteWet",
        "BlackTile": "Tile", "Terrazzo": "Concrete", "DarkGlass": "GlassDark",
        "CrtGlass": "GlassDark", "TransitWhite": "Siding", "WetRoad": "AsphaltWet",
        "Olive": "PaintRed", "Box": "Cardboard", "Brass": "MetalPaint",
    }
    for name, value in PALETTE.items():
        material = shared[prototypes.get(name, name)].copy()
        material.name = "MAT_Terminal_" + name
        color = rgb(value)
        material.diffuse_color = (*color, 1)
        ramp = next(node.color_ramp for node in material.node_tree.nodes if node.type == "VALTORGB")
        ramp.elements[0].color = (*(c * .77 for c in color), 1)
        ramp.elements[1].color = (*color, 1)
        if name == "DarkGlass":
            material.node_tree.nodes.get("Principled BSDF").inputs["Transmission Weight"].default_value = .47
        library[name] = material
    return library


def vector(value):
    return [round(float(item), 5) for item in value]


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + chr(10), encoding="utf-8")


class Segment(Assembly):
    """Record the editable primitives used by Blender and the Studio layout."""

    def __init__(self, kit, collision=False, studio=True):
        super().__init__(kit.materials)
        self.kit = kit
        self.collision = collision
        self.studio = studio
        self.shapes = []

    def box(self, center, size, material, yaw=0):
        super().box(center, size, material, yaw)
        self.shapes.append(("Block", frame(center, yaw), size, material))

    def beam(self, start, end, width, material):
        super().beam(start, end, width, material)
        a, b = Vector(start), Vector(end)
        delta = b - a
        transform = Matrix.Translation((a + b) / 2) @ delta.to_track_quat("Z", "Y").to_matrix().to_4x4()
        self.shapes.append(("Block", transform, (width, width, delta.length), material))

    def cylinder(self, a, b, low, high, material, sides=12):
        super().cylinder(a, b, low, high, material, sides)
        p, q = Vector(a), Vector(b)
        delta = q - p
        if abs(high - low) <= max(low, high) * .3:
            basis = delta.to_track_quat("X", "Y").to_matrix().to_4x4()
            transform = Matrix.Translation((p + q) / 2) @ basis
            diameter = low + high
            self.shapes.append(("Cylinder", transform, (delta.length, diameter, diameter), material))

    def finish(self, group, name, transform=None):
        obj = super().finish(group, name, transform)
        obj["movable"] = name.startswith("MOV_")
        if self.studio:
            self.record(group.name, name, transform)
        return obj

    def record(self, room, name, transform=None):
        transform = Matrix.Identity(4) if transform is None else transform
        for shape, local, size, material in self.shapes:
            matrix = transform @ local
            self.kit.primitives.append({
                "name": name, "room": room, "shape": shape, "size": vector(size),
                "p": vector(matrix.translation), "basis": [vector(matrix.to_3x3().col[i]) for i in range(3)],
                "hex": PALETTE.get(material, "798689"), "collision": self.collision,
            })


class LobbyKit:
    def __init__(self, materials_):
        self.materials = materials_
        self.primitives = []
        self.signs = []
        self.anchors = []
        self.screens = []
        self.lamps = []

    def segment(self, collision=False, studio=True):
        return Segment(self, collision, studio)

    def place(self, asset, group, name, position, yaw=0):
        obj, assembly = asset
        transform = frame(position, yaw)
        instance = bpy.data.objects.new(name, obj.data)
        instance.matrix_world = transform
        group.objects.link(instance)
        assembly.record(group.name, name, transform)
        return instance

    def sign(self, group, name, label, position, size=.31, yaw=0, color="Cream", floor=False, studio=True):
        obj = text(group, name, label, position, size, self.materials[color], yaw, floor)
        if studio:
            self.signs.append({
                "name": name, "text": label, "p": vector(position), "size": size,
                "yaw": yaw, "hex": PALETTE[color], "floor": floor,
            })
        return obj

    def anchor(self, group, name, position, room, category, yaw=0, bay=None):
        obj = bpy.data.objects.new("ANCHOR_" + name, None)
        obj.empty_display_type = "ARROWS"
        obj.empty_display_size = .34
        obj.matrix_world = frame(position, yaw)
        obj["room"], obj["category"] = room, category
        if bay is not None:
            obj["bay"] = bay
        group.objects.link(obj)
        self.anchors.append({"id": name, "object": obj.name, "category": category, "room": room,
                             "bay": bay, "position_m": vector(position), "rotation_rad": [0, 0, yaw],
                             "meters_per_stud": STUD})
        return obj

    def screen(self, group, name, transform, width, height, room, purpose):
        seg = self.segment()
        seg.box((0, 0, 0), (width, .045, height), "CrtGlass")
        part = seg.finish(group, "SCREEN_" + name, transform)
        part["screen_role"] = purpose
        self.screens.append({"object": part.name, "room": room, "purpose": purpose, "face": "Front",
                             "position_m": vector(transform.translation), "size_m": [width, height]})
        return part

    def area(self, group, name, origin, target, energy, color, size=2.0):
        data = bpy.data.lights.new(name, "AREA")
        data.energy, data.color, data.size = energy, color, size
        obj = bpy.data.objects.new(name, data)
        obj.location = origin
        obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()
        group.objects.link(obj)
        self.lamps.append({"name": name, "origin_m": vector(origin), "target_m": vector(target),
                           "color": vector(color), "energy_w": energy})
        return obj


def projected_uv(mesh):
    if not mesh.polygons or mesh.uv_layers:
        return
    layer = mesh.uv_layers.new(name="UVMap")
    values = [0.0] * (len(mesh.loops) * 2)
    for poly in mesh.polygons:
        major = max(range(3), key=lambda i: abs(poly.normal[i]))
        axes = [i for i in range(3) if i != major]
        for i in poly.loop_indices:
            p = mesh.vertices[mesh.loops[i].vertex_index].co
            values[2 * i:2 * i + 2] = [p[k] / 2.8 for k in axes]
    layer.data.foreach_set("uv", values)

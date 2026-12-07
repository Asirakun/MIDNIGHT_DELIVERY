import math
import random

import bpy
from mathutils import Vector

from common import collection, frame
from lobby_config import BAY_CENTERS, BAY_GATE_WIDTHS, BAY_GATE_Y, CHAPTER, DEPTH, HEIGHT, ROOM_FLOOR_INSET, ROOMS, SEED, WIDTH


def wall(kit, group, name, a, b, height, openings=(), base=0, skin="Concrete"):
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy)
    pose = frame((a[0], a[1], base), math.atan2(dy, dx))
    masonry = kit.segment(collision=True)
    finish = kit.segment()
    cursor = 0.0

    def span(left, right, bottom, top):
        if right - left > .001 and top - bottom > .001:
            masonry.box(((left + right) / 2, 0, (bottom + top) / 2),
                        (right - left, .33, top - bottom), skin)
            if bottom == 0:
                for side in (-1, 1):
                    finish.box(((left + right) / 2, side * .18, min(.18, top / 2)),
                               (right - left, .061, min(.35, top)), "Navy")

    for center, width, bottom, top in sorted(openings):
        left, right = center - width / 2, center + width / 2
        assert 0 <= cursor <= left and right <= length + .00001, name
        span(cursor, left, 0, height)
        span(left, right, 0, bottom)
        span(left, right, top, height)
        for limit in (left, right):
            finish.box((limit, 0, (top + bottom) / 2), (.12, .41, top - bottom), "WeatheredSteel")
        for z in ((bottom, top) if bottom > .01 else (top,)):
            finish.box((center, 0, z), (width + .12, .44, .115), "WeatheredSteel")
        if bottom > .01:
            finish.box((center, -.025, (bottom + top) / 2), (width - .12, .045, top - bottom - .09), "DarkGlass")
            for i in range(1, math.ceil(width / 1.1)):
                x = left + width * i / math.ceil(width / 1.1)
                finish.box((x, -.039, (bottom + top) / 2), (.055, .11, top - bottom), "WeatheredSteel")
        cursor = right
    span(cursor, length, 0, height)
    for mark in range(1, round(length / 3.45)):
        x = mark * 3.45
        if x < length and not any(abs(x - c) < w / 2 + .04 for c, w, *_ in openings):
            finish.box((x, -.17, height * .48), (.018, .014, height * .93), "BlackTile")
    masonry.finish(group, "SM_" + name + "_Structure", pose)
    if finish.faces:
        finish.finish(group, "SM_" + name + "_Trim", pose)


def outline(kit, groups):
    architecture = groups["ARCHITECTURE"]
    horizontal = WIDTH / 2
    vertical = DEPTH / 2
    slabs = kit.segment(collision=True)
    slabs.box((0, 0, -.44), (WIDTH, DEPTH, .83), "Deck")
    for room in ("Reception", "Dispatch", "Supply", "Locker", "Archive", "Control", "Training"):
        x0, x1, y0, y1 = ROOMS[room]
        finish = "Terrazzo" if room == "Reception" else ("BlackTile" if room in {"Archive", "Control"} else "Deck")
        slabs.box(((x0 + x1) / 2, (y0 + y1) / 2, -.034),
                  (x1 - x0 - 2 * ROOM_FLOOR_INSET, y1 - y0 - 2 * ROOM_FLOOR_INSET, .068), finish)
    slabs.finish(architecture, "SM_Concourse_Foundation")

    front = [(7.7, 7.1, 3.91, 5.63), (19.4, 7.2, 3.91, 5.63),
             (horizontal, 6.85, 0, 3.44), (46.4, 7.2, 3.91, 5.63), (58.7, 7.4, 3.91, 5.63)]
    wall(kit, architecture, "SouthFacade", (-horizontal, -vertical), (horizontal, -vertical), HEIGHT, front)
    north = [(x + horizontal, 7.24, 0, 4.65) for x in BAY_CENTERS]
    wall(kit, architecture, "NorthTruckFacade", (-horizontal, vertical), (horizontal, vertical), HEIGHT, north)
    for side, label in ((-1, "West"), (1, "East")):
        wall(kit, architecture, label + "OuterFacade", (side * horizontal, -vertical), (side * horizontal, vertical),
             HEIGHT, [(10, 10, 4.65, 6.19), (22, 9.2, 4.65, 6.19), (37.7, 10, 5.35, 6.46)])
    for side, label in ((-1, "West"), (1, "East")):
        x = side * 10.5
        wall(kit, architecture, label + "CorridorDoors", (x, -10.2), (x, 6.5), 5.03,
             [(4.35, 2.65, 0, 2.95), (12.7, 2.95, 0, 2.95)])
        wall(kit, architecture, label + "WingPartition", (x, -2.2), (side * horizontal, -2.2), 5.03)
        wall(kit, architecture, label + "WingNorth", (x, 6.5), (side * horizontal, 6.5), 5.03)
    wall(kit, architecture, "WestHallDivider", (-33.6, -10.2), (-10.5, -10.2), 5.04)
    wall(kit, architecture, "EastHallDivider", (10.5, -10.2), (33.6, -10.2), 5.04)
    wall(kit, architecture, "Training_Entry", (-21.5, -25.2), (-21.5, -10.2), 5.0, [(6.8, 2.69, 0, 2.91)])
    wall(kit, architecture, "BayAccessGates", (-horizontal, BAY_GATE_Y), (horizontal, BAY_GATE_Y), 5.8,
         [(x + horizontal, width, 0, 3.94) for x, width in zip(BAY_CENTERS, BAY_GATE_WIDTHS)])
    for i, x in enumerate((-16.8, 0, 16.8), 1):
        wall(kit, architecture, f"GarageDivider_{i}", (x, BAY_GATE_Y), (x, 25.2), 7.35)
    return architecture


def facade_and_roof(kit, groups):
    architecture = groups["ARCHITECTURE"]
    roof = groups["Roof"]
    ceiling = kit.segment()
    for y in (-24.7, -16.4, -8.2, .5, 8.3, 16.2, 24.7):
        for side in (-1, 1):
            ceiling.beam((0, y, 8.67), (side * 33.81, y, 7.99), .28, "WeatheredSteel")
            for x in (8, 16, 24):
                ceiling.beam((side * x, y, 8.5 - x * .02), (side * (x + 2.4), y, 7.35), .115, "Navy")
        ceiling.beam((-33.6, y, 7.35), (33.6, y, 7.35), .14, "Navy")
    ceiling.finish(roof, "SM_Warehouse_RoofTrusses")
    skin = kit.segment()
    for side in (-1, 1):
        for x in range(1, 68, 2):
            x = x * .5 * side
            skin.box((x, 0, 8.72 - abs(x) * .0205), (1.04, 51.9, .19), "Navy")
            skin.box((x + .46, 0, 8.82 - abs(x) * .0205), (.039, 51.91, .058), "WeatheredSteel")
    for x, y in ((-24, -17), (-11, 15), (19, 13), (24, -15)):
        skin.box((x, y, 9.05), (3.03, 2.16, .97), "WeatheredSteel")
        for i in range(6):
            skin.box((x - 1.05 + i * .42, y - 1.09, 9.07), (.14, .04, .69), "Navy")
        skin.box((x, y, 9.59), (3.13, 2.22, .12), "Navy")
    skin.beam((24, -14.8, 9.63), (24, -14.8, 11.8), .10, "WeatheredSteel")
    skin.beam((22.8, -14.8, 11.22), (25.2, -14.8, 11.22), .066, "WeatheredSteel")
    skin.finish(roof, "SM_Roof_CladdingAndPlant")

    posts = kit.segment(collision=True)
    for x in (-32.8, -10.9, 10.9, 32.8):
        for y in (-9.54, 6.35, 23.62):
            posts.box((x, y, 3.5), (.42, .48, 7), "Navy")
            posts.box((x, y, .23), (.72, .77, .46), "Concrete")
            posts.box((x, y, 6.9), (.65, .69, .25), "WeatheredSteel")
    posts.finish(architecture, "SM_ConcreteColumns_AndSteelFlanges")
    vents = kit.segment()
    for side in (-1, 1):
        for y in (-21.1, -4.3, 2.8, 13.5, 20.4):
            x = side * 33.82
            vents.box((x, y, 3.43), (.23, 2.23, .91), "WeatheredSteel")
            for z in (3.08, 3.27, 3.46, 3.65, 3.83):
                vents.box((side * 33.955, y, z), (.04, 2.07, .04), "Navy")
    vents.finish(architecture, "SM_Facade_Ventilation")


def exterior(kit, group):
    base = kit.segment(collision=True)
    base.box((0, 0, -.68), (120, 116, .85), "WetRoad")
    base.box((0, -32.2, -.11), (12.4, 14.2, .20), "WetRoad")
    base.box((15.1, -33.5, -.08), (20.1, 12.3, .20), "Deck")
    base.finish(group, "SM_Yard_WetPavement")
    entrance = kit.segment()
    entrance.box((0, -27.18, 3.72), (11.7, 4.28, .44), "Navy")
    entrance.box((0, -29.28, 3.74), (11.83, .20, .42), "WeatheredSteel")
    entrance.box((0, -25.45, 5.48), (16.1, .27, 1.66), "Navy")
    for x in (-31.5, -24.0, -12.25, 12.25, 24.0, 31.5):
        entrance.box((x, -25.43, 3.95), (.58, .47, 7.92), "Navy")
        entrance.box((x, -25.48, .38), (.89, .65, .76), "WeatheredSteel")
        entrance.box((x, -25.51, 6.52), (.72, .47, .27), "WeatheredSteel")
    for side in (-1, 1):
        entrance.box((side * 20.65, -25.414, 6.35), (25.7, .21, .17), "WeatheredSteel")
        entrance.box((side * 20.65, -25.449, 2.64), (25.7, .12, .085), "Navy")
        entrance.box((side * 3.27, -25.38, 1.62), (.21, .73, 3.28), "WeatheredSteel")
    for x in (-5.1, 5.1):
        entrance.box((x, -28.86, 1.8), (.28, .32, 3.57), "Navy")
        entrance.box((x, -28.86, .18), (.58, .57, .36), "Concrete")
        entrance.cylinder((x * .76, -30.12, 0), (x * .76, -30.12, 1.04), .086, .084, "SafetyYellow", 9)
    for x in range(7, 24, 3):
        entrance.box((x, -34.82, .029), (.092, 6.19, .015), "Cream")
    for side in (-1, 1):
        for i in range(18):
            y = -39 + i * 3.7
            p = (side * 39.1, y, .02)
            entrance.cylinder(p, (p[0], y, 2.02), .064, .064, "WeatheredSteel", 7)
            if i < 17:
                for h in (.72, 1.5, 1.9):
                    entrance.beam((p[0], y, h), (p[0], y + 3.7, h), .027, "WeatheredSteel")
                for j in range(7):
                    at = y + j * .53
                    entrance.beam((p[0], at, .72), (p[0], at + .48, 1.89), .015, "WeatheredSteel")
    entrance.finish(group, "SM_MainEntrance_CanopyAndSecurityFence")
    kit.sign(group, "SIGN_ExteriorNOX", "NØX EXPRESS", (0, -25.615, 5.64), .84)
    kit.sign(group, "SIGN_ExteriorDivision", "NIGHT SHIFT TERMINAL", (0, -25.620, 5.04), .30)

    # Link the existing Chapter 01 pine kit as edit-local data, leaving its source file untouched.
    source = CHAPTER / "asset_library" / "MIDNIGHT_DELIVERY_ASSET_LIBRARY.blend"
    needles = []
    if source.exists():
        with bpy.data.libraries.load(str(source), link=False) as (src, dst):
            dst.meshes = [name for name in src.meshes if name.startswith("SM_Pine_")][:8]
        needles = [mesh for mesh in dst.meshes if mesh is not None]
    if needles:
        forest = collection("Exterior_Pines", group)
        rng = random.Random(SEED)
        for i in range(137):
            x = rng.choice((-1, 1)) * rng.uniform(42.0, 55.0)
            y = rng.uniform(-50, 50)
            if i % 3 == 0:
                x, y = rng.uniform(-54, 54), rng.uniform(33, 50)
            obj = bpy.data.objects.new(f"SM_BackdropPine_{i + 1:03}", rng.choice(needles))
            obj.location = (x, y, -.266)
            obj.rotation_euler.z = rng.uniform(-math.pi, math.pi)
            obj.scale = (rng.uniform(.75, 1.22), rng.uniform(.78, 1.22), rng.uniform(.73, 1.28))
            forest.objects.link(obj)

import math

from common import frame
from lobby_config import BAY_ACCENTS, BAY_CENTERS, BAY_GATE_Y, BAY_TITLES, ROOM_FLOOR_INSET, ROOMS
from props import cctv, crt, desk, parcel, shelf, vent
from vehicles import place_van


def floor_rectangles(x):
    left, right = x - 8.24, x + 8.24
    front, back = 17.08 - 15.83 / 2, 17.08 + 15.83 / 2
    dispatch_left, dispatch_right, _, dispatch_back = ROOMS["Dispatch"]
    dispatch_left += ROOM_FLOOR_INSET
    dispatch_right -= ROOM_FLOOR_INSET
    dispatch_back -= ROOM_FLOOR_INSET
    if right <= dispatch_left or left >= dispatch_right:
        return [(left, right, front, back)]
    # Both surfaces finish at floor height. Tile around the Dispatch slab to
    # retain the approach footprint without overlapping its visible face.
    rectangles = [(left, right, dispatch_back, back)]
    if left < dispatch_left:
        rectangles.append((left, dispatch_left, front, dispatch_back))
    if right > dispatch_right:
        rectangles.append((dispatch_right, right, front, dispatch_back))
    return rectangles


def build(kit, bays, anchors, vehicles, van):
    specs = []
    for i, (group, x, accent, title) in enumerate(zip(bays, BAY_CENTERS, BAY_ACCENTS, BAY_TITLES), 1):
        label = f"Bay{i:02}"
        deck = kit.segment(collision=True)
        for left, right, front, back in floor_rectangles(x):
            deck.box(((left + right) / 2, (front + back) / 2, -.037), (right - left, back - front, .074), "Deck")
        deck.box((x - 5.38, 19.67, .21), (3.24, 8.8, .43), "Concrete")
        deck.box((x - 5.36, 15.00, .105), (2.8, .65, .214), "Concrete")
        desk(deck, x - 5.0, 12.7, 0, 1.64, .88, 1.0)
        deck.finish(group, f"SM_{label}_PlatformAndDesk")
        props = kit.segment()
        props.box((x, BAY_GATE_Y + .02, 4.41), (5.79, .32, .89), "Navy")
        props.box((x, BAY_GATE_Y - .18, 4.77), (5.71, .045, .055), accent)
        for side in (-1, 1):
            rail = x + side * 3.72
            props.box((rail, 25.06, 2.48), (.24, .28, 4.96), "WeatheredSteel")
            props.beam((rail, 25.00, 4.63), (rail, 22.83, 5.87), .105, "Navy")
            props.box((rail, 25.04, .65), (.086, .07, .17), "EmergencyRed")
            for z in (.4, 1.7, 3.25, 4.0):
                props.box((rail, 25.18, z), (.062, .033, .085), "Navy")
        props.box((x, 24.61, 5.27), (2.33, .63, .65), "Navy")
        props.box((x, 24.28, 5.26), (1.87, .042, .31), "WeatheredSteel")
        for p in range(7):
            props.box((x + (p - 3) * .225, 24.25, 5.26), (.061, .039, .24), "Navy")
        props.box((x - 4.1, 24.68, 1.38), (.27, .24, .45), "WeatheredSteel")
        props.box((x - 4.1, 24.549, 1.43), (.127, .032, .129), "EmergencyRed")
        for y in (15.55, 18.05, 20.55, 23.45):
            props.box((x - 3.75, y, .868), (.07, .08, .89), "WeatheredSteel")
        for z in (.73, 1.29):
            props.beam((x - 3.75, 15.55, z), (x - 3.75, 23.45, z), .068, "WeatheredSteel")
        for h in (-2.69, 2.78):
            props.box((x + h, 17.5, .012), (.09, 13.87, .016), "SafetyYellow")
        for k in range(11):
            props.box((x - 2.7 + k * .50, 24.47, .015), (.127, .571, .014), "SafetyYellow", math.radians(-38))
        for idx in range(4):
            p = x - 1.58 + idx * 1.07
            props.box((p, 12.18, .019), (.89, .78, .013), accent)
            props.box((p, 12.18, .029), (.71, .62, .011), "BlackTile")
            kit.sign(group, f"SIGN_{label}_Crew{idx+1}", f"{idx + 1:02}", (p, 12.18, .037), .19, floor=True)
        for p, y in ((-6.48, 19.18), (-6.46, 22.73)):
            shelf(props, x + p, y, .43, 2.12, 4)
        parcel(props, x - 4.98, 23.50, .43, .81, .66, .63, "Box")
        vent(props, x + 6.45, 24.98, 4.41, 1.3)
        cctv(props, x + 6.75, 24.55, 3.72)
        props.finish(group, f"SM_{label}_Tracks_RailsAndCargo")

        door = kit.segment(collision=True)
        for row in range(8):
            z = row * .24 + .118
            door.box((0, 0, z), (7.12, .099, .238), "WeatheredSteel" if row % 2 else "Navy")
            door.box((0, -.058, z - .075), (7.08, .048, .042), "WeatheredSteel")
        for side in (-1, 1):
            door.box((side * 3.49, 0, .94), (.12, .13, 1.87), "BlackTile")
        door.finish(group, f"MOV_{label}_OverheadDoor", frame((x, 25.06, 3.49)))
        for number, yaw, y in ((8, 0, BAY_GATE_Y - .209), (24, math.pi, 24.67)):
            kit.sign(group, f"SIGN_{label}_Number_{number}", f"DELIVERY BAY  {i:02}", (x, y, 4.52), .48)
        kit.sign(group, f"SIGN_{label}_Division", title, (x, BAY_GATE_Y - .22, 4.17), .158, color=accent)

        crt(kit, group, label + "_CRT", (x - 5.05, 12.75, 1.0), 0, label, "Local party, chapter and ready status")
        van_pose = place_van(kit, vehicles, van, label, (x + .03, 18.23, .01), math.pi, show_side=True)
        for name, loc, kind in (
            ("JoinZone", (x, 12.28, .04), "gather"),
            ("Terminal", (x - 5.05, 11.88, .04), "interaction"),
            ("VanSpawn", (x + .03, 18.23, .02), "vehicle"),
            ("DepartureCamera", (x - 5.72, 14.35, 1.76), "camera"),
            ("DepartureExit", (x, 28.09, .03), "drive"),
            ("DoorClosed", (x, 25.06, .02), "pose"),
            ("DoorOpen", (x, 25.06, 3.49), "pose"),
            ("DoorIndicator", (x - 4.10, 24.5, 1.43), "indicator"),
            ("UIScreen", (x - 5.05, 12.518, 1.25), "surface"),
        ):
            kit.anchor(anchors, f"{label}_{name}", loc, label, kind, math.pi, i)
        camera = van_pose @ frame((2.70, 1.16, 2.75))
        kit.anchor(anchors, f"{label}_BoardingCamera", tuple(camera.translation), label, "camera", math.pi, i)
        for name, position in (
            ("DriverSeat", (-.47, -.69, .98)), ("PassengerSeat_01", (.47, -.69, .98)),
            ("PassengerSeat_02", (-.47, .31, .98)), ("PassengerSeat_03", (.47, .31, .98)),
            ("ParcelStorage", (-.46, 1.54, .90)),
        ):
            p = van_pose @ frame(position)
            kit.anchor(anchors, f"{label}_{name}", tuple(p.translation), label, "seat" if "Seat" in name else "cargo",
                       math.pi, i)
        specs.append({"bay": i, "capacity": 4, "closed": [x, 25.06, .02], "open": [x, 25.06, 3.49],
                      "lane_m": [[x, 18.23, .02], [x, 24.9, .02], [x, 28.09, .02]],
                      "camera_anchor": f"Bay{i:02}_DepartureCamera", "vehicle_anchor": f"Bay{i:02}_VanSpawn"})
    return specs

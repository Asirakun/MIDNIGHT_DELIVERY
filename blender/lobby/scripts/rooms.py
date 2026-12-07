import math

import bpy

from common import frame
from lobby_config import CHAPTER
from props import cabinet, cctv, chair, crt, desk, equipment, locker, locker_leaf, parcel, shelf, vent


def bench(ax, x, y, width=3.4):
    ax.box((x, y, .49), (width, .461, .13), "Wood")
    for u in (-1, 1):
        ax.box((x + u * width * .38, y, .254), (.128, .43, .508), "Navy")
        ax.box((x + u * width * .38, y + .20, .71), (.073, .083, .62), "WeatheredSteel")
    ax.box((x, y + .213, .86), (width, .087, .225), "Canvas")


def framed_notice(kit, group, short, copy, position, w=2.1, h=.92, yaw=0, title_color="Cream"):
    z = kit.segment()
    z.box((0, 0, 0), (w, .087, h), "Navy")
    z.box((0, -.05, 0), (w - .08, .024, h - .069), "WeatheredSteel")
    z.box((0, -.065, 0), (w - .14, .012, h - .128), "Midnight")
    pose = frame(position, yaw)
    z.finish(group, "SM_Notice_" + short, pose)
    kit.sign(group, "SIGN_" + short, copy, tuple(pose.translation + pose.to_3x3().col[1] * -.086),
             min(.24, h * .25), yaw, title_color)


def reception(kit, group, anchor_group, assets):
    front = kit.segment(collision=True)
    # Public counter uses angled returns, a rail, hardwood top and recessed face.
    front.box((8.4, -16.32, .57), (8.7, 1.04, 1.14), "Navy")
    front.box((8.4, -16.32, 1.26), (8.89, 1.22, .18), "Wood")
    for side in (-1, 1):
        at = 8.4 + side * 4.47
        angle = side * math.radians(24)
        front.box((at, -15.92, .56), (1.60, 1.10, 1.12), "Navy", angle)
        front.box((at, -15.92, 1.25), (1.72, 1.23, .18), "Wood", angle)
    front.finish(group, "SM_Reception_HeroDesk")
    detail = kit.segment()
    detail.box((8.4, -16.86, .60), (8.49, .039, .74), "WeatheredSteel")
    detail.box((8.4, -16.88, .63), (8.07, .016, .61), "Navy")
    for i in range(17):
        detail.box((4.51 + i * .48, -16.903, .64), (.095, .019, .548), "WeatheredSteel")
    detail.box((8.4, -16.927, .91), (8.47, .034, .048), "Brass")
    detail.box((8.4, -16.967, .65), (2.98, .16, .42), "Midnight")
    detail.box((8.4, -16.88, 1.07), (8.85, .12, .057), "WeatheredSteel")
    for x in (5.63, 10.94):
        detail.box((x, -16.60, 1.87), (.069, .10, 1.15), "WeatheredSteel")
    detail.box((8.28, -16.63, 2.42), (5.39, .102, .064), "WeatheredSteel")
    detail.box((8.28, -16.62, 1.89), (5.31, .026, 1.), "DarkGlass")
    detail.box((11.2, -16.08, 1.55), (.47, .38, .25), "TransitWhite")
    detail.box((11.21, -16.26, 1.60), (.34, .02, .05), "Midnight")
    detail.box((10.13, -16.21, 1.43), (.24, .22, .10), "Navy")
    detail.box((10.10, -16.21, 1.51), (.073, .25, .063), "WeatheredSteel")
    cabinet(detail, 12.7, -12.32, 4)
    cabinet(detail, 13.86, -12.32, 4)
    bench(detail, -11.8, -20.87)
    bench(detail, -16.1, -20.87)
    parcel(detail, 14, -18.04, 0, .79, .63, .65)
    parcel(detail, 14, -18.04, .651, .52, .42, .38)
    for x in (-17.7, 17.4):
        detail.cylinder((x, -22.48, .01), (x, -22.48, .46), .24, .32, "Navy", 15)
        for i in range(5):
            spread = i * math.tau / 5
            detail.beam((x, -22.48, .41), (x + .38 * math.cos(spread), -22.48 + .33 * math.sin(spread),
                                          .68 + .089 * (i % 3)), .051, "Olive")
    detail.finish(group, "SM_Reception_DeskFixturesAndBenches")
    guide = kit.segment()
    for y in (-22.72, -20.6, -18.48, -16.37, -14.24, -12.1):
        for x, yaw in ((-.57, -.67), (.57, .67)):
            guide.box((x, y, .017), (.10, 1.11, .014), "SafetyYellow", yaw)
    guide.finish(group, "SM_Reception_DispatchWayfinding")
    kit.sign(group, "SIGN_DeskNOX", "EMPLOYEE REGISTRATION", (8.4, -17.058, .66), .20)
    crt(kit, group, "ReceptionCRT", (7.0, -16.19, 1.35), math.pi, "Reception", "Employee registration")
    kit.place(assets["OfficeChair"], group, "SM_Reception_CourierChair", (7.14, -15.02, 0), math.pi)
    kit.place(assets["Camera"], group, "SM_Reception_CCTV", (-18.5, -24.83, 3.44), math.pi)

    emblem = kit.segment()
    emblem.box((0, -10.75, 4.4), (17.32, .41, 2.45), "Navy")
    for z in (3.27, 5.54):
        emblem.box((0, -10.98, z), (17.22, .068, .052), "Brass")
    emblem.beam((-7, -10.75, 5.55), (-7, -10.75, 7.96), .105, "WeatheredSteel")
    emblem.beam((7, -10.75, 5.55), (7, -10.75, 7.96), .105, "WeatheredSteel")
    emblem.finish(group, "SM_Reception_CompanyMarquee")
    kit.sign(group, "SIGN_Reception_Company", "NØX EXPRESS", (0, -11.004, 4.74), 1.07)
    kit.sign(group, "SIGN_Reception_Division", "NIGHT SHIFT TERMINAL  /  EST. 1998", (0, -11.010, 3.75), .42)
    clock = kit.segment()
    for radius, y0, material in ((.69, -10.41, "WeatheredSteel"), (.60, -10.49, "Cream")):
        clock.cylinder((17, y0 + .073, 3.59), (17, y0, 3.59), radius, radius, material, 40)
    for i in range(12):
        a = math.tau * i / 12
        clock.beam((17 + math.sin(a) * .49, -10.51, 3.59 + math.cos(a) * .49),
                   (17 + math.sin(a) * .58, -10.51, 3.59 + math.cos(a) * .58), .024, "Navy")
    clock.beam((17, -10.53, 3.58), (17, -10.53, 4.05), .034, "Midnight")
    clock.finish(group, "SM_Reception_Clock_0000")
    framed_notice(kit, group, "MissingCourier", "PERSONNEL NOTICE\nNORTH SECTOR: 3 COURIERS OVERDUE",
                  (-16.8, -10.44, 2.1), 4.6, 1.24)
    for i, x in enumerate((-3.1, -1.05, 1.05, 3.10), 1):
        kit.anchor(anchor_group, f"PlayerSpawn_{i:02}", (x, -22.12, .07), "Reception", "spawn", math.pi)
    for name, position, kind in (
        ("ReceptionNPC", (8.44, -15.13, .01), "npc"),
        ("ReceptionTerminal", (7.05, -17.35, .04), "interaction"),
        ("ReturnFromChapter", (0, -21.07, .07), "return"),
    ):
        kit.anchor(anchor_group, name, position, "Reception", kind)


def dispatch(kit, group, assets):
    trim = kit.segment()
    for x in (-3.10, 3.10):
        trim.box((x, -2.3, .016), (.10, 16.9, .014), "SafetyYellow")
        trim.box((x, 7.0, .018), (.1, 2.01, .017), "SafetyYellow")
    for y in (-6.94, -2.54, 1.87, 5.43):
        for x in (-10.03, 10.03):
            trim.box((x, y, .021), (.28, 1.19, .04), "WeatheredSteel")
            for i in range(9):
                trim.box((x, y - .5 + i * .123, .043), (.29, .036, .009), "Midnight")
    for sign in (-1, 1):
        for z, r in ((5.39, .114), (5.72, .14)):
            trim.cylinder((sign * 9.8, -9.91, z), (sign * 9.8, 8.27, z), r, r, "WeatheredSteel", 12)
        trim.box((sign * 9.49, .58, 6.47), (.61, 18.4, .34), "Navy")
        for y in (-7.5, -.50, 5.87):
            trim.box((sign * 9.65, y, 6.46), (.77, .18, .42), "WeatheredSteel")
    for y in (-6.3, 3.91):
        trim.box((0, y, 4.60), (5.14, .20, .97), "Navy")
        for x in (-2.2, 2.2):
            trim.beam((x, y, 4.99), (x, y, 7.2), .067, "WeatheredSteel")
    trim.finish(group, "SM_Dispatch_MarkingsPipesAndSigns")
    for i, y in enumerate((-6.405, 3.805)):
        kit.sign(group, f"SIGN_Dispatch_Bays{i}", "DELIVERY BAYS 01–04   ▲", (0, y, 4.59), .36)
    for i, (x, y, name, yaw) in enumerate((
        (-10.09, -5.85, "EMPLOYEE SUPPLIES", math.pi / 2),
        (-10.09, 2.50, "LOCKER ROOM", math.pi / 2),
        (10.09, -5.85, "EVIDENCE ARCHIVE", -math.pi / 2),
        (10.09, 2.50, "DISPATCH CONTROL", -math.pi / 2),
    )):
        framed_notice(kit, group, f"Wing{i}", name, (x, y, 3.34), 3.25, .52, yaw)
    framed_notice(kit, group, "Training", "TRAINING BOOTH", (-21.29, -18.4, 3.26), 3.15, .56, math.pi / 2)
    kit.place(assets["Camera"], group, "SM_Corridor_CCTV", (10.08, 6.21, 4.26), -math.pi / 2)


def supply(kit, group, anchor_group, assets):
    fixtures = kit.segment(collision=True)
    desk(fixtures, -17.34, -5.01, 0, 4.3, 1.18, 1.03)
    desk(fixtures, -26.17, -8.47, 0, 5.92, 1.2, 1.13)
    for x in (-27.45, -24.79):
        fixtures.box((x, -8.42, 1.35), (2.44, 1.144, .45), "DarkGlass")
        fixtures.box((x, -9.013, 1.60), (2.45, .087, .061), "WeatheredSteel")
    for x in (-31.8, -29.6, -27.4):
        fixtures.beam((x, -3.21, .13), (x, -3.21, 2.69), .08, "WeatheredSteel")
    fixtures.beam((-32.24, -3.21, 2.57), (-26.9, -3.21, 2.57), .09, "WeatheredSteel")
    for i in range(9):
        x = -31.96 + .54 * i
        fixtures.box((x, -3.21, 1.86), (.14, .51, .71), "Canvas" if i % 3 else "Olive")
        fixtures.box((x, -3.21, 1.49), (.14, .39, .058), "Amber")
    fixtures.finish(group, "SM_Supply_EquipmentCounterAndUniformRack")
    for i, tag in enumerate(("Flashlight", "Radio", "Scanner")):
        x = -27.13 + i * .87
        kit.place(assets[tag], group, "SM_SupplyDisplay_" + tag, (x, -8.47, 1.15))
        kit.sign(group, "SIGN_" + tag, tag.upper(), (x, -9.10, 1.18), .090)
    for j, x in enumerate((-31.45, -29.2)):
        kit.place(assets["Rack"], group, f"SM_SupplyStock_{j}", (x, -9.63, 0))
    crt(kit, group, "SupplyCRT", (-16.95, -4.96, 1.02), 0, "Supply", "Inventory")
    kit.anchor(anchor_group, "ShopInteraction", (-17.34, -6.2, .01), "Supply", "interaction")


def lockers(kit, group, anchor_group, assets):
    fixtures = kit.segment(collision=True)
    for i in range(12):
        x = -31.1 + i * .65
        locker(fixtures, x, 5.49, door=i not in {4, 9})
        kit.sign(group, f"SIGN_Locker{i + 1:02}", f"{240+i+1:03}", (x, 5.225, 1.95), .081)
        if i in {4, 9}:
            leaf = kit.segment()
            locker_leaf(leaf, .208, 0)
            leaf.finish(group, f"MOV_Locker{i + 1:02}", frame((x - .214, 5.24, 0), -math.radians(31 + i)))
    bench(fixtures, -26.8, 2.75, 4.1)
    bench(fixtures, -20.2, 2.75, 3.1)
    fixtures.cylinder((-15.2, 4.75, -.006), (-15.2, 4.75, .16), .9, .9, "Deck", 20)
    fixtures.box((-15.2, 5.92, 1.55), (1.23, .12, 2.39), "DarkGlass")
    fixtures.box((-15.2, 6.02, 1.55), (1.41, .12, 2.55), "WeatheredSteel")
    vent(fixtures, -31.2, 5.93, 3.62)
    fixtures.finish(group, "SM_LockerBank_BenchesAndMirror")
    crt(kit, group, "IDStation", (-17.9, 5.36, .89), 0, "Locker", "Employee ID")
    desk_model = kit.segment()
    desk(desk_model, -17.9, 5.42, 0, 1.13, .53, .89)
    desk_model.finish(group, "SM_LockerIDCounter")
    kit.anchor(anchor_group, "LockerInteraction", (-25.98, 4.51, 0), "Locker", "interaction")
    kit.anchor(anchor_group, "CharacterPreview", (-15.2, 4.75, .17), "Locker", "preview")


def archive(kit, group, anchor_group, assets):
    for i in range(8):
        x = 15.0 + i * 1.72
        kit.place(assets["FilingCabinet"], group, f"SM_ArchiveCabinet_{i:02}", (x, -2.70, 0))
    for i, x in enumerate((21.1, 24.26, 27.38)):
        kit.place(assets["Rack"], group, f"SM_ArchiveRecordRack_{i:02}", (x, -9.5, 0), math.pi)
    fixtures = kit.segment(collision=True)
    desk(fixtures, 16.52, -8.5, 0, 3.21, 1.)
    desk(fixtures, 29.26, -5.02, 0, 3.15, 1.2, 1.05)
    fixtures.box((29.26, -5.03, 1.33), (3.1, 1.2, .57), "DarkGlass")
    fixtures.box((27.94, -5.08, 1.14), (.26, .22, .13), "EmergencyRed")
    for x, z in ((14.9, .95), (15.24, .963), (15.47, .976)):
        fixtures.box((x, -8.38, z), (.225, .365, .024), "Cream")
    for ratio in (0, 1):
        fixtures.cylinder((31.42, -3.24, 1.6 - .074 * ratio), (31.42, -3.32, 1.6 - .074 * ratio),
                          .096, .096, "Brass", 14)
    fixtures.finish(group, "SM_Archive_SealedEvidence")
    crt(kit, group, "EvidenceCRT", (16.77, -8.45, .97), math.pi, "Archive", "Evidence record browser")
    for i, (x, copy) in enumerate(((27.24, "PROJECT ZERO\nACCESS RESTRICTED"),
                                   (23.0, "INCIDENT 1998\nUNDELIVERED PARCELS"),
                                   (18.7, "EMPLOYEE RECORDS\nCLASSIFIED"))):
        framed_notice(kit, group, f"Evidence{i}", copy, (x, -2.405, 2.32), 3.72, 1.15)
    kit.anchor(anchor_group, "EvidenceInteraction", (16.54, -7.24, .04), "Archive", "interaction")


def control(kit, group, anchor_group, assets):
    fixtures = kit.segment(collision=True)
    for x in (18.3, 22.3, 26.3):
        desk(fixtures, x, 3.6, 0, 3.4, 1.18, .97)
        chair(fixtures, x, 2.5)
    for x in (29.65, 30.95, 32.29):
        fixtures.box((x, 5.38, 1.44), (.98, .89, 2.88), "Navy")
        for z in (.38, .66, .94, 1.22, 1.5, 1.78, 2.06, 2.34):
            fixtures.box((x, 4.912, z), (.87, .056, .165), "WeatheredSteel")
            fixtures.box((x - .272, 4.877, z), (.072, .015, .027), "MutedCyan" if z < 1.5 else "Amber")
    fixtures.finish(group, "SM_Dispatch_MonitoringStations")
    for i, x in enumerate((17.73, 18.83, 21.74, 22.88, 25.69, 26.83), 1):
        crt(kit, group, f"Monitor{i:02}", (x, 3.64, .98), 0, "Control", "CCTV and chapter status")

    quote = "DISTRICT 00 — ACTIVE"
    kit.sign(group, "SIGN_ControlDistrictStatus", quote, (22.0, 5.91, 4.20), .27)
    map_axis = frame((22, 5.94, 2.70))
    board = kit.segment()
    board.box((0, 0, 0), (5.28, .18, 3.62), "Navy")
    board.finish(group, "SM_Control_ChapterMap", map_axis)
    path = CHAPTER / "renders" / "MIDNIGHT_DELIVERY_CH01_BLUEPRINT.png"
    if path.is_file():
        plane = kit.segment(studio=False)
        plane.add([(-2.55, -.10, -1.74), (2.55, -.10, -1.74), (2.55, -.10, 1.74), (-2.55, -.10, 1.74)],
                  [(0, 1, 2, 3)], "Cream")
        image = bpy.data.images.load(str(path), check_existing=True)
        image.pack()
        map_material = kit.materials["Cream"].copy()
        map_material.name = "MAT_District00_OfficialMap"
        nodes = map_material.node_tree.nodes
        image_node = nodes.new("ShaderNodeTexImage")
        image_node.image = image
        map_material.node_tree.links.new(image_node.outputs["Color"], nodes.get("Principled BSDF").inputs["Base Color"])
        obj = plane.finish(group, "SM_Chapter01_OfficialMap", map_axis)
        obj.data.materials[0] = map_material
        obj.data.uv_layers.new(name="UVMap").data.foreach_set("uv", [0, 0, 1, 0, 1, 1, 0, 1])
    kit.sign(group, "SIGN_DistrictMapLabel", "OFFICIAL ROUTE MAP  /  CHAPTER 01", (22, 5.829, .825), .19)
    kit.anchor(anchor_group, "ChapterSelection", (22.1, 2.06, .04), "Control", "interaction")


def training(kit, group, anchor_group, assets):
    fixtures = kit.segment(collision=True)
    fixtures.box((-28.0, -12.93, 1.29), (2.92, .23, 2.58), "Navy")
    fixtures.box((-28.0, -13.071, 1.13), (1.29, .08, 2.26), "Wood")
    fixtures.box((-27.58, -13.14, 1.00), (.113, .081, .21), "WeatheredSteel")
    fixtures.box((-27.03, -13.14, 1.29), (.113, .081, .128), "Brass")
    fixtures.box((-30.65, -13.77, .51), (.108, .081, 1.02), "WeatheredSteel")
    fixtures.box((-30.65, -13.77, 1.04), (.46, .40, .31), "Olive")
    desk(fixtures, -28.81, -20.62, 0, 3.5, .89, .93)
    parcel(fixtures, -29.81, -20.59, .93, .77, .56, .43)
    fixtures.finish(group, "SM_Training_PracticeDoorAndDesk")
    kit.sign(group, "SIGN_Training12", "PRACTICE 12", (-28, -13.174, 2.44), .21)
    framed_notice(kit, group, "TrainingProtocol", "1  READ THE HANDBOOK\n2  SCAN THE ADDRESS\n3  VERIFY THE RECIPIENT", (-26.51, -25, 2.32), 4.13, 1.31, math.pi)
    crt(kit, group, "TrainingCRT", (-27.85, -20.56, .93), math.pi, "Training", "Practice verification")
    kit.place(assets["Scanner"], group, "SM_Training_Scanner", (-28.36, -20.62, .94))
    kit.anchor(anchor_group, "TrainingInteraction", (-28.10, -14.28, .04), "Training", "interaction")

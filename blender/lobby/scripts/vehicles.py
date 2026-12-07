import math

from common import frame
from props import parcel


def make_van(kit, group):
    """Use the Chapter 01 box-van proportions, with separable lobby moving parts."""
    parts = []

    def make(name, builder, local=(0, 0, 0)):
        ax = kit.segment(studio=False)
        builder(ax)
        obj = ax.finish(group, name, frame(local))
        parts.append((obj, ax, frame(local)))

    def chassis(ax):
        ax.box((0, .15, .48), (1.91, 4.59, .34), "Midnight")
        ax.box((0, .58, .672), (1.91, 3.11, .13), "WeatheredSteel")
        ax.box((0, -1.33, .86), (1.90, 1.33, .67), "TransitWhite")
        ax.box((0, -2.12, .59), (2.06, .15, .18), "WeatheredSteel")
        ax.box((0, 2.207, .59), (2.06, .15, .18), "WeatheredSteel")
        ax.box((0, -1.958, .89), (1.26, .10, .24), "Navy")
        for row in range(5):
            ax.box((0, -2.015, .803 + .042 * row), (1.16, .018, .017), "WeatheredSteel")
        ax.box((0, -1.12, 1.113), (1.69, .44, .183), "Navy")
        ax.box((-.43, -1.035, 1.222), (.25, .20, .047), "DarkGlass")
        ax.box((.24, -1.035, 1.235), (.30, .19, .052), "CrtGlass")
        ax.box((0, 2.30, .672), (.55, .066, .16), "Cream")
        ax.box((-.941, .53, 1.060), (.044, 2.97, .12), "Amber")
        ax.box((.941, 1.376, 1.060), (.044, 1.26, .12), "Amber")
    make("SM_Van_Chassis", chassis)

    def shell(ax):
        ax.box((0, .62, 2.06), (1.96, 3.10, .16), "TransitWhite")
        ax.box((0, -1.19, 2.038), (1.87, .77, .12), "TransitWhite")
        ax.box((-.971, .59, 1.388), (.088, 2.99, 1.291), "TransitWhite")
        ax.box((.971, 1.376, 1.388), (.088, 1.30, 1.291), "TransitWhite")
        ax.box((.971, .55, 1.963), (.088, .42, .13), "TransitWhite")
        for side in (-1, 1):
            ax.beam((side * .91, -1.70, 1.18), (side * .91, -1.58, 1.98), .084, "TransitWhite")
            ax.beam((side * .91, -.78, 1.18), (side * .91, -.78, 2.0), .075, "TransitWhite")
            ax.box((side * .86, -.835, 1.152), (.26, .15, .104), "WeatheredSteel")
        ax.box((0, -1.697, 1.61), (1.73, .055, .55), "DarkGlass")
        ax.box((0, -1.77, 1.326), (1.83, .19, .11), "TransitWhite")
    make("SM_Van_CreamEnvelope", shell)

    def seating(ax):
        for x, y in ((-.47, -.69), (.47, -.69), (-.47, .31), (.47, .31)):
            ax.box((x, y, .782), (.39, .43, .26), "Navy")
            ax.box((x, y, .931), (.47, .49, .12), "Canvas")
            ax.box((x, y + .222, 1.174), (.46, .15, .46), "Canvas")
            ax.box((x, y + .208, 1.425), (.22, .14, .13), "Canvas")
        ax.box((-.55, 1.17, .82), (.53, .87, .168), "Navy")
        for dy, h in ((1.44, .32), (1.02, .26)):
            parcel(ax, -.53, dy, .905, .39, .35, h)
        for x in (-.24, .24):
            ax.box((x, 1.73, .758), (.056, .71, .043), "WeatheredSteel")
    make("SM_Van_Cabin", seating)

    for side in (-1, 1):
        def front_door(ax, s=side):
            ax.box((0, .405, -.26), (.103, .82, .59), "TransitWhite")
            ax.box((0, .413, .206), (.051, .70, .33), "DarkGlass")
            ax.box((s * .077, .68, .018), (.056, .194, .054), "Amber")
            ax.box((s * .139, .09, .335), (.23, .13, .107), "Navy")
        make(f"MOV_Van_FrontDoor_{side:+}", front_door, (side * .972, -1.67, 1.50))
        def rear_door(ax, s=side):
            ax.box((-s * .483, 0, .66), (.955, .113, 1.30), "TransitWhite")
            ax.box((-s * .406, .068, .83), (.151, .041, .066), "WeatheredSteel")
        make(f"MOV_Van_RearDoor_{side:+}", rear_door, (side * .967, 2.173, .712))
        for label, y in (("Front", -1.3), ("Rear", 1.32)):
            def wheel(ax, s=side):
                ax.cylinder((-s * .106, 0, 0), (s * .122, 0, 0), .426, .426, "Midnight", 28)
                ax.cylinder((s * .122, 0, 0), (s * .146, 0, 0), .242, .218, "WeatheredSteel", 21)
                for i in range(6):
                    phase = i * math.tau / 6
                    ax.cylinder((s * .148, .121 * math.cos(phase), .121 * math.sin(phase)),
                                (s * .161, .121 * math.cos(phase), .121 * math.sin(phase)),
                                .022, .021, "Navy", 10)
            make(f"MOV_Van_Wheel{label}_{side:+}", wheel, (side * .904, y, .43))

    def slider(ax):
        ax.box((0, -.348, 0), (.098, 1.09, 1.31), "TransitWhite")
        ax.box((.054, -.348, .13), (.028, .716, .599), "DarkGlass")
        ax.box((.066, -.641, -.048), (.064, .135, .039), "WeatheredSteel")
        ax.box((.063, -.348, -.290), (.019, 1.07, .09), "Amber")
    make("MOV_Van_SlidingDoor", slider, (.983, 1.04, 1.352))

    def steering(ax):
        for i in range(20):
            a, b = i * math.tau / 20, (i + 1) * math.tau / 20
            ax.beam((.17 * math.cos(a), 0, .17 * math.sin(a)),
                    (.17 * math.cos(b), 0, .17 * math.sin(b)), .034, "Navy")
        ax.beam((-.137, 0, 0), (.137, 0, 0), .03, "WeatheredSteel")
    make("MOV_Van_SteeringWheel", steering, (-.432, -.873, 1.159))
    for side in (-1, 1):
        make(f"MOV_Van_Headlight_{side:+}",
             lambda ax: ax.box((0, 0, 0), (.265, .084, .175), "Cream"),
             (side * .725, -2.021, .852))
        make(f"MOV_Van_BrakeLight_{side:+}",
             lambda ax: ax.box((0, 0, 0), (.143, .079, .312), "EmergencyRed"),
             (side * .865, 2.254, .858))
    return parts


def place_van(kit, group, asset, prefix, position, yaw, show_side=True):
    pose = frame(position, yaw)
    slider = (1.067, 1.72, 1.352) if show_side else (.983, 1.04, 1.352)
    for obj, assembly, local in asset:
        instance = obj.copy()
        instance.data = obj.data
        instance.name = f"{obj.name}_{prefix}"
        instance.matrix_world = pose @ local
        if show_side and obj.name == "MOV_Van_SlidingDoor":
            instance.matrix_world = pose @ frame(slider)
        group.objects.link(instance)
        assembly.record(group.name, instance.name, instance.matrix_world)
    kit.sign(group, "SIGN_VanNOX_" + prefix + "L", "NØX EXPRESS",
             tuple(pose @ frame((-1.026, .42, 1.617)).translation),
             .174, yaw - math.pi / 2, color="Navy")
    sign_point = (slider[0] + .059, slider[1] - .348, .93)
    kit.sign(group, "SIGN_VanNOX_" + prefix + "R", "NØX EXPRESS",
             tuple(pose @ frame(sign_point).translation),
             .106, yaw + math.pi / 2, color="Navy")
    return pose

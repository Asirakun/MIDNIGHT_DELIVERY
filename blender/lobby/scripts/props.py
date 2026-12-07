import math

from common import frame


def parcel(ax, x, y, z, width=.55, depth=.43, height=.42, material="Box"):
    ax.box((x, y, z + height / 2), (width, depth, height), material)
    ax.box((x, y, z + height + .005), (.075, depth + .001, .013), "Brass")
    ax.box((x + width * .27, y - depth / 2 - .006, z + height * .62),
           (width * .25, .011, height * .2), "Cream")


def vent(ax, x, y, z, width=1.45, front=-1):
    ax.box((x, y, z), (width, .14, .58), "WeatheredSteel")
    for f in range(6):
        ax.box((x, y + front * .078, z + (f - 2.5) * .078), (width - .12, .032, .039), "Navy")


def desk(ax, x, y, z, width=2.88, depth=1.03, height=.95):
    ax.box((x, y, z + height - .072), (width, depth, .144), "Wood")
    ax.box((x, y - depth * .47, z + height - .19), (width, .12, .098), "Brass")
    for side in (-1, 1):
        xx = x + side * width * .43
        ax.box((xx, y, z + height * .44), (.12, depth * .8, height * .88), "Navy")
        ax.box((xx, y, z + .064), (.39, depth * .82, .128), "WeatheredSteel")
    ax.box((x, y + depth * .43, z + height * .47), (width * .86, .13, height * .64), "WeatheredSteel")


def console_shell(ax, x, y, z, width=.67):
    face_y = y - .19
    ax.box((x, y + .05, z + .256), (.67, .41, .48), "Navy")
    ax.box((x, y + .24, z + .253), (.55, .08, .40), "Midnight")
    for side in (-1, 1):
        ax.box((x + side * width * .45, face_y, z + .256), (.074, .08, .51), "WeatheredSteel")
        ax.box((x + side * width * .45, y + .08, z + .02), (.10, .45, .08), "Midnight")
    for h in (.064, .435):
        ax.box((x, face_y, z + h), (width, .08, .095), "WeatheredSteel")
    for i in range(6):
        ax.box((x + (i - 2.5) * .087, y + .09, z + .507), (.045, .205, .017), "Midnight")
    ax.box((x, y - .38, z + .026), (.68, .23, .05), "Navy")
    for row in range(4):
        for col in range(12):
            ax.box((x + (col - 5.5) * .045, y - .475 + row * .05, z + .055), (.03, .037, .014), "TransitWhite")


def crt(kit, group, name, position, base_yaw=0, room=None, purpose="Dispatch"):
    angle = frame(position, base_yaw)
    segment = kit.segment()
    console_shell(segment, 0, 0, 0)
    segment.finish(group, "SM_CRT_" + name, angle)
    face = angle @ frame((0, -.232, .252))
    kit.screen(group, name, face, .53, .308, room or group.name, purpose)
    return face


def cctv(ax, x, y, z):
    ax.box((x, y + .14, z), (.21, .18, .27), "WeatheredSteel")
    ax.beam((x, y + .12, z), (x, y - .14, z - .13), .072, "Navy")
    ax.box((x, y - .22, z - .19), (.24, .43, .17), "Cream")
    ax.cylinder((x, y - .45, z - .183), (x, y - .471, z - .183), .074, .074, "CrtGlass", 16)


def shelf(ax, x, y, z=0, span=2.6, levels=4):
    for side in (-1, 1):
        for forward in (-1, 1):
            ax.box((x + side * span / 2, y + forward * .31, z + .91), (.064, .064, 1.83), "WeatheredSteel")
    for i in range(levels):
        ax.box((x, y, z + .12 + i * .49), (span + .09, .72, .072), "Navy")
        if i < levels - 1:
            for j in range(3):
                parcel(ax, x + (j - 1) * span / 3 + .025 * (i % 2), y - .04, z + i * .49 + .158,
                       .39 + .045 * (i % 3), .36, .28 + .026 * (j % 2),
                       "Navy" if i == levels - 2 and j == 0 else "Box")


def chair(ax, x, y, z=0):
    ax.cylinder((x, y, z + .1), (x, y, z + .53), .045, .044, "WeatheredSteel", 12)
    for j in range(5):
        phase = j * math.tau / 5
        p = (x + math.cos(phase) * .29, y + math.sin(phase) * .29, z + .105)
        ax.beam((x, y, z + .15), p, .064, "Navy")
        ax.cylinder((p[0] - .03, p[1], z + .07), (p[0] + .03, p[1], z + .07), .055, .054, "Midnight", 8)
    ax.box((x, y, z + .53), (.49, .44, .11), "Canvas")
    ax.beam((x, y + .17, z + .36), (x, y + .225, z + .96), .055, "WeatheredSteel")
    ax.box((x, y + .229, z + .9), (.43, .085, .29), "Canvas")


def locker(ax, x, y, height=2.18, door=True):
    ax.box((x, y + .22, height / 2), (.51, .088, height), "WeatheredSteel")
    for side in (-1, 1):
        ax.box((x + side * .25, y, height / 2), (.06, .46, height), "WeatheredSteel")
    for z in (.08, 1.86, 2.14):
        ax.box((x, y, z), (.485, .46, .067), "Navy")
    if door:
        locker_leaf(ax, x, y - .233)


def locker_leaf(ax, x, y):
    ax.box((x, y, 1.09), (.421, .04, 2.015), "Olive")
    for z in (1.69, 1.77, 1.86):
        ax.box((x, y - .022, z), (.26, .014, .021), "Navy")
    ax.box((x + .138, y - .037, 1.18), (.038, .039, .145), "WeatheredSteel")


def cabinet(ax, x, y, drawers=4, height=1.6):
    ax.box((x, y, height / 2), (.91, .55, height), "WeatheredSteel")
    for row in range(drawers):
        z = (row + .5) * height / drawers
        ax.box((x, y - .283, z), (.835, .056, height / drawers - .033), "Navy")
        ax.box((x, y - .328, z + .037), (.27, .065, .042), "Brass")
        ax.box((x, y - .320, z + .102), (.155, .009, .046), "Cream")


def equipment(ax, kind):
    if kind == "Flashlight":
        ax.cylinder((0, -.18, .071), (0, .16, .071), .052, .052, "Navy", 24)
        ax.cylinder((0, -.23, .071), (0, -.138, .071), .074, .057, "WeatheredSteel", 24)
        ax.cylinder((0, -.236, .071), (0, -.229, .071), .066, .068, "DarkGlass", 24)
        ax.box((0, .02, .123), (.041, .065, .026), "Amber")
    elif kind == "Radio":
        ax.box((0, 0, .137), (.17, .087, .27), "Navy")
        ax.beam((.056, .011, .24), (.069, .02, .47), .016, "WeatheredSteel")
        for z in (.173, .192, .211):
            ax.box((0, -.048, z), (.088, .018, .006), "WeatheredSteel")
        ax.box((0, -.052, .126), (.061, .016, .04), "CrtGlass")
    else:
        ax.box((0, .072, .047), (.164, .25, .095), "Navy")
        ax.box((0, -.024, .093), (.205, .136, .11), "WeatheredSteel")
        ax.box((0, -.041, .153), (.13, .073, .017), "CrtGlass")
        for x in (-.041, 0, .041):
            ax.box((x, .052, .101), (.023, .035, .017), "Amber")


def catalogue(kit, group):
    templates = {}
    builders = (
        ("OfficeChair", lambda a: chair(a, 0, 0)),
        ("WindowModule", lambda a: (a.box((0, 0, 1.17), (2.4, .17, 2.34), "WeatheredSteel"),
                                     a.box((0, -.103, 1.17), (2.13, .13, 2.08), "DarkGlass"))),
        ("Rack", lambda a: shelf(a, 0, 0)),
        ("FilingCabinet", lambda a: cabinet(a, 0, 0)),
        ("CRT", lambda a: console_shell(a, 0, 0, 0)),
        ("Locker", lambda a: locker(a, 0, 0)),
        ("Camera", lambda a: cctv(a, 0, 0, .4)),
        ("Vent", lambda a: vent(a, 0, 0, .35)),
        ("Parcel", lambda a: parcel(a, 0, 0, 0)),
        ("WorkDesk", lambda a: desk(a, 0, 0, 0)),
        *((category, lambda a, key=category: equipment(a, key)) for category in ("Radio", "Flashlight", "Scanner")),
    )
    for i, (name, build) in enumerate(builders):
        ax = kit.segment(studio=False)
        build(ax)
        obj = ax.finish(group, "SM_Kit_" + name, frame(((i % 7 - 3) * 3.9, (i // 7 - .5) * 4.2, 0)))
        templates[name] = (obj, ax)
    return templates

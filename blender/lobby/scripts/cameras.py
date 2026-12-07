import bpy
from mathutils import Vector


SHOTS = (
    ("01_Exterior", (23.7, -54.6, 12.7), (0, -23.7, 3.50), 27, None),
    ("02_Overview", (78.5, -96, 117), (0, 0, 1.25), 41, None),
    ("03_FloorPlan", (0, -.001, 100), (0, 0, 0), 35, 83),
    ("04_Reception_Entrance", (-2.8, -23.7, 1.91), (3.7, -13.9, 2.6), 22, None),
    ("05_Reception_Desk", (3.9, -20.8, 2.02), (8.55, -16.29, 1.22), 28, None),
    ("06_Dispatch_Corridor", (.10, -8.8, 2.23), (0, 8.1, 2.97), 22, None),
    ("07_Four_Delivery_Bays", (12, -1, 42), (0, 17.0, .85), 30, 77),
    ("08_Bay01_Interior", (-27.5, 10.4, 1.92), (-24.7, 21.5, 1.83), 25, None),
    ("09_Van_Exterior", (-13.4, 13.3, 2.25), (-8.4, 18.23, 1.18), 34, None),
    ("10_Van_Interior", (9.01, 16.88, 1.54), (8.59, 19.22, 1.26), 16, None),
    ("11_Matchmaking_Terminal", (-13.80, 11.17, 1.85), (-13.45, 12.74, 1.19), 38, None),
    ("12_Employee_Supply", (-13.2, -8.96, 1.91), (-26.15, -5.89, 1.25), 24, None),
    ("13_Locker_Room", (-14.0, .32, 1.7), (-23.87, 4.66, 1.77), 26, None),
    ("14_Evidence_Archive", (12.83, -8.95, 1.85), (23.3, -4.57, 1.65), 26, None),
    ("15_Dispatch_Control", (14.08, .55, 1.95), (22.69, 4.66, 2.06), 23, None),
    ("16_Training_Booth", (-23.54, -21.97, 1.71), (-29.13, -15.02, 1.73), 22, None),
    ("17_Departure", (27.9, 29.0, 2.10), (25.2, 19.5, 1.56), 28, None),
    ("18_Asset_Library", (18, -25, 26), (0, 0, .6), 40, 33),
)


def create(group):
    cameras = {}
    for name, position, target, lens, ortho in SHOTS:
        data = bpy.data.cameras.new(name)
        data.lens = lens
        data.clip_start, data.clip_end = .05, 480
        if ortho:
            data.type, data.ortho_scale = "ORTHO", ortho
        obj = bpy.data.objects.new(name, data)
        obj.location = position
        obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()
        group.objects.link(obj)
        cameras[name] = obj
    return cameras

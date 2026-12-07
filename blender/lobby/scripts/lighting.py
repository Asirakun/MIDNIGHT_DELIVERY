import math

import bpy

from lobby_config import BAY_AISLE_Y, BAY_CENTERS


PRESETS = {
    "Normal Lobby": (1., .70, 1.),
    "Departure Sequence": (.92, .58, 1.6),
    "Emergency Lighting": (.31, .49, 2.3),
    "Promotional Cinematic": (1.18, .88, 1.02),
}


def lighting(kit, scene, group, fixture_group):
    world = bpy.data.worlds.new("Terminal Night Air")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes.get("Background").inputs["Color"].default_value = (.075, .094, .137, 1)
    world.node_tree.nodes.get("Background").inputs["Strength"].default_value = .36
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = .72

    moon = bpy.data.lights.new("LGT_TerminalMoon", "SUN")
    moon.energy = .78
    moon.color = (.68, .79, 1)
    moon.angle = .28
    obj = bpy.data.objects.new(moon.name, moon)
    obj.rotation_euler = (math.radians(29), math.radians(-24), math.radians(-35))
    group.objects.link(obj)

    warm, neutral, cool = (1, .77, .54), (.95, .88, .76), (.72, .85, .93)
    ax = kit.segment()
    for x in (-16, -4, 8, 19, 29):
        for y in (-21.1, -14.2):
            if x > 24 and y < -20:
                energy = 365
            else:
                energy = 520
            ax.box((x, y, 5.93), (2.65, .52, .19), "Navy")
            ax.box((x, y, 5.82), (2.48, .36, .054), "Cream")
            kit.area(group, f"LGT_WarmReception_{x}_{y}", (x, y, 5.74), (x, y, 0), energy, warm, 2.45)
    for y in (-7.2, -1.36, 4.51, 7.6):
        for x in (-5.7, 5.7):
            ax.box((x, y, 5.83), (1.97, .338, .19), "WeatheredSteel")
            ax.box((x, y, 5.72), (1.86, .22, .053), "Cream")
            kit.area(group, f"LGT_WarmDispatch_{x}_{y}", (x, y, 5.67), (x, y, 0), 430, warm, 2.1)
    for i, x in enumerate((-25.2, -15, 0, 15, 25.2), 1):
        ax.box((x, BAY_AISLE_Y, 5.38), (2.56, .54, .21), "WeatheredSteel")
        ax.box((x, BAY_AISLE_Y, 5.25), (2.38, .40, .052), "Cream")
        kit.area(group, f"LGT_BayApproach_{i}", (x, BAY_AISLE_Y, 5.18),
                 (x, BAY_AISLE_Y + .8, .15), 690, neutral, 2.5)
    for index, x in enumerate(BAY_CENTERS, 1):
        for y in (12.84, 19.51, 23.39):
            for offset in (-4.3, 3.35):
                px = x + offset
                ax.box((px, y, 5.87), (2.33, .39, .20), "WeatheredSteel")
                ax.box((px, y, 5.748), (2.12, .245, .058), "Cream")
                kit.area(group, f"LGT_WarmBay{index}_{offset}_{y}", (px, y, 5.67), (px, y, 0), 490, warm, 2.3)
        kit.area(group, f"LGT_Bay{index}_Warning", (x - 3.83, 24.45, 4.67), (x, 22.5, 0), 36, (1, .43, .26), .23)
        ax.box((x - 1.35, 17.15, 4.60), (1.36, .26, .17), "WeatheredSteel")
        ax.box((x - 1.35, 17.15, 4.499), (1.19, .17, .048), "Cream")
        kit.area(group, f"LGT_BayCabin_{index}", (x - 1.35, 17.15, 4.43),
                 (x, 18.21, 1.07), 530, neutral, 1.55)
    for key, xs, y, color, power in (
        ("Supply", (-29, -23.3, -17.9), -6.7, neutral, 420),
        ("Locker", (-29, -22.2, -15.7), 2.15, cool, 310),
        ("Archive", (16.4, 22.5, 28.8), -6.25, warm, 202),
        ("Control", (16.4, 22.5, 28.8), 2.7, cool, 303),
        ("Training", (-28.0, -24.8), -18.6, warm, 350),
    ):
        for x in xs:
            ax.box((x, y, 4.8), (2.03, .33, .145), "WeatheredSteel")
            ax.box((x, y, 4.714), (1.85, .24, .052), "Cream")
            kit.area(group, f"LGT_Room_{key}_{x}", (x, y, 4.65), (x, y, 0), power, color, 1.88)
    for x in (-9.2, 0, 9.2):
        kit.area(group, f"LGT_ExteriorEntrance_{x}", (x, -29.3, 3.63), (x, -33.2, .02), 590, warm, 1.87)
    for x in (-24.7, 24.7):
        kit.area(group, f"LGT_ExteriorFacade_{x}", (x, -34, 7.6), (x, -24.8, 3.13), 1500, cool, 5.4)
    kit.area(group, "LGT_ReceptionMarquee", (0, -14.69, 5.86), (0, -10.97, 4.45), 420, neutral, 4.6)
    kit.area(group, "LGT_Desk_Registration", (8, -19.05, 4.86), (8.2, -16.30, 1.36), 345, warm, 3.37)
    kit.area(group, "LGT_LimitControl", (22.35, 1.8, 4.06), (22.0, 5.8, 2.63), 211, neutral, 2.53)
    ax.finish(fixture_group, "SM_Ceiling_PracticalFixtures")
    for lamp in group.objects:
        if lamp.type == "LIGHT":
            lamp["nominal_energy"] = lamp.data.energy

    scene.view_layers[0].use_pass_mist = True
    world.mist_settings.start, world.mist_settings.depth = 6, 75
    scene.use_nodes = True
    nodes, links = scene.node_tree.nodes, scene.node_tree.links
    nodes.clear()
    render = nodes.new("CompositorNodeRLayers")
    fog = nodes.new("CompositorNodeMath")
    fog.name = "Terminal Haze"
    fog.operation = "MULTIPLY"
    fog.inputs[1].default_value = .23
    mix = nodes.new("CompositorNodeMixRGB")
    mix.inputs[2].default_value = (.045, .059, .067, 1)
    out = nodes.new("CompositorNodeComposite")
    links.new(render.outputs["Mist"], fog.inputs[0])
    links.new(fog.outputs[0], mix.inputs[0])
    links.new(render.outputs["Image"], mix.inputs[1])
    links.new(mix.outputs[0], out.inputs["Image"])
    set_preset(scene, "Normal Lobby")


def set_preset(scene, preset):
    practical, moon, alert = PRESETS[preset]
    for obj in scene.objects:
        if obj.type == "LIGHT" and "nominal_energy" in obj:
            scale = moon if "Moon" in obj.name else (alert if "Warning" in obj.name else practical)
            obj.data.energy = obj["nominal_energy"] * scale

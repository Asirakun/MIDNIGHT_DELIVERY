from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CHAPTER = ROOT.parent
STUD = .28
WIDTH = 240 * STUD
DEPTH = 180 * STUD
HEIGHT = 8.15
SEED = 1998
BAY_CENTERS = (-25.2, -8.4, 8.4, 25.2)
BAY_GATE_Y = 10.65
BAY_GATE_WIDTHS = (7.4, 6.0, 6.0, 7.4)
BAY_AISLE_Y = 8.575
ROOM_FLOOR_INSET = .015
BAY_ACCENTS = ("Amber", "MutedCyan", "SafetyYellow", "EmergencyRed")
BAY_TITLES = ("STANDARD DISPATCH", "NIGHT OPERATIONS", "SPECIAL CARGO", "RESTRICTED DISPATCH")
ROOMS = {
    "Reception": (-21.5, 33.6, -25.2, -10.2),
    "Dispatch": (-10.5, 10.5, -10.2, BAY_GATE_Y),
    "Training": (-33.6, -21.5, -25.2, -10.2),
    "Supply": (-33.6, -10.5, -10.2, -2.2),
    "Locker": (-33.6, -10.5, -2.2, 6.5),
    "Archive": (10.5, 33.6, -10.2, -2.2),
    "Control": (10.5, 33.6, -2.2, 6.5),
}
PALETTE = {
    "Midnight": "101419", "Navy": "182630", "Concrete": "454C50",
    "WeatheredSteel": "68747A", "Amber": "FFB45B", "MutedCyan": "65BAC7",
    "EmergencyRed": "B83F3F", "SafetyYellow": "D6AB4D", "Cream": "D6C9AD",
    "Deck": "686663", "BlackTile": "373B3B", "Terrazzo": "857F70",
    "DarkGlass": "25373B", "CrtGlass": "536B67", "TransitWhite": "D4CCB9",
    "WetRoad": "42494A", "PineDark": "24382E", "Olive": "586052",
    "Wood": "77573E", "Canvas": "9D8A72", "Box": "A68154", "Brass": "7C5F38",
}

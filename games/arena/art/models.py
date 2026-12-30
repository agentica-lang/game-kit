"""The pieces of the game. After a change:

just model look arena
just model mesh arena robot dummy floor crate disc dash bolt
"""

import math

import bmesh
from kit import ball, box, group, rod, solid

# The size of `core/field.agc`, and of a patch of grass.
WIDE, DEEP, PATCH = 24, 14, 2
ACROSS = (0, math.pi / 2, 0)


def robot(step=0.0, aim=0.0):
    """Parts that turn on their joints. `step` opens the legs, and `aim` lifts the right arm."""
    body = group("body", at=(0, 0, 0.36))
    box("chest", "shell", body, (0, 0, 0.24), (0.36, 0.46, 0.36), 0.06)
    box("belly", "joint", body, (0, 0, 0.03), (0.24, 0.32, 0.12), 0)
    box("plate", "plate", body, (0.17, 0, 0.25), (0.06, 0.28, 0.2), 0.02)
    box("pack", "joint", body, (-0.21, 0, 0.27), (0.12, 0.3, 0.24))
    box("vent", "hot", body, (-0.27, 0, 0.27), (0.04, 0.16, 0.08), 0)

    head = group("head", body, (0, 0, 0.42))
    rod("neck", "joint", head, (0, 0, 0.02), 0.08, 0.1, sides=8)
    box("skull", "plate", head, (0, 0, 0.19), (0.36, 0.42, 0.28), 0.07)
    box("visor", "face", head, (0.16, 0, 0.19), (0.08, 0.34, 0.16), 0.02)
    for side in (-1, 1):
        box("eye", "glow", head, (0.2, side * 0.08, 0.2), (0.02, 0.07, 0.08), 0)
        rod("ear", "hot", head, (0, side * 0.22, 0.19), 0.07, 0.06, sides=8, turn=(math.pi / 2, 0, 0))
    rod("mast", "joint", head, (-0.08, 0, 0.38), 0.015, 0.14, sides=6)
    ball("tip", "hot", head, (-0.08, 0, 0.47), 0.045)

    for name, side in (("arm_left", 1), ("arm_right", -1)):
        arm = group(name, body, (0, side * 0.29, 0.34))
        box("shoulder", "plate", arm, (0, side * 0.03, 0), (0.18, 0.16, 0.18), 0.05)
        box("forearm", "joint", arm, (0, side * 0.03, -0.14), (0.09, 0.09, 0.16), 0)
        if side == 1:
            box("fist", "shell", arm, (0, 0.03, -0.27), (0.15, 0.14, 0.14), 0.04)
        else:
            # The power comes out of here: the arm points down at rest.
            rod("cannon", "shell", arm, (0, -0.03, -0.27), 0.1, 0.2, sides=8)
            rod("muzzle", "hot", arm, (0, -0.03, -0.38), 0.075, 0.06, sides=8)
            arm.rotation_euler = (0, -aim, 0)

    for name, side in (("leg_left", 1), ("leg_right", -1)):
        leg = group(name, body, (0, side * 0.12, 0))
        box("shin", "joint", leg, (0, 0, -0.13), (0.11, 0.1, 0.26), 0)
        box("foot", "shell", leg, (0.04, 0, -0.3), (0.26, 0.17, 0.12), 0.04)
        leg.rotation_euler = (0, -side * step, 0)


def dummy(lean=0.0):
    """Straw on a post. The body leans on its foot."""
    base = group("base")
    for turn in (math.pi / 4, -math.pi / 4):
        box("beam", "wood", base, (0, 0, 0.05), (0.62, 0.12, 0.1), 0.02, (0, 0, turn))
    body = group("body", base, (0, 0, 0.1))
    rod("post", "wood", body, (0, 0, 0.15), 0.06, 0.34, sides=6)
    rod("sack", "straw", body, (0, 0, 0.5), 0.2, 0.5, 0.26, bevel=0.05)
    rod("belt", "rope", body, (0, 0, 0.36), 0.23, 0.06)
    box("bar", "wood", body, (0, 0, 0.62), (0.09, 0.96, 0.09), 0.02)
    for side in (-1, 1):
        rod("hand", "straw", body, (0, side * 0.44, 0.62), 0.09, 0.16, sides=8, turn=(math.pi / 2, 0, 0))
    ball("head", "straw", body, (0, 0, 0.93), 0.21)
    rod("knot", "rope", body, (0, 0, 0.76), 0.15, 0.06)
    # A target on the front.
    for skin, radius, far in (("red", 0.17, 0.245), ("white", 0.115, 0.26), ("red", 0.06, 0.275)):
        rod("ring", skin, body, (far, 0, 0.5), radius, 0.04, sides=12, turn=ACROSS)
    body.rotation_euler = (0, -lean, 0)


def floor():
    """One slab with its grass in two greens, and a low wall around it."""
    root = group("ground")
    shape = bmesh.new()
    xs = [x - WIDE / 2 for x in range(0, WIDE + 1, PATCH)]
    ys = [y - DEEP / 2 for y in range(0, DEEP + 1, PATCH)]
    top = [[shape.verts.new((x, y, 0)) for y in ys] for x in xs]
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            patch = shape.faces.new((top[i][j], top[i + 1][j], top[i + 1][j + 1], top[i][j + 1]))
            patch.material_index = (i + j) % 2
    rim = [row[0] for row in top] + top[-1][1:] + [row[-1] for row in top[-2::-1]] + top[0][-2:0:-1]
    low = [shape.verts.new((v.co.x, v.co.y, -0.5)) for v in rim]
    for i in range(len(rim)):
        side = shape.faces.new((rim[i - 1], low[i - 1], low[i], rim[i]))
        side.material_index = 2
    shape.faces.new(low).material_index = 2
    solid("grass", shape, ["grass", "mown", "earth"], root, (0, 0, 0))
    for side in (-1, 1):
        box("wall", "stone", root, (0, side * (DEEP / 2 + 0.25), 0), (WIDE + 1, 0.5, 0.9), 0.06)
        box("wall", "stone", root, (side * (WIDE / 2 + 0.25), 0, 0), (0.5, DEEP + 1, 0.88), 0.06)


def crate():
    root = group("crate")
    box("planks", "crate", root, (0, 0, 0.45), (0.94, 0.94, 0.86), 0.02)
    box("lid", "crate", root, (0, 0, 0.86), (0.76, 0.76, 0.1), 0)
    for z in (0.06, 0.84):
        box("frame", "frame", root, (0, 0, z), (1, 1, 0.12), 0.02)
    for x in (-1, 1):
        for y in (-1, 1):
            box("post", "frame", root, (x * 0.44, y * 0.44, 0.45), (0.11, 0.11, 0.84), 0)


def flat(name, sides, wide, long):
    """White, for the game to tint: it lies on the ground."""
    made = rod(name, "white", group(name), (0, 0, 0), 0.5, 0.01, sides=sides)
    made.scale = (long, wide, 1)


def bolt():
    ball("core", "white", group("bolt"), (0, 0, 0), 0.5)


MODELS = {
    "robot": robot,
    "stride": lambda: robot(0.6, 1.5),
    "dummy": dummy,
    "floor": floor,
    "crate": crate,
    "disc": lambda: flat("disc", 20, 1, 1),
    "dash": lambda: flat("dash", 4, 0.4, 0.7),
    "bolt": bolt,
}

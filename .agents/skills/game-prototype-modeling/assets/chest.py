"""A chest: the example to copy for a new model file. It faces +x; 1 is one unit of the game.

just model look .agents/skills/game-prototype-modeling/assets/chest.py
"""

import math

import bmesh
import bpy

# Color and roughness: flat paint, which also goes to a 3D game.
PAINT = {
    "wood": (0x9A6030, 0.8),
    "iron": (0x5A6374, 0.5),
    "gold": (0xF2C240, 0.4),
    "inside": (0x2A1A10, 1.0),
}


def linear(channel):
    """Blender keeps a color as light, not as the number of the screen."""
    return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4


def paint(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    rgb, rough = PAINT[name]
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    inputs = made.node_tree.nodes["Principled BSDF"].inputs
    color = [(rgb >> shift & 255) / 255 for shift in (16, 8, 0)]
    inputs["Base Color"].default_value = (*map(linear, color), 1)
    inputs["Roughness"].default_value = rough
    return made


def place(name, data, parent, at, turn=(0, 0, 0)):
    made = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(made)
    made.parent, made.location, made.rotation_euler = parent, at, turn
    return made


def group(name, parent=None, at=(0, 0, 0), turn=(0, 0, 0)):
    """What moves as one. Its origin is the joint: `at` is where it turns."""
    return place(name, None, parent, at, turn)


def part(name, skin, parent, shape, at, bevel=0.012):
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces[:])
    mesh = bpy.data.meshes.new(name)
    shape.to_mesh(mesh)
    shape.free()
    mesh.materials.append(paint(skin))
    made = place(name, mesh, parent, at)
    if bevel:
        edge = made.modifiers.new("bevel", "BEVEL")
        edge.width, edge.segments = bevel, 1
    return made


def box(name, skin, parent, at, size, bevel=0.012):
    shape = bmesh.new()
    bmesh.ops.create_cube(shape, size=1)
    bmesh.ops.scale(shape, vec=size, verts=shape.verts)
    return part(name, skin, parent, shape, at, bevel)


def vault(name, skin, parent, at, wide, radius):
    """Half a barrel that lies along y."""
    shape = bmesh.new()
    arc = [(math.cos(a) * radius, math.sin(a) * radius * 0.8) for a in (math.pi * i / 10 for i in range(11))]
    left, right = ([shape.verts.new((x, side * wide / 2, z)) for x, z in arc] for side in (-1, 1))
    for i in range(len(arc)):
        shape.faces.new((left[i - 1], left[i], right[i], right[i - 1]))
    shape.faces.new(left)
    shape.faces.new(right)
    return part(name, skin, parent, shape, at)


def chest(opened=0.0):
    """A model is a function of its pose: `opened` goes from 0 to 1."""
    deep, wide, high = 0.44, 0.66, 0.26
    root = group("chest")
    box("body", "wood", root, (0, 0, high / 2), (deep, wide, high))
    box("hollow", "inside", root, (0, 0, high), (deep - 0.08, wide - 0.08, 0.04))
    lid = group("lid", root, (-deep / 2, 0, high), (0, -1.6 * opened, 0))
    # It is a little wider than the body and goes into it, so no two faces share a plane.
    vault("cover", "wood", lid, (deep / 2, 0, -0.01), wide + 0.01, deep / 2 + 0.005)
    # With no hinge the open lid only touches the body, and its outline has a gap.
    box("hinge", "iron", root, (-deep / 2, 0, high), (0.05, wide * 0.8, 0.05), bevel=0)
    # A band goes into the wood and comes out of it: parts overlap, and never only touch.
    for y in (-0.22, 0.22):
        box("band", "iron", root, (0, y, high / 2 + 0.01), (deep + 0.03, 0.07, high))
        vault("band", "iron", lid, (deep / 2, y, -0.02), 0.07, deep / 2 + 0.02)
    box("lock", "gold", lid, (deep + 0.01, 0, 0.01), (0.05, 0.12, 0.13), bevel=0)
    return root


# What `just model` can see: a name, and a function that takes nothing.
MODELS = {
    "chest": chest,
    "open": lambda: chest(1.0),
}

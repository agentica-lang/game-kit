"""Flat paint, groups and simple solids. A model faces +x, and 1 is one unit of the game."""

import bmesh
import bpy

PAINT = {
    "white": 0xFFFFFF,
    "shell": 0x2F9BE8,
    "plate": 0xE9EEF5,
    "joint": 0x39435C,
    "face": 0x1B2238,
    "glow": 0x7CF5FF,
    "hot": 0xFF9A2E,
    "wood": 0x9A6238,
    "straw": 0xE8BE62,
    "rope": 0x8A5A2C,
    "red": 0xE0443E,
    "grass": 0x7CC05A,
    "mown": 0x8ACB64,
    "earth": 0x7A5A3E,
    "stone": 0x9AA0B4,
    "crate": 0xC98A4B,
    "frame": 0x8E5A2E,
}


def linear(channel):
    return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4


def paint(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    inputs = made.node_tree.nodes["Principled BSDF"].inputs
    color = [(PAINT[name] >> shift & 255) / 255 for shift in (16, 8, 0)]
    inputs["Base Color"].default_value = (*map(linear, color), 1)
    inputs["Roughness"].default_value = 1
    return made


def place(name, data, parent, at, turn=(0, 0, 0)):
    made = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(made)
    made.parent, made.location, made.rotation_euler = parent, at, turn
    return made


def group(name, parent=None, at=(0, 0, 0)):
    """What moves as one. Its origin is the joint: `at` is where it turns."""
    return place(name, None, parent, at)


def solid(name, shape, skins, parent, at, turn=(0, 0, 0), bevel=0.0):
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces[:])
    mesh = bpy.data.meshes.new(name)
    shape.to_mesh(mesh)
    shape.free()
    for skin in skins:
        mesh.materials.append(paint(skin))
    made = place(name, mesh, parent, at, turn)
    if bevel:
        edge = made.modifiers.new("bevel", "BEVEL")
        edge.width, edge.segments = bevel, 1
    return made


def box(name, skin, parent, at, size, bevel=0.03, turn=(0, 0, 0)):
    shape = bmesh.new()
    bmesh.ops.create_cube(shape, size=1)
    bmesh.ops.scale(shape, vec=size, verts=shape.verts)
    return solid(name, shape, [skin], parent, at, turn, bevel)


def rod(name, skin, parent, at, radius, long, top=None, sides=10, turn=(0, 0, 0), bevel=0.0):
    """A cylinder that stands up, or a cone with another radius at its top."""
    shape = bmesh.new()
    top = radius if top is None else top
    bmesh.ops.create_cone(shape, cap_ends=True, segments=sides, radius1=radius, radius2=top, depth=long)
    return solid(name, shape, [skin], parent, at, turn, bevel)


def prism(name, skin, parent, outline, thick, at, turn=(0, 0, 0), bevel=0.0):
    """A flat outline of (x, y) points, that goes up by `thick`: a leaf, a blade, a sign."""
    shape = bmesh.new()
    low, high = ([shape.verts.new((x, y, z)) for x, y in outline] for z in (0, thick))
    for i in range(len(outline)):
        shape.faces.new((low[i - 1], low[i], high[i], high[i - 1]))
    shape.faces.new(low)
    shape.faces.new(high)
    return solid(name, shape, [skin], parent, at, turn, bevel)


def ball(name, skin, parent, at, radius):
    shape = bmesh.new()
    bmesh.ops.create_icosphere(shape, subdivisions=2, radius=radius)
    # Smooth: its corners share their vertices, a sixth of them.
    for face in shape.faces:
        face.smooth = True
    return solid(name, shape, [skin], parent, at)

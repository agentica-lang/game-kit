"""Pieces with one shape, for paint_test.agc: flat paint, a color for each corner, and one with that color missing."""

import bpy


def block(linked, layered):
    top = bpy.data.objects.new("top", None)
    mesh = bpy.data.meshes.new("block")
    mesh.from_pydata([(0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1)], [], [(0, 2, 1), (0, 1, 3), (0, 3, 2), (1, 2, 3)])
    skin = bpy.data.materials.new("skin")
    skin.use_nodes = True
    shader = skin.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (1, 0.5, 0, 1)
    mesh.materials.append(skin)
    # A slot that no face uses is not in the way.
    mesh.materials.append(None)
    if linked:
        color = skin.node_tree.nodes.new("ShaderNodeVertexColor")
        color.layer_name = "paint"
        skin.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
    if layered:
        layer = mesh.color_attributes.new("paint", "BYTE_COLOR", "CORNER")
        for k, corner in enumerate(layer.data):
            corner.color_srgb = (1, 0, 0, 1) if k < 3 else (0, 0, 1, 1)
    thing = bpy.data.objects.new("block", mesh)
    thing.parent = top
    for one in (top, thing):
        bpy.context.scene.collection.objects.link(one)


MODELS = {"flat": lambda: block(False, False), "corners": lambda: block(True, True), "bare": lambda: block(True, False)}

"""What `just model` does inside Blender. tools/model/model.agc starts it.

It takes one JSON request as its argument and writes one JSON reply. Words for
people, the judgement and the exit codes are of the caller.
"""

import base64
import itertools
import json
import math
import re
import runpy
import struct
import sys
import tempfile
from collections.abc import Callable, Iterable, Iterator
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector

CELL = 224
# A larger piece is seen smaller: a sheet of two rows of these takes 1 GB.
LARGEST = 1024
GRASS = np.array([0x6F, 0xA8, 0x4B]) / 255
WALL = np.full(3, 0.75)
SIDES = ((1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0.001, 0, 1), (0.001, 0, -1))
# From here, x forward and z up, to `Scene` of agentica-micro, z forward and y up.
# Both are right-handed: the axes only change places, and no face turns over.
TO_SCENE = np.array(((0, 1, 0), (0, 0, 1), (1, 0, 0)))
VERTEX = np.dtype([("at", "<f4", 3), ("normal", "<f4", 3), ("color", "u1", 4)])


class RefusedError(Exception):
    """A piece that cannot be done as it is. The caller shows the reason."""


def studio() -> None:
    """An empty scene with a light that goes with the camera, so no side is dark."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 16
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("World")
    scene.world.color = (0.45, 0.48, 0.52)
    lens = bpy.data.cameras.new("Camera")
    lens.type = "ORTHO"
    scene.camera = bpy.data.objects.new("Camera", lens)
    light = bpy.data.lights.new("Sun", "SUN")
    light.energy = 3.2
    sun = bpy.data.objects.new("Sun", light)
    sun.parent = scene.camera
    sun.rotation_euler = Vector((0.45, -0.6, -0.7)).to_track_quat("-Z", "Y").to_euler()
    for thing in (scene.camera, sun):
        scene.collection.objects.link(thing)


def build(make: Callable[[], object]) -> None:
    studio()
    make()
    bpy.context.view_layer.update()
    if not solids():
        raise RefusedError("its function made nothing")


def solids() -> list[bpy.types.Object]:
    return [o for o in bpy.context.scene.objects if o.type in ("MESH", "CURVE")]


def meshes() -> Iterator[tuple[bpy.types.Object, bpy.types.Mesh]]:
    """Each part as it is drawn, with its modifiers."""
    deps = bpy.context.evaluated_depsgraph_get()
    for thing in solids():
        seen = thing.evaluated_get(deps)
        yield thing, seen.to_mesh()
        seen.to_mesh_clear()


def triangles() -> int:
    total = 0
    for _, mesh in meshes():
        mesh.calc_loop_triangles()
        total += len(mesh.loop_triangles)
    return total


def bounds() -> tuple[Vector, Vector]:
    lows, highs = [], []
    for thing, mesh in meshes():
        points = np.empty(len(mesh.vertices) * 3)
        mesh.vertices.foreach_get("co", points)
        place = np.array(thing.matrix_world)
        points = points.reshape(-1, 3) @ place[:3, :3].T + place[:3, 3]
        lows.append(points.min(axis=0))
        highs.append(points.max(axis=0))
    return Vector(np.min(lows, axis=0)), Vector(np.max(highs, axis=0))


def islands(shape: bmesh.types.BMesh) -> Iterator[list[bmesh.types.BMFace]]:
    """The faces of each piece of a mesh that is joined by its edges."""
    left = set(shape.faces)
    while left:
        island = [left.pop()]
        for face in island:
            near = {other for edge in face.edges for other in edge.link_faces} & left
            left -= near
            island += near
        yield island


def volume(island: list[bmesh.types.BMFace]) -> float:
    """Below zero when the faces look in."""
    total = 0.0
    for face in island:
        first, *rest = (v.co for v in face.verts)
        total += sum(first.dot(a.cross(b)) for a, b in itertools.pairwise(rest))
    return total


def faults() -> list[dict[str, object]]:
    """What is wrong in each mesh. A CURVE is made by Blender and is not looked at."""
    deps = bpy.context.evaluated_depsgraph_get()
    found = []
    for thing in solids():
        if thing.type != "MESH":
            continue
        shape = bmesh.new()
        shape.from_object(thing, deps)
        wrong = {
            "open_edges": sum(not e.is_manifold for e in shape.edges),
            "turned_faces": sum(e.is_manifold and not e.is_contiguous for e in shape.edges),
            "loose_points": sum(not v.link_faces for v in shape.verts),
            "inside_out": sum(volume(island) < 0 for island in islands(shape)),
            "mirrored": int(thing.matrix_world.determinant() < 0),
        }
        shape.free()
        if any(wrong.values()):
            skin = thing.active_material.name if thing.active_material else ""
            at = [round(c, 2) for c in thing.matrix_world.translation]
            wrong = {kind: count for kind, count in wrong.items() if count}
            found.append({"part": thing.name, "skin": skin, "at": at, "wrong": wrong})
    return found


def snap(way: Iterable[float], span: float, size: int) -> np.ndarray:
    """What a camera at `way` from the middle of the piece sees."""
    scene, way = bpy.context.scene, Vector(way).normalized()
    low, high = bounds()
    scene.camera.data.ortho_scale = span
    scene.camera.rotation_euler = (-way).to_track_quat("-Z", "Y").to_euler()
    # Outside of the piece, also of a landscape.
    away = 20 + (high - low).length / 2
    scene.camera.location, scene.camera.data.clip_end = (low + high) / 2 + way * away, away * 2
    scene.render.resolution_x = scene.render.resolution_y = size
    with tempfile.TemporaryDirectory() as folder:
        scene.render.filepath = f"{folder}/view.png"
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath)
        cell = np.array(image.pixels[:]).reshape(size, size, 4)
        bpy.data.images.remove(image)
    return cell


def over(cell: np.ndarray, ground: np.ndarray) -> np.ndarray:
    return cell[..., :3] * cell[..., 3:] + ground * (1 - cell[..., 3:])


def views(camera: dict) -> np.ndarray:
    """A row: as in the game, its outline, its greys, and front, both sides, back, top and bottom."""
    low, high = bounds()
    long = (high - low).length
    size = min(max(CELL, math.ceil(long * camera["pixels"])), LARGEST)
    game = snap(camera["way"], max(size / camera["pixels"], long), size)
    outline = np.repeat(game[..., 3:] < 0.5, 3, axis=2)
    grey = np.repeat(over(game, GRASS) @ [[0.2126], [0.7152], [0.0722]], 3, axis=2)
    sides = [over(snap(way, max(high - low) * 1.15, size), WALL) for way in SIDES]
    return np.concatenate([over(game, GRASS), outline, grey, *sides], 1)


def save(path: str, rows: list[np.ndarray]) -> str:
    wide = max(row.shape[1] for row in rows)
    rows = [np.pad(row, ((0, 0), (0, wide - row.shape[1]), (0, 0)), constant_values=1) for row in rows]
    # Blender counts the lines of an image from the bottom.
    sheet = np.concatenate(rows[::-1], 0)
    sheet = np.concatenate([sheet, np.ones_like(sheet[..., :1])], 2)
    image = bpy.data.images.new("sheet", sheet.shape[1], sheet.shape[0])
    image.pixels.foreach_set(sheet.astype(np.float32).ravel())
    image.filepath_raw, image.file_format = str(Path(path).resolve()), "PNG"
    image.save()
    return path


def look(name: str, make: Callable[[], object], out: str, camera: dict) -> dict[str, object]:
    build(make)
    low, high = bounds()
    return {
        "name": name,
        "parts": len(solids()),
        "triangles": triangles(),
        "size": [round(side, 2) for side in high - low],
        "faults": faults(),
        "sheet": save(f"{out}{name}.png", [views(camera)]),
    }


def group_of(thing: bpy.types.Object) -> bpy.types.Object | None:
    """The nearest group over a part or over another group."""
    over = thing.parent
    while over and over.type != "EMPTY":
        over = over.parent
    return over


def depth(group: bpy.types.Object) -> int:
    over = group_of(group)
    return depth(over) + 1 if over else 0


def paint_of(material: bpy.types.Material) -> bpy.types.Node | None:
    """The Principled of flat paint: a color and a roughness, and all else as it is born. The color may be that of
    each corner, from a Color Attribute."""
    if not material.use_nodes or material.animation_data or material.node_tree.animation_data:
        return None
    end = material.node_tree.get_output_node("EEVEE")
    links = [link for socket in end.inputs for link in socket.links] if end else []
    if [(link.to_socket.name, link.from_node.type) for link in links] != [("Surface", "BSDF_PRINCIPLED")]:
        return None
    shader = links[0].from_node
    born = material.node_tree.nodes.new(shader.bl_idname)
    values = [[np.array(getattr(i, "default_value", 0)) for i in node.inputs] for node in (shader, born)]
    changed = {i.name for i, one, other in zip(shader.inputs, *values, strict=True) if not np.array_equal(one, other)}
    material.node_tree.nodes.remove(born)
    linked = {i.name for i in shader.inputs if i.is_linked} - ({"Base Color"} if attribute_of(shader) else set())
    if shader.mute or linked or changed - {"Base Color", "Roughness"}:
        return None
    return shader if shader.inputs["Base Color"].default_value[3] == 1 else None


def attribute_of(shader: bpy.types.Node) -> str | None:
    """The name of the colors of the corners, when they and nothing else are its color."""
    links = shader.inputs["Base Color"].links
    if not links or links[0].from_node.type != "VERTEX_COLOR" or links[0].from_socket.name != "Color":
        return None
    return links[0].from_node.layer_name


def corner_colors(mesh: bpy.types.Mesh, name: str) -> list[tuple[int, ...]]:
    layer = mesh.color_attributes[name]
    colors = np.empty(len(layer.data) * 4, np.float32)
    layer.data.foreach_get("color_srgb", colors)
    # `Scene` has no clear colors.
    return [(*color, 255) for color in np.round(colors.reshape(-1, 4)[:, :3].clip(0, 1) * 255).astype(int).tolist()]


def color_of(shader: bpy.types.Node) -> list[int]:
    """The bytes of its color on a screen: Blender keeps it linear."""
    linear = shader.inputs["Base Color"].default_value[:3]
    screen = [c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055 for c in linear]
    return [round(min(max(c, 0), 1) * 255) for c in screen] + [255]


def losses(groups: list[bpy.types.Object], paints: dict[str, list[int] | str]) -> Iterator[str]:
    """What the format of `Scene` cannot hold, by the name of the part."""
    scene = bpy.context.scene
    made = set(scene.objects) - {scene.camera, *scene.camera.children}
    if others := [f"{thing.name} is a {thing.type}, not a mesh" for thing in made if thing.type not in ("MESH", "EMPTY")]:
        yield from others
        return
    for thing in made:
        if thing.animation_data or (thing.data and thing.data.animation_data):
            yield f"{thing.name} has keys or drivers"
        if thing.hide_render or not thing.visible_get():
            yield f"{thing.name} is hidden"
    for one in bpy.context.evaluated_depsgraph_get().object_instances:
        if one.is_instance:
            yield f"{one.parent.name} makes copies that are not in its mesh"
    for thing, mesh in meshes():
        if not group_of(thing):
            yield f"{thing.name} is in no group"
        for slot in {face.material_index for face in mesh.polygons}:
            skin = mesh.materials[slot] if slot < len(mesh.materials) else None
            if not skin or skin.name not in paints:
                yield f"{thing.name}: {skin.name if skin else 'no material'} is not flat paint"
            elif isinstance(name := paints[skin.name], str):
                layer = mesh.color_attributes.get(name)
                if not layer or layer.domain != "CORNER":
                    yield f"{thing.name} has no color for each corner named {name}"
    if len(roots := [g.name for g in groups if not group_of(g)]) != 1:
        yield f"it needs one group over all, and has {len(roots)}: {', '.join(roots)}"
    full = {group_of(thing) for thing in solids()}
    for group in groups:
        if group not in full:
            yield f"the group {group.name} has no shape of its own"
        if not re.fullmatch("[a-z][a-z0-9_]*", group.name):
            yield f"the group {group.name} needs another name: small letters, and used once"
        if not np.allclose(np.array(group.matrix_world)[:3, :3], np.eye(3), atol=1e-6):
            yield f"the group {group.name} is turned or scaled: export the pose at rest"


def packed(group: bpy.types.Object, paints: dict[str, list[int] | str]) -> bytes:
    """All that moves with a group, as one mesh around its joint, in the format of `Scene.mesh`."""
    corners = []
    for thing, mesh in meshes():
        if group_of(thing) != group:
            continue
        mesh.calc_loop_triangles()
        place = np.array(group.matrix_world.inverted() @ thing.matrix_world)
        turn = np.linalg.inv(place[:3, :3]).T
        used = {mesh.materials[face.material_index].name for face in mesh.loop_triangles}
        colors = {look: corner_colors(mesh, look) for skin in used if isinstance(look := paints[skin], str)}
        for face in mesh.loop_triangles:
            look = paints[mesh.materials[face.material_index].name]
            for loop in face.loops:
                color = colors[look][loop] if isinstance(look, str) else tuple(look)
                at = place[:3, :3] @ mesh.vertices[mesh.loops[loop].vertex_index].co + place[:3, 3]
                normal = turn @ mesh.corner_normals[loop].vector
                normal /= np.linalg.norm(normal)
                # Rounded, so that corners that are the same become one vertex.
                numbers = (np.round(TO_SCENE @ v, 5) + 0.0 for v in (at, normal))
                corners.append((*map(tuple, numbers), color))
    points = {corner: i for i, corner in enumerate(dict.fromkeys(corners))}
    indexes = [points[corner] for corner in corners]
    if len(points) > 65536:
        raise RefusedError(f"the group {group.name} has {len(points)} vertices, more than 65,536")
    vertices = np.array(list(points), VERTEX)
    return struct.pack("<II", len(points), len(indexes)) + vertices.tobytes() + np.array(indexes, "<u2").tobytes()


def opened(parts: list[dict]) -> None:
    """Build the piece again from what goes to the game and nothing else."""
    studio()
    skin = bpy.data.materials.new("skin")
    skin.use_nodes, skin.use_backface_culling = True, True
    shader = skin.node_tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 1
    color = skin.node_tree.nodes.new("ShaderNodeVertexColor")
    color.layer_name = "color"
    skin.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
    made = []
    for part in parts:
        raw = base64.b64decode(part["data"])
        count, corners = struct.unpack_from("<II", raw)
        vertices = np.frombuffer(raw, VERTEX, count, 8)
        faces = np.frombuffer(raw, "<u2", corners, 8 + vertices.nbytes).reshape(-1, 3)
        mesh = bpy.data.meshes.new(part["name"])
        mesh.from_pydata((vertices["at"] @ TO_SCENE).tolist(), [], faces.tolist())
        mesh.materials.append(skin)
        colors = mesh.color_attributes.new("color", "BYTE_COLOR", "POINT")
        colors.data.foreach_set("color_srgb", (vertices["color"] / 255).ravel())
        mesh.normals_split_custom_set_from_vertices((vertices["normal"] @ TO_SCENE).tolist())
        thing = bpy.data.objects.new(part["name"], mesh)
        thing.location = part["at"] @ TO_SCENE
        thing.parent = made[part["parent"]] if part["parent"] >= 0 else None
        bpy.context.scene.collection.objects.link(thing)
        made.append(thing)
    bpy.context.view_layer.update()


def mesh(name: str, make: Callable[[], object], out: str, camera: dict) -> dict[str, object]:
    """A piece for `Scene`, part by part, and how many pixels of its picture are not the same."""
    build(make)
    if wrong := faults():
        raise RefusedError(f"{wrong[0]['part']} has faults: see `just model look`")
    groups = [o for o in bpy.context.scene.objects if o.type == "EMPTY"]
    shaders = {skin.name: shader for skin in bpy.data.materials if (shader := paint_of(skin))}
    paints = {name: attribute_of(shader) or color_of(shader) for name, shader in shaders.items()}
    if lost := sorted(set(losses(groups, paints))):
        raise RefusedError("; ".join(lost))
    # Each one after the one that it is joined to.
    groups.sort(key=depth)
    parts = []
    for group in groups:
        over = group_of(group)
        at = group.matrix_world.translation - (over.matrix_world.translation if over else Vector())
        parts.append({
            "name": group.name,
            "parent": groups.index(over) if over else -1,
            "at": np.round(TO_SCENE @ at, 5).tolist(),
            "data": base64.b64encode(packed(group, paints)).decode(),
        })
    # `Scene` has no roughness, so the two pictures have none.
    for shader in shaders.values():
        shader.inputs["Roughness"].default_value = 1
    before = views(camera)
    opened(parts)
    after = views(camera)
    sheet = save(f"{out}{name}-mesh.png", [before, after])
    same = before.shape == after.shape
    off = int((np.abs(before - after).max(axis=2) > 0.1).sum()) if same else before.shape[0] * before.shape[1]
    return {"name": name, "parts": parts, "off": off, "sheet": sheet}


def images(script: str, name: str) -> list[str]:
    """Run a script of a game: the images that it wrote in a folder of the game."""
    folder = Path(script).parent.parent / name

    def written() -> dict[Path, int]:
        return {path: path.stat().st_mtime_ns for path in sorted(folder.rglob("*.png"))}

    before = written()
    try:
        runpy.run_path(script, run_name="__main__")
    except SystemExit as end:
        if end.code not in (None, 0):
            raise
    return [str(path) for path, time in written().items() if before.get(path) != time]


def answer(request: dict) -> dict[str, object]:
    verb, source, wanted, out = (request[key] for key in ("verb", "source", "pieces", "out"))
    if verb in ("atlas", "icon"):
        return {"written": images(source, "assets" if verb == "atlas" else "icon")}
    sys.path.insert(0, str(Path(source).resolve().parent))
    pieces = runpy.run_path(source).get("MODELS", {})
    reply = {"pieces": list(pieces)}
    if verb == "list" or not set(wanted) <= set(pieces):
        return reply
    for name in wanted or pieces:
        try:
            if verb == "look":
                reply.setdefault("looks", []).append(look(name, pieces[name], out, request["camera"]))
            else:
                reply.setdefault("meshes", []).append(mesh(name, pieces[name], out, request["camera"]))
        except RefusedError as error:
            return {**reply, "refused": f"{name}: {error}"}
    return reply


if __name__ == "__main__":
    sys.dont_write_bytecode = True
    request = json.loads(sys.argv[-1])
    Path(request["reply"]).write_text(json.dumps(answer(request)), encoding="utf-8")

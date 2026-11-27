"""Create an animated, reference-art-based Phoenix pet in Blender 5.x.

The reference artwork is a flattened transparent PNG, so this builds a small
2.5D mesh puppet from that exact illustration, adds subtle wing/body motion,
and renders a transparent idle loop for the Flutter companion card.
"""

import math
import os

import bpy
from mathutils import Vector


ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(ROOT, "assets", "animations", "phoenix_pet_prototype")
SOURCE_IMAGE = os.path.join(ROOT, "assets", "images", "brand", "mascot", "phoenix_idle.png")
os.makedirs(OUT_DIR, exist_ok=True)
BLEND_PATH = os.path.join(OUT_DIR, "phoenix_pet.blend")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights, bpy.data.images):
    for datablock in list(datablocks):
        if datablock.users == 0 and datablock.name != "Render Result":
            datablocks.remove(datablock)

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x = 320
scene.render.resolution_y = 342
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.fps = 24
scene.frame_start = 1
scene.frame_end = 72
scene.render.filepath = os.path.join(OUT_DIR, "idle_")
scene.view_settings.view_transform = "Standard"

# Use the actual transparent Prep404 hero artwork. This retains its feather
# shapes, 404 jacket, compass, colors, line work, and painterly shading exactly.
image = bpy.data.images.load(SOURCE_IMAGE, check_existing=True)
image.pack()
width, height = image.size
plane_height = 4.45
plane_width = plane_height * width / height
columns = 120
rows = round(columns * height / width)

vertices = []
faces = []
uvs = []
for row in range(rows + 1):
    v = row / rows
    for column in range(columns + 1):
        u = column / columns
        vertices.append(((u - 0.5) * plane_width, 0.0, (v - 0.5) * plane_height))
        uvs.append((u, v))
for row in range(rows):
    for column in range(columns):
        a = row * (columns + 1) + column
        b = a + 1
        d = (row + 1) * (columns + 1) + column
        c = d + 1
        faces.append((a, b, c, d))

mesh = bpy.data.meshes.new("Phoenix illustrated mesh")
mesh.from_pydata(vertices, [], faces)
mesh.update()
uv_layer = mesh.uv_layers.new(name="UVMap")
for polygon in mesh.polygons:
    polygon.use_smooth = True
    for loop_index in polygon.loop_indices:
        vertex_index = mesh.loops[loop_index].vertex_index
        uv_layer.data[loop_index].uv = uvs[vertex_index]

phoenix = bpy.data.objects.new("Prep404 Phoenix | reference art puppet", mesh)
bpy.context.collection.objects.link(phoenix)

# Preserve the source PNG's colors and transparent edge without studio-light
# shading changing its illustration.
mat = bpy.data.materials.new("Prep404 Phoenix | artwork surface")
mat.use_nodes = True
nodes = mat.node_tree.nodes
nodes.clear()
texture = nodes.new("ShaderNodeTexImage")
texture.image = image
texture.interpolation = "Linear"
emission = nodes.new("ShaderNodeEmission")
transparent = nodes.new("ShaderNodeBsdfTransparent")
mix = nodes.new("ShaderNodeMixShader")
output = nodes.new("ShaderNodeOutputMaterial")
mat.node_tree.links.new(texture.outputs["Color"], emission.inputs["Color"])
mat.node_tree.links.new(texture.outputs["Alpha"], mix.inputs[0])
mat.node_tree.links.new(transparent.outputs["BSDF"], mix.inputs[1])
mat.node_tree.links.new(emission.outputs["Emission"], mix.inputs[2])
mat.node_tree.links.new(mix.outputs["Shader"], output.inputs["Surface"])
mesh.materials.append(mat)


def point_in_polygon(x, y, polygon):
    inside = False
    previous = polygon[-1]
    for current in polygon:
        x1, y1 = current
        x2, y2 = previous
        if (y1 > y) != (y2 > y):
            crossing_x = (x2 - x1) * (y - y1) / (y2 - y1) + x1
            if x < crossing_x:
                inside = not inside
        previous = current
    return inside


def distance_to_segment(px, py, a, b):
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    length_sq = dx * dx + dy * dy
    if length_sq == 0:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / length_sq))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def wing_weight(px, py, polygon, pivot):
    if not point_in_polygon(px, py, polygon):
        return 0.0
    edge_distance = min(
        distance_to_segment(px, py, polygon[i], polygon[(i + 1) % len(polygon)])
        for i in range(len(polygon))
    )
    fade = max(0.0, min(1.0, edge_distance / 20.0))
    pivot_fade = max(0.0, min(1.0, math.hypot(px - pivot[0], py - pivot[1]) / 55.0))
    return fade * pivot_fade


# The original PNG has no separate limb layers. These restrained deformations
# animate the wing feathers without replacing or repainting the reference art.
left_wing = [
    (0.38, 0.63), (0.30, 0.59), (0.20, 0.62), (0.10, 0.70),
    (0.18, 0.75), (0.28, 0.76), (0.35, 0.73),
]
right_wing = [
    (0.64, 0.62), (0.72, 0.58), (0.84, 0.62), (0.96, 0.70),
    (0.90, 0.76), (0.78, 0.76), (0.68, 0.72),
]
left_wing = [(x * width, y * height) for x, y in left_wing]
right_wing = [(x * width, y * height) for x, y in right_wing]
left_pivot = (0.38 * width, 0.71 * height)
right_pivot = (0.65 * width, 0.70 * height)

basis = phoenix.shape_key_add(name="Basis")
wing_up = phoenix.shape_key_add(name="Wing lift")
wing_down = phoenix.shape_key_add(name="Wing settle")


def rotate_pixel_point(px, py, pivot, angle, weight):
    x = (px - width / 2) / width * plane_width
    z = (height / 2 - py) / height * plane_height
    pivot_x = (pivot[0] - width / 2) / width * plane_width
    pivot_z = (height / 2 - pivot[1]) / height * plane_height
    dx, dz = x - pivot_x, z - pivot_z
    c, s = math.cos(angle * weight), math.sin(angle * weight)
    moved_x = pivot_x + dx * c + dz * s
    moved_z = pivot_z - dx * s + dz * c
    return moved_x, moved_z


for index, (u, v) in enumerate(uvs):
    px, py = u * width, (1 - v) * height
    left_weight = wing_weight(px, py, left_wing, left_pivot)
    right_weight = wing_weight(px, py, right_wing, right_pivot)
    if left_weight:
        up_x, up_z = rotate_pixel_point(px, py, left_pivot, math.radians(7), left_weight)
        down_x, down_z = rotate_pixel_point(px, py, left_pivot, math.radians(-7), left_weight)
        wing_up.data[index].co.x = up_x
        wing_up.data[index].co.z = up_z
        wing_down.data[index].co.x = down_x
        wing_down.data[index].co.z = down_z
    if right_weight:
        up_x, up_z = rotate_pixel_point(px, py, right_pivot, math.radians(-7), right_weight)
        down_x, down_z = rotate_pixel_point(px, py, right_pivot, math.radians(7), right_weight)
        wing_up.data[index].co.x = up_x
        wing_up.data[index].co.z = up_z
        wing_down.data[index].co.x = down_x
        wing_down.data[index].co.z = down_z

for frame, up, down in [
    (1, 0.0, 0.0), (10, 1.0, 0.0), (18, 0.0, 0.0),
    (27, 0.0, 1.0), (36, 0.0, 0.0), (45, 1.0, 0.0),
    (54, 0.0, 0.0), (63, 0.0, 1.0), (72, 0.0, 0.0),
]:
    wing_up.value = up
    wing_up.keyframe_insert(data_path="value", frame=frame)
    wing_down.value = down
    wing_down.keyframe_insert(data_path="value", frame=frame)

# Full-character breathing float and a tiny 3D turn keep the pet alive at rest.
for frame, dz, angle in [
    (1, 0.0, -0.012), (18, 0.045, 0.012), (36, 0.0, -0.012),
    (54, 0.045, 0.012), (72, 0.0, -0.012),
]:
    phoenix.location.z = dz
    phoenix.keyframe_insert(data_path="location", frame=frame, index=2)
    phoenix.rotation_euler[1] = angle
    phoenix.keyframe_insert(data_path="rotation_euler", frame=frame, index=1)

bpy.ops.object.camera_add(location=(0, -9, 0))
camera = bpy.context.object
camera.name = "Phoenix pet camera"
camera.data.type = "ORTHO"
camera.data.ortho_scale = 5.0
camera.rotation_euler = (Vector((0, 0, 0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = camera
scene.world.color = (0.015, 0.018, 0.03)
scene.frame_set(1)

bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
bpy.ops.render.render(animation=True)

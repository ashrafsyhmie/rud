"""
Builds `art/blender/rud_character.blend` and exports `game/assets/models/rud_character.glb`.

Coordinate convention inside Blender:
  - RUD stands on Z = 0, facing -Y (Numpad 1 Front Orthographic view).
  - RUD's right side (bigger googly eye, sword hand) is -X (viewer's left in Front View).
  - Organized into 3 collections:
      1. `RUD_Export`       -> Exported to `game/assets/models/rud_character.glb`
      2. `Reference_Sheets` -> Turnaround & concept sheet Empty Images (non-exported)
      3. `Studio_Setup`     -> Camera & 3-point lighting for F12 renders (non-exported)

Run headless to rebuild from scratch:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python art/blender/build_rud_blend.py
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
BLEND_OUT = os.path.join(SCRIPT_DIR, "rud_character.blend")
GLB_OUT = os.path.join(REPO_ROOT, "game", "assets", "models", "rud_character.glb")
PREVIEW_RENDER_OUT = os.path.join(SCRIPT_DIR, "rud_blender_preview.png")

REF_TURNAROUND = os.path.join(REPO_ROOT, "references", "characters", "RUD-turnaround-v1.png")
REF_SHEET = os.path.join(REPO_ROOT, "references", "characters", "Rud_ Small Brain, Big Adventure-1.png")

# Body constants (Z is up, -Y is front in Blender)
BODY_CENTER_Z = 0.62
BODY_RADII = Vector((0.44, 0.40, 0.46))  # X width, Y depth, Z height
BODY_EGG = 0.09  # pear/potato widening toward bottom


def srgb_to_linear(c: float) -> float:
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(hex_str: str, alpha: float = 1.0) -> tuple:
    h = hex_str.lstrip("#")
    r = srgb_to_linear(int(h[0:2], 16) / 255.0)
    g = srgb_to_linear(int(h[2:4], 16) / 255.0)
    b = srgb_to_linear(int(h[4:6], 16) / 255.0)
    return (r, g, b, alpha)


def make_mat(name: str, hex_color: str, roughness: float = 0.88, metallic: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = hex_rgba(hex_color)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    mat.diffuse_color = hex_rgba(hex_color)
    return mat


def body_front_y(x: float, z: float) -> float:
    """Returns the front (-Y) surface coordinate on the ideal potato body at (x, z)."""
    nz = max(-1.0, min(1.0, (z - BODY_CENTER_Z) / BODY_RADII.z))
    widen = 1.0 - BODY_EGG * nz
    rx = BODY_RADII.x * widen
    ry = BODY_RADII.y * widen
    inside = max(0.0, 1.0 - (x / rx) ** 2 - nz ** 2)
    return -ry * math.sqrt(inside)


def body_ring_radii(z: float) -> tuple:
    nz = max(-1.0, min(1.0, (z - BODY_CENTER_Z) / BODY_RADII.z))
    widen = 1.0 - BODY_EGG * nz
    shrink = math.sqrt(max(0.0, 1.0 - nz ** 2))
    return (BODY_RADII.x * widen * shrink, BODY_RADII.y * widen * shrink)


def link_only_to(obj: bpy.types.Object, col: bpy.types.Collection) -> None:
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)


def make_empty(name: str, col: bpy.types.Collection, parent: bpy.types.Object = None, loc=(0.0, 0.0, 0.0), rot_deg=(0.0, 0.0, 0.0)) -> bpy.types.Object:
    emp = bpy.data.objects.new(name, None)
    emp.empty_display_type = 'PLAIN_AXES'
    emp.empty_display_size = 0.08
    emp.location = Vector(loc)
    emp.rotation_euler = Euler([math.radians(a) for a in rot_deg], 'XYZ')
    if parent is not None:
        emp.parent = parent
    col.objects.link(emp)
    return emp


def create_mesh_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material, col: bpy.types.Collection, parent: bpy.types.Object = None, loc=(0.0, 0.0, 0.0), rot_deg=(0.0, 0.0, 0.0), flat_shade: bool = True) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = not flat_shade
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler([math.radians(a) for a in rot_deg], 'XYZ')
    if parent is not None:
        obj.parent = parent
    col.objects.link(obj)
    return obj


def build_faceted_ellipsoid_bm(radii: tuple, segs: int = 16, rings: int = 11, egg: float = 0.0, jitter: float = 0.0, seed: int = 7) -> bmesh.types.BMesh:
    rng = random.Random(seed)
    bm = bmesh.new()
    ring_verts = []

    bottom_pole = bm.verts.new((0.0, 0.0, -radii[2]))
    top_pole = bm.verts.new((0.0, 0.0, radii[2]))

    for r in range(1, rings):
        lat = -math.pi * 0.5 + math.pi * (r / rings)
        nz = math.sin(lat)
        ring_r = math.cos(lat)
        widen = 1.0 - egg * nz
        row = []
        for s in range(segs):
            ang = 2.0 * math.pi * (s / segs)
            vx = math.cos(ang) * ring_r * radii[0] * widen
            vy = math.sin(ang) * ring_r * radii[1] * widen
            vz = nz * radii[2]
            if jitter > 0.0:
                scale_j = 1.0 + rng.uniform(-jitter, jitter)
                vx *= scale_j
                vy *= scale_j
                vz *= (1.0 + rng.uniform(-jitter * 0.5, jitter * 0.5))
            row.append(bm.verts.new((vx, vy, vz)))
        ring_verts.append(row)

    # Bottom cap triangles
    first_row = ring_verts[0]
    for s in range(segs):
        s_next = (s + 1) % segs
        bm.faces.new((bottom_pole, first_row[s_next], first_row[s]))

    # Clean quad strips across the body!
    for r in range(len(ring_verts) - 1):
        r0 = ring_verts[r]
        r1 = ring_verts[r + 1]
        for s in range(segs):
            s_next = (s + 1) % segs
            bm.faces.new((r0[s], r0[s_next], r1[s_next], r1[s]))

    # Top cap triangles
    last_row = ring_verts[-1]
    for s in range(segs):
        s_next = (s + 1) % segs
        bm.faces.new((top_pole, last_row[s], last_row[s_next]))

    return bm


def build_sculpted_leaf_bm(length: float, half_width: float, arch: float) -> bmesh.types.BMesh:
    """Curved quad botanical leaf with central midrib crease; base at origin, grows up +Z."""
    bm = bmesh.new()
    # 5 stations from base (t=0) to pointed tip (t=1)
    profile = [
        (0.00, 0.14, 0.00),
        (0.25, 0.72, 0.35),
        (0.52, 1.00, 0.65),
        (0.78, 0.62, 0.88),
        (1.00, 0.00, 1.00),
    ]
    rows = []
    for t, w_ratio, arch_ratio in profile:
        z = t * length
        y_center = arch * (arch_ratio ** 1.5)
        if w_ratio <= 0.001:
            tip = bm.verts.new((0.0, y_center, z))
            rows.append([tip])
        else:
            w = half_width * w_ratio
            v_l = bm.verts.new((-w, y_center + 0.015 * w_ratio, z))
            v_mid_top = bm.verts.new((0.0, y_center - 0.016, z))
            v_mid_bot = bm.verts.new((0.0, y_center + 0.018, z))
            v_r = bm.verts.new((w, y_center + 0.015 * w_ratio, z))
            rows.append([v_l, v_mid_top, v_r, v_mid_bot])

    for i in range(len(rows) - 2):
        a = rows[i]
        b = rows[i + 1]
        # Front two quads + back two quads
        bm.faces.new((a[0], a[1], b[1], b[0]))
        bm.faces.new((a[1], a[2], b[2], b[1]))
        bm.faces.new((a[2], a[3], b[3], b[2]))
        bm.faces.new((a[3], a[0], b[0], b[3]))

    # Base cap + pointed tip triangles
    r0 = rows[0]
    bm.faces.new((r0[0], r0[3], r0[2], r0[1]))
    pen = rows[-2]
    tip = rows[-1][0]
    bm.faces.new((pen[0], pen[1], tip))
    bm.faces.new((pen[1], pen[2], tip))
    bm.faces.new((pen[2], pen[3], tip))
    bm.faces.new((pen[3], pen[0], tip))
    return bm


def build_smile_arc_bm(width: float = 0.22, dip: float = 0.038, radius: float = 0.012, steps: int = 9) -> bmesh.types.BMesh:
    bm = bmesh.new()
    rings = []
    sides = 6
    for i in range(steps):
        u = -1.0 + 2.0 * (i / (steps - 1))
        x = u * (width * 0.5)
        z = BODY_CENTER_Z - 0.055 + dip * (u * u)
        y = body_front_y(x, z) - 0.004
        ring = []
        for s in range(sides):
            ang = 2.0 * math.pi * (s / sides)
            # Cross-section in YZ plane
            dy = math.cos(ang) * radius
            dz = math.sin(ang) * radius
            ring.append(bm.verts.new((x, y + dy, z + dz)))
        rings.append(ring)

    for i in range(steps - 1):
        for s in range(sides):
            sn = (s + 1) % sides
            bm.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    return bm


def build_curved_cape_bm(top_w: float, bot_w: float, height: float, curve_depth: float) -> bmesh.types.BMesh:
    """Single-sheet curved quad cape grid (paired with a non-destructive Solidify modifier in Blender!)."""
    bm = bmesh.new()
    cols = 7
    rows_n = 5
    grid = []
    for r in range(rows_n):
        v = r / (rows_n - 1)
        w = top_w + (bot_w - top_w) * v
        z = -v * height
        flare_y = v * v * 0.05
        row = []
        for c in range(cols):
            u = -1.0 + 2.0 * (c / (cols - 1))
            x = u * (w * 0.5)
            # Wrap gently around the back of RUD's round potato shoulders
            wrap_y = -curve_depth * (1.0 - u * u) + flare_y
            row.append(bm.verts.new((x, wrap_y, z)))
        grid.append(row)

    for r in range(rows_n - 1):
        for c in range(cols - 1):
            bm.faces.new((grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]))
    return bm


def build_hollow_buckle_bm(outer_w: float = 0.135, outer_h: float = 0.115, bar: float = 0.024, depth: float = 0.032) -> bmesh.types.BMesh:
    """Framed rectangular belt buckle with hollow center."""
    bm = bmesh.new()
    ow, oh = outer_w * 0.5, outer_h * 0.5
    iw, ih = ow - bar, oh - bar

    def quad_ring(y_val: float):
        outer = [(-ow, y_val, -oh), (ow, y_val, -oh), (ow, y_val, oh), (-ow, y_val, oh)]
        inner = [(-iw, y_val, -ih), (iw, y_val, -ih), (iw, y_val, ih), (-iw, y_val, ih)]
        return [bm.verts.new(p) for p in outer], [bm.verts.new(p) for p in inner]

    fo, fi = quad_ring(-depth * 0.5)
    bo, bi = quad_ring(depth * 0.5)

    for i in range(4):
        inext = (i + 1) % 4
        # Front frame face
        bm.faces.new((fo[i], fo[inext], fi[inext], fi[i]))
        # Back frame face
        bm.faces.new((bo[inext], bo[i], bi[i], bi[inext]))
        # Outer rim
        bm.faces.new((fo[inext], fo[i], bo[i], bo[inext]))
        # Inner hole rim
        bm.faces.new((fi[i], fi[inext], bi[inext], bi[i]))
    return bm


def build_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0

    # Collections
    col_export = bpy.data.collections.new("RUD_Export")
    col_refs = bpy.data.collections.new("Reference_Sheets")
    col_studio = bpy.data.collections.new("Studio_Setup")
    scene.collection.children.link(col_export)
    scene.collection.children.link(col_refs)
    scene.collection.children.link(col_studio)
    col_refs.hide_render = True

    # Materials (exact palette from docs/ART_DIRECTION.md & references/characters/)
    m_skin = make_mat("M_Rud_Skin", "#D6B17A", 0.86)
    m_boots = make_mat("M_Rud_Boots", "#6B4A2F", 0.88)
    m_leaf_light = make_mat("M_Rud_Leaf_Light", "#7BC043", 0.80)
    m_leaf_dark = make_mat("M_Rud_Leaf_Dark", "#4E8E33", 0.82)
    m_eye = make_mat("M_Rud_Eye_White", "#F5F5F5", 0.55)
    m_dark = make_mat("M_Rud_Dark", "#2B2B2B", 0.45)
    m_freckle = make_mat("M_Rud_Freckles", "#9C6B4A", 0.90)
    m_cape = make_mat("M_Rud_Cape_Red", "#C94A38", 0.85)
    m_cape_dark = make_mat("M_Rud_Cape_Shadow", "#A83828", 0.87)
    m_belt = make_mat("M_Rud_Belt", "#5B3E2B", 0.82)
    m_gold = make_mat("M_Rud_Gold_Buckle", "#E9B949", 0.42, metallic=0.25)

    # Hierarchy matching RudModel animation pivots:
    # Visual -> Upper -> {Body, EyeBig, EyeSmall, PupilBig, PupilSmall, Mouth, Tooth, Freckles,
    #                     ArmL, ArmR, Belt, Buckle, Scarf, ScarfTail, CapePivot/CapeLowerPivot, SproutPivot}
    #        -> LegL, LegR
    visual = make_empty("Visual", col_export)
    upper = make_empty("Upper", col_export, parent=visual)

    # 1. Faceted Egg-Potato Body
    body_bm = build_faceted_ellipsoid_bm((BODY_RADII.x, BODY_RADII.y, BODY_RADII.z), segs=16, rings=11, egg=BODY_EGG, jitter=0.018, seed=12)
    create_mesh_obj("Body", body_bm, m_skin, col_export, parent=upper, loc=(0.0, 0.0, BODY_CENTER_Z), flat_shade=True)

    # 2. Asymmetrical Googly Eyes (-X is RUD's right side = big eye in Front View!)
    big_x, big_z = -0.155, BODY_CENTER_Z + 0.125
    big_y = body_front_y(big_x, big_z) + 0.045
    eye_big = create_mesh_obj(
        "EyeBig",
        build_faceted_ellipsoid_bm((0.138, 0.105, 0.138), segs=14, rings=9),
        m_eye, col_export, parent=upper, loc=(big_x, big_y, big_z), flat_shade=True
    )

    small_x, small_z = 0.150, BODY_CENTER_Z + 0.085
    small_y = body_front_y(small_x, small_z) + 0.042
    eye_small = create_mesh_obj(
        "EyeSmall",
        build_faceted_ellipsoid_bm((0.105, 0.085, 0.105), segs=12, rings=8),
        m_eye, col_export, parent=upper, loc=(small_x, small_y, small_z), flat_shade=True
    )

    # Pupils slightly cross-eyed / goofy per turnaround sheet
    create_mesh_obj(
        "PupilBig",
        build_faceted_ellipsoid_bm((0.052, 0.032, 0.052), segs=10, rings=6),
        m_dark, col_export, parent=upper,
        loc=(big_x + 0.022, big_y - 0.095, big_z + 0.015), flat_shade=False
    )
    create_mesh_obj(
        "PupilSmall",
        build_faceted_ellipsoid_bm((0.042, 0.028, 0.042), segs=10, rings=6),
        m_dark, col_export, parent=upper,
        loc=(small_x - 0.018, small_y - 0.076, small_z + 0.010), flat_shade=False
    )

    # 3. Curved Smile + Beveled Buck Tooth
    create_mesh_obj("Mouth", build_smile_arc_bm(), m_dark, col_export, parent=upper, flat_shade=False)

    tooth_x, tooth_z = 0.032, BODY_CENTER_Z - 0.082
    tooth_bm = bmesh.new()
    bmesh.ops.create_cube(tooth_bm, size=1.0)
    bmesh.ops.scale(tooth_bm, vec=(0.052, 0.034, 0.064), verts=tooth_bm.verts)
    tooth_obj = create_mesh_obj(
        "Tooth", tooth_bm, m_eye, col_export, parent=upper,
        loc=(tooth_x, body_front_y(tooth_x, tooth_z) - 0.010, tooth_z), flat_shade=True
    )
    bev = tooth_obj.modifiers.new(name="Bevel", type='BEVEL')
    bev.width = 0.008
    bev.segments = 2

    # 4. Cheek Freckles (3 per cheek)
    freckles_root = make_empty("Freckles", col_export, parent=upper)
    freckle_coords = [
        (-0.27, BODY_CENTER_Z - 0.01), (-0.32, BODY_CENTER_Z - 0.045), (-0.26, BODY_CENTER_Z - 0.08),
        (0.26, BODY_CENTER_Z - 0.02), (0.31, BODY_CENTER_Z - 0.055), (0.25, BODY_CENTER_Z - 0.085),
    ]
    for idx, (fx, fz) in enumerate(freckle_coords):
        fy = body_front_y(fx, fz) + 0.004
        create_mesh_obj(
            f"Freckle_{idx}",
            build_faceted_ellipsoid_bm((0.019, 0.007, 0.017), segs=8, rings=5),
            m_freckle, col_export, parent=freckles_root, loc=(fx, fy, fz), flat_shade=True
        )

    # 5. Stubby Potato Arms (pivoted at shoulders, angled slightly outward from scarf)
    for side, name in [(-1.0, "ArmR"), (1.0, "ArmL")]:
        arm_piv = make_empty(
            name, col_export, parent=upper,
            loc=(side * 0.42, -0.01, BODY_CENTER_Z + 0.03),
            rot_deg=(0.0, side * 20.0, 0.0)
        )
        arm_bm = build_faceted_ellipsoid_bm((0.082, 0.082, 0.160), segs=10, rings=7, egg=-0.12, seed=21)
        create_mesh_obj(name + "Mesh", arm_bm, m_skin, col_export, parent=arm_piv, loc=(0.0, 0.0, -0.135), flat_shade=True)

    # 6. Leather Belt + Hollow Framed Gold Buckle
    belt_z = BODY_CENTER_Z - 0.33
    belt_rx, belt_ry = body_ring_radii(belt_z)
    bpy.ops.mesh.primitive_torus_add(
        major_segments=20, minor_segments=8,
        major_radius=belt_rx + 0.016, minor_radius=0.032,
        location=(0.0, 0.0, belt_z)
    )
    belt_obj = bpy.context.active_object
    belt_obj.name = "Belt"
    belt_obj.scale = (1.0, belt_ry / belt_rx, 1.05)
    belt_obj.data.materials.append(m_belt)
    for poly in belt_obj.data.polygons:
        poly.use_smooth = False
    belt_obj.parent = upper
    link_only_to(belt_obj, col_export)

    create_mesh_obj(
        "Buckle", build_hollow_buckle_bm(), m_gold, col_export, parent=upper,
        loc=(0.0, -belt_ry - 0.026, belt_z), flat_shade=True
    )

    # 7. Adventurer Red Scarf Collar, Side Tail & Curved Solidified Cape
    scarf_z = BODY_CENTER_Z - 0.17
    scarf_rx, scarf_ry = body_ring_radii(scarf_z)
    bpy.ops.mesh.primitive_torus_add(
        major_segments=20, minor_segments=8,
        major_radius=scarf_rx + 0.020, minor_radius=0.048,
        location=(0.0, 0.0, scarf_z)
    )
    scarf_obj = bpy.context.active_object
    scarf_obj.name = "Scarf"
    scarf_obj.scale = (1.0, scarf_ry / scarf_rx, 1.0)
    scarf_obj.rotation_euler = Euler((math.radians(8.0), 0.0, 0.0), 'XYZ')
    scarf_obj.data.materials.append(m_cape)
    for poly in scarf_obj.data.polygons:
        poly.use_smooth = False
    scarf_obj.parent = upper
    link_only_to(scarf_obj, col_export)

    tail_piv = make_empty(
        "ScarfTail", col_export, parent=upper,
        loc=(0.27, body_front_y(0.27, scarf_z - 0.02) - 0.035, scarf_z - 0.02),
        rot_deg=(0.0, -10.0, 0.0)
    )
    tail_bm = build_curved_cape_bm(0.11, 0.14, 0.26, -0.015)
    tail_obj = create_mesh_obj("ScarfTailMesh", tail_bm, m_cape_dark, col_export, parent=tail_piv, flat_shade=True)
    tail_sol = tail_obj.modifiers.new(name="Solidify", type='SOLIDIFY')
    tail_sol.thickness = 0.032
    tail_sol.offset = 0.0

    # Draped Curved Cape on +Y (back of RUD in Blender!) with live Solidify modifiers for easy vertex tweaking
    cape_piv = make_empty("CapePivot", col_export, parent=upper, loc=(0.0, scarf_ry + 0.03, scarf_z + 0.03), rot_deg=(12.0, 0.0, 0.0))
    cape_up_obj = create_mesh_obj(
        "CapeUpper", build_curved_cape_bm(0.66, 0.78, 0.24, 0.06),
        m_cape, col_export, parent=cape_piv, flat_shade=True
    )
    sol_up = cape_up_obj.modifiers.new(name="Solidify", type='SOLIDIFY')
    sol_up.thickness = 0.038
    sol_up.offset = 0.0

    cape_low_piv = make_empty("CapeLowerPivot", col_export, parent=cape_piv, loc=(0.0, 0.045, -0.235), rot_deg=(6.0, 0.0, 0.0))
    cape_low_obj = create_mesh_obj(
        "CapeLower", build_curved_cape_bm(0.78, 0.86, 0.20, 0.045),
        m_cape_dark, col_export, parent=cape_low_piv, flat_shade=True
    )
    sol_low = cape_low_obj.modifiers.new(name="Solidify", type='SOLIDIFY')
    sol_low.thickness = 0.034
    sol_low.offset = 0.0

    # 8. Signature Two-Leaf Sprout on Crown
    sprout_piv = make_empty("SproutPivot", col_export, parent=upper, loc=(0.0, 0.0, BODY_CENTER_Z + BODY_RADII.z - 0.03))
    create_mesh_obj(
        "Stem", build_faceted_ellipsoid_bm((0.035, 0.035, 0.055), segs=8, rings=5),
        m_leaf_dark, col_export, parent=sprout_piv, loc=(0.0, 0.0, 0.02), flat_shade=True
    )
    create_mesh_obj(
        "LeafLight", build_sculpted_leaf_bm(0.36, 0.13, 0.09),
        m_leaf_light, col_export, parent=sprout_piv,
        loc=(-0.02, 0.0, 0.02), rot_deg=(8.0, -52.0, -14.0), flat_shade=True
    )
    create_mesh_obj(
        "LeafDark", build_sculpted_leaf_bm(0.40, 0.14, 0.10),
        m_leaf_dark, col_export, parent=sprout_piv,
        loc=(0.02, 0.0, 0.02), rot_deg=(8.0, 56.0, 14.0), flat_shade=True
    )

    # 9. Sturdy Legs + Rounded Adventurer Boots (planted on Z = 0.0)
    for side, leg_name in [(-1.0, "LegR"), (1.0, "LegL")]:
        leg_piv = make_empty(leg_name, col_export, parent=visual, loc=(side * 0.17, 0.0, 0.20))
        ankle_bm = bmesh.new()
        bmesh.ops.create_cone(ankle_bm, cap_ends=True, cap_tris=False, segments=10, radius1=0.080, radius2=0.086, depth=0.14)
        create_mesh_obj("LegMesh", ankle_bm, m_boots, col_export, parent=leg_piv, loc=(0.0, 0.0, -0.07), flat_shade=True)

        boot_bm = build_faceted_ellipsoid_bm((0.145, 0.185, 0.085), segs=12, rings=6, seed=31)
        # Flatten bottom sole cleanly at local z = -0.065 so foot rests flush on Z = 0!
        for v in boot_bm.verts:
            if v.co.z < -0.055:
                v.co.z = -0.055
        create_mesh_obj("Boot", boot_bm, m_boots, col_export, parent=leg_piv, loc=(0.0, -0.04, -0.145), flat_shade=True)

    # 10. Reference Image Planes in `Reference_Sheets` collection for convenient Blender tweaking!
    for img_path, ref_name, loc, rot, size in [
        (REF_TURNAROUND, "Ref_Turnaround_Front", (0.0, 1.35, 0.72), (90.0, 0.0, 0.0), 2.8),
        (REF_SHEET, "Ref_Adventurer_Sheet", (2.15, 0.85, 0.85), (90.0, 0.0, -25.0), 2.6),
    ]:
        if os.path.exists(img_path):
            ref_empty = bpy.data.objects.new(ref_name, None)
            ref_empty.empty_display_type = 'IMAGE'
            ref_empty.empty_display_size = size
            ref_empty.data = bpy.data.images.load(img_path)
            ref_empty.use_empty_image_alpha = True
            ref_empty.color = (1.0, 1.0, 1.0, 0.75)
            ref_empty.location = Vector(loc)
            ref_empty.rotation_euler = Euler([math.radians(a) for a in rot], 'XYZ')
            col_refs.objects.link(ref_empty)

    # 11. Studio Lighting + Framed Three-Quarter Camera in `Studio_Setup`
    world = bpy.data.worlds.new("RUD_Studio_World")
    scene.world = world
    bg_node = world.node_tree.nodes.get("Background")
    if bg_node:
        bg_node.inputs[0].default_value = hex_rgba("#80B9D8")
        bg_node.inputs[1].default_value = 0.85

    key_data = bpy.data.lights.new("Sun_Key", type='SUN')
    key_data.energy = 3.2
    key_data.color = hex_rgba("#FFF6E3")[:3]
    key_obj = bpy.data.objects.new("Sun_Key", key_data)
    key_obj.rotation_euler = Euler([math.radians(a) for a in (52.0, 12.0, -34.0)], 'XYZ')
    col_studio.objects.link(key_obj)

    rim_data = bpy.data.lights.new("Sun_Rim", type='SUN')
    rim_data.energy = 1.4
    rim_data.color = hex_rgba("#D8EEFF")[:3]
    rim_obj = bpy.data.objects.new("Sun_Rim", rim_data)
    rim_obj.rotation_euler = Euler([math.radians(a) for a in (60.0, 0.0, 145.0)], 'XYZ')
    col_studio.objects.link(rim_obj)

    cam_data = bpy.data.cameras.new("Preview_Camera")
    cam_data.lens = 58.0
    cam_obj = bpy.data.objects.new("Preview_Camera", cam_data)
    cam_obj.location = Vector((-1.65, -2.55, 1.18))
    direction = Vector((0.0, 0.0, 0.68)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    col_studio.objects.link(cam_obj)
    scene.camera = cam_obj

    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 720
    scene.render.resolution_y = 720

    # Configure Blender 4.2+/5.x 1-click Collection Exporter on `RUD_Export` if available
    try:
        exp = col_export.exporters.new('IO_FH_gltf2')
        exp.export_properties.filepath = GLB_OUT
        exp.export_properties.export_format = 'GLB'
        exp.export_properties.export_yup = True
        exp.export_properties.export_apply = True
    except Exception as exc:
        print("Collection exporter note:", exc)

    # Save .blend with relative paths so it stays portable
    os.makedirs(os.path.dirname(BLEND_OUT), exist_ok=True)
    os.makedirs(os.path.dirname(GLB_OUT), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT, check_existing=False, relative_remap=True)
    print("Saved Blender file:", BLEND_OUT)

    # Export `RUD_Export` collection to `game/assets/models/rud_character.glb`
    bpy.ops.export_scene.gltf(
        filepath=GLB_OUT,
        export_format='GLB',
        collection="RUD_Export",
        export_yup=True,
        export_apply=True,
    )
    print("Exported GLB:", GLB_OUT)

    # Render preview image
    scene.render.filepath = PREVIEW_RENDER_OUT
    bpy.ops.render.render(write_still=True)
    print("Rendered Blender preview:", PREVIEW_RENDER_OUT)


if __name__ == "__main__":
    build_scene()

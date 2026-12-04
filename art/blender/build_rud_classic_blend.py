"""
Builds `art/blender/rud_classic.blend` and exports `game/assets/models/rud_classic.glb`,
faithfully modeled after `references/characters/Rud_ Small Brain, Big Adventure.png`
(the clean, costume-free studio mascot version for kids' games).

Key anatomical & art-direction features matched from the sheet:
  1. Uncluttered golden-tan faceted low-poly egg/potato body (Proportions: ~1.0h x 0.9w).
  2. Large, close-set asymmetrical eyes (nearly touching at the bridge!) with crisp dark
     pupils and subtle white catchlights.
  3. Recessed D-shaped happy open mouth (#361D16 cavity, #D66853 coral tongue from the
     sheet's 6-swatch palette, and single rounded white upper buck tooth).
  4. Dynamic expression brows (`BrowR`, `BrowL`) tucked inside the brow at rest and animated
     during attacks/jumps/hits in Godot.
  5. Curved stubby potato arms with cute thumb-bump mitten hands angled cleanly at ~24 deg.
  6. Signature plump faceted paddle leaves (`LeafLight`, `LeafDark`) with central ridge.
  7. Sturdy brown legs & beveled trapezoidal low-poly feet planted flush on Z = 0.0.

Run headless:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python art/blender/build_rud_classic_blend.py
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
BLEND_OUT = os.path.join(SCRIPT_DIR, "rud_classic.blend")
GLB_OUT = os.path.join(REPO_ROOT, "game", "assets", "models", "rud_classic.glb")
PREVIEW_OUT = os.path.join(SCRIPT_DIR, "rud_classic_preview.png")
REF_CLASSIC = os.path.join(REPO_ROOT, "references", "characters", "Rud_ Small Brain, Big Adventure.png")

# Proportions strictly matched to `Rud_ Small Brain, Big Adventure.png`:
# Total height (with leaves) ~ 1.24m; body sits from Z = 0.16 to Z = 1.04 (height 0.88m, width 0.84m).
BODY_CENTER_Z = 0.61
BODY_RADII = Vector((0.39, 0.37, 0.46))
BODY_EGG = 0.14  # iconic pear/egg taper: narrower crown, wider cozy lower belly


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


def make_mat(name: str, hex_color: str, roughness: float = 0.86, metallic: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = hex_rgba(hex_color)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    mat.diffuse_color = hex_rgba(hex_color)
    return mat


def body_front_y(x: float, z: float) -> float:
    nz = max(-1.0, min(1.0, (z - BODY_CENTER_Z) / BODY_RADII.z))
    widen = 1.0 - BODY_EGG * nz
    rx = BODY_RADII.x * widen
    ry = BODY_RADII.y * widen
    inside = max(0.0, 1.0 - (x / rx) ** 2 - nz ** 2)
    return -ry * math.sqrt(inside)


def make_empty(name: str, col: bpy.types.Collection, parent: bpy.types.Object = None, loc=(0.0, 0.0, 0.0), rot_deg=(0.0, 0.0, 0.0)) -> bpy.types.Object:
    emp = bpy.data.objects.new(name, None)
    emp.empty_display_type = 'PLAIN_AXES'
    emp.empty_display_size = 0.07
    emp.location = Vector(loc)
    emp.rotation_euler = Euler([math.radians(a) for a in rot_deg], 'XYZ')
    if parent is not None:
        emp.parent = parent
    col.objects.link(emp)
    return emp


def create_mesh_obj(
    name: str,
    bm: bmesh.types.BMesh,
    mats: list,
    col: bpy.types.Collection,
    parent: bpy.types.Object = None,
    loc=(0.0, 0.0, 0.0),
    rot_deg=(0.0, 0.0, 0.0),
    flat_shade: bool = True,
) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = not flat_shade
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    for m in mats:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler([math.radians(a) for a in rot_deg], 'XYZ')
    if parent is not None:
        obj.parent = parent
    col.objects.link(obj)
    return obj


def build_icosphere_potato_bm(radii: tuple, subdivisions: int = 3, egg: float = 0.11, jitter: float = 0.012, seed: int = 42) -> bmesh.types.BMesh:
    """
    Uses a subdivided icosphere deformed into a pear/potato silhouette!
    Look at `Rud_ Small Brain, Big Adventure.png` (`Body (low-poly)` callout):
    Its facets are crisp, isotropic triangulated/polygonal facets (icosphere style, no polar pinching!),
    giving that exact warm, tactile designer-toy low-poly surface!
    """
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=1.0)
    for v in bm.verts:
        nx, ny, nz = v.co.x, v.co.y, v.co.z
        widen = 1.0 - egg * nz
        # Slightly flatten very bottom so legs join cleanly
        if nz < -0.78:
            nz = -0.78 + (nz + 0.78) * 0.55
        j = 1.0 + rng.uniform(-jitter, jitter)
        # Keep the face zone (-Y front around eyes/mouth) extra smooth & clean for facial readability!
        if ny < -0.45 and -0.35 < nz < 0.55:
            j = 1.0 + rng.uniform(-jitter * 0.25, jitter * 0.25)
        v.co = Vector((nx * radii[0] * widen * j, ny * radii[1] * widen * j, nz * radii[2] * j))
    return bm


def build_eye_bm(rx: float, ry: float, rz: float, segs: int = 20, rings: int = 12) -> bmesh.types.BMesh:
    """Smooth, appealing kid-friendly eyeball (smooth-shaded in game so eyes look crisp & lively!)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * rx, v.co.y * ry, v.co.z * rz))
    return bm


def build_open_d_mouth_bm(half_w: float = 0.105, height: float = 0.090) -> bmesh.types.BMesh:
    """
    Builds the signature happy open 'D'-shaped mouth from `Rud_ Small Brain, Big Adventure.png`:
      material_index 0 -> dark warm mouth cavity (#361D16)
      material_index 1 -> cute rounded coral-pink tongue (#D66853) in lower half
    Conforms smoothly to the curved front (-Y) potato surface!
    """
    bm = bmesh.new()
    cols = 9
    rows = 6
    top_z = BODY_CENTER_Z - 0.042
    grid = []
    for r in range(rows):
        v = r / (rows - 1)  # 0 = upper smile lip, 1 = bottom of D-cup
        row_verts = []
        # Width narrows cleanly toward bottom of the 'D' smile
        row_scale = math.sqrt(max(0.06, 1.0 - (v ** 1.85) * 0.88))
        for c in range(cols):
            u = -1.0 + 2.0 * (c / (cols - 1))
            x = u * half_w * row_scale
            # Gentle upward smile curve at corners
            lip_curve = 0.018 * (u * u)
            z = top_z - v * height + lip_curve * (1.0 - v * 0.5)
            surf_y = body_front_y(x, z)
            # Slightly proud/flush at rim, slightly recessed inside cavity
            edge_dist = max(abs(u), v if v > 0.82 else 0.0)
            recess = 0.006 * (1.0 - edge_dist * 0.5)
            # Pull forward (-Y) by 0.009 so it never z-fights with faceted potato triangles
            y = surf_y - 0.011 + recess * 0.35
            row_verts.append(bm.verts.new((x, y, z)))
        grid.append(row_verts)

    for r in range(rows - 1):
        for c in range(cols - 1):
            f = bm.faces.new((grid[r][c], grid[r + 1][c], grid[r + 1][c + 1], grid[r][c + 1]))
            # Lower center region is the cute coral tongue (mat index 1)!
            u_mid = abs(-1.0 + 2.0 * ((c + 0.5) / (cols - 1)))
            if r >= 3 and u_mid < 0.68:
                f.material_index = 1
            else:
                f.material_index = 0
    return bm


def build_single_tooth_bm() -> bmesh.types.BMesh:
    """Clean rectangular chiclet buck tooth (paired with a live Bevel modifier in Blender)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(0.044, 0.024, 0.050), verts=bm.verts)
    return bm


def build_mitten_arm_bm(side: float) -> bmesh.types.BMesh:
    """
    Tapered stubby low-poly potato arm with a cute rounded hand + subtle inner thumb bump,
    hanging down from shoulder pivot at (0,0,0) to z = -0.29.
    """
    bm = bmesh.new()
    segs = 10
    # (z_offset, rx, ry, x_drift)
    stations = [
        (0.02, 0.058, 0.058, 0.00),
        (-0.05, 0.072, 0.070, side * 0.008),
        (-0.14, 0.080, 0.076, side * 0.016),
        (-0.22, 0.084, 0.078, side * 0.020),
        (-0.27, 0.064, 0.060, side * 0.018),
    ]
    rings = []
    top_cap = bm.verts.new((0.0, 0.0, 0.035))
    bot_cap = bm.verts.new((side * 0.016, 0.0, -0.295))

    for z_off, rx, ry, x_off in stations:
        ring = []
        for s in range(segs):
            ang = 2.0 * math.pi * (s / segs)
            px = math.cos(ang) * rx + x_off
            py = math.sin(ang) * ry
            # Cute subtle forward-inner thumb bump near wrist/hand
            if -0.23 < z_off < -0.13 and py < -0.03 and (px * side) < 0.02:
                py -= 0.018
                px -= side * 0.015
            ring.append(bm.verts.new((px, py, z_off)))
        rings.append(ring)

    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((top_cap, rings[0][s], rings[0][sn]))
    for r in range(len(rings) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[r][s], rings[r + 1][s], rings[r + 1][sn], rings[r][sn]))
    last = rings[-1]
    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((bot_cap, last[sn], last[s]))
    return bm


def build_signature_paddle_leaf_bm(length: float = 0.28, max_half_w: float = 0.125, arch: float = 0.075) -> bmesh.types.BMesh:
    """
    Matches the `Leaves (signature)` closeup on `Rud_ Small Brain, Big Adventure.png`:
    Plump, broad teardrop/paddle low-poly leaf with crisp central ridge facet and chunky thickness.
    """
    bm = bmesh.new()
    # Broad, friendly rounded-tip paddle leaf profile
    profile = [
        (0.00, 0.12, 0.00),
        (0.24, 0.58, 0.20),
        (0.54, 1.00, 0.50),
        (0.80, 0.78, 0.78),
        (1.00, 0.00, 1.00),
    ]
    rows = []
    for t, w_ratio, arch_t in profile:
        z = t * length
        y_c = arch * (arch_t ** 1.4)
        if w_ratio <= 0.001:
            rows.append([bm.verts.new((0.0, y_c, z))])
        else:
            w = max_half_w * w_ratio
            v_l = bm.verts.new((-w, y_c + 0.012 * w_ratio, z))
            v_top = bm.verts.new((0.0, y_c - 0.022 * w_ratio, z))  # crisp front midrib ridge
            v_r = bm.verts.new((w, y_c + 0.012 * w_ratio, z))
            v_bot = bm.verts.new((0.0, y_c + 0.028 * w_ratio, z))  # plump underside keel
            rows.append([v_l, v_top, v_r, v_bot])

    for i in range(len(rows) - 2):
        a, b = rows[i], rows[i + 1]
        bm.faces.new((a[0], a[1], b[1], b[0]))
        bm.faces.new((a[1], a[2], b[2], b[1]))
        bm.faces.new((a[2], a[3], b[3], b[2]))
        bm.faces.new((a[3], a[0], b[0], b[3]))

    r0 = rows[0]
    bm.faces.new((r0[0], r0[3], r0[2], r0[1]))
    pen, tip = rows[-2], rows[-1][0]
    for k in range(4):
        bm.faces.new((pen[k], pen[(k + 1) % 4], tip))
    return bm


def build_beveled_boot_bm() -> bmesh.types.BMesh:
    """
    Matches the chunky, flat-soled, slightly trapezoidal low-poly brown feet
    seen in the Turnaround (`Front / Three-quarter / Side / Back`).
    """
    bm = bmesh.new()
    segs = 10
    # Sole ring at z = 0.0, mid bevel at z = 0.045, ankle collar at z = 0.085
    sole = []
    mid = []
    top = []
    for s in range(segs):
        ang = 2.0 * math.pi * (s / segs)
        cx, cy = math.cos(ang), math.sin(ang)
        # Elongated forward (-Y) toe box, slightly wider at front
        toe_stretch = 1.25 if cy < 0 else 0.92
        w_stretch = 1.08 if cy < 0 else 0.92
        sole.append(bm.verts.new((cx * 0.130 * w_stretch, cy * 0.155 * toe_stretch - 0.025, 0.0)))
        mid.append(bm.verts.new((cx * 0.136 * w_stretch, cy * 0.162 * toe_stretch - 0.025, 0.042)))
        top.append(bm.verts.new((cx * 0.095, cy * 0.105 - 0.010, 0.088)))

    sole_center = bm.verts.new((0.0, -0.025, 0.0))
    top_center = bm.verts.new((0.0, -0.010, 0.088))

    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((sole_center, sole[sn], sole[s]))
        bm.faces.new((sole[s], sole[sn], mid[sn], mid[s]))
        bm.faces.new((mid[s], mid[sn], top[sn], top[s]))
        bm.faces.new((top_center, top[s], top[sn]))
    return bm


def build_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0

    col_export = bpy.data.collections.new("RUD_Classic_Export")
    col_refs = bpy.data.collections.new("Reference_Sheets")
    col_studio = bpy.data.collections.new("Studio_Setup")
    scene.collection.children.link(col_export)
    scene.collection.children.link(col_refs)
    scene.collection.children.link(col_studio)
    col_refs.hide_render = True

    # Exact 6-swatch palette from bottom-left of `Rud_ Small Brain, Big Adventure.png`!
    m_skin = make_mat("M_RudClassic_Body", "#E2A856", roughness=0.84)
    m_boots = make_mat("M_RudClassic_Feet", "#8A5A36", roughness=0.86)
    m_legs = make_mat("M_RudClassic_Legs", "#70472A", roughness=0.88)
    m_leaf_l = make_mat("M_RudClassic_LeafLight", "#73C03F", roughness=0.78)
    m_leaf_d = make_mat("M_RudClassic_LeafDark", "#549B2C", roughness=0.80)
    m_eye = make_mat("M_RudClassic_EyeWhite", "#F7F5F0", roughness=0.42)
    m_pupil = make_mat("M_RudClassic_Pupil", "#242222", roughness=0.28)
    m_shine = make_mat("M_RudClassic_EyeShine", "#FFFFFF", roughness=0.15)
    m_mouth_in = make_mat("M_RudClassic_MouthDark", "#381E16", roughness=0.90)
    m_tongue = make_mat("M_RudClassic_TongueCoral", "#D66853", roughness=0.75)
    m_freckle = make_mat("M_RudClassic_Freckle", "#9E6A40", roughness=0.88)

    # Same pivot names (`Visual`, `Upper`, `EyeBig`, `EyeSmall`, `PupilBig`, `PupilSmall`,
    # `ArmL`, `ArmR`, `LegL`, `LegR`, `SproutPivot`, plus `BrowR`, `BrowL`) so `RudModel`
    # drives both RUD versions seamlessly!
    visual = make_empty("Visual", col_export)
    upper = make_empty("Upper", col_export, parent=visual)

    # 1. Clean Faceted Low-Poly Potato Body (icosphere-based isotropic facets!)
    create_mesh_obj(
        "Body",
        build_icosphere_potato_bm((BODY_RADII.x, BODY_RADII.y, BODY_RADII.z), subdivisions=3, egg=BODY_EGG, jitter=0.011, seed=19),
        [m_skin], col_export, parent=upper, loc=(0.0, 0.0, BODY_CENTER_Z), flat_shade=True
    )

    # 2. Large, Close-Set Asymmetrical Eyes (nearly touching at the nose bridge!)
    # Big eye on RUD's right (-X in Blender Front View), slightly smaller eye on RUD's left (+X)
    big_x, big_z = -0.112, BODY_CENTER_Z + 0.115
    big_y = body_front_y(big_x, big_z) + 0.038
    create_mesh_obj(
        "EyeBig",
        build_eye_bm(0.128, 0.095, 0.132, segs=22, rings=14),
        [m_eye], col_export, parent=upper, loc=(big_x, big_y, big_z), flat_shade=False
    )

    small_x, small_z = 0.116, BODY_CENTER_Z + 0.102
    small_y = body_front_y(small_x, small_z) + 0.035
    create_mesh_obj(
        "EyeSmall",
        build_eye_bm(0.106, 0.082, 0.110, segs=20, rings=12),
        [m_eye], col_export, parent=upper, loc=(small_x, small_y, small_z), flat_shade=False
    )

    # Pupils + tiny white specular catchlights parented to each pupil!
    p_big = create_mesh_obj(
        "PupilBig",
        build_eye_bm(0.048, 0.026, 0.050, segs=14, rings=8),
        [m_pupil], col_export, parent=upper,
        loc=(big_x + 0.016, big_y - 0.084, big_z - 0.004), flat_shade=False
    )
    create_mesh_obj(
        "ShineBig",
        build_eye_bm(0.014, 0.010, 0.014, segs=10, rings=6),
        [m_shine], col_export, parent=p_big, loc=(-0.016, -0.020, 0.018), flat_shade=False
    )

    p_small = create_mesh_obj(
        "PupilSmall",
        build_eye_bm(0.041, 0.024, 0.043, segs=14, rings=8),
        [m_pupil], col_export, parent=upper,
        loc=(small_x - 0.014, small_y - 0.072, small_z - 0.003), flat_shade=False
    )
    create_mesh_obj(
        "ShineSmall",
        build_eye_bm(0.012, 0.009, 0.012, segs=10, rings=6),
        [m_shine], col_export, parent=p_small, loc=(-0.013, -0.018, 0.015), flat_shade=False
    )

    # Dynamic Expression Brows (tucked slightly inside head at rest; pop out on attack/hit!)
    for side, bname, bx, bz in [(-1.0, "BrowR", big_x, big_z + 0.115), (1.0, "BrowL", small_x, small_z + 0.098)]:
        brow_bm = bmesh.new()
        bmesh.ops.create_cube(brow_bm, size=1.0)
        bmesh.ops.scale(brow_bm, vec=(0.11, 0.035, 0.024), verts=brow_bm.verts)
        create_mesh_obj(
            bname, brow_bm, [m_pupil], col_export, parent=upper,
            loc=(bx, body_front_y(bx, bz) + 0.055, bz), flat_shade=True
        )

    # 3. Happy Open 'D' Mouth + Coral Tongue + Single Rounded Upper Buck Tooth
    create_mesh_obj(
        "Mouth",
        build_open_d_mouth_bm(half_w=0.102, height=0.086),
        [m_mouth_in, m_tongue], col_export, parent=upper, flat_shade=False
    )

    tooth_x, tooth_z = 0.008, BODY_CENTER_Z - 0.058
    tooth_obj = create_mesh_obj(
        "Tooth",
        build_single_tooth_bm(),
        [m_eye], col_export, parent=upper,
        loc=(tooth_x, body_front_y(tooth_x, tooth_z) - 0.012, tooth_z), flat_shade=True
    )
    tooth_bev = tooth_obj.modifiers.new(name="Bevel", type='BEVEL')
    tooth_bev.width = 0.008
    tooth_bev.segments = 2

    # 4. Subtle Cheek Freckles (3 per side, flush just outside & below the eyes)
    freckles_root = make_empty("Freckles", col_export, parent=upper)
    freckle_pts = [
        (-0.225, BODY_CENTER_Z + 0.012), (-0.262, BODY_CENTER_Z - 0.020), (-0.218, BODY_CENTER_Z - 0.050),
        (0.220, BODY_CENTER_Z + 0.008), (0.258, BODY_CENTER_Z - 0.024), (0.214, BODY_CENTER_Z - 0.054),
    ]
    for idx, (fx, fz) in enumerate(freckle_pts):
        fy = body_front_y(fx, fz) + 0.003
        yaw_deg = math.degrees(math.atan2(fx, -fy))
        create_mesh_obj(
            f"Freckle_{idx}",
            build_eye_bm(0.016, 0.005, 0.013, segs=8, rings=5),
            [m_freckle], col_export, parent=freckles_root,
            loc=(fx, fy, fz), rot_deg=(0.0, 0.0, -yaw_deg), flat_shade=False
        )

    # 5. Clean Tapered Mitten Arms (angled OUTWARD ~27 deg A-pose matching Turnaround Front view!)
    for side, arm_name in [(-1.0, "ArmR"), (1.0, "ArmL")]:
        arm_piv = make_empty(
            arm_name, col_export, parent=upper,
            loc=(side * 0.34, 0.0, BODY_CENTER_Z + 0.04),
            rot_deg=(0.0, -side * 27.0, 0.0)
        )
        create_mesh_obj(
            arm_name + "Mesh",
            build_mitten_arm_bm(side),
            [m_skin], col_export, parent=arm_piv, flat_shade=True
        )

    # 6. Signature Two-Leaf Sprout (`Leaves (signature)` closeup)
    sprout_piv = make_empty("SproutPivot", col_export, parent=upper, loc=(0.0, 0.0, BODY_CENTER_Z + BODY_RADII.z - 0.025))
    stem_bm = bmesh.new()
    bmesh.ops.create_cone(stem_bm, cap_ends=True, cap_tris=False, segments=8, radius1=0.030, radius2=0.020, depth=0.065)
    create_mesh_obj("Stem", stem_bm, [m_leaf_d], col_export, parent=sprout_piv, loc=(0.0, 0.0, 0.02), flat_shade=True)

    create_mesh_obj(
        "LeafLight",
        build_signature_paddle_leaf_bm(length=0.28, max_half_w=0.105, arch=0.065),
        [m_leaf_l], col_export, parent=sprout_piv,
        loc=(-0.022, 0.0, 0.035), rot_deg=(8.0, -52.0, -12.0), flat_shade=True
    )
    create_mesh_obj(
        "LeafDark",
        build_signature_paddle_leaf_bm(length=0.26, max_half_w=0.098, arch=0.060),
        [m_leaf_d], col_export, parent=sprout_piv,
        loc=(0.022, 0.0, 0.035), rot_deg=(8.0, 56.0, 12.0), flat_shade=True
    )

    # 7. Sturdy Legs & Beveled Trapezoidal Feet (planted cleanly on Z = 0.0)
    for side, leg_name in [(-1.0, "LegR"), (1.0, "LegL")]:
        leg_piv = make_empty(leg_name, col_export, parent=visual, loc=(side * 0.165, 0.0, 0.21))
        leg_bm = bmesh.new()
        bmesh.ops.create_cone(leg_bm, cap_ends=True, cap_tris=False, segments=10, radius1=0.056, radius2=0.062, depth=0.15)
        create_mesh_obj("LegMesh", leg_bm, [m_legs], col_export, parent=leg_piv, loc=(0.0, 0.0, -0.075), flat_shade=True)

        create_mesh_obj(
            "Boot",
            build_beveled_boot_bm(),
            [m_boots], col_export, parent=leg_piv,
            loc=(0.0, 0.0, -0.21), rot_deg=(0.0, 0.0, side * -5.0), flat_shade=True
        )

    # 8. Embedded Reference Sheet (`Rud_ Small Brain, Big Adventure.png`) in `Reference_Sheets`
    if os.path.exists(REF_CLASSIC):
        ref_empty = bpy.data.objects.new("Ref_Classic_Model_Sheet", None)
        ref_empty.empty_display_type = 'IMAGE'
        ref_empty.empty_display_size = 2.8
        ref_empty.data = bpy.data.images.load(REF_CLASSIC)
        ref_empty.use_empty_image_alpha = True
        ref_empty.color = (1.0, 1.0, 1.0, 0.80)
        ref_empty.location = Vector((0.0, 1.25, 0.72))
        ref_empty.rotation_euler = Euler((math.radians(90.0), 0.0, 0.0), 'XYZ')
        col_refs.objects.link(ref_empty)

    # 9. Studio Lighting & Camera in `Studio_Setup`
    world = bpy.data.worlds.new("RUD_Classic_World")
    scene.world = world
    bg_node = world.node_tree.nodes.get("Background")
    if bg_node:
        bg_node.inputs[0].default_value = hex_rgba("#383240")  # Dark slate matching model-sheet backdrop!
        bg_node.inputs[1].default_value = 0.90

    key_data = bpy.data.lights.new("Sun_Key", type='SUN')
    key_data.energy = 3.4
    key_data.color = hex_rgba("#FFF5E0")[:3]
    key_obj = bpy.data.objects.new("Sun_Key", key_data)
    key_obj.rotation_euler = Euler([math.radians(a) for a in (50.0, 10.0, -32.0)], 'XYZ')
    col_studio.objects.link(key_obj)

    fill_data = bpy.data.lights.new("Sun_Fill", type='SUN')
    fill_data.energy = 1.2
    fill_data.color = hex_rgba("#DCEBFF")[:3]
    fill_obj = bpy.data.objects.new("Sun_Fill", fill_data)
    fill_obj.rotation_euler = Euler([math.radians(a) for a in (65.0, 0.0, 42.0)], 'XYZ')
    col_studio.objects.link(fill_obj)

    rim_data = bpy.data.lights.new("Sun_Rim", type='SUN')
    rim_data.energy = 1.6
    rim_data.color = hex_rgba("#FFEAC8")[:3]
    rim_obj = bpy.data.objects.new("Sun_Rim", rim_data)
    rim_obj.rotation_euler = Euler([math.radians(a) for a in (55.0, 0.0, 150.0)], 'XYZ')
    col_studio.objects.link(rim_obj)

    cam_data = bpy.data.cameras.new("Preview_Camera")
    cam_data.lens = 65.0
    cam_obj = bpy.data.objects.new("Preview_Camera", cam_data)
    cam_obj.location = Vector((-1.15, -2.85, 0.92))
    direction = Vector((0.0, 0.0, 0.62)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    col_studio.objects.link(cam_obj)
    scene.camera = cam_obj

    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 768
    scene.render.resolution_y = 768

    # 1-Click Collection Exporter on `RUD_Classic_Export`
    try:
        exp = col_export.exporters.new('IO_FH_gltf2')
        exp.export_properties.filepath = GLB_OUT
        exp.export_properties.export_format = 'GLB'
        exp.export_properties.export_yup = True
        exp.export_properties.export_apply = True
    except Exception as exc:
        print("Exporter setup note:", exc)

    os.makedirs(os.path.dirname(BLEND_OUT), exist_ok=True)
    os.makedirs(os.path.dirname(GLB_OUT), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT, check_existing=False, relative_remap=True)
    print("Saved Classic Blender file:", BLEND_OUT)

    bpy.ops.export_scene.gltf(
        filepath=GLB_OUT,
        export_format='GLB',
        collection="RUD_Classic_Export",
        export_yup=True,
        export_apply=True,
    )
    print("Exported Classic GLB:", GLB_OUT)

    # Render a 2-angle check (Front & Three-Quarter) to inspect against the sheet!
    scene.render.filepath = PREVIEW_OUT
    bpy.ops.render.render(write_still=True)

    cam_obj.location = Vector((0.0, -3.05, 0.72))
    direction_f = Vector((0.0, 0.0, 0.63)) - cam_obj.location
    cam_obj.rotation_euler = direction_f.to_track_quat('-Z', 'Y').to_euler()
    front_out = os.path.join(SCRIPT_DIR, "rud_classic_front.png")
    scene.render.filepath = front_out
    bpy.ops.render.render(write_still=True)
    print("Rendered previews:", PREVIEW_OUT, front_out)


if __name__ == "__main__":
    build_scene()

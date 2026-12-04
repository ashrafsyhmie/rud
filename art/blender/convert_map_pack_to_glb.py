"""
Batch-converts the 31 low-poly map `.blend` files into normalized, Godot-ready `.glb` assets
under `game/assets/models/environment/`.

Fixes applied automatically:
  - Normalizes the 15 centimeter-authored props (max dimension > 25m and not Terrain/Mounting/Environment)
    by 0.01x so every asset uses consistent real-world meters.
  - Centers X/Y origin and snaps bottom (MinZ) cleanly to Z = 0.0 so props place flush on any floor.
  - Exports clean glTF 2.0 binary (`.glb`) with `+Y Up` and applied transforms.
"""

import glob
import os
import bpy
from mathutils import Vector, Matrix

SRC_DIR = r"C:\Users\Rudy\.gemini\antigravity\brain\4245e49f-201e-487f-a585-307824072337\scratch\map_pack_inspect\blend"
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
OUT_DIR = os.path.join(REPO_ROOT, "game", "assets", "models", "environment")

LARGE_TERRAIN_PREFIXES = ("Terrain_", "Mounting_", "Environment_")


def convert_all() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    blend_files = sorted(glob.glob(os.path.join(SRC_DIR, "*.blend")))
    converted = 0

    for fp in blend_files:
        base_name = os.path.splitext(os.path.basename(fp))[0]
        out_name = base_name.lower() + ".glb"
        out_path = os.path.join(OUT_DIR, out_name)

        bpy.ops.wm.open_mainfile(filepath=fp)

        # Many source .blend files were saved in EDIT mode! Must exit to OBJECT mode first
        # or Blender's active BMesh will overwrite `o.data.vertices` during glTF export.
        for obj in list(bpy.data.objects):
            if obj.mode != 'OBJECT':
                bpy.context.view_layer.objects.active = obj
                bpy.ops.object.mode_set(mode='OBJECT')

        # Remove non-mesh objects (cameras, lights, empties) so exported GLB is pure prop geometry
        for obj in list(bpy.data.objects):
            if obj.type != 'MESH':
                bpy.data.objects.remove(obj, do_unlink=True)

        mesh_objs = [o for o in bpy.data.objects if o.type == 'MESH']
        if not mesh_objs:
            continue

        bpy.context.view_layer.update()
        min_v = Vector((1e9, 1e9, 1e9))
        max_v = Vector((-1e9, -1e9, -1e9))
        for o in mesh_objs:
            mw = o.matrix_world
            for v in o.data.vertices:
                wv = mw @ v.co
                min_v.x = min(min_v.x, wv.x)
                min_v.y = min(min_v.y, wv.y)
                min_v.z = min(min_v.z, wv.z)
                max_v.x = max(max_v.x, wv.x)
                max_v.y = max(max_v.y, wv.y)
                max_v.z = max(max_v.z, wv.z)

        sz = max_v - min_v
        max_dim = max(sz.x, sz.y, sz.z)

        # Detect centimeter-authored assets:
        # - Regular props > 24m (e.g. 84m..458m rocks/plants/logs/bushes) -> 0.01x
        # - Large terrain/mountains > 120m (e.g. 100x FBX-scaled Mounting_1/3) -> 0.01x
        unit_scale = 1.0
        if base_name.startswith(LARGE_TERRAIN_PREFIXES):
            if max_dim > 120.0:
                unit_scale = 0.01
        elif max_dim > 24.0:
            unit_scale = 0.01

        center_x = (min_v.x + max_v.x) * 0.5
        center_y = (min_v.y + max_v.y) * 0.5
        bottom_z = min_v.z

        # Bake world transform, unit normalization, XY centering, and MinZ=0 directly into vertices!
        shift = Vector((-center_x, -center_y, -bottom_z))
        scale_mat = Matrix.Scale(unit_scale, 4)

        # Clear any leftover FBX animation actions / delta_scale (100x!) before measuring & exporting
        for act in list(bpy.data.actions):
            bpy.data.actions.remove(act)

        # Make single-user mesh data before baking transforms
        for o in mesh_objs:
            o.animation_data_clear()
            o.data = o.data.copy()
            mw = o.matrix_world.copy()
            # Clear parent, delta transforms & reset object transform to identity after baking into mesh
            o.parent = None
            o.delta_location = (0.0, 0.0, 0.0)
            o.delta_rotation_euler = (0.0, 0.0, 0.0)
            o.delta_rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
            o.delta_scale = (1.0, 1.0, 1.0)
            o.matrix_world = Matrix.Identity(4)
            for v in o.data.vertices:
                world_pt = mw @ v.co
                v.co = scale_mat @ (world_pt + shift)
            o.data.update()

        # Normalize all materials to a single clean glTF-compatible Principled BSDF.
        # (Source .blend files have duplicate Material Output nodes wired to legacy Diffuse BSDF,
        # causing Blender's glTF exporter to fall back to blank white materials!)
        for mat in bpy.data.materials:
            if mat is None:
                continue
            col = tuple(mat.diffuse_color)
            if mat.node_tree:
                for n in mat.node_tree.nodes:
                    if n.type == 'BSDF_DIFFUSE' and 'Color' in n.inputs:
                        col = tuple(n.inputs['Color'].default_value)
                        break
                    if n.type == 'BSDF_PRINCIPLED' and 'Base Color' in n.inputs:
                        col = tuple(n.inputs['Base Color'].default_value)
                nodes = mat.node_tree.nodes
                links = mat.node_tree.links
                nodes.clear()
                bsdf = nodes.new(type='ShaderNodeBsdfPrincipled')
                bsdf.inputs['Base Color'].default_value = col
                bsdf.inputs['Roughness'].default_value = 0.85
                bsdf.inputs['Metallic'].default_value = 0.0
                out_node = nodes.new(type='ShaderNodeOutputMaterial')
                out_node.is_active_output = True
                links.new(bsdf.outputs['BSDF'], out_node.inputs['Surface'])

        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format='GLB',
            export_yup=True,
            export_apply=True,
            export_animations=False,
        )
        final_sz = sz * unit_scale
        print(f"Exported {out_name:<20} scale={unit_scale:<4} final_size=({final_sz.x:.2f}, {final_sz.y:.2f}, {final_sz.z:.2f})m")
        converted += 1

    print(f"Successfully normalized and exported {converted} GLB map assets to {OUT_DIR}")


if __name__ == "__main__":
    convert_all()

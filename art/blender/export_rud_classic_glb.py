"""
Re-exports `art/blender/rud_classic.blend` (collection `RUD_Classic_Export`)
directly to `game/assets/models/rud_classic.glb`.

Usage from terminal (after saving edits in Blender):
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background art/blender/rud_classic.blend --python art/blender/export_rud_classic_glb.py
"""

import os
import bpy

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
GLB_OUT = os.path.join(REPO_ROOT, "game", "assets", "models", "rud_classic.glb")

os.makedirs(os.path.dirname(GLB_OUT), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=GLB_OUT,
    export_format='GLB',
    collection="RUD_Classic_Export",
    export_yup=True,
    export_apply=True,
)
print("Successfully re-exported Classic RUD to:", GLB_OUT)

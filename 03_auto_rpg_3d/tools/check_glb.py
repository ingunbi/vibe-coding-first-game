# -*- coding: utf-8 -*-
"""내보낸 glb를 빈 블렌더에 다시 불러와서 뼈대, 동작이 들어 있는지 보고 몇 장면을 찍는다.

실행: blender --background --factory-startup --python check_glb.py -- <모델 폴더> <그림 폴더>
"""
import math
import os
import sys

import bpy
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
GLB_DIR, OUT = ARGS[0], ARGS[1]
os.makedirs(OUT, exist_ok=True)
NAMES = ("dawn_hero", "dawn_minion", "dawn_rogue", "dawn_warrior", "dawn_mage", "dawn_captain", "dawn_boss")


def load(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(GLB_DIR, name + ".glb"))


for name in NAMES:
    load(name)
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    acts = sorted((a.name, int(a.frame_range[0]), int(a.frame_range[1])) for a in bpy.data.actions)
    top = max((max((o.matrix_world @ Vector(c)).z for c in o.bound_box) for o in meshes), default=0)
    print("CHECK", name, "| armatures", len(arms), "| bones", [len(a.data.bones) for a in arms], "| meshes", len(meshes),
          "| verts", sum(len(m.data.vertices) for m in meshes), "| height", round(top, 2), "| actions", acts,
          "| images", len(bpy.data.images))


def look_at(ob, target):
    ob.rotation_euler = (Vector(target) - ob.location).to_track_quat("-Z", "Y").to_euler()


def shots(name, plan):
    load(name)
    sc = bpy.context.scene
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    bpy.ops.mesh.primitive_plane_add(size=40)
    world = bpy.data.worlds.new("w")
    try:
        world.use_nodes = True
    except Exception:
        pass
    bg = next((n for n in world.node_tree.nodes if n.type == "BACKGROUND"), None)
    if bg is not None:
        bg.inputs[0].default_value = (0.30, 0.33, 0.40, 1.0)
    sc.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sc.collection.objects.link(sun)
    sun.location = (5, -7, 10)
    look_at(sun, (0, 0, 0))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.location = (5.2, -7.4, 3.6)
    look_at(cam, (0, 0.3, 1.0))
    cam.data.angle = math.radians(34)
    sc.camera = cam
    cam.data.angle = math.radians(21)
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = 720
    sc.render.resolution_y = 720
    try:
        sc.eevee.taa_render_samples = 16
    except Exception:
        pass
    ad = arm.animation_data or arm.animation_data_create()
    for tr in list(ad.nla_tracks):
        tr.mute = True
    for act_name, frames in plan:
        act = bpy.data.actions.get(act_name) or next(a for a in bpy.data.actions if a.name.startswith(act_name))
        ad.action = act
        try:
            if len(act.slots):
                ad.action_slot = act.slots[0]
        except Exception as exc:
            print("NOTE slot", type(exc).__name__, exc)
        for f in frames:
            sc.frame_set(f)
            sc.render.filepath = os.path.join(OUT, "%s_%s_%02d.png" % (name, act_name, f))
            bpy.ops.render.render(write_still=True)
    print("SHOTS", name, [(n, len(f)) for n, f in plan])


shots("dawn_hero", [("Attack", [0, 5, 8, 11, 20]), ("Run", [0, 4, 8, 12, 16]), ("Death", [0, 8, 14, 24])])
shots("dawn_mage", [("Cast", [0, 6, 14, 20]), ("Hit", [0, 3, 10]), ("Idle", [0, 24])])
print("CHECK DONE")

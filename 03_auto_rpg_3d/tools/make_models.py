# -*- coding: utf-8 -*-
"""셋째 게임(3D 쿼터뷰 자동사냥 RPG) 시안용 모델 생성기 - 아이스큐브랩

실행:
  blender --background --factory-startup --python make_models.py -- <모델 폴더> <그림 폴더>

모든 모양은 이 스크립트가 기본 도형(상자, 구, 원기둥)으로 새로 만든다.
바깥의 모델 파일이나 텍스처 파일은 하나도 읽지 않는다.

만드는 것
  <모델 폴더>/hero.glb, skeleton_*.glb     캐릭터 5종 (뼈대 13개, 동작 6개 공용). 주인공은 얼굴이 보이는 검사
  <모델 폴더>/hero_options/*.glb           끝에 heroes를 붙여 돌리면 나오는 주인공 후보 넷 (A 상자 투구 기사,
                                           B 듬직한 갑옷 기사, C 검사, D 얼음 큐브 머리)
  <모델 폴더>/dungeon_props.glb            던전 방 한 칸 (바닥, 벽, 문, 기둥, 횃불, 깃발, 상자, 통, 궤짝, 동전)
  <모델 폴더>/sian_scene.blend             찍은 장면 그대로
  <그림 폴더>/lineup_raw.png, scene_raw.png 와 글자 놓을 자리(json)
"""
import json
import math
import os
import random
import struct
import sys

import bmesh
import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Euler, Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = ARGS[0] if ARGS else os.path.join(HERE, "out")
RENDER_DIR = ARGS[1] if len(ARGS) > 1 else OUT
os.makedirs(OUT, exist_ok=True)
os.makedirs(RENDER_DIR, exist_ok=True)
random.seed(11)
sc = bpy.context.scene

for _o in list(bpy.data.objects):
    bpy.data.objects.remove(_o, do_unlink=True)


# ---------------------------------------------------------------- 재질
def lin(hexcol):
    h = hexcol.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1.0]


MATS = {}


def mat(name, hexcol, rough=0.7, metal=0.0, emit=0.0):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        nt.nodes.clear()
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    col = lin(hexcol)
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0:
        for key in ("Emission Color", "Emission"):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = col
                break
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = col
    MATS[name] = m
    return m


# ---------------------------------------------------------------- 도형 쌓기
class Builder:
    """기본 도형을 하나씩 더해 메시 하나를 만든다. bone을 주면 그 뼈에 통째로 붙는다."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.groups = []
        self.mats = []

    def part(self, kind, material, bone=None, loc=(0, 0, 0), size=(1, 1, 1), rot=(0, 0, 0),
             bevel=0.0, bsegs=2, **kw):
        tmp = bmesh.new()
        if kind == "box":
            bmesh.ops.create_cube(tmp, size=1.0)
        elif kind == "sphere":
            bmesh.ops.create_uvsphere(tmp, u_segments=kw.get("u", 14), v_segments=kw.get("v", 9), radius=0.5)
        elif kind == "ico":
            bmesh.ops.create_icosphere(tmp, subdivisions=kw.get("sub", 2), radius=0.5)
        elif kind == "cyl":
            bmesh.ops.create_cone(tmp, cap_ends=True, cap_tris=False, segments=kw.get("seg", 12),
                                  radius1=0.5 * kw.get("r1", 1.0), radius2=0.5 * kw.get("r2", 1.0), depth=1.0)
        else:
            raise ValueError(kind)
        bmesh.ops.transform(tmp, matrix=Matrix.Diagonal((size[0], size[1], size[2], 1.0)), verts=tmp.verts)
        if bevel > 0:
            if kind == "cyl":
                edges = [e for e in tmp.edges if any(len(f.verts) > 4 for f in e.link_faces)]
            else:
                edges = tmp.edges[:]
            if edges:
                bmesh.ops.bevel(tmp, geom=edges, offset=bevel, offset_type="OFFSET", segments=bsegs,
                                profile=0.5, affect="EDGES", clamp_overlap=True)
        rmat = Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
        bmesh.ops.transform(tmp, matrix=Matrix.Translation(Vector(loc)) @ rmat, verts=tmp.verts)
        me = bpy.data.meshes.new("_tmp")
        tmp.to_mesh(me)
        tmp.free()
        bm = self.bm
        nv, nf = len(bm.verts), len(bm.faces)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        bm.verts.ensure_lookup_table()
        bm.faces.ensure_lookup_table()
        if material not in self.mats:
            self.mats.append(material)
        mi = self.mats.index(material)
        for f in bm.faces[nf:]:
            f.material_index = mi
            f.smooth = True
        if bone is not None:
            if bone not in self.groups:
                self.groups.append(bone)
            gi = self.groups.index(bone)
            dl = bm.verts.layers.deform.verify()
            for v in bm.verts[nv:]:
                v[dl][gi] = 1.0
        return self

    def finish(self, arm=None, sharp_deg=50.0):
        bm = self.bm
        lim = math.radians(sharp_deg)
        for e in bm.edges:
            if len(e.link_faces) != 2 or e.calc_face_angle(0.0) > lim:
                e.smooth = False
        bm.normal_update()
        me = bpy.data.meshes.new(self.name)
        bm.to_mesh(me)
        bm.free()
        for m in self.mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(self.name, me)
        sc.collection.objects.link(ob)
        for g in self.groups:
            ob.vertex_groups.new(name=g)
        if arm is not None:
            mod = ob.modifiers.new("Armature", "ARMATURE")
            mod.object = arm
            ob.parent = arm
        return ob


def ring(name, r_out, r_in, material, seg=48, z=0.035):
    """발밑에 까는 납작한 고리."""
    bm = bmesh.new()
    vo, vi = [], []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        vo.append(bm.verts.new((r_out * math.cos(a), r_out * math.sin(a), z)))
        vi.append(bm.verts.new((r_in * math.cos(a), r_in * math.sin(a), z)))
    for i in range(seg):
        j = (i + 1) % seg
        bm.faces.new((vo[i], vo[j], vi[j], vi[i]))
    bm.normal_update()
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(material)
    ob = bpy.data.objects.new(name, me)
    sc.collection.objects.link(ob)
    return ob


# ---------------------------------------------------------------- 뼈대와 동작
BONES = [
    ("root", (0, 0, 0), (0, 0, 0.3), None),
    ("hips", (0, 0, 0.45), (0, 0, 0.68), "root"),
    ("chest", (0, 0, 0.68), (0, 0, 1.10), "hips"),
    ("head", (0, 0, 1.10), (0, 0, 1.70), "chest"),
    ("cape", (0, 0.27, 1.06), (0, 0.33, 0.45), "chest"),
    ("arm_upper.L", (0.50, 0, 1.04), (0.50, 0, 0.79), "chest"),
    ("arm_lower.L", (0.50, 0, 0.79), (0.50, 0, 0.56), "arm_upper.L"),
    ("hand.L", (0.50, 0, 0.56), (0.50, 0, 0.44), "arm_lower.L"),
    ("arm_upper.R", (-0.50, 0, 1.04), (-0.50, 0, 0.79), "chest"),
    ("arm_lower.R", (-0.50, 0, 0.79), (-0.50, 0, 0.56), "arm_upper.R"),
    ("hand.R", (-0.50, 0, 0.56), (-0.50, 0, 0.44), "arm_lower.R"),
    ("leg.L", (0.18, 0, 0.47), (0.18, 0, 0.05), "hips"),
    ("leg.R", (-0.18, 0, 0.47), (-0.18, 0, 0.05), "hips"),
]


def select_only(objs):
    """고른 것만 선택한다. 지운 물체가 목록에 빈 칸(None)으로 남는 경우가 있어 건너뛴다."""
    vl = bpy.context.view_layer
    vl.update()
    for o in vl.objects:
        if o is not None:
            o.select_set(False)
    for o in objs:
        o.select_set(True)
    vl.objects.active = objs[0]


def make_rig(name):
    data = bpy.data.armatures.new(name + "_armature")
    ob = bpy.data.objects.new(name + "_rig", data)
    sc.collection.objects.link(ob)
    select_only([ob])
    bpy.ops.object.mode_set(mode="EDIT")
    for bn, head, tail, parent in BONES:
        eb = data.edit_bones.new(bn)
        eb.head = head
        eb.tail = tail
        eb.roll = 0.0
        if parent:
            eb.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def P(x=0.0, y=0.0, z=0.0, loc=None):
    """자세 한 칸. 회전은 캐릭터 기준 축(앞 = -Y, 위 = +Z, 왼쪽 = +X)의 각도다."""
    d = {"rot": (x, y, z)}
    if loc is not None:
        d["loc"] = loc
    return d


def set_pose(arm, pose, last=None):
    for pb in arm.pose.bones:
        p = pose.get(pb.name, {})
        rest = arm.data.bones[pb.name].matrix_local.to_3x3()
        want = Euler([math.radians(a) for a in p.get("rot", (0, 0, 0))], "XYZ").to_matrix()
        q = (rest.inverted() @ want @ rest).to_quaternion()
        if last is not None:
            prev = last.get(pb.name)
            if prev is not None and prev.dot(q) < 0:
                q.negate()
            last[pb.name] = q.copy()
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = q
        pb.location = rest.inverted() @ Vector(p.get("loc", (0, 0, 0)))


# 오른손에는 무기, 왼팔에는 방패가 붙는다. 손목(hand)을 돌려 무기 방향을 맞춘다.
READY = {"chest": P(3, 0, -8), "head": P(-3, 0, 8), "arm_upper.R": P(-20, 10), "arm_lower.R": P(-40),
         "hand.R": P(10, -8), "arm_upper.L": P(0, -25, -55), "arm_lower.L": P(-20), "leg.L": P(-8), "leg.R": P(8),
         "cape": P(5)}
IDLE_A = {"chest": P(2), "head": P(-2), "arm_upper.L": P(-8, -10), "arm_lower.L": P(-25),
          "arm_upper.R": P(-8, 9), "arm_lower.R": P(-20), "hand.R": P(28, -10), "cape": P(4)}
IDLE_B = {"hips": P(loc=(0, 0, -0.02)), "chest": P(4), "head": P(-3), "arm_upper.L": P(-10, -13),
          "arm_lower.L": P(-28), "arm_upper.R": P(-10, 12), "arm_lower.R": P(-24), "hand.R": P(34, -10), "cape": P(8)}
RUN_0 = {"hips": P(loc=(0, 0, -0.03)), "chest": P(12, 0, -5), "head": P(-8, 0, 3), "leg.L": P(-38), "leg.R": P(32),
         "arm_upper.L": P(30, -8), "arm_upper.R": P(-34, 8), "arm_lower.L": P(-25), "arm_lower.R": P(-35),
         "hand.R": P(40, -8), "cape": P(28)}
RUN_4 = {"hips": P(loc=(0, 0, 0.03)), "chest": P(12), "head": P(-8), "leg.L": P(-4), "leg.R": P(4),
         "arm_upper.L": P(-2, -8), "arm_upper.R": P(-2, 8), "arm_lower.L": P(-30), "arm_lower.R": P(-30),
         "hand.R": P(30, -8), "cape": P(22)}
RUN_8 = {"hips": P(loc=(0, 0, -0.03)), "chest": P(12, 0, 5), "head": P(-8, 0, -3), "leg.L": P(32), "leg.R": P(-38),
         "arm_upper.L": P(-34, -8), "arm_upper.R": P(30, 8), "arm_lower.L": P(-35), "arm_lower.R": P(-25),
         "hand.R": P(20, -8), "cape": P(28)}
ATK_UP = {"hips": P(loc=(0, 0.05, 0)), "chest": P(-8, 0, -30), "head": P(4, 0, 18), "arm_upper.R": P(-150, 20),
          "arm_lower.R": P(-40), "hand.R": P(-10), "arm_upper.L": P(0, -25, -40), "arm_lower.L": P(-30),
          "leg.L": P(-12), "leg.R": P(10), "cape": P(10)}
ATK_HIT = {"hips": P(loc=(0, -0.16, -0.04)), "chest": P(18, 0, 28), "head": P(-10, 0, -16),
           "arm_upper.R": P(-60, -10), "arm_lower.R": P(-15), "hand.R": P(85), "arm_upper.L": P(20, -30),
           "arm_lower.L": P(-30), "leg.L": P(-26), "leg.R": P(24), "cape": P(30)}
ATK_END = {"hips": P(loc=(0, -0.18, -0.05)), "chest": P(22, 0, 34), "head": P(-12, 0, -20),
           "arm_upper.R": P(-15, -25), "arm_lower.R": P(-5), "hand.R": P(45), "arm_upper.L": P(24, -30),
           "arm_lower.L": P(-30), "leg.L": P(-26), "leg.R": P(24), "cape": P(24)}
HIT_BACK = {"hips": P(loc=(0, 0.10, 0)), "chest": P(-22, 0, 6), "head": P(-18), "arm_upper.L": P(-40, -30),
            "arm_upper.R": P(-40, 30), "arm_lower.L": P(-30), "arm_lower.R": P(-30), "hand.R": P(30),
            "leg.L": P(-14), "leg.R": P(-6), "cape": P(-10)}
FALL_MID = {"root": P(-55), "chest": P(-10), "head": P(-10), "arm_upper.L": P(-20, -50), "arm_upper.R": P(-20, 50)}
FALL_END = {"root": P(-90, loc=(0, 0, 0.24)), "head": P(-6), "arm_upper.L": P(0, -70), "arm_upper.R": P(0, 70),
            "leg.L": P(0, -10), "leg.R": P(0, 10)}
CAST = {"chest": P(-4, 0, -10), "head": P(-4, 0, 8), "arm_upper.R": P(-60, 12), "arm_lower.R": P(-20),
        "hand.R": P(92, -6), "arm_upper.L": P(-55, -28), "arm_lower.L": P(-35), "leg.L": P(-6), "leg.R": P(6),
        "cape": P(6)}

# 나란히 세울 때만 쓰는 자세 (무기를 세워 들어 잘 보이게)
LINE_SWORD = dict(READY)
LINE_SWORD.update({"arm_upper.R": P(-20, 14), "arm_lower.R": P(-40), "hand.R": P(-30, -28)})
LINE_MINION = {"head": P(-4, 7, -10), "chest": P(2, 0, -4), "arm_upper.L": P(-8, -14), "arm_lower.L": P(-25),
               "arm_upper.R": P(-25, 14), "arm_lower.R": P(-35), "hand.R": P(-25, -24)}
LINE_MAGE = {"head": P(-3, 0, 6), "arm_upper.R": P(-38, 12), "arm_lower.R": P(-22), "hand.R": P(66, 0, -24),
             "arm_upper.L": P(-10, -12), "arm_lower.L": P(-30)}
LINE_ROGUE = {"hips": P(loc=(0, 0, -0.03)), "chest": P(12, 0, -14), "head": P(-10, 0, 12),
              "arm_upper.R": P(-45, 16), "arm_lower.R": P(-50), "hand.R": P(35), "arm_upper.L": P(-20, -22),
              "arm_lower.L": P(-45), "leg.L": P(-12), "leg.R": P(10)}

ANIMS = [
    ("Idle", [(0, IDLE_A), (24, IDLE_B), (48, IDLE_A)]),
    ("Run", [(0, RUN_0), (4, RUN_4), (8, RUN_8), (12, RUN_4), (16, RUN_0)]),
    ("Attack", [(0, READY), (5, ATK_UP), (8, ATK_HIT), (11, ATK_END), (20, READY)]),
    ("Hit", [(0, READY), (3, HIT_BACK), (10, READY)]),
    ("Death", [(0, READY), (8, FALL_MID), (14, FALL_END), (24, FALL_END)]),
    ("Cast", [(0, READY), (6, CAST), (14, CAST), (20, READY)]),
]
ACTIONS = []


def make_actions(arm):
    """동작은 한 번만 만들고, 뼈 이름이 같은 모든 캐릭터가 같이 쓴다."""
    ad = arm.animation_data or arm.animation_data_create()
    if not ACTIONS:
        for name, keys in ANIMS:
            act = bpy.data.actions.new(name)
            ad.action = act
            try:
                slot = act.slots.new(id_type="OBJECT", name="rig")
                ad.action_slot = slot
            except Exception as exc:
                print("NOTE slot", type(exc).__name__, exc)
            last = {}
            for frame, pose in keys:
                set_pose(arm, pose, last)
                for pb in arm.pose.bones:
                    pb.keyframe_insert("rotation_quaternion", frame=frame)
                    pb.keyframe_insert("location", frame=frame)
            act.use_fake_user = True
            ACTIONS.append(act)
        ad.action = None
    for act in ACTIONS:
        track = ad.nla_tracks.new()
        track.name = act.name
        strip = track.strips.new(act.name, 0, act)
        try:
            if strip.action_slot is None and len(act.slots):
                strip.action_slot = act.slots[0]
        except Exception as exc:
            print("NOTE strip slot", type(exc).__name__, exc)
    set_pose(arm, {})


def export_glb(path, objs):
    select_only(objs)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_animations=True, export_animation_mode="ACTIONS", export_skins=True,
                              export_apply=False)
    with open(path, "rb") as fh:
        head = fh.read(20)
        jlen = struct.unpack("<I", head[12:16])[0]
        doc = json.loads(fh.read(jlen).decode("utf-8"))
    tris = 0
    for m in doc.get("meshes", []):
        for prim in m.get("primitives", []):
            acc = doc["accessors"][prim["indices"]] if "indices" in prim else None
            tris += (acc["count"] // 3) if acc else 0
    print("GLB", os.path.basename(path), os.path.getsize(path), "bytes | tris", tris,
          "| materials", len(doc.get("materials", [])),
          "| joints", [len(s["joints"]) for s in doc.get("skins", [])],
          "| anims", [(a.get("name"), len(a["channels"])) for a in doc.get("animations", [])],
          "| images", len(doc.get("images", [])), "| textures", len(doc.get("textures", [])))


# ---------------------------------------------------------------- 캐릭터
HX, HZ = -0.50, 0.53  # 오른손 자리


def add_sword(b, blade, guard, grip, length=0.9, wide=1.0):
    b.part("cyl", grip, "hand.R", loc=(HX, -0.02, HZ), size=(0.07, 0.07, 0.30), rot=(90, 0, 0), seg=8)
    b.part("sphere", guard, "hand.R", loc=(HX, 0.15, HZ), size=(0.11, 0.11, 0.11), u=8, v=5)
    b.part("box", guard, "hand.R", loc=(HX, -0.18, HZ), size=(0.10, 0.06, 0.36 * wide), bevel=0.015)
    b.part("box", blade, "hand.R", loc=(HX, -0.21 - length / 2, HZ), size=(0.045 * wide, length, 0.15 * wide),
           bevel=0.012)
    b.part("cyl", blade, "hand.R", loc=(HX, -0.21 - length - 0.08, HZ), size=(0.045 * wide, 0.15 * wide, 0.16),
           rot=(90, 0, 0), seg=4, r2=0.0)


def add_kite_shield(b, face, rim, mark):
    """아래가 뾰족한 방패. 위는 네모, 아래는 마름모 반쪽이다."""
    x = 0.66
    b.part("box", rim, "arm_lower.L", loc=(x, -0.03, 0.82), size=(0.06, 0.66, 0.50), bevel=0.05)
    b.part("box", rim, "arm_lower.L", loc=(x, -0.03, 0.57), size=(0.06, 0.467, 0.467), rot=(45, 0, 0), bevel=0.02)
    b.part("box", face, "arm_lower.L", loc=(x + 0.03, -0.03, 0.82), size=(0.05, 0.54, 0.38), bevel=0.04)
    b.part("box", face, "arm_lower.L", loc=(x + 0.03, -0.03, 0.59), size=(0.05, 0.37, 0.37), rot=(45, 0, 0), bevel=0.02)
    b.part("box", mark, "arm_lower.L", loc=(x + 0.06, -0.03, 0.76), size=(0.03, 0.19, 0.19), rot=(45, 0, 0), bevel=0.01)


def add_shield(b, face, rim, boss, radius=0.62):
    b.part("cyl", rim, "arm_lower.L", loc=(0.655, -0.03, 0.70), size=(radius + 0.1, radius + 0.1, 0.05),
           rot=(0, 90, 0), seg=16)
    b.part("cyl", face, "arm_lower.L", loc=(0.675, -0.03, 0.70), size=(radius, radius, 0.06), rot=(0, 90, 0), seg=16)
    b.part("sphere", boss, "arm_lower.L", loc=(0.705, -0.03, 0.70), size=(0.10, 0.2, 0.2), u=10, v=6)


def build_knight():
    arm = make_rig("knight")
    b = Builder("knight")
    steel = mat("k_steel", "#b7c2d6", rough=0.5, metal=0.1)
    steel_d = mat("k_steel_dark", "#66728c", rough=0.55, metal=0.1)
    cloth = mat("k_cloth", "#2f6fe4")
    leather = mat("k_leather", "#6b4226")
    gold = mat("k_gold", "#f4b942", rough=0.45, metal=0.25)
    dark = mat("k_dark", "#141826")
    eye = mat("k_eye", "#8fefff", emit=2.2)
    blade = mat("k_blade", "#e9f0f7", rough=0.3, metal=0.2)
    for s, side in ((1, "L"), (-1, "R")):
        leg, au, al, hand = "leg." + side, "arm_upper." + side, "arm_lower." + side, "hand." + side
        b.part("box", steel_d, leg, loc=(0.18 * s, 0, 0.30), size=(0.27, 0.29, 0.36), bevel=0.06)
        b.part("box", leather, leg, loc=(0.18 * s, -0.045, 0.09), size=(0.29, 0.40, 0.18), bevel=0.06)
        b.part("box", steel, leg, loc=(0.18 * s, -0.15, 0.31), size=(0.20, 0.06, 0.20), bevel=0.02)
        b.part("sphere", steel, au, loc=(0.50 * s, 0, 1.05), size=(0.38, 0.38, 0.30))
        b.part("box", cloth, au, loc=(0.50 * s, 0, 0.90), size=(0.21, 0.23, 0.26), bevel=0.05)
        b.part("box", steel, al, loc=(0.50 * s, 0, 0.69), size=(0.24, 0.26, 0.24), bevel=0.06)
        b.part("sphere", leather, hand, loc=(0.50 * s, -0.01, 0.53), size=(0.22, 0.22, 0.22), u=10, v=6)
    b.part("box", steel_d, "hips", loc=(0, 0, 0.52), size=(0.68, 0.46, 0.22), bevel=0.08)
    b.part("box", leather, "hips", loc=(0, 0, 0.63), size=(0.73, 0.51, 0.09), bevel=0.02)
    b.part("box", gold, "hips", loc=(0, -0.26, 0.63), size=(0.15, 0.04, 0.12), bevel=0.015)
    b.part("box", cloth, "hips", loc=(0, -0.245, 0.47), size=(0.30, 0.035, 0.26), bevel=0.012)
    b.part("box", steel, "chest", loc=(0, 0, 0.87), size=(0.76, 0.52, 0.46), bevel=0.12, bsegs=3)
    b.part("box", gold, "chest", loc=(0, -0.265, 0.90), size=(0.17, 0.03, 0.17), rot=(0, 45, 0), bevel=0.01)
    b.part("box", cloth, "chest", loc=(0, 0.02, 1.10), size=(0.82, 0.56, 0.08), bevel=0.03)
    # 투구: 모서리를 굴린 상자, 가로로 뚫린 눈구멍, 숨구멍 세 개, 금테, 파란 깃
    b.part("box", steel, "head", loc=(0, 0.02, 1.64), size=(1.06, 1.00, 0.98), bevel=0.24, bsegs=4)
    b.part("box", dark, "head", loc=(0, -0.47, 1.64), size=(0.70, 0.08, 0.20), bevel=0.03)
    for s in (1, -1):
        b.part("sphere", eye, "head", loc=(0.17 * s, -0.505, 1.64), size=(0.11, 0.04, 0.12), u=10, v=6)
    for x in (-0.14, 0.0, 0.14):
        b.part("box", dark, "head", loc=(x, -0.488, 1.41), size=(0.05, 0.05, 0.13), bevel=0.012)
    b.part("box", gold, "head", loc=(0, 0.02, 1.85), size=(1.09, 1.03, 0.07), bevel=0.025)
    b.part("box", cloth, "head", loc=(0, 0.08, 2.20), size=(0.14, 0.66, 0.34), rot=(8, 0, 0), bevel=0.06)
    b.part("box", cloth, "cape", loc=(0, 0.30, 0.72), size=(0.80, 0.06, 0.78), rot=(-6, 0, 0), bevel=0.02)
    add_shield(b, cloth, gold, gold)
    add_sword(b, blade, gold, leather)
    ob = b.finish(arm)
    make_actions(arm)
    return arm, ob


HERO_NAMES = {"stout": "hero_stout", "face": "hero_face", "cube": "hero_cube"}


def build_hero(kind):
    """주인공 후보. 뼈대와 동작은 기사와 같고 생김새만 다르다.

    stout: 몸이 굵은 갑옷 기사, 둥근 투구, 붉은 볏과 망토, 뾰족한 방패
    face : 얼굴이 보이는 검사, 머리띠, 붉은 목도리, 갑옷 대신 옷
    cube : 얼음 큐브 머리, 얼음 칼
    """
    name = HERO_NAMES[kind]
    arm = make_rig(name)
    b = Builder(name)
    leather = mat("k_leather", "#6b4226")
    gold = mat("k_gold", "#f4b942", rough=0.45, metal=0.25)
    dark = mat("k_dark", "#141826")
    blade = mat("k_blade", "#e9f0f7", rough=0.3, metal=0.2)
    white = mat("h_white", "#f6f8ff")
    stout, soft = kind == "stout", kind == "face"
    k = 1.14 if stout else 1.0  # 몸 굵기
    if stout:
        steel = mat("hs_steel", "#c3ccdb", rough=0.45, metal=0.15)
        steel_d = mat("hs_steel_dark", "#77839b", rough=0.5, metal=0.15)
        cloth = mat("hs_red", "#c93a32")
    else:
        steel = mat("k_steel", "#b7c2d6", rough=0.5, metal=0.1)
        steel_d = mat("hf_pants", "#3d4766") if soft else mat("k_steel_dark", "#66728c", rough=0.55, metal=0.1)
        cloth = mat("k_cloth", "#2f6fe4")
    red = mat("hs_red", "#c93a32")
    for s, side in ((1, "L"), (-1, "R")):
        leg, au, al, hand = "leg." + side, "arm_upper." + side, "arm_lower." + side, "hand." + side
        b.part("box", steel_d, leg, loc=(0.18 * s, 0, 0.30), size=(0.27 * k, 0.29 * k, 0.36), bevel=0.06)
        b.part("box", steel if stout else leather, leg, loc=(0.18 * s, -0.045, 0.09), size=(0.29 * k, 0.40 * k, 0.18),
               bevel=0.06)
        if not soft:
            b.part("box", steel, leg, loc=(0.18 * s, -0.15 * k, 0.31), size=(0.20 * k, 0.06, 0.20), bevel=0.02)
        b.part("sphere", steel, au, loc=(0.50 * s, 0, 1.05), size=(0.38 * k * k, 0.38 * k, 0.30 * k))
        b.part("box", steel_d if stout else cloth, au, loc=(0.50 * s, 0, 0.90), size=(0.21 * k, 0.23 * k, 0.26),
               bevel=0.05)
        b.part("box", leather if soft else steel, al, loc=(0.50 * s, 0, 0.69), size=(0.24 * k, 0.26 * k, 0.24),
               bevel=0.06)
        b.part("sphere", steel_d if stout else leather, hand, loc=(0.50 * s, -0.01, 0.53),
               size=(0.22 * k, 0.22 * k, 0.22 * k), u=10, v=6)
    b.part("box", steel_d, "hips", loc=(0, 0, 0.52), size=(0.68 * k, 0.46 * k, 0.22), bevel=0.08)
    b.part("box", leather, "hips", loc=(0, 0, 0.63), size=(0.73 * k, 0.51 * k, 0.09), bevel=0.02)
    b.part("box", gold, "hips", loc=(0, -0.26 * k, 0.63), size=(0.15, 0.04, 0.12), bevel=0.015)
    b.part("box", cloth, "hips", loc=(0, -0.245 * k, 0.47), size=(0.30, 0.035, 0.26), bevel=0.012)
    b.part("box", cloth if soft else steel, "chest", loc=(0, 0, 0.87), size=(0.76 * k, 0.52 * k, 0.46), bevel=0.12,
           bsegs=3)
    b.part("box", gold, "chest", loc=(0, -0.265 * k, 0.90), size=(0.17, 0.03, 0.17), rot=(0, 45, 0), bevel=0.01)

    if stout:
        b.part("box", steel_d, "chest", loc=(0, 0.02, 1.11), size=(0.66, 0.54, 0.10), bevel=0.04)  # 목 가리개
        b.part("box", cloth, "cape", loc=(0, 0.345, 0.68), size=(0.95, 0.06, 0.92), rot=(-6, 0, 0), bevel=0.02)
        for s in (1, -1):
            b.part("sphere", gold, "chest", loc=(0.33 * s, 0.24, 1.13), size=(0.15, 0.15, 0.15), u=8, v=5)
        # 둥근 투구에 네모난 얼굴 가리개, 가로 눈구멍, 둥근 숨구멍, 붉은 볏
        eye = mat("hs_eye", "#ffe9b0", emit=1.4)
        b.part("sphere", steel, "head", loc=(0, 0.02, 1.66), size=(1.08, 1.04, 1.02), u=24, v=14)
        b.part("box", steel_d, "head", loc=(0, -0.40, 1.58), size=(0.80, 0.30, 0.50), bevel=0.13, bsegs=3)
        b.part("box", dark, "head", loc=(0, -0.545, 1.68), size=(0.58, 0.05, 0.09), bevel=0.02)
        for s in (1, -1):
            b.part("sphere", eye, "head", loc=(0.15 * s, -0.565, 1.68), size=(0.07, 0.03, 0.06), u=8, v=5)
        for x in (-0.18, 0.0, 0.18):
            b.part("sphere", dark, "head", loc=(x, -0.55, 1.47), size=(0.07, 0.04, 0.07), u=8, v=5)
        b.part("box", gold, "head", loc=(0, -0.40, 1.845), size=(0.83, 0.32, 0.05), bevel=0.02)
        b.part("box", cloth, "head", loc=(0, 0.10, 2.22), size=(0.13, 0.78, 0.30), bevel=0.06)
        add_kite_shield(b, cloth, gold, white)
        add_sword(b, blade, gold, leather, length=1.05, wide=1.15)
    elif soft:
        skin = mat("hf_skin", "#f4cfa6")
        hair = mat("hf_hair", "#6b3f22")
        ink = mat("hf_ink", "#1d2333")
        blush = mat("h_blush", "#ff9c8f")
        # 붉은 목도리: 목에 두르고 끝자락 둘이 옆으로 날린다
        b.part("box", red, "chest", loc=(0, 0.02, 1.10), size=(0.88, 0.62, 0.15), bevel=0.06)
        b.part("box", red, "cape", loc=(0.66, 0.26, 1.02), size=(0.62, 0.06, 0.20), rot=(0, 12, 28), bevel=0.02)
        b.part("box", red, "cape", loc=(0.60, 0.34, 0.86), size=(0.44, 0.06, 0.17), rot=(0, 28, 40), bevel=0.02)
        # 얼굴: 살색 머리, 갈색 머리카락과 앞머리, 큰 눈, 볼, 입, 파란 머리띠
        b.part("box", skin, "head", loc=(0, 0.02, 1.62), size=(1.00, 0.94, 0.92), bevel=0.26, bsegs=4)
        b.part("box", hair, "head", loc=(0, 0.05, 1.93), size=(1.06, 1.00, 0.46), bevel=0.20, bsegs=3)
        b.part("box", hair, "head", loc=(0, 0.36, 1.66), size=(1.06, 0.40, 0.70), bevel=0.15, bsegs=3)
        for s in (1, -1):
            b.part("box", hair, "head", loc=(0.50 * s, 0.14, 1.58), size=(0.08, 0.62, 0.44), bevel=0.03)
            b.part("sphere", ink, "head", loc=(0.21 * s, -0.455, 1.56), size=(0.13, 0.05, 0.19), u=10, v=7)
            b.part("sphere", white, "head", loc=(0.21 * s + 0.03, -0.482, 1.61), size=(0.05, 0.02, 0.06), u=8, v=5)
            b.part("sphere", blush, "head", loc=(0.34 * s, -0.438, 1.44), size=(0.13, 0.02, 0.07), u=8, v=5)
        b.part("box", hair, "head", loc=(-0.28, -0.46, 1.76), size=(0.30, 0.08, 0.22), rot=(0, 18, 0), bevel=0.03)
        b.part("box", hair, "head", loc=(0.02, -0.47, 1.74), size=(0.26, 0.08, 0.26), rot=(0, -8, 0), bevel=0.03)
        b.part("box", hair, "head", loc=(0.30, -0.46, 1.77), size=(0.30, 0.08, 0.22), rot=(0, -22, 0), bevel=0.03)
        b.part("cyl", hair, "head", loc=(0.04, -0.06, 2.24), size=(0.18, 0.18, 0.30), rot=(-22, 10, 0), seg=6, r2=0.0)
        b.part("box", mat("hf_mouth", "#8a3b34"), "head", loc=(0, -0.455, 1.40), size=(0.10, 0.02, 0.035), bevel=0.008)
        b.part("box", cloth, "head", loc=(0, 0.03, 1.84), size=(1.09, 1.03, 0.11), bevel=0.04)
        b.part("box", gold, "head", loc=(0, -0.50, 1.84), size=(0.13, 0.05, 0.13), rot=(0, 45, 0), bevel=0.01)
        for s in (1, -1):
            b.part("box", cloth, "head", loc=(0.12 * s, 0.58, 1.64), size=(0.12, 0.04, 0.36), rot=(-15, 0, 10 * s),
                   bevel=0.01)
        add_shield(b, cloth, gold, gold, radius=0.58)
        add_sword(b, blade, gold, leather)
    else:
        ice = mat("hc_ice", "#c9efff", rough=0.18, emit=0.35)
        ice_d = mat("hc_ice_deep", "#8fdcff", rough=0.2, emit=0.6)
        ink = mat("hc_ink", "#16284a")
        blush = mat("h_blush", "#ff9c8f")
        b.part("box", white, "chest", loc=(0, 0.02, 1.10), size=(0.82, 0.56, 0.08), bevel=0.03)
        b.part("box", cloth, "cape", loc=(0, 0.30, 0.72), size=(0.80, 0.06, 0.78), rot=(-6, 0, 0), bevel=0.02)
        # 얼음 큐브 머리: 각진 상자, 눈과 웃는 입, 볼, 반짝임, 머리 위 얼음 결정 셋
        b.part("box", ice, "head", loc=(0, 0.02, 1.66), size=(1.08, 1.04, 1.04), bevel=0.16, bsegs=4)
        for s in (1, -1):
            b.part("sphere", ink, "head", loc=(0.22 * s, -0.505, 1.63), size=(0.12, 0.05, 0.17), u=10, v=7)
            b.part("sphere", white, "head", loc=(0.22 * s + 0.03, -0.53, 1.675), size=(0.045, 0.02, 0.055), u=8, v=5)
            b.part("sphere", blush, "head", loc=(0.36 * s, -0.498, 1.49), size=(0.13, 0.02, 0.07), u=8, v=5)
            b.part("box", ink, "head", loc=(0.085 * s, -0.505, 1.465), size=(0.04, 0.02, 0.04), bevel=0.008)
            b.part("cyl", ice_d, "head", loc=(0.22 * s, 0.02, 2.25), size=(0.15, 0.15, 0.24), rot=(0, 14 * s, 0),
                   seg=4, r2=0.0)
        b.part("box", ink, "head", loc=(0, -0.505, 1.445), size=(0.15, 0.02, 0.035), bevel=0.008)
        b.part("box", white, "head", loc=(-0.30, -0.507, 1.98), size=(0.22, 0.012, 0.05), rot=(0, -40, 0), bevel=0.01)
        b.part("box", white, "head", loc=(-0.37, -0.507, 1.86), size=(0.10, 0.012, 0.04), rot=(0, -40, 0), bevel=0.01)
        b.part("cyl", ice_d, "head", loc=(0, 0.02, 2.30), size=(0.19, 0.19, 0.34), seg=4, r2=0.0)
        add_shield(b, cloth, steel, white, radius=0.60)
        add_sword(b, mat("hc_blade", "#9fe6ff", rough=0.2, emit=1.0), gold, leather, length=0.95, wide=1.4)
    ob = b.finish(arm)
    make_actions(arm)
    return arm, ob


def build_skeleton(variant, cloth_hex):
    name = "skeleton_" + variant
    arm = make_rig(name)
    b = Builder(name)
    bone = mat("s_bone", "#efe6d0")
    bone_d = mat("s_bone_dark", "#c4b79a")
    cloth = mat("s_cloth_" + variant, cloth_hex)
    dark = mat("s_dark", "#16131f")
    belt = mat("s_belt", "#3b2a22")
    glow = mat("s_glow", "#ffb52e", emit=2.6)
    white = mat("s_teeth", "#fbf7ea")
    iron = mat("s_iron", "#6c7388", rough=0.5, metal=0.2)
    rust = mat("s_rust", "#9aa5b8", rough=0.45, metal=0.2)
    wood = mat("s_wood", "#7a4b2a")
    for s, side in ((1, "L"), (-1, "R")):
        leg, au, al, hand = "leg." + side, "arm_upper." + side, "arm_lower." + side, "hand." + side
        b.part("cyl", bone, leg, loc=(0.16 * s, 0, 0.29), size=(0.12, 0.12, 0.36), seg=8)
        b.part("box", bone_d, leg, loc=(0.16 * s, -0.05, 0.06), size=(0.20, 0.32, 0.11), bevel=0.04)
        b.part("sphere", bone, au, loc=(0.44 * s, 0, 1.03), size=(0.22, 0.22, 0.22), u=10, v=6)
        b.part("cyl", bone, au, loc=(0.47 * s, 0, 0.90), size=(0.10, 0.10, 0.24), seg=8)
        b.part("sphere", bone_d, al, loc=(0.49 * s, 0, 0.78), size=(0.14, 0.14, 0.14), u=8, v=5)
        b.part("cyl", bone, al, loc=(0.50 * s, 0, 0.67), size=(0.10, 0.10, 0.24), seg=8)
        b.part("sphere", bone, hand, loc=(0.50 * s, -0.01, 0.53), size=(0.18, 0.18, 0.18), u=10, v=6)
    b.part("box", bone, "hips", loc=(0, 0, 0.50), size=(0.50, 0.30, 0.15), bevel=0.06)
    b.part("cyl", bone_d, "hips", loc=(0, 0.02, 0.64), size=(0.12, 0.12, 0.22), seg=8)
    b.part("box", belt, "hips", loc=(0, 0, 0.575), size=(0.54, 0.34, 0.06), bevel=0.02)
    b.part("box", cloth, "hips", loc=(0, -0.165, 0.42), size=(0.30, 0.035, 0.30), bevel=0.012)
    b.part("box", cloth, "hips", loc=(0, 0.165, 0.42), size=(0.30, 0.035, 0.30), bevel=0.012)
    b.part("box", bone, "chest", loc=(0, 0, 0.88), size=(0.60, 0.40, 0.38), bevel=0.13, bsegs=3)
    for z in (0.79, 0.88, 0.97):
        b.part("box", bone_d, "chest", loc=(0, -0.2, z), size=(0.44, 0.03, 0.035), bevel=0.01)
    b.part("box", cloth, "chest", loc=(0, 0.01, 1.09), size=(0.74, 0.54, 0.10), bevel=0.04)
    # 머리: 둥근 해골, 네모 턱, 까만 눈구멍 속의 빛, 이빨 네 개
    b.part("sphere", bone, "head", loc=(0, 0, 1.62), size=(0.98, 0.92, 0.88), u=20, v=12)
    b.part("box", bone_d, "head", loc=(0, -0.07, 1.25), size=(0.52, 0.46, 0.20), bevel=0.07)
    for s in (1, -1):
        b.part("sphere", dark, "head", loc=(0.2 * s, -0.395, 1.62), size=(0.27, 0.14, 0.30), u=10, v=6)
        b.part("sphere", glow, "head", loc=(0.2 * s, -0.455, 1.62), size=(0.10, 0.05, 0.10), u=8, v=5)
    b.part("box", dark, "head", loc=(0, -0.44, 1.45), size=(0.09, 0.05, 0.09), rot=(0, 45, 0), bevel=0.012)
    for x in (-0.165, -0.055, 0.055, 0.165):
        b.part("box", white, "head", loc=(x, -0.31, 1.29), size=(0.085, 0.03, 0.11), bevel=0.01)
    if variant == "minion":
        # 뼈다귀 몽둥이
        b.part("cyl", bone, "hand.R", loc=(HX, -0.22, HZ), size=(0.09, 0.09, 0.70), rot=(90, 0, 0), seg=8)
        for dz in (-0.07, 0.07):
            b.part("sphere", bone, "hand.R", loc=(HX, -0.58, HZ + dz), size=(0.16, 0.16, 0.16), u=8, v=5)
            b.part("sphere", bone, "hand.R", loc=(HX, 0.14, HZ + dz * 0.8), size=(0.13, 0.13, 0.13), u=8, v=5)
    elif variant == "warrior":
        b.part("sphere", iron, "head", loc=(0, 0.02, 1.84), size=(1.06, 1.00, 0.62), u=20, v=10)
        b.part("cyl", iron, "head", loc=(0, 0.02, 1.80), size=(1.12, 1.06, 0.09), seg=20)
        b.part("cyl", rust, "head", loc=(0, 0.02, 2.26), size=(0.17, 0.17, 0.34), seg=8, r2=0.0)
        add_shield(b, cloth, iron, rust, radius=0.66)
        add_sword(b, rust, iron, wood, length=0.8)
    elif variant == "mage":
        b.part("cyl", cloth, "head", loc=(0, 0.02, 1.98), size=(1.34, 1.34, 0.06), rot=(6, 0, 0), seg=20)
        b.part("cyl", cloth, "head", loc=(0, 0.08, 2.42), size=(0.86, 0.86, 0.90), rot=(-10, 0, 0), seg=14, r2=0.06)
        b.part("cyl", mat("s_hatband", "#ffd166"), "head", loc=(0, 0.03, 2.05), size=(0.90, 0.90, 0.09),
               rot=(4, 0, 0), seg=14)
        b.part("cyl", wood, "hand.R", loc=(HX, -0.05, HZ + 0.45), size=(0.06, 0.06, 1.7), seg=8)
        b.part("cyl", wood, "hand.R", loc=(HX, -0.05, HZ + 1.30), size=(0.16, 0.16, 0.08), seg=8)
        b.part("ico", mat("s_orb", "#c39bff", emit=3.0), "hand.R", loc=(HX, -0.05, HZ + 1.46), size=(0.28, 0.28, 0.28))
    elif variant == "rogue":
        b.part("sphere", cloth, "head", loc=(0, 0.16, 1.67), size=(1.14, 1.04, 1.04), u=20, v=12)
        b.part("cyl", cloth, "head", loc=(0, 0.56, 1.88), size=(0.5, 0.5, 0.5), rot=(-110, 0, 0), seg=10, r2=0.0)
        b.part("cyl", wood, "hand.R", loc=(HX, -0.02, HZ), size=(0.07, 0.07, 0.24), rot=(90, 0, 0), seg=8)
        b.part("box", iron, "hand.R", loc=(HX, -0.15, HZ), size=(0.08, 0.05, 0.22), bevel=0.012)
        b.part("cyl", rust, "hand.R", loc=(HX, -0.40, HZ), size=(0.04, 0.12, 0.46), rot=(90, 0, 0), seg=4, r2=0.0)
    ob = b.finish(arm)
    make_actions(arm)
    return arm, ob


# ---------------------------------------------------------------- 던전 소품
def build_floor(x0, x1, y0, y1, tile=2.0):
    b = Builder("floor")
    cols = [mat("stone_a", "#b9a08c"), mat("stone_b", "#ae9581"), mat("stone_c", "#c3ab97")]
    b.part("box", mat("grout", "#6f5d54"), None, loc=((x0 + x1) / 2, (y0 + y1) / 2, -0.14), size=(x1 - x0, y1 - y0, 0.22))
    x = x0
    while x < x1 - 1e-6:
        y = y0
        while y < y1 - 1e-6:
            dz = random.uniform(-0.01, 0.01)
            b.part("box", random.choice(cols), None, loc=(x + tile / 2, y + tile / 2, -0.12 + dz),
                   size=(tile - 0.05, tile - 0.05, 0.24), bevel=0.04)
            y += tile
        x += tile
    return b.finish()


def build_wall(name, length, height=4.0, depth=0.8):
    b = Builder(name)
    cols = [mat("brick_a", "#a3876c"), mat("brick_b", "#96795f"), mat("brick_c", "#b09479")]
    for i in range(int(round(height / 0.5))):
        z = i * 0.5 + 0.25
        x = -0.5 if i % 2 else 0.0
        while x < length - 1e-6:
            a, e = max(x, 0.0), min(x + 1.0, length)
            if e - a > 0.05:
                b.part("box", random.choice(cols), None, loc=((a + e) / 2, random.uniform(-0.02, 0.02), z),
                       size=(e - a - 0.03, depth, 0.47), bevel=0.045)
            x += 1.0
    b.part("box", mat("cap", "#4b5570"), None, loc=(length / 2, 0, height + 0.11), size=(length + 0.06, depth + 0.16, 0.22),
           bevel=0.05)
    return b.finish()


def build_torch():
    b = Builder("torch")
    iron = mat("iron", "#3a3f52", rough=0.5, metal=0.3)
    b.part("box", iron, None, loc=(0, -0.06, 0), size=(0.16, 0.12, 0.30), bevel=0.02)
    b.part("cyl", mat("wood_dark", "#6b4226"), None, loc=(0, -0.22, 0.14), size=(0.09, 0.09, 0.62), rot=(25, 0, 0), seg=8)
    b.part("cyl", iron, None, loc=(0, -0.36, 0.42), size=(0.24, 0.24, 0.14), rot=(25, 0, 0), seg=10, r1=0.7)
    b.part("ico", mat("flame", "#ff8a1f", emit=3.2), None, loc=(0, -0.40, 0.62), size=(0.22, 0.22, 0.36))
    b.part("ico", mat("flame_core", "#ffe08a", emit=5.0), None, loc=(0, -0.40, 0.57), size=(0.12, 0.12, 0.2), sub=1)
    return b.finish()


def build_barrel():
    b = Builder("barrel")
    wood, iron = mat("barrel_wood", "#b5713a"), mat("iron", "#3a3f52", rough=0.5, metal=0.3)
    b.part("cyl", wood, None, loc=(0, 0, 0.22), size=(0.95, 0.95, 0.44), seg=12, r1=0.82)
    b.part("cyl", wood, None, loc=(0, 0, 0.60), size=(0.95, 0.95, 0.32), seg=12)
    b.part("cyl", wood, None, loc=(0, 0, 0.98), size=(0.95, 0.95, 0.44), seg=12, r2=0.82)
    b.part("cyl", iron, None, loc=(0, 0, 0.42), size=(0.99, 0.99, 0.07), seg=12)
    b.part("cyl", iron, None, loc=(0, 0, 0.78), size=(0.99, 0.99, 0.07), seg=12)
    b.part("cyl", mat("barrel_lid", "#8a5226"), None, loc=(0, 0, 1.19), size=(0.70, 0.70, 0.04), seg=12)
    return b.finish()


def build_crate():
    b = Builder("crate")
    wood, wood_d = mat("crate_wood", "#c98a4b"), mat("crate_frame", "#9a6431")
    b.part("box", wood, None, loc=(0, 0, 0.45), size=(0.84, 0.84, 0.84), bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.part("box", wood_d, None, loc=(0.41 * sx, 0.41 * sy, 0.45), size=(0.12, 0.12, 0.92), bevel=0.02)
    for z in (0.05, 0.85):
        for s in (-1, 1):
            b.part("box", wood_d, None, loc=(0, 0.41 * s, z), size=(0.82, 0.11, 0.11), bevel=0.02)
            b.part("box", wood_d, None, loc=(0.41 * s, 0, z), size=(0.11, 0.82, 0.11), bevel=0.02)
    return b.finish()


def build_chest():
    b = Builder("chest")
    red, gold = mat("chest_red", "#b4472e"), mat("gold", "#f4b942", rough=0.45, metal=0.25)
    b.part("box", red, None, loc=(0, 0, 0.27), size=(1.0, 0.66, 0.54), bevel=0.04)
    b.part("cyl", red, None, loc=(0, 0, 0.54), size=(0.66, 0.66, 1.0), rot=(0, 90, 0), seg=14)
    for x in (-0.36, 0.36):
        b.part("box", gold, None, loc=(x, 0, 0.27), size=(0.10, 0.70, 0.56), bevel=0.02)
        b.part("cyl", gold, None, loc=(x, 0, 0.54), size=(0.70, 0.70, 0.10), rot=(0, 90, 0), seg=14)
    b.part("box", gold, None, loc=(0, -0.34, 0.50), size=(0.16, 0.06, 0.20), bevel=0.02)
    return b.finish()


def build_coins(name, spots):
    b = Builder(name)
    gold = mat("gold", "#f4b942", rough=0.45, metal=0.25)
    for x, y, z, tilt in spots:
        b.part("cyl", gold, None, loc=(x, y, z), size=(0.30, 0.30, 0.055), rot=(tilt, 0, 0), seg=12)
    return b.finish()


def build_banner(name, hexcol):
    b = Builder(name)
    cloth = mat(name + "_cloth", hexcol)
    b.part("cyl", mat("gold", "#f4b942", rough=0.45, metal=0.25), None, loc=(0, -0.10, 0), size=(0.07, 0.07, 1.1),
           rot=(0, 90, 0), seg=8)
    b.part("box", cloth, None, loc=(0, -0.10, -0.80), size=(0.90, 0.04, 1.6), bevel=0.01)
    b.part("box", cloth, None, loc=(0, -0.10, -1.60), size=(0.636, 0.04, 0.636), rot=(0, 45, 0), bevel=0.01)
    b.part("box", mat("banner_mark", "#f6f8ff"), None, loc=(0, -0.125, -0.75), size=(0.34, 0.02, 0.34), rot=(0, 45, 0),
           bevel=0.01)
    return b.finish()


def build_door():
    b = Builder("door")
    stone = mat("door_stone", "#566080")
    wood, wood_d = mat("door_wood", "#a5492f"), mat("door_wood_dark", "#8f3f29")
    iron = mat("iron", "#3a3f52", rough=0.5, metal=0.3)
    b.part("box", stone, None, loc=(-1.15, 0, 1.5), size=(0.40, 1.0, 3.0), bevel=0.05)
    b.part("box", stone, None, loc=(1.15, 0, 1.5), size=(0.40, 1.0, 3.0), bevel=0.05)
    b.part("box", stone, None, loc=(0, 0, 3.2), size=(2.7, 1.0, 0.45), bevel=0.07)
    for i, x in enumerate((-0.71, -0.24, 0.24, 0.71)):
        b.part("box", wood if i % 2 == 0 else wood_d, None, loc=(x, -0.30, 1.5), size=(0.45, 0.14, 3.0), bevel=0.03)
    for z in (0.7, 2.3):
        b.part("box", iron, None, loc=(0, -0.39, z), size=(1.9, 0.05, 0.16), bevel=0.02)
    b.part("cyl", mat("gold", "#f4b942", rough=0.45, metal=0.25), None, loc=(0.55, -0.42, 1.5), size=(0.30, 0.30, 0.05),
           rot=(90, 0, 0), seg=12)
    return b.finish()


def build_pillar():
    b = Builder("pillar")
    stone, cap = mat("brick_b", "#96795f"), mat("cap", "#4b5570")
    b.part("box", cap, None, loc=(0, 0, 0.2), size=(1.2, 1.2, 0.4), bevel=0.06)
    b.part("box", stone, None, loc=(0, 0, 2.2), size=(0.9, 0.9, 3.6), bevel=0.08)
    b.part("box", cap, None, loc=(0, 0, 4.2), size=(1.25, 1.25, 0.45), bevel=0.07)
    return b.finish()


# ---------------------------------------------------------------- 놓기와 찍기
def put(ob, loc, rot_z=0.0, scale=1.0):
    ob.location = loc
    ob.rotation_euler = (0, 0, math.radians(rot_z))
    ob.scale = (scale, scale, scale)
    return ob


def dup(ob, loc, rot_z=0.0, scale=1.0):
    o = ob.copy()
    sc.collection.objects.link(o)
    return put(o, loc, rot_z, scale)


def clone_char(char, loc, face_to=None, rot_z=0.0, pose=None):
    arm, ob = char
    a2 = arm.copy()
    a2.animation_data_clear()
    o2 = ob.copy()
    sc.collection.objects.link(a2)
    sc.collection.objects.link(o2)
    o2.parent = a2
    o2.modifiers["Armature"].object = a2
    a2.hide_render = False
    o2.hide_render = False
    if face_to is not None:
        rot_z = math.degrees(math.atan2(face_to[0] - loc[0], -(face_to[1] - loc[1])))
    put(a2, (loc[0], loc[1], 0.0), rot_z)
    set_pose(a2, pose or {})
    return a2, o2


def look_at(ob, target):
    ob.rotation_euler = (Vector(target) - ob.location).to_track_quat("-Z", "Y").to_euler()


def add_light(name, kind, loc, energy, color, target=None, **kw):
    data = bpy.data.lights.new(name, kind)
    data.energy = energy
    data.color = color
    for k, v in kw.items():
        try:
            setattr(data, k, v)
        except Exception as exc:
            print("NOTE light attr", k, type(exc).__name__)
    ob = bpy.data.objects.new(name, data)
    sc.collection.objects.link(ob)
    ob.location = loc
    if target is not None:
        look_at(ob, target)
    return ob


def setup_render(width, height):
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = width
    sc.render.resolution_y = height
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    for key, val in (("taa_render_samples", 64), ("use_raytracing", True), ("use_shadows", True)):
        try:
            setattr(sc.eevee, key, val)
        except Exception as exc:
            print("NOTE eevee attr", key, type(exc).__name__)
    for vt in ("AgX", "Filmic", "Standard"):
        try:
            sc.view_settings.view_transform = vt
            break
        except Exception:
            continue
    for look in ("AgX - Punchy", "Punchy", "Medium High Contrast", "None"):
        try:
            sc.view_settings.look = look
            break
        except Exception:
            continue
    print("NOTE view", sc.view_settings.view_transform, "/", sc.view_settings.look)
    world = bpy.data.worlds.new("world")
    try:
        world.use_nodes = True
    except Exception:
        pass
    bg = next((n for n in world.node_tree.nodes if n.type == "BACKGROUND"), None)
    if bg is not None:
        bg.inputs[0].default_value = (0.045, 0.05, 0.085, 1.0)
        bg.inputs[1].default_value = 1.0
    sc.world = world


def aim(cam, loc, target, hfov):
    cam.location = loc
    look_at(cam, target)
    cam.data.angle = math.radians(hfov)
    sc.camera = cam
    bpy.context.view_layer.update()


def scr(cam, p):
    """월드 좌표 -> 그림 안의 자리 (왼쪽 위가 0,0 / 오른쪽 아래가 1,1)."""
    co = world_to_camera_view(sc, cam, Vector(p))
    return [round(co.x, 5), round(1.0 - co.y, 5)]


def render(path):
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("RENDER", os.path.basename(path), os.path.exists(path))


def build_room():
    r = {}
    r["floor"] = build_floor(-8, 12, -12, 6)
    r["wall_back"] = put(build_wall("wall_back", 21.0), (-8.5, 6.4, 0))
    r["wall_left"] = put(build_wall("wall_left", 18.4), (-8.4, -12.0, 0), 90)
    r["door"] = put(build_door(), (6.0, 6.05, 0))
    r["pillar"] = put(build_pillar(), (-8.35, 6.35, 0))
    r["pillar2"] = dup(r["pillar"], (8.9, 6.2, 0))
    torch = put(build_torch(), (-4.6, 6.0, 2.3))
    r["torches"] = [torch, dup(torch, (3.4, 6.0, 2.3)), dup(torch, (-8.0, -1.6, 2.3), 90), dup(torch, (10.6, 6.0, 2.3))]
    r["banner"] = put(build_banner("banner_blue", "#2f6fe4"), (-2.0, 6.0, 3.7))
    r["banner2"] = dup(r["banner"], (1.0, 6.0, 3.7))
    r["banner3"] = put(build_banner("banner_red", "#d2453a"), (-8.0, 2.4, 3.7), 90)
    r["chest"] = put(build_chest(), (-6.3, 4.6, 0), -20)
    r["barrel"] = put(build_barrel(), (-4.5, 5.0, 0))
    r["barrel2"] = dup(r["barrel"], (-7.2, 1.0, 0))
    r["barrel3"] = dup(r["barrel"], (10.9, 4.9, 0))
    r["crate"] = put(build_crate(), (-1.7, 5.0, 0), 8)
    r["crate2"] = dup(r["crate"], (-0.6, 5.1, 0), -12)
    r["crate3"] = dup(r["crate"], (-1.15, 5.05, 0.9), 20, 0.85)
    r["crate4"] = dup(r["crate"], (9.8, 5.1, 0), 14)
    stack = [(0, 0, 0.03 + i * 0.056, 0) for i in range(6)] + [(0.34, 0.1, 0.03 + i * 0.056, 0) for i in range(3)]
    r["coins_a"] = put(build_coins("coin_stack", stack), (-5.1, 3.9, 0))
    loose = [(0, 0, 0.03, 0), (0.55, 0.35, 0.03, 0), (-0.35, 0.5, 0.03, 0), (0.25, -0.4, 0.03, 0), (0.1, 0.12, 0.085, 0)]
    r["coins_b"] = put(build_coins("coins_loose", loose), (-2.5, -2.9, 0))
    objs = []
    for v in r.values():
        objs.extend(v if isinstance(v, list) else [v])
    return r, objs


def light_room(room):
    """해, 뒤쪽 푸른 빛, 그림자 없는 채움 빛, 횃불마다 점광원. 불꽃 자리를 돌려준다."""
    add_light("sun", "SUN", (7, -9, 13), 3.4, (1.0, 0.90, 0.76), target=(0, 0, 0), angle=math.radians(7))
    add_light("rim", "SUN", (-9, 7, 6), 1.0, (0.50, 0.62, 1.0), target=(0, 0, 0), angle=math.radians(10))
    add_light("fill", "SUN", (8, -21, 15), 0.45, (0.80, 0.86, 1.0), target=(0, 0, 0), use_shadow=False)
    bpy.context.view_layer.update()
    flames = []
    for i, t in enumerate(room["torches"]):
        flames.append(t.matrix_world @ Vector((0, -0.40, 0.62)))
        add_light("torch_light_%d" % i, "POINT", t.matrix_world @ Vector((0, -0.62, 0.66)), 380.0, (1.0, 0.60, 0.30),
                  shadow_soft_size=0.25)
    return flames


def slash_points(hero, target, cam):
    """칼 궤적(초승달)을 3D로 잡아 그림 좌표로 옮긴다."""
    h = Vector((hero[0], hero[1], 1.05))
    fwd = Vector((target[0] - hero[0], target[1] - hero[1], 0.0)).normalized()
    left = Vector((-fwd.y, fwd.x, 0.0))
    side = (left * 0.92 - Vector((0, 0, 0.38))).normalized()  # 오른쪽 위에서 왼쪽 아래로 긋는다
    outer, inner = [], []
    n = 28
    for i in range(n + 1):
        t = i / n
        a = math.radians(-28 + 108 * t)  # 주인공 몸을 가리지 않게 앞쪽 절반만 그린다
        thick = 0.66 * math.sin(math.pi * t) ** 0.8
        d = fwd * math.cos(a) + side * math.sin(a)
        outer.append(scr(cam, h + d * 2.05))
        inner.append(scr(cam, h + d * (2.05 - thick)))
    return outer + inner[::-1]


def main():
    hero = build_hero("face")  # 12/11 사용자가 고른 주인공: 후보 C, 얼굴이 보이는 검사
    skels = {v: build_skeleton(v, c) for v, c in (("minion", "#8a2f45"), ("warrior", "#6a45b8"), ("mage", "#2d5fd8"),
                                                  ("rogue", "#3f8f4f"))}
    export_glb(os.path.join(OUT, "hero.glb"), [hero[0], hero[1]])
    for v, ch in skels.items():
        export_glb(os.path.join(OUT, "skeleton_" + v + ".glb"), [ch[0], ch[1]])
    room, room_objs = build_room()
    export_glb(os.path.join(OUT, "dungeon_props.glb"), room_objs)

    setup_render(1600, 1000)
    flames = light_room(room)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    for ch in [hero] + list(skels.values()):
        ch[0].hide_render = True
        ch[1].hide_render = True

    # 1) 캐릭터를 나란히 세운 그림
    names = [("검사 (주인공)", hero, LINE_SWORD, 24), ("해골 병사", skels["minion"], LINE_MINION, 14),
             ("해골 전사", skels["warrior"], LINE_SWORD, 10), ("해골 마법사", skels["mage"], LINE_MAGE, -8),
             ("해골 도적", skels["rogue"], LINE_ROGUE, -14)]
    line = []
    for i, (label, ch, pose, turn) in enumerate(names):
        x = -4.0 + i * 2.0
        line.append((label, x, clone_char(ch, (x, 0.5), rot_z=turn, pose=pose)))
    room["coins_b"].hide_render = True
    aim(cam, (0.0, -12.5, 3.0), (0.0, 0.5, 0.55), 44)
    labels = [{"text": label, "at": scr(cam, (x, -0.55, 0.0))} for label, x, _c in line]
    with open(os.path.join(RENDER_DIR, "lineup_anchors.json"), "w", encoding="utf-8") as fh:
        json.dump({"labels": labels, "flames": [scr(cam, f) for f in flames]}, fh, ensure_ascii=False)
    render(os.path.join(RENDER_DIR, "lineup_raw.png"))
    for _l, _x, c in line:
        c[0].hide_render = True
        c[1].hide_render = True
    room["coins_b"].hide_render = False

    # 2) 게임 한 장면
    hero_at, hit_at = (-3.1, -0.2), (-0.5, -1.2)
    spots = [("rogue", (2.2, 2.6), RUN_0, 2.25, 0.8), ("warrior", (4.8, -0.8), RUN_8, 2.5, 1.0),
             ("mage", (6.2, 3.4), CAST, 3.0, 1.0)]
    clone_char(hero, hero_at, face_to=hit_at, pose=ATK_HIT)
    clone_char(skels["minion"], hit_at, face_to=hero_at, pose=HIT_BACK)
    for key, at, pose, _h, _hp in spots:
        clone_char(skels[key], at, face_to=hero_at, pose=pose)
    dead_at = (-3.4, -3.7)
    dead = clone_char(skels["minion"], dead_at, rot_z=140, pose=FALL_END)
    dead[1].data = dead[1].data.copy()  # 쓰러진 해골은 눈빛을 끈다
    for i, m in enumerate(dead[1].data.materials):
        if m is not None and m.name == "s_glow":
            dead[1].data.materials[i] = MATS["s_dark"]
    put(ring("ring_hero", 0.95, 0.80, mat("fx_ring_hero", "#58c8ff", emit=2.4)), (hero_at[0], hero_at[1], 0))
    put(ring("ring_target", 0.95, 0.80, mat("fx_ring_target", "#ff5548", emit=2.4)), (hit_at[0], hit_at[1], 0))
    aim(cam, (6.36, -16.68, 12.18), (-0.2, 0.6, 0.9), 43.5)
    anchors = {
        "hero": {"head": scr(cam, (hero_at[0], hero_at[1] - 0.2, 2.5)), "feet": scr(cam, (hero_at[0], hero_at[1], 0))},
        "target": {"head": scr(cam, (hit_at[0] + 0.1, hit_at[1], 2.25)), "feet": scr(cam, (hit_at[0], hit_at[1], 0)),
                   "hp": 0.35},
        "enemies": [{"name": k, "head": scr(cam, (at[0], at[1], h)), "hp": hp} for k, at, _p, h, hp in spots],
        "flames": [scr(cam, f) for f in flames],
        "dead": scr(cam, (dead_at[0], dead_at[1], 0.5)),
        "coins": scr(cam, (-2.5, -2.9, 0.3)),
        "slash": slash_points(hero_at, hit_at, cam),
    }
    with open(os.path.join(RENDER_DIR, "scene_anchors.json"), "w", encoding="utf-8") as fh:
        json.dump(anchors, fh, ensure_ascii=False)
    render(os.path.join(RENDER_DIR, "scene_raw.png"))
    bpy.context.preferences.filepaths.save_version = 0  # .blend1 같은 여벌을 남기지 않는다
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "sian_scene.blend"))
    print("DONE")


def main_heroes():
    """주인공 후보를 나란히 세워 찍는다. 실행할 때 끝에 heroes를 붙인다."""
    cands = [("A", "지금 그대로", build_knight()), ("B", "듬직한 갑옷 기사", build_hero("stout")),
             ("C", "얼굴이 보이는 검사", build_hero("face")), ("D", "얼음 큐브 머리", build_hero("cube"))]
    minion = build_skeleton("minion", "#8a2f45")
    hdir = os.path.join(OUT, "hero_options")
    os.makedirs(hdir, exist_ok=True)
    for _k, _l, ch in cands:
        export_glb(os.path.join(hdir, ch[1].name + ".glb"), [ch[0], ch[1]])
    room, _objs = build_room()
    room["coins_b"].hide_render = True
    setup_render(1600, 1000)
    flames = light_room(room)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    labels = []
    for i, (key, label, ch) in enumerate(cands):
        x = -4.0 + i * 2.0
        clone_char(ch, (x, 0.5), rot_z=16, pose=LINE_SWORD)
        labels.append({"key": key, "text": label, "x": x})
    clone_char(minion, (4.0, 0.5), rot_z=-10, pose=LINE_MINION)
    labels.append({"key": "", "text": "해골 병사 (견줄 몬스터)", "x": 4.0})
    for ch in [c[2] for c in cands] + [minion]:
        ch[0].hide_render = True
        ch[1].hide_render = True
    aim(cam, (0.0, -12.5, 3.0), (0.0, 0.5, 0.55), 44)
    for lab in labels:
        lab["at"] = scr(cam, (lab["x"], -0.55, 0.0))
    with open(os.path.join(RENDER_DIR, "hero_anchors.json"), "w", encoding="utf-8") as fh:
        json.dump({"labels": labels, "flames": [scr(cam, f) for f in flames]}, fh, ensure_ascii=False)
    render(os.path.join(RENDER_DIR, "hero_lineup_raw.png"))
    # 게임 화면처럼 위에서 내려다본 띠 그림
    sc.render.resolution_y = 500
    aim(cam, (0.0, -11.45, 8.39), (0.0, 0.5, 1.1), 38)
    render(os.path.join(RENDER_DIR, "hero_strip_raw.png"))
    print("DONE heroes")


if "heroes" in ARGS[2:]:
    main_heroes()
else:
    main()

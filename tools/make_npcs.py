r"""
Blender 5.3.1 Articulated Everyday Town NPC Kit (Starling Isles / Windbell02).
Generates 4 genuinely distinct, gender-accurate, everyday-life-inspired original NPCs:
  - npc_0.glb: 小莹 (女) — Glasses, wavy bob & hairpin, cream shirt + sage knit cardigan + pleated skirt + tote + ledger
  - npc_1.glb: 小奇 (女) — Twin braided pigtails + floral ribbons, cream blouse + sage apron dress + herb/snack basket
  - npc_2.glb: 小敏 (女) — High ponytail + red-white kerchief, rolled coral shirt + denim bib skirt + coin pouch + tangerine crate
  - npc_3.glb: 小翔 (男) — Tousled short hair, navy work jacket + white tee + khaki tool belt + pants + boots + brass wrench

Articulation & Godot Node Contract:
  - Authoring space: X right, Y up, Z forward (+Z faces camera in Godot)
  - Separate articulated mesh objects under root Empty:
      `LegL`, `LegR`, `Torso`, `ArmL`, `ArmR`, `Head`, `EyeL`, `EyeR`
    so Godot can parent `LegL` / `LegR` as `body.get_child(0)` / `body.get_child(1)` for promenade walk swing,
    and animate `EyeL` / `EyeR` blinking + `ArmL` / `ArmR` subtle sway!

Run:
  D:\blender.exe --background --factory-startup --python D:\洛克王国\Windbell02\tools\make_npcs.py
"""

import bpy
import bmesh
import math
from math import sin, cos, pi, tau
from mathutils import Vector as V, Euler
from pathlib import Path

OUT_DIR = Path(__file__).resolve().parents[1] / "assets/models/npcs"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m)


def hex_rgba(c: str):
    return [v / 255.0 for v in bytes.fromhex(c)] + [1.0]


def to_blender(p):
    return (p[0], -p[2], p[1])


class PartBuilder:
    def __init__(self, name: str, pivot=(0.0, 0.0, 0.0)):
        self.name = name
        self.pivot = V(pivot)
        self.verts = []
        self.faces = []
        self.colors = []
        self.smooth_flags = []

    def _add_face(self, pts_world, col: str, smooth: bool = True):
        n = len(self.verts)
        for p in pts_world:
            lp = V(p) - self.pivot
            self.verts.append(to_blender(lp))
        self.faces.append(tuple(range(n, len(self.verts))))
        self.colors.append(col)
        self.smooth_flags.append(smooth)

    def ellipsoid(self, center, radii, col: str, rot_euler=(0.0, 0.0, 0.0), u_seg=18, v_seg=12, taper_y=0.0, flatten_bottom=0.0, smooth=True):
        cx, cy, cz = center
        rx, ry, rz = radii
        rot_m = Euler(rot_euler, "XYZ").to_matrix()
        rings = []
        for j in range(v_seg + 1):
            t = pi * (j / float(v_seg) - 0.5)
            st = sin(t)
            ct = cos(t)
            scale_xz = max(0.05, 1.0 - taper_y * st)
            ly = ry * st
            if flatten_bottom > 0.0 and ly < -ry * (1.0 - flatten_bottom):
                ly = -ry * (1.0 - flatten_bottom)
            row = []
            for i in range(u_seg):
                a = tau * i / float(u_seg)
                lx = rx * ct * cos(a) * scale_xz
                lz = rz * ct * sin(a) * scale_xz
                wp = rot_m @ V((lx, ly, lz)) + V((cx, cy, cz))
                row.append(wp)
            rings.append(row)
        for j in range(v_seg):
            r0 = rings[j]
            r1 = rings[j + 1]
            for i in range(u_seg):
                i2 = (i + 1) % u_seg
                if j == 0:
                    self._add_face([r0[i], r1[i2], r1[i]], col, smooth)
                elif j == v_seg - 1:
                    self._add_face([r0[i], r0[i2], r1[i]], col, smooth)
                else:
                    self._add_face([r0[i], r0[i2], r1[i2], r1[i]], col, smooth)

    def box(self, center, half_sizes, col: str, rot_euler=(0.0, 0.0, 0.0), smooth=False):
        cx, cy, cz = center
        hx, hy, hz = half_sizes
        rot_m = Euler(rot_euler, "XYZ").to_matrix()
        corners = [
            (-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
            (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz),
        ]
        pts = [rot_m @ V(c) + V((cx, cy, cz)) for c in corners]
        quads = [
            (0, 3, 2, 1), (4, 5, 6, 7),
            (0, 1, 5, 4), (2, 3, 7, 6),
            (0, 4, 7, 3), (1, 2, 6, 5),
        ]
        for q in quads:
            self._add_face([pts[q[0]], pts[q[1]], pts[q[2]], pts[q[3]]], col, smooth)

    def torus(self, center, major_r, minor_r, col: str, rot_euler=(0.0, 0.0, 0.0), u_seg=20, v_seg=10, arc_angle=tau, smooth=True):
        """Partial or full smooth torus ring (great for glasses frames, headbands, braids, handles)."""
        rot_m = Euler(rot_euler, "XYZ").to_matrix()
        rings = []
        steps = u_seg if abs(arc_angle - tau) < 1e-4 else u_seg + 1
        for i in range(steps):
            u = arc_angle * (i / float(u_seg))
            cu, su = cos(u), sin(u)
            ring = []
            for j in range(v_seg):
                v = tau * j / float(v_seg)
                cv, sv = cos(v), sin(v)
                r = major_r + minor_r * cv
                lp = V((r * cu, minor_r * sv, r * su))
                ring.append(rot_m @ lp + V(center))
            rings.append(ring)
        n_seg = u_seg if abs(arc_angle - tau) < 1e-4 else u_seg
        for i in range(n_seg):
            i2 = (i + 1) % len(rings)
            if abs(arc_angle - tau) >= 1e-4 and i == n_seg - 1 and i2 == 0:
                continue
            r0 = rings[i]
            r1 = rings[i2]
            for j in range(v_seg):
                j2 = (j + 1) % v_seg
                self._add_face([r0[j], r1[j], r1[j2], r0[j2]], col, smooth)

    def loft(self, spine_pts, radii_xy, col_list, segs=16, cap_start=True, cap_end=True, smooth=True):
        n_st = len(spine_pts)
        rings = []
        prev_u = V((1.0, 0.0, 0.0))
        for k in range(n_st):
            p = V(spine_pts[k])
            if k == 0:
                tang = (V(spine_pts[1]) - p).normalized()
            elif k == n_st - 1:
                tang = (p - V(spine_pts[k - 1])).normalized()
            else:
                tang = (V(spine_pts[k + 1]) - V(spine_pts[k - 1])).normalized()
            if tang.length < 1e-5:
                tang = V((0.0, 1.0, 0.0))
            u = prev_u - tang * prev_u.dot(tang)
            if u.length < 1e-4:
                alt = V((0.0, 0.0, 1.0)) if abs(tang.y) > 0.8 else V((0.0, 1.0, 0.0))
                u = tang.cross(alt)
            u.normalize()
            v = tang.cross(u).normalized()
            prev_u = u
            rx, rz = radii_xy[k]
            row = []
            for i in range(segs):
                a = tau * i / float(segs)
                row.append(p + u * (rx * cos(a)) + v * (rz * sin(a)))
            rings.append(row)
        for k in range(n_st - 1):
            r0, r1 = rings[k], rings[k + 1]
            col = col_list[min(k, len(col_list) - 1)]
            for i in range(segs):
                i2 = (i + 1) % segs
                self._add_face([r0[i], r0[i2], r1[i2], r1[i]], col, smooth)
        if cap_start:
            c0 = V(spine_pts[0])
            for i in range(segs):
                i2 = (i + 1) % segs
                self._add_face([c0, rings[0][i2], rings[0][i]], col_list[0], smooth)
        if cap_end:
            c1 = V(spine_pts[-1])
            for i in range(segs):
                i2 = (i + 1) % segs
                self._add_face([c1, rings[-1][i], rings[-1][i2]], col_list[-1], smooth)

    def build_object(self, parent_obj):
        mesh = bpy.data.meshes.new(self.name + "_Mesh")
        bm = bmesh.new()
        bm_verts = [bm.verts.new(v) for v in self.verts]
        bm.verts.ensure_lookup_table()
        col_layer = bm.loops.layers.color.new("Col")

        for f_idx, face_verts in enumerate(self.faces):
            vs = [bm_verts[vi] for vi in face_verts]
            uniq = []
            for vv in vs:
                if vv not in uniq:
                    uniq.append(vv)
            if len(uniq) < 3:
                continue
            try:
                f = bm.faces.new(uniq)
            except ValueError:
                continue
            f.smooth = self.smooth_flags[f_idx]
            rgba = hex_rgba(self.colors[f_idx])
            for lp in f.loops:
                lp[col_layer] = rgba

        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()

        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.location = to_blender(self.pivot)
        obj.parent = parent_obj
        return obj


# Shared palette constants (Cozy everyday Chinese town colors!)
SKIN = "ffd7b3"
BLUSH = "ff9a8a"
EYE_DARK = "2b2436"
EYE_WHITE = "ffffff"
MOUTH = "b85c54"


def add_face_features(head_pb: PartBuilder, eye_l: PartBuilder, eye_r: PartBuilder,
                      face_y: float, hair_col: str, brow_col: str, female: bool = True):
    """Sculpts clean, warm stylized anime face with gentle chin, cute nose, smiling mouth, rosy blush, and eyebrows."""
    # Main head sphere slightly tapered toward cute cheeks/chin
    head_pb.ellipsoid((0.0, face_y, 0.0), (0.315, 0.305, 0.295), SKIN, u_seg=22, v_seg=14, taper_y=-0.06)
    # Cute rounded ears
    for s in (-1, 1):
        head_pb.ellipsoid((s * 0.305, face_y - 0.02, -0.01), (0.045, 0.065, 0.042), SKIN, u_seg=10, v_seg=8)
    # Soft rosy cheeks
    for s in (-1, 1):
        head_pb.ellipsoid((s * 0.175, face_y - 0.068, 0.242), (0.055, 0.030, 0.022), BLUSH, rot_euler=(0.0, s * 0.42, 0.0), u_seg=12, v_seg=8)
    # Tiny nose & warm smile
    head_pb.ellipsoid((0.0, face_y - 0.032, 0.292), (0.022, 0.018, 0.020), "f4b890", u_seg=10, v_seg=6)
    head_pb.loft(
        [(-0.042, face_y - 0.095, 0.268), (0.0, face_y - 0.105, 0.278), (0.042, face_y - 0.095, 0.268)],
        [(0.010, 0.010), (0.012, 0.012), (0.010, 0.010)],
        [MOUTH, MOUTH], segs=8
    )
    # Expressive eyebrows
    for s in (-1, 1):
        head_pb.loft(
            [(s * 0.065, face_y + 0.088, 0.268), (s * 0.125, face_y + 0.096, 0.256), (s * 0.175, face_y + 0.082, 0.232)],
            [(0.012 if not female else 0.008, 0.009), (0.013 if not female else 0.009, 0.009), (0.009, 0.007)],
            [brow_col, brow_col], segs=8
        )
    # Glossy anime eyes (slightly proud on surface so blink scaling never clips)
    for s, epb in [(-1, eye_l), (1, eye_r)]:
        ex = s * 0.122
        ey = face_y + 0.010
        ez = 0.272
        rot_y = s * 0.24
        epb.ellipsoid((ex, ey, ez), (0.046, 0.064 if female else 0.056, 0.026), EYE_DARK, rot_euler=(0.0, rot_y, 0.0), u_seg=14, v_seg=10)
        epb.ellipsoid((ex - s * 0.012, ey + 0.022, ez + 0.020), (0.016, 0.016, 0.012), EYE_WHITE, u_seg=10, v_seg=6)
        epb.ellipsoid((ex + s * 0.012, ey - 0.018, ez + 0.020), (0.009, 0.009, 0.008), EYE_WHITE, u_seg=8, v_seg=6)
        if female:
            # Soft subtle upper lash line
            epb.ellipsoid((ex + s * 0.010, ey + 0.056, ez + 0.008), (0.050, 0.014, 0.016), hair_col, rot_euler=(0.0, rot_y, -s * 0.16), u_seg=10, v_seg=6)


def make_leg_pair(leg_l: PartBuilder, leg_r: PartBuilder, hip_y: float,
                  upper_col: str, sock_col: str, shoe_col: str, sole_col: str,
                  width: float = 0.092, stride_x: float = 0.125):
    for s, pb in [(-1, leg_l), (1, leg_r)]:
        lx = s * stride_x
        # Upper leg / trousers or tights
        pb.loft(
            [(lx, hip_y, 0.0), (lx, hip_y - 0.19, 0.0), (lx, 0.22, 0.0)],
            [(width * 0.98, width * 0.98), (width * 0.88, width * 0.88), (width * 0.78, width * 0.78)],
            [upper_col, sock_col], segs=14
        )
        # Calf / sock cuff
        pb.loft(
            [(lx, 0.25, 0.0), (lx, 0.13, 0.0)],
            [(width * 0.82, width * 0.82), (width * 0.78, width * 0.78)],
            [sock_col], segs=12
        )
        # Cute stylized boot / shoe + sturdy sole touching Y=0
        pb.ellipsoid((lx, 0.085, 0.032), (width * 0.95, 0.082, 0.135), shoe_col, u_seg=14, v_seg=10, flatten_bottom=0.35)
        pb.ellipsoid((lx, 0.024, 0.035), (width * 0.98, 0.024, 0.140), sole_col, u_seg=14, v_seg=6)


def make_arm(pb: PartBuilder, side: int, shoulder: tuple, sleeve_col: str, cuff_col: str,
             pose_dx: float = 0.05, pose_dy: float = -0.34, pose_dz: float = 0.04, r_scale: float = 1.0):
    sx, sy, sz = shoulder
    p_mid = (sx + side * (pose_dx * 0.65), sy + pose_dy * 0.52, sz + pose_dz * 0.45)
    p_end = (sx + side * pose_dx, sy + pose_dy, sz + pose_dz)
    pb.loft(
        [shoulder, p_mid, p_end],
        [(0.068 * r_scale, 0.068 * r_scale), (0.060 * r_scale, 0.060 * r_scale), (0.054 * r_scale, 0.054 * r_scale)],
        [sleeve_col, cuff_col], segs=12
    )
    pb.ellipsoid((p_end[0], p_end[1] - 0.03, p_end[2] + 0.015), (0.054 * r_scale, 0.058 * r_scale, 0.056 * r_scale), SKIN, u_seg=12, v_seg=8)
    return p_end


# =============================================================================
# NPC 0: 小莹 (女) — 研究所记账姑娘（细框眼镜 + 齐肩微卷发发卡 + 青绿针织开衫裙 + 书本 + 帆布包）
# =============================================================================
def build_npc_0_xiaoying(root):
    hip_y = 0.58
    face_y = 1.46

    leg_l = PartBuilder("LegL", pivot=(-0.115, hip_y, 0.0))
    leg_r = PartBuilder("LegR", pivot=(0.115, hip_y, 0.0))
    make_leg_pair(leg_l, leg_r, hip_y, "fff3e2", "fff3e2", "6b483b", "452c24", width=0.078, stride_x=0.115)

    torso = PartBuilder("Torso", pivot=(0.0, 0.90, 0.0))
    # Cream blouse core + sage cardigan vest + cozy A-line chestnut pleated skirt
    torso.loft(
        [(0.0, 0.54, 0.0), (0.0, 0.72, 0.0), (0.0, 0.88, 0.0)],
        [(0.28, 0.25), (0.24, 0.21), (0.18, 0.16)],
        ["7c5a4a", "7c5a4a"], segs=20
    )
    # Waistband & cream shirt collar
    torso.ellipsoid((0.0, 0.88, 0.0), (0.185, 0.042, 0.165), "593f33", u_seg=18, v_seg=8)
    torso.loft(
        [(0.0, 0.87, 0.0), (0.0, 1.03, 0.0), (0.0, 1.18, 0.0)],
        [(0.175, 0.155), (0.182, 0.158), (0.145, 0.130)],
        ["fff5e4", "659a82"], segs=18
    )
    # Open sage-green cardigan panels (smooth tapered shoulder-to-hem wrap + neat buttons)
    for s in (-1, 1):
        torso.ellipsoid((s * 0.105, 1.01, 0.055), (0.088, 0.165, 0.115), "659a82", rot_euler=(0.0, s * 0.18, 0.0), u_seg=14, v_seg=10)
    torso.ellipsoid((0.0, 1.02, -0.055), (0.194, 0.165, 0.120), "659a82", u_seg=16, v_seg=10)
    # Soft white neck & cream ribbon
    torso.loft([(0.0, 1.16, 0.0), (0.0, 1.24, 0.0)], [(0.072, 0.072), (0.068, 0.068)], [SKIN], segs=12)
    torso.ellipsoid((0.0, 1.14, 0.145), (0.050, 0.028, 0.026), "e39a58", u_seg=10, v_seg=8)
    # Crossbody strap + cozy canvas tote bag on left hip
    torso.torus((0.0, 0.92, 0.0), 0.21, 0.016, "b88c5e", rot_euler=(0.15, 0.0, 0.72), u_seg=22, v_seg=8)
    torso.box((-0.23, 0.70, -0.04), (0.050, 0.118, 0.098), "dfc394", rot_euler=(0.0, 0.12, 0.10))
    torso.box((-0.23, 0.76, -0.04), (0.054, 0.038, 0.102), "b88c5e", rot_euler=(0.0, 0.12, 0.10))

    # Arms (left arm cradles tan ledger notebook smoothly against chest/forearm!)
    arm_l = PartBuilder("ArmL", pivot=(-0.21, 1.14, 0.0))
    end_l = make_arm(arm_l, -1, (-0.21, 1.14, 0.0), "659a82", "5a8a74", pose_dx=0.06, pose_dy=-0.24, pose_dz=0.14, r_scale=0.88)
    # Tan accounting ledger book cradled comfortably flat against forearm
    arm_l.box((end_l[0] + 0.08, end_l[1] + 0.07, end_l[2] + 0.02), (0.095, 0.118, 0.028), "c98d4b", rot_euler=(0.35, -0.45, 0.20))
    arm_l.box((end_l[0] + 0.08, end_l[1] + 0.07, end_l[2] + 0.03), (0.086, 0.108, 0.020), "fff8e6", rot_euler=(0.35, -0.45, 0.20))

    arm_r = PartBuilder("ArmR", pivot=(0.21, 1.14, 0.0))
    make_arm(arm_r, 1, (0.21, 1.14, 0.0), "659a82", "5a8a74", pose_dx=0.05, pose_dy=-0.30, pose_dz=0.04, r_scale=0.88)

    head = PartBuilder("Head", pivot=(0.0, 1.24, 0.0))
    eye_l = PartBuilder("EyeL", pivot=(-0.122, face_y + 0.010, 0.272))
    eye_r = PartBuilder("EyeR", pivot=(0.122, face_y + 0.010, 0.272))
    hair_col = "5c3c34"
    add_face_features(head, eye_l, eye_r, face_y, hair_col, hair_col, female=True)

    # Chin/shoulder-length wavy bob hair + gold hairpin + round glasses!
    head.ellipsoid((0.0, face_y + 0.055, -0.045), (0.352, 0.325, 0.340), hair_col, u_seg=22, v_seg=14)
    # Soft wavy side hair locks curving gently to shoulders
    for s in (-1, 1):
        head.loft(
            [(s * 0.26, face_y + 0.12, 0.08), (s * 0.31, face_y - 0.08, 0.06), (s * 0.29, face_y - 0.26, 0.04)],
            [(0.10, 0.12), (0.11, 0.13), (0.07, 0.09)],
            [hair_col, hair_col], segs=12
        )
    # Soft back hair curtain
    head.loft(
        [(0.0, face_y + 0.08, -0.18), (0.0, face_y - 0.12, -0.22), (0.0, face_y - 0.26, -0.20)],
        [(0.32, 0.16), (0.34, 0.14), (0.29, 0.10)],
        [hair_col, hair_col], segs=16
    )
    # Sweet parted bangs
    for b_i in range(-2, 3):
        head.ellipsoid((b_i * 0.088, face_y + 0.21 - abs(b_i) * 0.018, 0.23 - abs(b_i) * 0.025),
                       (0.082, 0.105, 0.075), hair_col, rot_euler=(0.35, b_i * 0.15, b_i * 0.18), u_seg=10, v_seg=8)
    # Gold side hairpin
    head.box((-0.24, face_y + 0.14, 0.21), (0.048, 0.015, 0.015), "ffd45e", rot_euler=(0.2, 0.4, 0.35))
    # Cute round thin gold-wire spectacles!
    for s in (-1, 1):
        head.torus((s * 0.122, face_y + 0.008, 0.305), 0.072, 0.008, "e6b850",
                   rot_euler=(pi * 0.5, s * 0.22, 0.0), u_seg=18, v_seg=6)
    head.box((0.0, face_y + 0.012, 0.312), (0.046, 0.007, 0.007), "e6b850")

    for pb in (leg_l, leg_r, torso, arm_l, arm_r, head, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# NPC 1: 小奇 (女) — 诊所花房手巧姑娘（双麻花辫 + 碎花发带 + 淡绿围裙长裙 + 竹篮茶点）
# =============================================================================
def build_npc_1_xiaoqi(root):
    hip_y = 0.57
    face_y = 1.44

    leg_l = PartBuilder("LegL", pivot=(-0.112, hip_y, 0.0))
    leg_r = PartBuilder("LegR", pivot=(0.112, hip_y, 0.0))
    make_leg_pair(leg_l, leg_r, hip_y, "fff0d8", "fff0d8", "8c543e", "573324", width=0.076, stride_x=0.112)

    torso = PartBuilder("Torso", pivot=(0.0, 0.88, 0.0))
    # Long cozy sage-green apron skirt + white ruffled hem + soft butter-cream blouse
    torso.loft(
        [(0.0, 0.46, 0.0), (0.0, 0.68, 0.0), (0.0, 0.86, 0.0)],
        [(0.32, 0.29), (0.26, 0.24), (0.18, 0.16)],
        ["6eb07a", "6eb07a"], segs=22
    )
    # Trim slim white apron panel hugging the front of the sage-green skirt cleanly (not protruding!)
    torso.loft(
        [(0.0, 0.50, 0.05), (0.0, 0.68, 0.045), (0.0, 0.85, 0.035)],
        [(0.18, 0.23), (0.15, 0.19), (0.12, 0.14)],
        ["fff6e3", "fff6e3"], segs=16
    )
    torso.box((0.0, 0.69, 0.20), (0.078, 0.048, 0.018), "f5cfa6", rot_euler=(-0.18, 0.0, 0.0))
    torso.box((0.035, 0.75, 0.20), (0.012, 0.055, 0.010), "c47b45", rot_euler=(-0.18, 0.0, -0.22))
    # Back apron tie bow
    torso.ellipsoid((0.0, 0.86, -0.172), (0.072, 0.042, 0.032), "fff6e3", u_seg=12, v_seg=8)
    # Butter-cream blouse & collar + bib straps
    torso.loft(
        [(0.0, 0.86, 0.0), (0.0, 1.02, 0.0), (0.0, 1.16, 0.0)],
        [(0.172, 0.152), (0.180, 0.156), (0.140, 0.125)],
        ["ffecc8", "ffecc8"], segs=18
    )
    torso.loft([(0.0, 1.15, 0.0), (0.0, 1.22, 0.0)], [(0.070, 0.070), (0.066, 0.066)], [SKIN], segs=12)
    for s in (-1, 1):
        torso.box((s * 0.095, 1.01, 0.145), (0.034, 0.155, 0.025), "6eb07a")

    arm_l = PartBuilder("ArmL", pivot=(-0.21, 1.12, 0.0))
    make_arm(arm_l, -1, (-0.21, 1.12, 0.0), "ffecc8", "f7d5a8", pose_dx=0.05, pose_dy=-0.30, pose_dz=0.04, r_scale=0.86)

    arm_r = PartBuilder("ArmR", pivot=(0.21, 1.12, 0.0))
    end_r = make_arm(arm_r, 1, (0.21, 1.12, 0.0), "ffecc8", "f7d5a8", pose_dx=0.08, pose_dy=-0.27, pose_dz=0.11, r_scale=0.86)
    # Cute woven herb/biscuit basket on right forearm!
    bx, by, bz = end_r[0] + 0.04, end_r[1] - 0.10, end_r[2] + 0.04
    arm_r.ellipsoid((bx, by, bz), (0.115, 0.085, 0.105), "d4964c", u_seg=14, v_seg=10, flatten_bottom=0.30)
    arm_r.torus((bx, by + 0.06, bz), 0.105, 0.016, "b87935", rot_euler=(0.0, pi * 0.5, pi * 0.5), u_seg=14, v_seg=6, arc_angle=pi)
    # Herbs & golden honey biscuits peeking out of basket
    arm_r.ellipsoid((bx - 0.03, by + 0.06, bz + 0.02), (0.055, 0.042, 0.045), "79c765", u_seg=10, v_seg=8)
    arm_r.ellipsoid((bx + 0.04, by + 0.06, bz - 0.01), (0.045, 0.035, 0.045), "ffd166", u_seg=10, v_seg=8)

    head = PartBuilder("Head", pivot=(0.0, 1.22, 0.0))
    eye_l = PartBuilder("EyeL", pivot=(-0.122, face_y + 0.010, 0.272))
    eye_r = PartBuilder("EyeR", pivot=(0.122, face_y + 0.010, 0.272))
    hair_col = "784836"
    add_face_features(head, eye_l, eye_r, face_y, hair_col, hair_col, female=True)

    # Hair cap + cute middle-part bangs + twin braided pigtails with coral floral hair ties!
    head.ellipsoid((0.0, face_y + 0.06, -0.045), (0.348, 0.320, 0.335), hair_col, u_seg=22, v_seg=14)
    for b_i in (-2, -1, 1, 2):
        head.ellipsoid((b_i * 0.095, face_y + 0.20, 0.23 - abs(b_i) * 0.025),
                       (0.085, 0.105, 0.072), hair_col, rot_euler=(0.32, b_i * 0.18, b_i * 0.24), u_seg=10, v_seg=8)
    # Braided pigtails over shoulders + coral ribbon ties
    for s in (-1, 1):
        head.ellipsoid((s * 0.32, face_y - 0.05, -0.06), (0.072, 0.065, 0.072), "ff8f7a", u_seg=10, v_seg=8)
        for seg_i in range(4):
            by_i = face_y - 0.13 - seg_i * 0.085
            bz_i = -0.02 + seg_i * 0.032
            r_seg = 0.066 - seg_i * 0.008
            head.ellipsoid((s * (0.31 + sin(seg_i) * 0.015), by_i, bz_i), (r_seg, 0.058, r_seg), hair_col, u_seg=10, v_seg=8)
        head.ellipsoid((s * 0.30, face_y - 0.42, 0.08), (0.042, 0.042, 0.042), "ff8f7a", u_seg=8, v_seg=6)
    # Soft floral cloth headband
    head.torus((0.0, face_y + 0.16, 0.02), 0.32, 0.024, "ff9e8a", rot_euler=(-0.38, 0.0, 0.0), u_seg=20, v_seg=8, arc_angle=pi)

    for pb in (leg_l, leg_r, torso, arm_l, arm_r, head, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# NPC 2: 小敏 (女) — 集市摆摊姑娘（高马尾+红白发带 + 挽袖柑橘衬衫 + 牛仔背带裙 + 腰包 + 橘子筐）
# =============================================================================
def build_npc_2_xiaomin(root):
    hip_y = 0.58
    face_y = 1.46

    leg_l = PartBuilder("LegL", pivot=(-0.118, hip_y, 0.0))
    leg_r = PartBuilder("LegR", pivot=(0.118, hip_y, 0.0))
    make_leg_pair(leg_l, leg_r, hip_y, "fff6eb", "fff6eb", "a84e38", "592f28", width=0.080, stride_x=0.118)

    torso = PartBuilder("Torso", pivot=(0.0, 0.90, 0.0))
    # Denim-navy overall skirt + coral shirt + coin pouch fanny bag!
    torso.loft(
        [(0.0, 0.56, 0.0), (0.0, 0.74, 0.0), (0.0, 0.88, 0.0)],
        [(0.28, 0.25), (0.24, 0.21), (0.18, 0.16)],
        ["385c7d", "385c7d"], segs=20
    )
    # Coral rolled-sleeve shirt
    torso.loft(
        [(0.0, 0.87, 0.0), (0.0, 1.03, 0.0), (0.0, 1.18, 0.0)],
        [(0.175, 0.155), (0.184, 0.158), (0.144, 0.128)],
        ["f0805c", "f0805c"], segs=18
    )
    # Denim bib + straps + brass clasps
    torso.box((0.0, 0.98, 0.145), (0.11, 0.10, 0.025), "385c7d")
    for s in (-1, 1):
        torso.box((s * 0.095, 1.04, 0.135), (0.028, 0.13, 0.022), "385c7d")
        torso.ellipsoid((s * 0.095, 1.06, 0.158), (0.018, 0.018, 0.012), "ffd45e", u_seg=8, v_seg=6)
    # Market coin fanny pouch at waist!
    torso.box((0.12, 0.86, 0.175), (0.085, 0.055, 0.042), "e6a449", rot_euler=(0.0, -0.35, 0.0))
    torso.loft([(0.0, 1.16, 0.0), (0.0, 1.24, 0.0)], [(0.072, 0.072), (0.068, 0.068)], [SKIN], segs=12)

    # Arms: left holds bamboo basket of fresh tangerines!
    arm_l = PartBuilder("ArmL", pivot=(-0.21, 1.14, 0.0))
    end_l = make_arm(arm_l, -1, (-0.21, 1.14, 0.0), "f0805c", SKIN, pose_dx=0.06, pose_dy=-0.27, pose_dz=0.13, r_scale=0.88)
    cx, cy, cz = end_l[0] - 0.02, end_l[1] - 0.04, end_l[2] + 0.08
    arm_l.loft([(cx, cy - 0.08, cz), (cx, cy + 0.06, cz)], [(0.11, 0.10), (0.145, 0.13)], ["c98b44", "e0a255"], segs=14)
    # Bright juicy oranges inside crate
    for ox, oy, oz in [(-0.04, 0.06, 0.0), (0.04, 0.06, 0.02), (0.0, 0.07, -0.04), (0.0, 0.10, 0.01)]:
        arm_l.ellipsoid((cx + ox, cy + oy, cz + oz), (0.042, 0.038, 0.042), "ff982b", u_seg=10, v_seg=8)
    arm_l.ellipsoid((cx + 0.03, cy + 0.11, cz + 0.03), (0.032, 0.014, 0.018), "4eb85d", rot_euler=(0.3, 0.5, 0.2), u_seg=8, v_seg=6)

    arm_r = PartBuilder("ArmR", pivot=(0.21, 1.14, 0.0))
    make_arm(arm_r, 1, (0.21, 1.14, 0.0), "f0805c", SKIN, pose_dx=0.06, pose_dy=-0.30, pose_dz=0.04, r_scale=0.88)

    head = PartBuilder("Head", pivot=(0.0, 1.24, 0.0))
    eye_l = PartBuilder("EyeL", pivot=(-0.122, face_y + 0.010, 0.272))
    eye_r = PartBuilder("EyeR", pivot=(0.122, face_y + 0.010, 0.272))
    hair_col = "3d2825"
    add_face_features(head, eye_l, eye_r, face_y, hair_col, hair_col, female=True)

    # Sleek pulled-back hair + sporty bangs + bouncy curved HIGH PONYTAIL + red cloth headband!
    head.ellipsoid((0.0, face_y + 0.06, -0.035), (0.340, 0.315, 0.325), hair_col, u_seg=22, v_seg=14)
    for b_i in range(-2, 3):
        head.ellipsoid((b_i * 0.084, face_y + 0.20, 0.23 - abs(b_i) * 0.025),
                       (0.078, 0.095, 0.068), hair_col, rot_euler=(0.32, b_i * 0.14, -0.18), u_seg=10, v_seg=8)
    # Red kerchief headband + tidy side knot bow (clean forehead!)
    head.torus((0.0, face_y + 0.155, 0.015), 0.322, 0.026, "e65548", rot_euler=(-0.38, 0.0, 0.0), u_seg=20, v_seg=8, arc_angle=pi * 1.15)
    head.ellipsoid((0.28, face_y + 0.18, 0.08), (0.052, 0.032, 0.035), "e65548", rot_euler=(0.1, 0.3, -0.45), u_seg=10, v_seg=6)
    # Bouncy arched high ponytail visibly flaring behind & slightly to her right so 3/4 view reads clearly!
    head.ellipsoid((0.02, face_y + 0.22, -0.31), (0.065, 0.065, 0.052), "e65548", u_seg=12, v_seg=8)
    head.loft(
        [(0.02, face_y + 0.22, -0.32), (0.07, face_y + 0.24, -0.48), (0.13, face_y + 0.04, -0.57), (0.16, face_y - 0.19, -0.52)],
        [(0.082, 0.082), (0.125, 0.115), (0.105, 0.095), (0.040, 0.040)],
        ["4f342e", "3d2825", "3d2825"], segs=14
    )

    for pb in (leg_l, leg_r, torso, arm_l, arm_r, head, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# NPC 3: 小翔 (男) — 钟楼兼镇上修理小哥（利落短碎发 + 藏蓝工装夹克 + 白T + 长裤靴子 + 工具腰带 + 铜扳手）
# =============================================================================
def build_npc_3_xiaoxiang(root):
    hip_y = 0.62
    face_y = 1.52  # Noticeably taller male build!

    leg_l = PartBuilder("LegL", pivot=(-0.132, hip_y, 0.0))
    leg_r = PartBuilder("LegR", pivot=(0.132, hip_y, 0.0))
    # Straight work trousers & rugged thick-soled boots (zero skirt!)
    make_leg_pair(leg_l, leg_r, hip_y, "4b474f", "4b474f", "6b3d2c", "33201b", width=0.102, stride_x=0.132)

    torso = PartBuilder("Torso", pivot=(0.0, 0.94, 0.0))
    # Broader male torso: crisp white crew-neck tee + smoothly tailored navy work jacket (NO blocky ovals!)
    torso.loft(
        [(0.0, 0.60, 0.0), (0.0, 0.92, 0.0), (0.0, 1.24, 0.0)],
        [(0.205, 0.170), (0.225, 0.180), (0.180, 0.150)],
        ["f3f0e8", "f3f0e8"], segs=20
    )
    # Tailored navy work jacket back & curved side lapels smoothly hugging the torso
    torso.loft(
        [(0.0, 0.65, -0.025), (0.0, 0.94, -0.028), (0.0, 1.20, -0.020)],
        [(0.228, 0.165), (0.248, 0.175), (0.202, 0.145)],
        ["2f4c70", "2f4c70"], segs=20
    )
    for s in (-1, 1):
        torso.loft(
            [(s * 0.145, 0.66, 0.05), (s * 0.155, 0.95, 0.055), (s * 0.120, 1.20, 0.045)],
            [(0.082, 0.115), (0.088, 0.125), (0.075, 0.105)],
            ["2f4c70", "2f4c70"], segs=14
        )
        # Subtle brass jacket pocket snap
        torso.ellipsoid((s * 0.145, 0.80, 0.170), (0.020, 0.020, 0.010), "ffd45e", u_seg=8, v_seg=6)
    # Clean jacket collar & khaki belt with brass buckle
    torso.torus((0.0, 1.22, 0.0), 0.135, 0.032, "243c59", rot_euler=(0.18, 0.0, 0.0), u_seg=16, v_seg=8, arc_angle=pi * 1.45)
    torso.ellipsoid((0.0, 0.64, 0.0), (0.228, 0.044, 0.188), "9e7244", u_seg=18, v_seg=8)
    torso.box((0.0, 0.64, 0.185), (0.045, 0.034, 0.018), "ffd45e")
    torso.box((-0.19, 0.61, 0.06), (0.040, 0.050, 0.062), "7c5432")
    # Leather tool satchel across back
    torso.box((0.04, 0.92, -0.22), (0.145, 0.145, 0.065), "7c4b30", rot_euler=(0.08, 0.0, -0.10))
    torso.loft([(0.0, 1.22, 0.0), (0.0, 1.30, 0.0)], [(0.082, 0.082), (0.076, 0.076)], [SKIN], segs=12)

    arm_l = PartBuilder("ArmL", pivot=(-0.25, 1.18, 0.0))
    make_arm(arm_l, -1, (-0.25, 1.18, 0.0), "2f4c70", "3d5d85", pose_dx=0.05, pose_dy=-0.34, pose_dz=0.03, r_scale=1.06)

    arm_r = PartBuilder("ArmR", pivot=(0.25, 1.18, 0.0))
    end_r = make_arm(arm_r, 1, (0.25, 1.18, 0.0), "2f4c70", "3d5d85", pose_dx=0.06, pose_dy=-0.30, pose_dz=0.10, r_scale=1.06)
    # Metallic brass wrench held neatly in right hand!
    wx, wy, wz = end_r[0], end_r[1] - 0.03, end_r[2] + 0.04
    arm_r.box((wx, wy, wz + 0.08), (0.020, 0.022, 0.145), "d6b058", rot_euler=(-0.25, 0.0, 0.0))
    arm_r.torus((wx, wy + 0.035, wz + 0.22), 0.046, 0.016, "d6b058", rot_euler=(pi * 0.5, 0.0, pi * 0.3), u_seg=14, v_seg=6, arc_angle=pi * 1.45)

    head = PartBuilder("Head", pivot=(0.0, 1.30, 0.0))
    eye_l = PartBuilder("EyeL", pivot=(-0.122, face_y + 0.010, 0.272))
    eye_r = PartBuilder("EyeR", pivot=(0.122, face_y + 0.010, 0.272))
    hair_col = "362826"
    add_face_features(head, eye_l, eye_r, face_y, hair_col, hair_col, female=False)

    # Tousled short spiky boy hair (short nape, messy energetic top/front tufts!)
    head.ellipsoid((0.0, face_y + 0.075, -0.035), (0.345, 0.312, 0.328), hair_col, u_seg=22, v_seg=14)
    # Short back nape taper
    head.ellipsoid((0.0, face_y - 0.08, -0.18), (0.255, 0.125, 0.140), hair_col, u_seg=14, v_seg=8)
    # Energetic spiky front bangs & crown cowlick
    for b_i, ang_y, ang_z, len_y in [(-2, -0.3, 0.35, 0.11), (-1, -0.15, 0.22, 0.125), (0, 0.0, -0.12, 0.13), (1, 0.15, -0.28, 0.115), (2, 0.32, -0.40, 0.10)]:
        head.ellipsoid((b_i * 0.088, face_y + 0.21, 0.23 - abs(b_i) * 0.025),
                       (0.068, len_y, 0.068), hair_col, rot_euler=(0.45, ang_y, ang_z), u_seg=10, v_seg=8)
    head.ellipsoid((0.04, face_y + 0.34, -0.02), (0.075, 0.095, 0.085), hair_col, rot_euler=(-0.35, 0.1, -0.3), u_seg=10, v_seg=8)

    for pb in (leg_l, leg_r, torso, arm_l, arm_r, head, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# NPC 4: 小剑 (男) — 剑羽少侠（银蓝短发+红金额带 + 藏青剑士短褂+白内衬 + 红腰带金扣 + 背负长剑鞘）
# =============================================================================
def build_npc_4_xiaojian(root):
    hip_y = 0.62
    face_y = 1.52

    leg_l = PartBuilder("LegL", pivot=(-0.132, hip_y, 0.0))
    leg_r = PartBuilder("LegR", pivot=(0.132, hip_y, 0.0))
    make_leg_pair(leg_l, leg_r, hip_y, "2f364a", "2f364a", "292b3b", "1a1b26", width=0.100, stride_x=0.132)
    for s, lpb in [(-1, leg_l), (1, leg_r)]:
        lpb.ellipsoid((s * 0.132, 0.24, 0.0), (0.092, 0.025, 0.092), "ffd45e", u_seg=12, v_seg=6)

    torso = PartBuilder("Torso", pivot=(0.0, 0.94, 0.0))
    # Crisp white high-collar tunic + tailored indigo-navy swordsman vest with gold accents
    torso.loft(
        [(0.0, 0.60, 0.0), (0.0, 0.92, 0.0), (0.0, 1.24, 0.0)],
        [(0.200, 0.168), (0.220, 0.178), (0.176, 0.148)],
        ["f4f5f8", "f4f5f8"], segs=20
    )
    torso.loft(
        [(0.0, 0.65, -0.022), (0.0, 0.94, -0.025), (0.0, 1.20, -0.018)],
        [(0.224, 0.162), (0.244, 0.174), (0.198, 0.142)],
        ["233c69", "233c69"], segs=20
    )
    for s in (-1, 1):
        torso.loft(
            [(s * 0.142, 0.66, 0.05), (s * 0.152, 0.95, 0.055), (s * 0.118, 1.20, 0.045)],
            [(0.080, 0.112), (0.086, 0.122), (0.072, 0.102)],
            ["233c69", "2b4d85"], segs=14
        )
        # Gold-trimmed shoulder guard
        torso.ellipsoid((s * 0.23, 1.20, 0.0), (0.082, 0.046, 0.115), "ffd252", rot_euler=(0.0, 0.0, -s * 0.28), u_seg=12, v_seg=8)
    torso.torus((0.0, 1.23, 0.0), 0.132, 0.030, "1c3157", rot_euler=(0.18, 0.0, 0.0), u_seg=16, v_seg=8, arc_angle=pi * 1.45)
    # Crimson swordsman sash + golden emblem buckle
    torso.ellipsoid((0.0, 0.65, 0.0), (0.228, 0.052, 0.190), "d63c38", u_seg=18, v_seg=8)
    torso.ellipsoid((0.0, 0.65, 0.185), (0.052, 0.044, 0.022), "ffd45e", u_seg=10, v_seg=8)
    torso.loft([(0.0, 1.22, 0.0), (0.0, 1.30, 0.0)], [(0.082, 0.082), (0.076, 0.076)], [SKIN], segs=12)

    # Heroic Sword & Blue-Gold Scabbard slung diagonally across back!
    torso.loft(
        [(-0.26, 0.56, -0.20), (-0.08, 0.88, -0.22), (0.14, 1.26, -0.24)],
        [(0.036, 0.020), (0.042, 0.024), (0.046, 0.026)],
        ["264b8a", "3873bd"], segs=10
    )
    # Hilt crossguard, grip & glowing cyan pommel gem sticking cleanly above right shoulder
    torso.ellipsoid((0.16, 1.30, -0.245), (0.085, 0.022, 0.032), "ffd45e", rot_euler=(0.0, 0.0, -0.58), u_seg=10, v_seg=6)
    torso.loft([(0.17, 1.32, -0.245), (0.26, 1.48, -0.255)], [(0.024, 0.024), (0.020, 0.020)], ["d63c38"], segs=8)
    torso.ellipsoid((0.27, 1.50, -0.258), (0.040, 0.040, 0.040), "74e6ff", u_seg=10, v_seg=6)

    arm_l = PartBuilder("ArmL", pivot=(-0.25, 1.18, 0.0))
    make_arm(arm_l, -1, (-0.25, 1.18, 0.0), "233c69", "4574ba", pose_dx=0.05, pose_dy=-0.34, pose_dz=0.04, r_scale=1.04)

    arm_r = PartBuilder("ArmR", pivot=(0.25, 1.18, 0.0))
    make_arm(arm_r, 1, (0.25, 1.18, 0.0), "233c69", "4574ba", pose_dx=0.05, pose_dy=-0.32, pose_dz=0.08, r_scale=1.04)

    head = PartBuilder("Head", pivot=(0.0, 1.30, 0.0))
    eye_l = PartBuilder("EyeL", pivot=(-0.122, face_y + 0.010, 0.272))
    eye_r = PartBuilder("EyeR", pivot=(0.122, face_y + 0.010, 0.272))
    hair_col = "35496e"
    add_face_features(head, eye_l, eye_r, face_y, hair_col, hair_col, female=False)

    # Cool silver-slate tousled swordsman hair + crimson-gold headband + trailing ribbon
    head.ellipsoid((0.0, face_y + 0.075, -0.035), (0.348, 0.315, 0.330), hair_col, u_seg=22, v_seg=14)
    head.ellipsoid((0.0, face_y - 0.08, -0.18), (0.260, 0.130, 0.145), "263654", u_seg=14, v_seg=8)
    for b_i, ang_y, ang_z, len_y in [(-2, -0.28, 0.38, 0.12), (-1, -0.12, 0.24, 0.135), (0, 0.0, -0.10, 0.14), (1, 0.14, -0.28, 0.12), (2, 0.30, -0.42, 0.105)]:
        head.ellipsoid((b_i * 0.088, face_y + 0.205, 0.23 - abs(b_i) * 0.025),
                       (0.066, len_y, 0.068), "486394", rot_euler=(0.46, ang_y, ang_z), u_seg=10, v_seg=8)
    # Crimson headband + gold crest gem + flowing rear tail ribbon
    head.torus((0.0, face_y + 0.155, 0.005), 0.334, 0.026, "d63c38", rot_euler=(-0.18, 0.0, 0.0), u_seg=22, v_seg=8, arc_angle=tau)
    head.ellipsoid((0.0, face_y + 0.185, 0.332), (0.048, 0.034, 0.020), "ffd45e", u_seg=10, v_seg=6)
    head.loft([(-0.28, face_y + 0.11, -0.16), (-0.40, face_y + 0.04, -0.32), (-0.46, face_y - 0.08, -0.44)],
              [(0.038, 0.012), (0.045, 0.012), (0.015, 0.008)], ["d63c38", "ff594f"], segs=8)

    for pb in (leg_l, leg_r, torso, arm_l, arm_r, head, eye_l, eye_r):
        pb.build_object(root)


BUILDERS = [
    (0, "npc_0_xiaoying", build_npc_0_xiaoying),
    (1, "npc_1_xiaoqi", build_npc_1_xiaoqi),
    (2, "npc_2_xiaomin", build_npc_2_xiaomin),
    (3, "npc_3_xiaoxiang", build_npc_3_xiaoxiang),
    (4, "npc_4_xiaojian", build_npc_4_xiaojian),
]


def export_all():
    for idx, label, fn in BUILDERS:
        clear_scene()
        root = bpy.data.objects.new(label, None)
        bpy.context.collection.objects.link(root)
        fn(root)

        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for ch in bpy.data.objects:
            if ch.parent == root:
                ch.select_set(True)

        out_path = OUT_DIR / f"npc_{idx}.glb"
        bpy.ops.export_scene.gltf(
            filepath=str(out_path),
            use_selection=True,
            export_format="GLB",
            export_yup=True,
            export_apply=False,
            export_materials="NONE",
        )
        verts = sum(len(o.data.vertices) for o in bpy.data.objects if o.type == "MESH")
        faces = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
        parts = [o.name for o in bpy.data.objects if o.type == "MESH"]
        print(f"[NPCS] Exported {out_path.name}: {verts} verts, {faces} faces, parts={parts}")


if __name__ == "__main__":
    export_all()

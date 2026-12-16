r"""
Blender 5.3.1 Extended Original Starling Kit (pet_8 .. pet_13) for 《星灵群岛》:
Generates 6 genuinely distinct body-type, scale, and silhouette starlings:
  - pet_8.glb : 咚咚象 (Grass, Large Heavy) — Big floppy-eared forest elephant w/ ivory tusks, trunk & leaf crown
  - pet_9.glb : 澜尾鱼 (Water, Swimming Fish) — Floating koi-dragonfish with water ripple ring & sweeping veil fins
  - pet_10.glb: 星斑鹿 (Flower, Tall Giraffe) — Towering spotted giraffe (~2.2m tall) w/ blossom ossicones
  - pet_11.glb: 炽岩龟 (Fire, Low Armored)    — Faceted volcanic crystal tortoise w/ magma seams & flame tail
  - pet_12.glb: 琉璃狐 (Flower, Twin-Tail)   — Graceful lavender mystic fox w/ tall ears & twin S-curved tails
  - pet_13.glb: 铃伞水母 (Water, Floating)   — Scalloped glowing bell jellyfish w/ undulating ribbon tentacles

Origin contract:
  - Authoring origin (0,0,0) = Godot body pivot (placed at Y=0.58 inside festival.gd `pet()`)
  - Grounded legs reach y ≈ -0.56 so feet sit cleanly on the floor at Godot Y ≈ 0.02!
  - +Z faces forward/camera in Godot.

Run:
  D:\blender.exe --background --factory-startup --python D:\洛克王国\Windbell02\tools\make_extra_pets.py
"""

import bpy
import bmesh
import math
from math import sin, cos, pi, tau
from mathutils import Vector as V, Euler
from pathlib import Path

OUT_DIR = Path(__file__).resolve().parents[1] / "assets/models/pets"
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

    def torus(self, center, major_r, minor_r, col: str, rot_euler=(0.0, 0.0, 0.0), u_seg=22, v_seg=10, arc_angle=tau, smooth=True):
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
        for i in range(u_seg):
            i2 = (i + 1) % len(rings)
            if abs(arc_angle - tau) >= 1e-4 and i == u_seg - 1 and i2 == 0:
                continue
            r0, r1 = rings[i], rings[i2]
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


def add_glossy_eye(pb: PartBuilder, pos, rx=0.055, ry=0.072, rz=0.030, rot_y=0.0, iris_col="222136", side=1):
    cx, cy, cz = pos
    pb.ellipsoid((cx, cy, cz), (rx, ry, rz), iris_col, rot_euler=(0.0, rot_y, 0.0), u_seg=14, v_seg=10)
    pb.ellipsoid((cx - side * rx * 0.25, cy + ry * 0.32, cz + rz * 0.72), (rx * 0.34, rx * 0.34, rz * 0.45), "ffffff", u_seg=10, v_seg=6)
    pb.ellipsoid((cx + side * rx * 0.28, cy - ry * 0.25, cz + rz * 0.72), (rx * 0.18, rx * 0.18, rz * 0.35), "ffffff", u_seg=8, v_seg=6)


# =============================================================================
# PET 8: 咚咚象 (Grass, Large Forest Elephant — wide, heavy, tusks, trunk, big ears)
# =============================================================================
def build_pet_8_elephant(root):
    SAGE = "78c492"
    DARK_SAGE = "459969"
    LEAF = "348058"
    BELLY = "eef7db"
    IVORY = "fff6dc"
    PINK = "ff9fa6"

    torso = PartBuilder("Torso", pivot=(0.0, 0.0, 0.0))
    # Massive round chunky elephant body
    torso.ellipsoid((0.0, 0.12, -0.08), (0.64, 0.56, 0.72), SAGE, u_seg=22, v_seg=14, flatten_bottom=0.14)
    torso.ellipsoid((0.0, -0.02, 0.06), (0.50, 0.40, 0.52), BELLY, u_seg=18, v_seg=12)
    # Mossy leaf mantle draped over back
    for i in range(6):
        a = -pi * 0.35 + (pi * 0.70) * (i / 5.0)
        torso.ellipsoid((sin(a) * 0.52, 0.48 - abs(a) * 0.12, -0.10 + cos(a) * 0.34), (0.24, 0.12, 0.28), DARK_SAGE, rot_euler=(0.2, a, -a * 0.35), u_seg=12, v_seg=8)
    # Four thick pillar elephant legs resting cleanly at y = -0.56!
    for sx in (-1, 1):
        for sz in (0.28, -0.44):
            lx = sx * 0.36
            torso.loft(
                [(lx, -0.10, sz), (lx * 1.04, -0.35, sz), (lx * 1.06, -0.56, sz)],
                [(0.185, 0.185), (0.175, 0.175), (0.195, 0.205)],
                [SAGE, DARK_SAGE], segs=16
            )
            # Cute cream toenail scallops on front of foot
            for tn in (-1, 0, 1):
                torso.ellipsoid((lx + tn * 0.075, -0.50, sz + 0.175), (0.045, 0.045, 0.032), IVORY, u_seg=10, v_seg=6)

    head = PartBuilder("Head", pivot=(0.0, 0.28, 0.44))
    head.ellipsoid((0.0, 0.32, 0.54), (0.48, 0.44, 0.45), SAGE, u_seg=20, v_seg=14)
    # Cute rosy cheeks
    for s in (-1, 1):
        head.ellipsoid((s * 0.34, 0.22, 0.80), (0.085, 0.048, 0.038), PINK, rot_euler=(0.0, s * 0.48, 0.0), u_seg=10, v_seg=8)
        # Curved ivory tusks!
        head.loft(
            [(s * 0.20, 0.12, 0.82), (s * 0.26, 0.11, 1.00), (s * 0.29, 0.22, 1.12)],
            [(0.055, 0.055), (0.042, 0.042), (0.014, 0.014)],
            [IVORY, IVORY], segs=12
        )

    # Big playful S-curved elephant trunk!
    trunk = PartBuilder("Trunk", pivot=(0.0, 0.22, 0.90))
    trunk.loft(
        [(0.0, 0.22, 0.90), (0.0, 0.06, 1.06), (0.0, -0.06, 1.18), (0.0, 0.06, 1.28), (0.0, 0.18, 1.24)],
        [(0.115, 0.115), (0.092, 0.092), (0.076, 0.076), (0.068, 0.068), (0.078, 0.078)],
        [SAGE, SAGE, DARK_SAGE, DARK_SAGE], segs=14
    )
    trunk.ellipsoid((0.0, 0.19, 1.22), (0.065, 0.045, 0.045), PINK, u_seg=10, v_seg=6)

    # Big floppy ribbed fan ears (EarL, EarR)
    ear_l = PartBuilder("EarL", pivot=(-0.40, 0.36, 0.48))
    ear_r = PartBuilder("EarR", pivot=(0.40, 0.36, 0.48))
    for s, epb in [(-1, ear_l), (1, ear_r)]:
        epb.ellipsoid((s * 0.68, 0.30, 0.40), (0.34, 0.42, 0.10), SAGE, rot_euler=(0.12, s * 0.35, -s * 0.18), u_seg=16, v_seg=12)
        epb.ellipsoid((s * 0.67, 0.29, 0.45), (0.23, 0.30, 0.06), PINK, rot_euler=(0.12, s * 0.35, -s * 0.18), u_seg=14, v_seg=10)

    # Forehead twin leaf crown
    sprout = PartBuilder("SproutTop", pivot=(0.0, 0.72, 0.50))
    for s in (-1, 1):
        sprout.ellipsoid((s * 0.18, 0.80, 0.50), (0.17, 0.07, 0.10), LEAF, rot_euler=(0.2, 0.0, s * 0.45), u_seg=12, v_seg=8)
    sprout.ellipsoid((0.0, 0.78, 0.52), (0.09, 0.09, 0.09), "ffcf56", u_seg=12, v_seg=8)

    tail = PartBuilder("Tail", pivot=(0.0, 0.12, -0.76))
    tail.loft([(0.0, 0.12, -0.76), (0.0, 0.02, -0.92), (0.0, -0.10, -0.98)],
              [(0.048, 0.048), (0.036, 0.036), (0.085, 0.085)], [SAGE, LEAF], segs=10)

    eye_l = PartBuilder("EyeL", pivot=(-0.22, 0.40, 0.90))
    eye_r = PartBuilder("EyeR", pivot=(0.22, 0.40, 0.90))
    for s, epb in [(-1, eye_l), (1, eye_r)]:
        add_glossy_eye(epb, (s * 0.22, 0.40, 0.90), 0.056, 0.072, 0.030, s * 0.30, side=s)

    for pb in (torso, head, trunk, ear_l, ear_r, sprout, tail, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# PET 9: 澜尾鱼 (Water, Graceful Koi-Dragonfish hovering on rippling water ring!)
# =============================================================================
def build_pet_9_koifish(root):
    AQUA = "4ec4ef"
    PEARL = "fff5e8"
    CORAL = "ff8f6b"
    GOLD = "ffe26b"
    FIN_TINT = "94ecff"

    torso = PartBuilder("Torso", pivot=(0.0, 0.08, 0.0))
    # Streamlined S-curved koi fish body
    torso.loft(
        [(0.0, 0.06, 0.54), (0.0, 0.10, 0.30), (0.0, 0.12, 0.0), (0.0, 0.08, -0.32), (0.0, 0.04, -0.58)],
        [(0.18, 0.20), (0.28, 0.30), (0.30, 0.34), (0.21, 0.24), (0.09, 0.12)],
        [PEARL, AQUA, CORAL, AQUA], segs=20
    )
    # Koi markings + dorsal flowing crest + forehead jewel pearl
    torso.ellipsoid((0.08, 0.24, 0.14), (0.16, 0.16, 0.22), CORAL, u_seg=14, v_seg=10)
    torso.ellipsoid((-0.09, 0.20, -0.18), (0.14, 0.13, 0.18), CORAL, u_seg=12, v_seg=8)
    torso.ellipsoid((0.0, 0.31, 0.36), (0.065, 0.065, 0.065), GOLD, u_seg=12, v_seg=8)
    # Flowing dorsal spine fin
    for i in range(4):
        torso.ellipsoid((0.0, 0.38 - i * 0.03, 0.10 - i * 0.16), (0.035, 0.16 - i * 0.02, 0.14), FIN_TINT, rot_euler=(-0.38, 0.0, 0.0), u_seg=10, v_seg=8)
    # Cute dragon-koi whisker barbels (left & right)
    for s in (-1, 1):
        torso.loft(
            [(s * 0.15, 0.02, 0.48), (s * 0.30, -0.02, 0.42), (s * 0.38, 0.06, 0.28)],
            [(0.024, 0.024), (0.018, 0.018), (0.010, 0.010)],
            [GOLD, GOLD], segs=8
        )

    # Sweeping ribbon-like pectoral fins (FinL, FinR)
    fin_l = PartBuilder("FinL", pivot=(-0.26, 0.02, 0.14))
    fin_r = PartBuilder("FinR", pivot=(0.26, 0.02, 0.14))
    for s, fpb in [(-1, fin_l), (1, fin_r)]:
        fpb.ellipsoid((s * 0.48, -0.02, 0.06), (0.28, 0.038, 0.18), FIN_TINT, rot_euler=(0.15, -s * 0.45, -s * 0.18), u_seg=16, v_seg=8)
        fpb.ellipsoid((s * 0.44, -0.01, 0.08), (0.18, 0.032, 0.11), CORAL, rot_euler=(0.15, -s * 0.45, -s * 0.18), u_seg=12, v_seg=6)

    # Twin-lobed undulating veil tailfin (Tail)
    tail = PartBuilder("Tail", pivot=(0.0, 0.04, -0.56))
    for s in (-1, 1):
        tail.loft(
            [(0.0, 0.04, -0.56), (s * 0.12, 0.10, -0.78), (s * 0.26, 0.18, -1.04), (s * 0.32, 0.24, -1.24)],
            [(0.07, 0.08), (0.12, 0.16), (0.15, 0.22), (0.05, 0.08)],
            [AQUA, FIN_TINT, FIN_TINT], segs=12
        )
        tail.loft(
            [(0.0, 0.02, -0.56), (s * 0.10, -0.08, -0.76), (s * 0.22, -0.18, -0.98)],
            [(0.06, 0.07), (0.10, 0.13), (0.04, 0.07)],
            [CORAL, PEARL], segs=10
        )

    # Floating water ripple halo underneath!
    bubbles = PartBuilder("Bubbles", pivot=(0.0, -0.34, 0.0))
    bubbles.torus((0.0, -0.34, 0.0), 0.56, 0.035, "8ceeff", u_seg=24, v_seg=8)
    bubbles.torus((0.0, -0.38, 0.0), 0.36, 0.024, "d4f9ff", u_seg=20, v_seg=8)
    for b_i in range(5):
        a = tau * b_i / 5.0
        bubbles.ellipsoid((cos(a) * 0.62, -0.26 + (b_i % 2) * 0.10, sin(a) * 0.56), (0.055, 0.055, 0.055), "b6f4ff", u_seg=10, v_seg=8)

    eye_l = PartBuilder("EyeL", pivot=(-0.21, 0.15, 0.36))
    eye_r = PartBuilder("EyeR", pivot=(0.21, 0.15, 0.36))
    for s, epb in [(-1, eye_l), (1, eye_r)]:
        add_glossy_eye(epb, (s * 0.21, 0.15, 0.36), 0.052, 0.068, 0.034, s * 0.58, side=s)

    for pb in (torso, fin_l, fin_r, tail, bubbles, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# PET 10: 星斑鹿 (Flower, Towering Spotted Giraffe ~2.25m height!)
# =============================================================================
def build_pet_10_giraffe(root):
    GOLD_FUR = "ffd26e"
    SPOT = "bf6d34"
    CREAM = "fff5df"
    HOOF = "5c3c31"
    PINK = "ff9eb8"

    torso = PartBuilder("Torso", pivot=(0.0, 0.0, 0.0))
    # Slender graceful giraffe body
    torso.ellipsoid((0.0, 0.18, -0.06), (0.34, 0.32, 0.50), GOLD_FUR, u_seg=20, v_seg=14)
    torso.ellipsoid((0.0, 0.06, 0.02), (0.25, 0.20, 0.36), CREAM, u_seg=16, v_seg=10)
    # Warm caramel spots across torso
    for sx, sy, sz, sr in [(-0.26, 0.24, 0.10, 0.09), (0.27, 0.22, -0.14, 0.10), (-0.24, 0.20, -0.24, 0.08), (0.24, 0.28, 0.14, 0.08)]:
        torso.ellipsoid((sx, sy, sz), (0.075, sr, sr * 1.15), SPOT, u_seg=10, v_seg=8)
    # 4 tall slender giraffe legs reaching cleanly to y = -0.56!
    for sx in (-1, 1):
        for sz in (0.22, -0.32):
            lx = sx * 0.19
            torso.loft(
                [(lx, 0.05, sz), (lx, -0.25, sz), (lx, -0.46, sz), (lx, -0.56, sz)],
                [(0.095, 0.095), (0.070, 0.070), (0.062, 0.062), (0.078, 0.082)],
                [GOLD_FUR, CREAM, HOOF], segs=12
            )

    # Tall spotted neck + cute head pivoted cleanly at base of neck (`Head` sways gracefully!)
    head = PartBuilder("Head", pivot=(0.0, 0.32, 0.24))
    head.loft(
        [(0.0, 0.30, 0.22), (0.0, 0.72, 0.28), (0.0, 1.16, 0.34), (0.0, 1.38, 0.38)],
        [(0.18, 0.19), (0.14, 0.15), (0.12, 0.13), (0.115, 0.125)],
        [GOLD_FUR, GOLD_FUR, GOLD_FUR], segs=16
    )
    # Cream front neck stripe + spots + mane tufts!
    head.loft(
        [(0.0, 0.32, 0.34), (0.0, 0.72, 0.38), (0.0, 1.14, 0.42)],
        [(0.08, 0.06), (0.065, 0.05), (0.055, 0.045)],
        [CREAM, CREAM], segs=10
    )
    for my, mz, ms in [(0.55, 0.14, 0.065), (0.78, 0.18, 0.060), (1.02, 0.22, 0.058), (1.24, 0.25, 0.055)]:
        head.ellipsoid((0.0, my, mz), (0.052, ms, 0.085), SPOT, u_seg=10, v_seg=6)
    for sy_n, ss in [(0.62, 1), (0.88, -1), (1.10, 1)]:
        head.ellipsoid((ss * 0.11, sy_n, 0.32), (0.048, 0.062, 0.055), SPOT, u_seg=8, v_seg=6)

    # Giraffe head & soft muzzle at ~Y = +1.44!
    hy = 1.44
    head.ellipsoid((0.0, hy, 0.40), (0.24, 0.21, 0.25), GOLD_FUR, u_seg=18, v_seg=12)
    head.ellipsoid((0.0, hy - 0.06, 0.58), (0.17, 0.13, 0.15), CREAM, u_seg=14, v_seg=10)
    for s in (-1, 1):
        head.ellipsoid((s * 0.06, hy - 0.02, 0.71), (0.022, 0.018, 0.016), SPOT, u_seg=8, v_seg=6)
        head.ellipsoid((s * 0.18, hy - 0.04, 0.52), (0.045, 0.026, 0.020), PINK, rot_euler=(0.0, s * 0.4, 0.0), u_seg=8, v_seg=6)
        # Cute spotted ears sticking out cleanly
        head.ellipsoid((s * 0.28, hy + 0.04, 0.34), (0.13, 0.062, 0.055), GOLD_FUR, rot_euler=(0.0, 0.0, s * 0.35), u_seg=12, v_seg=8)

    # Twin ossicone horns with blooming flower buds at the peak (~Y = 1.72!)
    sprout = PartBuilder("SproutTop", pivot=(0.0, hy + 0.16, 0.36))
    for s in (-1, 1):
        sprout.loft(
            [(s * 0.10, hy + 0.14, 0.36), (s * 0.14, hy + 0.30, 0.35)],
            [(0.036, 0.036), (0.028, 0.028)],
            [GOLD_FUR], segs=10
        )
        sprout.ellipsoid((s * 0.145, hy + 0.32, 0.35), (0.065, 0.065, 0.065), PINK, u_seg=10, v_seg=8)
        sprout.ellipsoid((s * 0.145, hy + 0.36, 0.35), (0.032, 0.032, 0.032), "ffe670", u_seg=8, v_seg=6)

    tail = PartBuilder("Tail", pivot=(0.0, 0.22, -0.54))
    tail.loft([(0.0, 0.22, -0.54), (0.0, 0.04, -0.68), (0.0, -0.14, -0.72)],
              [(0.032, 0.032), (0.025, 0.025), (0.065, 0.065)], [GOLD_FUR, SPOT], segs=10)

    eye_l = PartBuilder("EyeL", pivot=(-0.14, hy + 0.03, 0.60))
    eye_r = PartBuilder("EyeR", pivot=(0.14, hy + 0.03, 0.60))
    for s, epb in [(-1, eye_l), (1, eye_r)]:
        add_glossy_eye(epb, (s * 0.14, hy + 0.03, 0.60), 0.042, 0.056, 0.024, s * 0.26, side=s)

    for pb in (torso, head, sprout, tail, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# PET 11: 炽岩龟 (Fire, Low Armored Volcanic Crystal Tortoise)
# =============================================================================
def build_pet_11_tortoise(root):
    ROCK = "5e3e48"
    MAGMA = "ff7e33"
    EMBER = "ffcf54"
    SKIN_ORANGE = "f29b5e"
    CREAM = "ffe8cc"

    torso = PartBuilder("Torso", pivot=(0.0, 0.0, 0.0))
    # Wide low armored dome carapace + glowing magma rim + dorsal fiery crystal spine
    torso.ellipsoid((0.0, -0.14, -0.02), (0.56, 0.20, 0.62), CREAM, u_seg=20, v_seg=10, flatten_bottom=0.25)
    torso.ellipsoid((0.0, -0.02, -0.04), (0.58, 0.36, 0.64), ROCK, u_seg=14, v_seg=8, flatten_bottom=0.45, smooth=False)
    torso.torus((0.0, -0.08, -0.04), 0.56, 0.055, MAGMA, rot_euler=(0.0, 0.0, 0.0), u_seg=20, v_seg=8)
    # Glowing crystal ridge spikes along top of shell
    for zi, ys in [(0.16, 0.15), (-0.04, 0.19), (-0.24, 0.14)]:
        torso.ellipsoid((0.0, 0.26 + ys * 0.3, zi), (0.09, ys, 0.11), EMBER, u_seg=8, v_seg=6, smooth=False)
    # 4 chunky armored legs reaching cleanly to y = -0.56!
    for sx in (-1, 1):
        for sz in (0.32, -0.34):
            lx = sx * 0.38
            torso.loft(
                [(lx, -0.20, sz), (lx * 1.08, -0.40, sz), (lx * 1.12, -0.56, sz)],
                [(0.14, 0.14), (0.125, 0.125), (0.145, 0.155)],
                [SKIN_ORANGE, ROCK], segs=12
            )

    head = PartBuilder("Head", pivot=(0.0, -0.04, 0.56))
    head.ellipsoid((0.0, -0.02, 0.68), (0.28, 0.24, 0.28), SKIN_ORANGE, u_seg=18, v_seg=12)
    head.ellipsoid((0.0, -0.12, 0.72), (0.22, 0.12, 0.22), CREAM, u_seg=14, v_seg=8)
    # Grumpy-cute flame eyebrows & tiny amber horn
    for s in (-1, 1):
        head.ellipsoid((s * 0.12, 0.11, 0.90), (0.085, 0.028, 0.026), MAGMA, rot_euler=(0.0, s * 0.2, -s * 0.32), u_seg=8, v_seg=6)
    head.ellipsoid((0.0, 0.22, 0.74), (0.055, 0.095, 0.055), EMBER, u_seg=8, v_seg=6, smooth=False)

    tail = PartBuilder("Tail", pivot=(0.0, -0.12, -0.66))
    tail.loft([(0.0, -0.12, -0.66), (0.0, 0.02, -0.84), (0.0, 0.20, -0.92)],
              [(0.085, 0.085), (0.095, 0.095), (0.02, 0.02)], [MAGMA, EMBER], segs=10)

    eye_l = PartBuilder("EyeL", pivot=(-0.13, 0.02, 0.92))
    eye_r = PartBuilder("EyeR", pivot=(0.13, 0.02, 0.92))
    for s, epb in [(-1, eye_l), (1, eye_r)]:
        add_glossy_eye(epb, (s * 0.13, 0.02, 0.92), 0.044, 0.054, 0.026, s * 0.24, iris_col="3b1e24", side=s)

    for pb in (torso, head, tail, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# PET 12: 琉璃狐 (Flower, Sleek Twin-Tail Mystic Fox)
# =============================================================================
def build_pet_12_fox(root):
    LAVENDER = "d8c2ff"
    PEARL = "fff5fb"
    ROSE = "ff97c2"
    GOLD = "ffe278"

    torso = PartBuilder("Torso", pivot=(0.0, -0.10, 0.0))
    # Slender seated fox torso + big fluffy chest ruff + bow/star pendant
    torso.loft(
        [(0.0, -0.44, -0.04), (0.0, -0.18, 0.02), (0.0, 0.10, 0.06)],
        [(0.28, 0.30), (0.23, 0.24), (0.18, 0.18)],
        [LAVENDER, LAVENDER], segs=18
    )
    torso.ellipsoid((0.0, 0.04, 0.16), (0.22, 0.16, 0.16), PEARL, u_seg=16, v_seg=10)
    torso.ellipsoid((0.0, 0.02, 0.31), (0.055, 0.055, 0.025), GOLD, u_seg=10, v_seg=6)
    # Slender forelegs & tucked haunches resting at y = -0.56!
    for s in (-1, 1):
        torso.loft([(s * 0.12, -0.08, 0.16), (s * 0.11, -0.36, 0.18), (s * 0.11, -0.56, 0.22)],
                   [(0.072, 0.072), (0.058, 0.058), (0.068, 0.095)], [LAVENDER, PEARL], segs=12)
        torso.ellipsoid((s * 0.21, -0.36, -0.06), (0.11, 0.19, 0.18), LAVENDER, u_seg=14, v_seg=10, flatten_bottom=0.25)

    head = PartBuilder("Head", pivot=(0.0, 0.26, 0.08))
    head.ellipsoid((0.0, 0.34, 0.10), (0.31, 0.27, 0.29), LAVENDER, u_seg=20, v_seg=14)
    head.ellipsoid((0.0, 0.27, 0.30), (0.17, 0.12, 0.14), PEARL, u_seg=14, v_seg=10)
    head.ellipsoid((0.0, 0.29, 0.42), (0.028, 0.020, 0.018), ROSE, u_seg=8, v_seg=6)
    for s in (-1, 1):
        head.ellipsoid((s * 0.20, 0.26, 0.31), (0.052, 0.028, 0.022), ROSE, rot_euler=(0.0, s * 0.4, 0.0), u_seg=8, v_seg=6)

    # Tall fennec/mystic fox ears (EarL, EarR)
    ear_l = PartBuilder("EarL", pivot=(-0.18, 0.56, 0.06))
    ear_r = PartBuilder("EarR", pivot=(0.18, 0.56, 0.06))
    for s, epb in [(-1, ear_l), (1, ear_r)]:
        epb.loft(
            [(s * 0.16, 0.52, 0.06), (s * 0.26, 0.78, 0.04), (s * 0.34, 1.04, 0.02)],
            [(0.11, 0.075), (0.095, 0.055), (0.025, 0.02)],
            [LAVENDER, ROSE], segs=12
        )
        epb.ellipsoid((s * 0.24, 0.72, 0.09), (0.065, 0.14, 0.025), PEARL, rot_euler=(0.0, 0.0, -s * 0.28), u_seg=10, v_seg=8)

    # Twin sweeping S-curved fluffy tails (`Tail`) — 7 stations for silky smooth curves!
    tail = PartBuilder("Tail", pivot=(0.0, -0.34, -0.22))
    for s in (-1, 1):
        tail.loft(
            [
                (0.0, -0.32, -0.22),
                (s * 0.14, -0.26, -0.36),
                (s * 0.28, -0.10, -0.50),
                (s * 0.38, 0.12, -0.56),
                (s * 0.36, 0.32, -0.50),
                (s * 0.34, 0.48, -0.40),
                (s * 0.42, 0.58, -0.32),
            ],
            [(0.075, 0.075), (0.115, 0.110), (0.150, 0.140), (0.165, 0.155), (0.145, 0.135), (0.105, 0.100), (0.042, 0.042)],
            [LAVENDER, LAVENDER, LAVENDER, ROSE, ROSE, GOLD], segs=14
        )

    eye_l = PartBuilder("EyeL", pivot=(-0.13, 0.34, 0.36))
    eye_r = PartBuilder("EyeR", pivot=(0.13, 0.34, 0.36))
    for s, epb in [(-1, eye_l), (1, eye_r)]:
        add_glossy_eye(epb, (s * 0.13, 0.34, 0.36), 0.048, 0.066, 0.026, s * 0.26, iris_col="4c2d73", side=s)

    for pb in (torso, head, ear_l, ear_r, tail, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# PET 13: 铃伞水母 (Water, Floating Luminous Scalloped Bell Jellyfish)
# =============================================================================
def build_pet_13_jellyfish(root):
    SKY = "74dcff"
    MINT = "a8f7ea"
    CORE = "ffe688"
    PEARL = "f5fcff"

    # Main dome umbrella bell (`Head`) + scalloped petal rim
    head = PartBuilder("Head", pivot=(0.0, 0.36, 0.0))
    head.ellipsoid((0.0, 0.46, 0.0), (0.56, 0.36, 0.56), SKY, u_seg=24, v_seg=14, flatten_bottom=0.45)
    head.ellipsoid((0.0, 0.54, 0.0), (0.38, 0.24, 0.38), PEARL, u_seg=18, v_seg=10)
    # Glowing inner star core & decorative scalloped rim spheres
    head.ellipsoid((0.0, 0.28, 0.0), (0.28, 0.24, 0.28), CORE, u_seg=16, v_seg=10)
    for i in range(10):
        a = tau * i / 10.0
        col_r = MINT if (i % 2 == 0) else CORE
        head.ellipsoid((cos(a) * 0.50, 0.30, sin(a) * 0.50), (0.125, 0.095, 0.125), col_r, u_seg=12, v_seg=8)
    head.torus((0.0, 0.38, 0.0), 0.54, 0.032, CORE, u_seg=24, v_seg=8)

    # Undulating outer ribbon tentacles (`FinL`, `FinR`, `Tail`) — smooth 6-station curves!
    fin_l = PartBuilder("FinL", pivot=(-0.32, 0.24, 0.06))
    fin_r = PartBuilder("FinR", pivot=(0.32, 0.24, 0.06))
    for s, fpb in [(-1, fin_l), (1, fin_r)]:
        fpb.loft(
            [
                (s * 0.32, 0.24, 0.06), (s * 0.36, 0.10, 0.09), (s * 0.35, -0.06, 0.08),
                (s * 0.30, -0.22, 0.02), (s * 0.33, -0.36, -0.03), (s * 0.36, -0.46, -0.06),
            ],
            [(0.062, 0.045), (0.070, 0.042), (0.068, 0.040), (0.056, 0.035), (0.040, 0.028), (0.018, 0.018)],
            [SKY, SKY, MINT, MINT, PEARL], segs=12
        )
        fpb.loft(
            [(s * 0.22, 0.22, -0.18), (s * 0.26, 0.06, -0.22), (s * 0.25, -0.12, -0.23), (s * 0.20, -0.34, -0.18)],
            [(0.052, 0.040), (0.058, 0.036), (0.048, 0.032), (0.018, 0.018)],
            [MINT, MINT, SKY], segs=10
        )

    tail = PartBuilder("Tail", pivot=(0.0, 0.22, 0.0))
    for ox, oz, col_t in [(0.0, 0.0, CORE), (-0.12, -0.12, MINT), (0.12, -0.12, MINT)]:
        tail.loft(
            [(ox, 0.22, oz), (ox * 1.2, 0.08, oz - 0.03), (ox * 1.3, -0.08, oz - 0.04), (ox * 0.7, -0.26, oz + 0.04), (ox * 1.1, -0.48, oz)],
            [(0.056, 0.056), (0.065, 0.052), (0.062, 0.048), (0.045, 0.040), (0.016, 0.016)],
            [col_t, SKY, SKY, PEARL], segs=12
        )

    # Clear serene eyes on the bell dome just above the golden rim!
    eye_l = PartBuilder("EyeL", pivot=(-0.15, 0.49, 0.51))
    eye_r = PartBuilder("EyeR", pivot=(0.15, 0.49, 0.51))
    for s, epb in [(-1, eye_l), (1, eye_r)]:
        add_glossy_eye(epb, (s * 0.15, 0.49, 0.51), 0.048, 0.062, 0.026, s * 0.26, iris_col="1d456b", side=s)
        head.ellipsoid((s * 0.24, 0.43, 0.46), (0.046, 0.026, 0.020), "ff9eb8", rot_euler=(0.0, s * 0.42, 0.0), u_seg=10, v_seg=6)

    for pb in (head, fin_l, fin_r, tail, eye_l, eye_r):
        pb.build_object(root)


# =============================================================================
# PET 15: 剑羽狼 (Blade, Proud Silver-Cobalt Wolf with Glowing Sword-Feather Wings)
# =============================================================================
def build_pet_15_wolf(root):
    NAVY = "264075"
    STEEL = "4068b5"
    SILVER = "f3f8ff"
    CYAN = "72e4ff"
    ICE = "dcfaff"
    GOLD = "ffd24c"

    torso = PartBuilder("Torso", pivot=(0.0, -0.05, 0.0))
    # Athletic sleek lupine chest & hindquarters
    torso.loft(
        [(0.0, -0.14, -0.38), (0.0, -0.08, -0.06), (0.0, 0.02, 0.24)],
        [(0.23, 0.24), (0.26, 0.27), (0.29, 0.30)],
        [NAVY, STEEL], segs=18
    )
    # Fluffy spiked silver chest ruff + glowing golden star-blade brooch!
    for i in range(7):
        a = -1.2 + i * 0.40
        torso.loft(
            [(sin(a) * 0.20, 0.06, 0.30 + cos(a) * 0.12), (sin(a) * 0.28, -0.06, 0.42 + cos(a) * 0.14), (sin(a) * 0.30, -0.22, 0.44 + cos(a) * 0.10)],
            [(0.075, 0.055), (0.065, 0.045), (0.015, 0.015)],
            [SILVER, SILVER], segs=8
        )
    torso.ellipsoid((0.0, 0.02, 0.49), (0.072, 0.092, 0.036), GOLD, u_seg=12, v_seg=8)
    torso.ellipsoid((0.0, 0.02, 0.495), (0.115, 0.024, 0.028), GOLD, u_seg=10, v_seg=6)
    torso.ellipsoid((0.0, 0.02, 0.52), (0.036, 0.048, 0.020), CYAN, u_seg=10, v_seg=6)

    # 4 Sturdy Wolf Legs resting cleanly on ground at y = -0.56 with cyan ankle cuffs
    for s in (-1, 1):
        # Forelegs
        torso.loft([(s * 0.20, -0.04, 0.22), (s * 0.20, -0.32, 0.24), (s * 0.20, -0.50, 0.26)],
                   [(0.095, 0.095), (0.075, 0.075), (0.068, 0.075)], [STEEL, NAVY], segs=12)
        torso.ellipsoid((s * 0.20, -0.515, 0.30), (0.088, 0.055, 0.115), SILVER, flatten_bottom=0.25, u_seg=12, v_seg=8)
        torso.ellipsoid((s * 0.20, -0.45, 0.26), (0.078, 0.024, 0.082), CYAN, u_seg=10, v_seg=6)
        # Hind legs
        torso.loft([(s * 0.21, -0.08, -0.28), (s * 0.22, -0.34, -0.34), (s * 0.21, -0.50, -0.30)],
                   [(0.110, 0.125), (0.078, 0.088), (0.068, 0.075)], [NAVY, STEEL], segs=12)
        torso.ellipsoid((s * 0.21, -0.515, -0.26), (0.088, 0.055, 0.115), SILVER, flatten_bottom=0.25, u_seg=12, v_seg=8)

    # Proud Chivalrous Wolf Head, swept crest, muzzle & gold brow sword emblem
    head = PartBuilder("Head", pivot=(0.0, 0.24, 0.28))
    head.ellipsoid((0.0, 0.34, 0.34), (0.31, 0.28, 0.30), STEEL, u_seg=22, v_seg=14)
    for s in (-1, 1):
        head.ellipsoid((s * 0.27, 0.28, 0.32), (0.12, 0.09, 0.11), SILVER, rot_euler=(0.0, s * 0.25, -s * 0.25), u_seg=12, v_seg=8)
    # Lupine muzzle + navy nose + confident smirk
    head.loft([(0.0, 0.27, 0.46), (0.0, 0.26, 0.62), (0.0, 0.265, 0.72)],
              [(0.155, 0.115), (0.125, 0.095), (0.085, 0.065)], [SILVER, SILVER], segs=14)
    head.ellipsoid((0.0, 0.30, 0.75), (0.042, 0.028, 0.028), "1e2438", u_seg=10, v_seg=6)
    # Swept blue-cyan crest mane tufts + gold blade mark on forehead
    for ci, dx, dy, dz in [(0, 0.0, 0.68, 0.08), (-1, -0.14, 0.64, 0.12), (1, 0.14, 0.64, 0.12)]:
        head.loft([(dx * 0.5, 0.52, 0.36), (dx, dy, dz), (dx * 1.2, dy + 0.08, dz - 0.14)],
                  [(0.075, 0.065), (0.055, 0.045), (0.012, 0.012)], [STEEL, CYAN], segs=8)
    head.ellipsoid((0.0, 0.47, 0.59), (0.024, 0.068, 0.022), GOLD, u_seg=8, v_seg=6)

    # Sharp Pointed Wolf Ears (`EarL`, `EarR`) with cyan inner cushion & gold ring cuff
    ear_l = PartBuilder("EarL", pivot=(-0.19, 0.54, 0.30))
    ear_r = PartBuilder("EarR", pivot=(0.19, 0.54, 0.30))
    for s, epb in [(-1, ear_l), (1, ear_r)]:
        epb.loft(
            [(s * 0.18, 0.52, 0.30), (s * 0.26, 0.76, 0.26), (s * 0.33, 1.00, 0.20)],
            [(0.105, 0.075), (0.082, 0.052), (0.018, 0.014)],
            [NAVY, CYAN], segs=10
        )
        epb.loft(
            [(s * 0.19, 0.56, 0.35), (s * 0.26, 0.75, 0.30), (s * 0.30, 0.88, 0.25)],
            [(0.055, 0.022), (0.038, 0.015), (0.012, 0.008)],
            [ICE, ICE], segs=8
        )
        epb.ellipsoid((s * 0.26, 0.72, 0.27), (0.095, 0.030, 0.068), GOLD, rot_euler=(0.0, 0.0, -s * 0.28), u_seg=10, v_seg=6)

    # Twin Articulated Sword-Feather Shoulder Wings (`WingL`, `WingR` — 3 layered sleek blades each!)
    wing_l = PartBuilder("WingL", pivot=(-0.27, 0.12, 0.10))
    wing_r = PartBuilder("WingR", pivot=(0.27, 0.12, 0.10))
    for s, wpb in [(-1, wing_l), (1, wing_r)]:
        # Gold hilt joint collar
        wpb.ellipsoid((s * 0.30, 0.14, 0.10), (0.078, 0.078, 0.078), GOLD, u_seg=12, v_seg=8)
        for dx, dy, dz, width, col_b, col_t in [
            (0.92, 0.62, -0.18, 0.115, NAVY, ICE),
            (0.84, 0.40, -0.26, 0.102, STEEL, CYAN),
            (0.72, 0.18, -0.34, 0.088, STEEL, CYAN),
        ]:
            wpb.loft(
                [(s * 0.30, 0.14, 0.08), (s * (0.30 + dx * 0.45), 0.14 + dy * 0.50, 0.08 + dz * 0.45), (s * (0.30 + dx), 0.14 + dy, 0.08 + dz)],
                [(width * 0.55, 0.024), (width, 0.028), (0.014, 0.010)],
                [col_b, col_t], segs=8
            )

    # 3-Feather Sweeping Sword-Plume Wolf Tail (`Tail`)
    tail = PartBuilder("Tail", pivot=(0.0, -0.06, -0.44))
    tail.ellipsoid((0.0, -0.04, -0.46), (0.085, 0.085, 0.075), GOLD, u_seg=10, v_seg=6)
    for tx, ty, tz, w_t in [(0.0, 0.52, -0.92, 0.12), (-0.22, 0.40, -0.84, 0.095), (0.22, 0.40, -0.84, 0.095)]:
        tail.loft(
            [(0.0, -0.04, -0.46), (tx * 0.48, ty * 0.45, -0.46 + (tz + 0.46) * 0.48), (tx, ty, tz)],
            [(w_t * 0.65, 0.032), (w_t, 0.035), (0.016, 0.012)],
            [NAVY, CYAN], segs=8
        )

    # Sharp Amber-Gold Wolf Eyes cleanly seated on front head contour (`EyeL`, `EyeR`)
    eye_l = PartBuilder("EyeL", pivot=(-0.145, 0.39, 0.605))
    eye_r = PartBuilder("EyeR", pivot=(0.145, 0.39, 0.605))
    for s, epb in [(-1, eye_l), (1, eye_r)]:
        add_glossy_eye(epb, (s * 0.145, 0.39, 0.605), 0.056, 0.072, 0.034, s * 0.24, iris_col="f8b030", side=s)

    for pb in (torso, head, ear_l, ear_r, wing_l, wing_r, tail, eye_l, eye_r):
        pb.build_object(root)


BUILDERS = [
    (8, "pet_8_elephant", build_pet_8_elephant),
    (9, "pet_9_koifish", build_pet_9_koifish),
    (10, "pet_10_giraffe", build_pet_10_giraffe),
    (11, "pet_11_tortoise", build_pet_11_tortoise),
    (12, "pet_12_fox", build_pet_12_fox),
    (13, "pet_13_jellyfish", build_pet_13_jellyfish),
    (15, "pet_15_wolf", build_pet_15_wolf),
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

        out_path = OUT_DIR / f"pet_{idx}.glb"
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
        print(f"[EXTRA_PETS] Exported {out_path.name}: {verts} verts, {faces} faces, parts={parts}")


if __name__ == "__main__":
    export_all()

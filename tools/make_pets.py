r"""
Blender 5.3.1 Articulated Original Pet Model Kit (Starling Isles / Windbell02).
Generates 4 genuinely distinct, smooth-sculpted, multi-part rigged-hierarchy GLBs:
  - pet_0.glb: 豆芽团 (Grass)  — Forest sprout sprite with layered leaf cape, curved twin sprouts & vine tail
  - pet_1.glb: 桃桃兔 (Flower) — Graceful upright pastel fairy bunny with long arched ears, floral bow & cottontail
  - pet_2.glb: 泡泡鲸 (Water)  — Floating baby sky-whale with sweeping pectoral fins, crescent fluke & bubble halo
  - pet_3.glb: 铃羽雀 (Fire)   — Hovering ember songbird / mini-phoenix with layered flame wings, fanned tail & bell charm

Coordinate system:
  - Authoring space: X right, Y up, Z forward (+Z faces camera/opponent in Godot)
  - Converted automatically into Blender Z-up on mesh creation, exported glTF Y-up (`export_yup=True`)
  - Origin (0, 0, 0) corresponds to the pet's body center (inside Godot `pet.get_child(1)` at Y=0.58)
  - Each articulated part is a separate child Mesh Object under the root Empty, named predictably
    (`Torso`, `Head`, `EarL`, `EarR`, `WingL`, `WingR`, `FinL`, `FinR`, `ArmL`, `ArmR`, `FootL`, `FootR`, `Tail`, `SproutTop`, `Bubbles`, `EyeL`, `EyeR`)
    so Godot can animate breathing, wing flaps, ear wiggles, tail swishes, blinking, anticipation, and hit recoil!

Run:
  D:\blender.exe --background --factory-startup --python D:\洛克王国\Windbell02\tools\make_pets.py
"""

import bpy
import bmesh
import math
from math import sin, cos, pi, tau
from mathutils import Vector as V, Matrix, Euler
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
    # Authoring (x right, y up, z forward) -> Blender (x right, -z back, y up)
    # Wait: glTF export_yup maps Blender (X, Y, Z) -> glTF (X, Z, -Y)
    # So to get glTF (+X right, +Y up, +Z forward), Blender needs (x, -z, y)!
    return (p[0], -p[2], p[1])


class PartBuilder:
    """Accumulates organic lofted/lathed/ellipsoid geometry for a single articulated part
    in local coordinates relative to its pivot."""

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
        """Smooth organic sculpted ellipsoid with optional pear taper & flat belly/sole."""
        cx, cy, cz = center
        rx, ry, rz = radii
        rot_m = Euler(rot_euler, "XYZ").to_matrix()
        rings = []
        for j in range(v_seg + 1):
            t = pi * (j / float(v_seg) - 0.5)  # -pi/2 .. +pi/2
            st = sin(t)
            ct = cos(t)
            # Optional pear/egg taper: narrower on top when taper_y > 0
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

    def loft(self, spine_pts, radii_xy, col_list, segs=14, cap_start=True, cap_end=True, smooth=True):
        """Sweeps an elliptical cross-section along a 3D curved spine with per-station (rx, ry) & color."""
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
            # Build stable frame minimizing twist
            u = prev_u - tang * prev_u.dot(tang)
            if u.length < 1e-4:
                alt = V((0.0, 0.0, 1.0)) if abs(tang.x) > 0.8 else V((1.0, 0.0, 0.0))
                u = alt - tang * alt.dot(tang)
            u.normalize()
            v = tang.cross(u).normalized()
            prev_u = u
            rx, ry = radii_xy[k]
            ring = []
            for i in range(segs):
                a = tau * i / float(segs)
                ring.append(p + u * (rx * cos(a)) + v * (ry * sin(a)))
            rings.append(ring)

        for k in range(n_st - 1):
            c = col_list[k] if isinstance(col_list, list) else col_list
            r0, r1 = rings[k], rings[k + 1]
            for i in range(segs):
                i2 = (i + 1) % segs
                self._add_face([r0[i], r0[i2], r1[i2], r1[i]], c, smooth)
        if cap_start:
            c0 = col_list[0] if isinstance(col_list, list) else col_list
            ctr = V(spine_pts[0])
            for i in range(segs):
                i2 = (i + 1) % segs
                self._add_face([ctr, rings[0][i2], rings[0][i]], c0, smooth)
        if cap_end:
            ce = col_list[-1] if isinstance(col_list, list) else col_list
            ctr = V(spine_pts[-1])
            for i in range(segs):
                i2 = (i + 1) % segs
                self._add_face([ctr, rings[-1][i], rings[-1][i2]], ce, smooth)

    def leaf_blade(self, base, tip, width, thickness, col_main, col_tip=None, curl=0.14, up_hint=(0.0, 1.0, 0.0)):
        """Sculpts a curved organic leaf or feather blade with pointed tip & midrib thickness."""
        p0, p1 = V(base), V(tip)
        axis = p1 - p0
        length = axis.length
        if length < 1e-4:
            return
        fwd = axis / length
        up = V(up_hint)
        side = fwd.cross(up)
        if side.length < 1e-4:
            side = fwd.cross(V((1.0, 0.0, 0.0)))
        side.normalize()
        up = side.cross(fwd).normalized()

        stations = [0.0, 0.22, 0.50, 0.78, 1.0]
        w_prof = [0.22, 0.88, 1.00, 0.62, 0.04]
        t_prof = [0.85, 1.00, 0.85, 0.55, 0.12]
        spine = []
        rxy = []
        cols = []
        for idx, st in enumerate(stations):
            arch = sin(st * pi) * curl * length
            pt = p0 + fwd * (st * length) + up * arch
            spine.append(pt)
            rxy.append((width * w_prof[idx], thickness * t_prof[idx]))
            cols.append(col_tip if (col_tip and idx >= 3) else col_main)
        self.loft(spine, rxy, cols, segs=8, cap_start=True, cap_end=True, smooth=True)

    def build_object(self, parent_empty):
        if not self.faces:
            return None
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)

        col_attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
        pal = {}
        for poly, c, sm in zip(mesh.polygons, self.colors, self.smooth_flags):
            poly.use_smooth = sm
            if c not in pal:
                pal[c] = hex_rgba(c)
            rgba = pal[c]
            for li in poly.loop_indices:
                col_attr.data[li].color_srgb = rgba

        # Weld coincident vertices inside smooth zones for silky shading without seams
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0012)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()

        obj = bpy.data.objects.new(self.name, mesh)
        obj.location = to_blender(self.pivot)
        bpy.context.collection.objects.link(obj)
        obj.parent = parent_empty
        return obj


def add_anime_eye(part: PartBuilder, side_sign: int, pos, scale=1.0, iris_col="3a2e5c", pupil_col="1b172e"):
    """Sculpts a crisp, glossy anime-style eye with outer iris, dark pupil & dual white catchlights."""
    ex, ey, ez = pos
    # Slightly angled to hug the cheek contour
    yaw = side_sign * 0.22
    part.ellipsoid((ex, ey, ez), (0.072 * scale, 0.095 * scale, 0.036 * scale), pupil_col, (0.0, yaw, 0.0), 14, 10)
    # Lower luminous iris crescent
    part.ellipsoid((ex, ey - 0.022 * scale, ez + 0.015 * scale), (0.052 * scale, 0.044 * scale, 0.024 * scale), iris_col, (0.0, yaw, 0.0), 12, 8)
    # Primary top-left bright catchlight
    part.ellipsoid((ex - 0.020 * scale, ey + 0.034 * scale, ez + 0.028 * scale), (0.024 * scale, 0.028 * scale, 0.014 * scale), "ffffff", (0.0, yaw, 0.0), 10, 8)
    # Secondary mini bottom-right sparkle
    part.ellipsoid((ex + 0.022 * scale, ey - 0.026 * scale, ez + 0.028 * scale), (0.012 * scale, 0.013 * scale, 0.010 * scale), "fff8e8", (0.0, yaw, 0.0), 8, 6)


def export_pet(root_name: str, parts: list, filename: str):
    root = bpy.data.objects.new(root_name, None)
    bpy.context.collection.objects.link(root)
    created = [root]
    for pb in parts:
        obj = pb.build_object(root)
        if obj:
            created.append(obj)

    bpy.ops.object.select_all(action="DESELECT")
    for o in created:
        o.select_set(True)
    bpy.context.view_layer.objects.active = root

    out_path = OUT_DIR / filename
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        use_selection=True,
        export_format="GLB",
        export_yup=True,
        export_vertex_color="ACTIVE",
        export_materials="NONE",
    )
    total_v = sum(len(o.data.vertices) for o in created if o.type == "MESH")
    total_f = sum(len(o.data.polygons) for o in created if o.type == "MESH")
    print(f"[Pets] Exported {out_path.name}: {len(created)-1} parts, {total_v} verts, {total_f} faces")


# ==============================================================================
# PET 0: 王奇奇 (Light) — Dimo-Inspired Cute Star-Cat Exclusive Companion
# ==============================================================================
def build_pet_0():
    clear_scene()
    WHITE = "fffbf0"
    CREAM = "fff2d4"
    SKY = "4ca2ff"
    ROYAL = "2764d4"
    GOLD = "ffd24c"
    STAR_HI = "fff7ba"
    PINK = "ff9eb8"
    BLUSH = "ff8ea6"
    IRIS = "2e7df0"
    LINE = "5e404a"

    torso = PartBuilder("Torso", (0.0, -0.08, 0.0))
    # Chubby huggable kitten body + soft cream chest/belly fluff
    torso.ellipsoid((0.0, -0.18, 0.0), (0.30, 0.30, 0.28), WHITE, taper_y=0.20, flatten_bottom=0.14, u_seg=22, v_seg=14)
    torso.ellipsoid((0.0, -0.20, 0.12), (0.205, 0.225, 0.19), CREAM, taper_y=0.16, u_seg=18, v_seg=12)
    # Dimo-style scalloped blue-and-gold starlight collar capelet around neck/shoulders
    for i in range(10):
        a = tau * i / 10.0 + 0.15
        bx, bz = sin(a) * 0.20, cos(a) * 0.19
        tx, tz = sin(a) * 0.41, cos(a) * 0.39
        torso.leaf_blade((bx, 0.03, bz), (tx, -0.14, tz), 0.125, 0.030, SKY if i % 2 == 0 else ROYAL, GOLD, curl=0.20)
    # Golden neck ring + front chest cat-bell & star gem
    for i in range(14):
        a = tau * i / 14.0
        torso.ellipsoid((sin(a) * 0.22, 0.04, cos(a) * 0.20), (0.048, 0.032, 0.048), GOLD, u_seg=8, v_seg=6)
    torso.ellipsoid((0.0, -0.01, 0.285), (0.068, 0.068, 0.055), GOLD, u_seg=14, v_seg=10)
    torso.ellipsoid((0.0, -0.01, 0.325), (0.036, 0.036, 0.025), STAR_HI, u_seg=10, v_seg=8)

    # Wide adorable Kitty Head with fluffy cheek tufts, Dimo brow tuft & forehead 4-point star
    head = PartBuilder("Head", (0.0, 0.28, 0.02))
    head.ellipsoid((0.0, 0.30, 0.02), (0.405, 0.325, 0.355), WHITE, taper_y=0.07, u_seg=24, v_seg=16)
    # Fluffy kitty cheek tufts framing face cleanly
    for s in [-1, 1]:
        head.ellipsoid((0.355 * s, 0.215, 0.045), (0.115, 0.088, 0.115), WHITE, (0.0, s * 0.2, -s * 0.28), 12, 8)
        head.ellipsoid((0.385 * s, 0.275, -0.01), (0.085, 0.068, 0.092), WHITE, (0.0, s * 0.2, -s * 0.12), 10, 8)
        head.ellipsoid((0.225 * s, 0.205, 0.312), (0.068, 0.036, 0.025), BLUSH, (0.0, s * 0.34, 0.0), 12, 8)
        # Dainty sculpted kitty whiskers on each cheek
        for wi, wy in enumerate([0.23, 0.195]):
            head.loft(
                [(0.28 * s, wy, 0.24), (0.39 * s, wy - 0.012 * wi, 0.20), (0.47 * s, wy - 0.025 * wi, 0.16)],
                [(0.011, 0.011), (0.008, 0.008), (0.003, 0.003)],
                SKY, segs=6
            )
    # Soft cream kitty muzzle, upper-lip ':3' puffs, pink cat nose & tiny smile
    head.ellipsoid((0.0, 0.215, 0.285), (0.165, 0.102, 0.112), CREAM, u_seg=16, v_seg=10)
    for s in [-1, 1]:
        head.ellipsoid((0.052 * s, 0.205, 0.370), (0.055, 0.042, 0.036), WHITE, u_seg=10, v_seg=8)
    head.ellipsoid((0.0, 0.240, 0.388), (0.034, 0.022, 0.022), PINK, u_seg=10, v_seg=6)
    head.ellipsoid((0.0, 0.176, 0.376), (0.032, 0.020, 0.018), LINE, u_seg=8, v_seg=6)
    # Dimo sky-blue forehead hair tufts + luminous 4-point star gem
    head.leaf_blade((0.0, 0.56, 0.12), (0.0, 0.42, 0.35), 0.115, 0.036, SKY, ROYAL, curl=0.24)
    head.leaf_blade((-0.07, 0.55, 0.11), (-0.16, 0.44, 0.31), 0.082, 0.028, SKY, WHITE, curl=0.22)
    head.leaf_blade((0.07, 0.55, 0.11), (0.16, 0.44, 0.31), 0.082, 0.028, SKY, WHITE, curl=0.22)
    # 4-point golden star emblem on brow
    head.ellipsoid((0.0, 0.445, 0.345), (0.072, 0.024, 0.026), GOLD, u_seg=10, v_seg=6)
    head.ellipsoid((0.0, 0.445, 0.345), (0.024, 0.078, 0.026), GOLD, u_seg=10, v_seg=6)
    head.ellipsoid((0.0, 0.445, 0.358), (0.028, 0.028, 0.020), STAR_HI, u_seg=8, v_seg=6)

    # Tall Dimo-Cat Upright Ears with royal-blue tips, pastel pink inner pads & golden ear-ring cuffs
    ears = []
    for s, nm in [(-1, "EarL"), (1, "EarR")]:
        ear = PartBuilder(nm, (0.21 * s, 0.50, -0.01))
        ear.loft(
            [(0.20 * s, 0.50, -0.01), (0.26 * s, 0.65, 0.00), (0.33 * s, 0.81, 0.015), (0.39 * s, 0.96, 0.03)],
            [(0.125, 0.095), (0.115, 0.085), (0.076, 0.056), (0.016, 0.014)],
            [WHITE, WHITE, SKY, ROYAL], segs=12
        )
        # Soft pink kitty inner ear pad placed cleanly on front ear surface
        ear.loft(
            [(0.22 * s, 0.54, 0.088), (0.28 * s, 0.67, 0.082), (0.34 * s, 0.80, 0.068)],
            [(0.068, 0.022), (0.052, 0.018), (0.018, 0.010)],
            PINK, segs=8
        )
        # Golden starlight cuff near ear midpoint
        ear.ellipsoid((0.285 * s, 0.70, 0.005), (0.118, 0.036, 0.092), GOLD, (0.0, 0.0, -s * 0.25), 14, 8)
        ears.append(ear)

    # Big luminous Sapphire Kitty Eyes (independent pivots for blinking!)
    eye_l = PartBuilder("EyeL", (-0.152, 0.295, 0.332))
    add_anime_eye(eye_l, -1, (-0.152, 0.295, 0.332), scale=1.14, iris_col=IRIS)
    eye_r = PartBuilder("EyeR", (0.152, 0.295, 0.332))
    add_anime_eye(eye_r, 1, (0.152, 0.295, 0.332), scale=1.14, iris_col=IRIS)

    # Continuous smooth Floating Golden Star Halo above the head crown!
    star_halo = PartBuilder("StarHalo", (0.0, 0.90, -0.02))
    halo_pts = []
    halo_r = []
    halo_cols = []
    for i in range(25):
        a = tau * i / 24.0
        halo_pts.append((cos(a) * 0.195, 0.90, -0.02 + sin(a) * 0.175))
        halo_r.append((0.022, 0.022))
        halo_cols.append(GOLD if i % 6 else STAR_HI)
    star_halo.loft(halo_pts, halo_r, halo_cols, segs=8, cap_start=False, cap_end=False)
    for k in range(4):
        a = tau * k / 4.0
        star_halo.ellipsoid((cos(a) * 0.195, 0.90, -0.02 + sin(a) * 0.175), (0.036, 0.036, 0.036), STAR_HI, u_seg=10, v_seg=6)

    # Cute Kitty Paws (arms with blue cuffs & subtle palm paw-pads tucked gracefully underneath!)
    arm_l = PartBuilder("ArmL", (-0.27, -0.04, 0.05))
    arm_l.loft([(-0.26, -0.04, 0.05), (-0.39, -0.11, 0.11), (-0.45, -0.17, 0.16)], [(0.082, 0.078), (0.076, 0.072), (0.062, 0.058)], [SKY, WHITE, WHITE], segs=10)
    arm_l.ellipsoid((-0.44, -0.205, 0.165), (0.036, 0.022, 0.030), PINK, u_seg=8, v_seg=6)
    arm_r = PartBuilder("ArmR", (0.27, -0.04, 0.05))
    arm_r.loft([(0.26, -0.04, 0.05), (0.39, -0.11, 0.11), (0.45, -0.17, 0.16)], [(0.082, 0.078), (0.076, 0.072), (0.062, 0.058)], [SKY, WHITE, WHITE], segs=10)
    arm_r.ellipsoid((0.44, -0.205, 0.165), (0.036, 0.022, 0.030), PINK, u_seg=8, v_seg=6)

    # Rounded standing Kitty Paw Feet with sky-blue ankle bands & cute pink toe beans (resting at y=-0.56)
    foot_l = PartBuilder("FootL", (-0.155, -0.44, 0.03))
    foot_l.ellipsoid((-0.155, -0.495, 0.055), (0.110, 0.095, 0.145), WHITE, flatten_bottom=0.28, u_seg=14, v_seg=10)
    foot_l.ellipsoid((-0.155, -0.445, 0.04), (0.088, 0.032, 0.092), SKY, u_seg=12, v_seg=8)
    for ti, tx in enumerate([-0.042, 0.0, 0.042]):
        foot_l.ellipsoid((-0.155 + tx, -0.525, 0.175 - abs(ti - 1) * 0.015), (0.022, 0.022, 0.022), PINK, u_seg=8, v_seg=6)

    foot_r = PartBuilder("FootR", (0.155, -0.44, 0.03))
    foot_r.ellipsoid((0.155, -0.495, 0.055), (0.110, 0.095, 0.145), WHITE, flatten_bottom=0.28, u_seg=14, v_seg=10)
    foot_r.ellipsoid((0.155, -0.445, 0.04), (0.088, 0.032, 0.092), SKY, u_seg=12, v_seg=8)
    for ti, tx in enumerate([-0.042, 0.0, 0.042]):
        foot_r.ellipsoid((0.155 + tx, -0.525, 0.175 - abs(ti - 1) * 0.015), (0.022, 0.022, 0.022), PINK, u_seg=8, v_seg=6)

    # Sweeping S-curved Fluffy Kitty Tail tipped with a glowing Golden Star Orb
    tail = PartBuilder("Tail", (0.0, -0.24, -0.24))
    tail.loft(
        [(0.0, -0.24, -0.24), (0.0, -0.22, -0.42), (0.04, -0.08, -0.56), (0.09, 0.14, -0.58), (0.11, 0.34, -0.48)],
        [(0.072, 0.072), (0.068, 0.068), (0.078, 0.078), (0.072, 0.072), (0.058, 0.058)],
        [WHITE, WHITE, SKY, ROYAL, GOLD], segs=12
    )
    tail.ellipsoid((0.11, 0.37, -0.46), (0.088, 0.088, 0.088), GOLD, u_seg=12, v_seg=10)
    tail.ellipsoid((0.11, 0.37, -0.46), (0.115, 0.042, 0.042), STAR_HI, u_seg=8, v_seg=6)
    tail.ellipsoid((0.11, 0.37, -0.46), (0.042, 0.115, 0.042), STAR_HI, u_seg=8, v_seg=6)

    export_pet("Pet0_WangQiqi", [torso, head, ears[0], ears[1], eye_l, eye_r, star_halo, arm_l, arm_r, foot_l, foot_r, tail], "pet_0.glb")


# ==============================================================================
# PET 1: 桃桃兔 (Flower) — Graceful Pastel Fairy Bunny with Long Arched Ears
# ==============================================================================
def build_pet_1():
    clear_scene()
    PINK = "ffa4b8"
    PINK_L = "ffd4df"
    CREAM = "fff8ee"
    ROSE = "e6557e"
    RIBBON = "f24b78"
    GOLD = "ffda5e"
    BLUSH = "ff7e96"
    IRIS = "7a325c"

    torso = PartBuilder("Torso", (0.0, -0.08, 0.0))
    # Graceful upright slim bunny body (clear waist + soft rounded hips)
    torso.ellipsoid((0.0, -0.15, 0.0), (0.29, 0.33, 0.27), PINK, taper_y=0.30, flatten_bottom=0.10, u_seg=22, v_seg=14)
    torso.ellipsoid((0.0, -0.16, 0.11), (0.20, 0.25, 0.19), CREAM, taper_y=0.24, u_seg=18, v_seg=12)
    # Fluffy petal-ruff collar + crimson bow ribbon at neck
    for i in range(8):
        a = tau * i / 8.0
        torso.ellipsoid((sin(a) * 0.21, 0.08, cos(a) * 0.19), (0.085, 0.055, 0.085), CREAM, u_seg=10, v_seg=6)
    for s in [-1, 1]:
        torso.ellipsoid((s * 0.13, 0.05, 0.24), (0.105, 0.068, 0.048), RIBBON, (0.0, s * 0.18, s * 0.28), 12, 8)
    torso.ellipsoid((0.0, 0.05, 0.265), (0.052, 0.052, 0.038), GOLD, u_seg=10, v_seg=8)

    # Expressive Bunny Head with soft fluffy cheeks & bangs
    head = PartBuilder("Head", (0.0, 0.30, 0.02))
    head.ellipsoid((0.0, 0.33, 0.02), (0.37, 0.32, 0.34), PINK, taper_y=0.10, u_seg=24, v_seg=16)
    # Cute muzzle puff + tiny pink nose + cheeks
    head.ellipsoid((0.0, 0.25, 0.26), (0.17, 0.11, 0.13), CREAM, u_seg=16, v_seg=10)
    head.ellipsoid((0.0, 0.275, 0.375), (0.036, 0.024, 0.024), ROSE, u_seg=10, v_seg=6)
    for s in [-1, 1]:
        head.ellipsoid((0.21 * s, 0.24, 0.29), (0.064, 0.036, 0.024), BLUSH, (0.0, s * 0.35, 0.0), 12, 8)
    # Cute fluffy forehead curl tufts
    for j in range(-1, 2):
        head.ellipsoid((j * 0.095, 0.56 - abs(j) * 0.03, 0.22), (0.072, 0.095, 0.068), PINK_L, (-0.35, 0.0, -0.25 * j), 10, 8)

    # Long graceful arched Rabbit Ears (independent L/R pivots!)
    for s, ename in [(-1, "EarL"), (1, "EarR")]:
        pass
    ear_l = PartBuilder("EarL", (-0.18, 0.58, 0.0))
    ear_l.loft(
        [(-0.18, 0.57, 0.0), (-0.25, 0.80, 0.02), (-0.32, 1.04, 0.04), (-0.42, 1.18, 0.10)],
        [(0.085, 0.070), (0.115, 0.078), (0.105, 0.065), (0.035, 0.028)],
        PINK, segs=12
    )
    ear_l.loft(
        [(-0.19, 0.62, 0.055), (-0.25, 0.82, 0.075), (-0.32, 1.02, 0.085), (-0.39, 1.12, 0.12)],
        [(0.048, 0.026), (0.068, 0.030), (0.058, 0.024), (0.018, 0.014)],
        ROSE, segs=10
    )
    # Golden star-blossom hairclip on left ear
    ear_l.ellipsoid((-0.26, 0.63, 0.11), (0.078, 0.078, 0.034), GOLD, (0.0, -0.3, 0.2), 10, 6)

    ear_r = PartBuilder("EarR", (0.18, 0.58, 0.0))
    ear_r.loft(
        [(0.18, 0.57, 0.0), (0.24, 0.82, 0.01), (0.29, 1.07, 0.0), (0.31, 1.24, -0.02)],
        [(0.085, 0.070), (0.115, 0.078), (0.105, 0.065), (0.035, 0.028)],
        PINK, segs=12
    )
    ear_r.loft(
        [(0.19, 0.62, 0.055), (0.24, 0.84, 0.065), (0.28, 1.05, 0.050), (0.30, 1.18, 0.025)],
        [(0.048, 0.026), (0.068, 0.030), (0.058, 0.024), (0.018, 0.014)],
        ROSE, segs=10
    )

    eye_l = PartBuilder("EyeL", (-0.145, 0.335, 0.315))
    add_anime_eye(eye_l, -1, (-0.145, 0.335, 0.315), scale=1.02, iris_col=IRIS)
    eye_r = PartBuilder("EyeR", (0.145, 0.335, 0.315))
    add_anime_eye(eye_r, 1, (0.145, 0.335, 0.315), scale=1.02, iris_col=IRIS)

    # Dainty bunny forepaws & springy elongated hind feet
    arm_l = PartBuilder("ArmL", (-0.25, -0.03, 0.08))
    arm_l.loft([(-0.25, -0.03, 0.08), (-0.35, -0.14, 0.16), (-0.36, -0.21, 0.21)], [(0.072, 0.065), (0.065, 0.058), (0.052, 0.048)], [PINK, PINK, CREAM], segs=10)
    arm_r = PartBuilder("ArmR", (0.25, -0.03, 0.08))
    arm_r.loft([(0.25, -0.03, 0.08), (0.35, -0.14, 0.16), (0.36, -0.21, 0.21)], [(0.072, 0.065), (0.065, 0.058), (0.052, 0.048)], [PINK, PINK, CREAM], segs=10)

    foot_l = PartBuilder("FootL", (-0.16, -0.45, 0.02))
    foot_l.ellipsoid((-0.16, -0.49, 0.09), (0.105, 0.085, 0.195), CREAM, flatten_bottom=0.28, u_seg=14, v_seg=10)
    foot_l.ellipsoid((-0.16, -0.46, 0.24), (0.075, 0.055, 0.065), PINK_L, u_seg=10, v_seg=8)

    foot_r = PartBuilder("FootR", (0.16, -0.45, 0.02))
    foot_r.ellipsoid((0.16, -0.49, 0.09), (0.105, 0.085, 0.195), CREAM, flatten_bottom=0.28, u_seg=14, v_seg=10)
    foot_r.ellipsoid((0.16, -0.46, 0.24), (0.075, 0.055, 0.065), PINK_L, u_seg=10, v_seg=8)

    # Fluffy pom-pom cottontail with tiny blossom petals
    tail = PartBuilder("Tail", (0.0, -0.24, -0.28))
    tail.ellipsoid((0.0, -0.23, -0.35), (0.17, 0.17, 0.17), CREAM, u_seg=16, v_seg=12)
    for k in range(4):
        a = k * tau / 4.0 + 0.4
        tail.ellipsoid((cos(a) * 0.11, -0.23 + sin(a) * 0.11, -0.44), (0.075, 0.075, 0.065), PINK_L, u_seg=10, v_seg=8)

    export_pet("Pet1_PeachBunny", [torso, head, ear_l, ear_r, eye_l, eye_r, arm_l, arm_r, foot_l, foot_r, tail], "pet_1.glb")


# ==============================================================================
# PET 2: 泡泡鲸 (Water) — Floating Sleek Baby Sky-Whale with Crescent Fluke
# ==============================================================================
def build_pet_2():
    clear_scene()
    SKY = "5ec8fa"
    OCEAN = "2c8ae6"
    DEEP = "1d65c2"
    BELLY = "f2fbff"
    AQUA = "9ef4ff"
    BLUSH = "ff9eb8"
    IRIS = "1b4b99"

    torso = PartBuilder("Torso", (0.0, 0.06, 0.0))
    # Sculpted curved baby-whale body (sweeping horizontal torpedo tapering cleanly toward tail!)
    torso.loft(
        [
            (0.0, 0.05, 0.56),   # Cute rounded whale snout
            (0.0, 0.09, 0.34),   # Broad forehead dome
            (0.0, 0.08, 0.04),   # Chubby mid-body
            (0.0, 0.04, -0.26),  # Tapering trunk
            (0.0, 0.05, -0.52),  # Tail peduncle base
        ],
        [
            (0.24, 0.21),
            (0.42, 0.37),
            (0.41, 0.36),
            (0.28, 0.25),
            (0.14, 0.13),
        ],
        [SKY, SKY, OCEAN, OCEAN, DEEP],
        segs=20, cap_start=True, cap_end=True
    )
    # Soft white-cream scalloped whale belly underside
    torso.ellipsoid((0.0, -0.10, 0.18), (0.36, 0.20, 0.42), BELLY, (0.08, 0.0, 0.0), 20, 12)
    # Curved dorsal water-crest fin on top
    torso.leaf_blade((0.0, 0.38, -0.02), (0.0, 0.62, -0.28), 0.11, 0.045, OCEAN, DEEP, curl=-0.16, up_hint=(1.0, 0.0, 0.0))
    # Cute pale water spots & rosy cheeks
    for s in [-1, 1]:
        torso.ellipsoid((s * 0.34, -0.01, 0.34), (0.055, 0.036, 0.042), BLUSH, (0.0, s * 0.65, 0.0), 10, 6)
        for j in range(3):
            torso.ellipsoid((s * (0.28 + j * 0.03), 0.24 - j * 0.05, 0.08 - j * 0.14), (0.042 - j * 0.006, 0.038 - j * 0.006, 0.052 - j * 0.006), AQUA, u_seg=10, v_seg=6)
    # Friendly wide whale smile
    torso.ellipsoid((0.0, -0.06, 0.56), (0.095, 0.022, 0.025), "26497a", u_seg=10, v_seg=6)

    # Wide-set expressive Whale Eyes perched clearly on the cheek/snout contour (visible from front & 3/4!)
    eye_l = PartBuilder("EyeL", (-0.285, 0.105, 0.455))
    add_anime_eye(eye_l, -1, (-0.285, 0.105, 0.455), scale=1.08, iris_col=IRIS)
    eye_r = PartBuilder("EyeR", (0.285, 0.105, 0.455))
    add_anime_eye(eye_r, 1, (0.285, 0.105, 0.455), scale=1.08, iris_col=IRIS)

    # Articulated sweeping pectoral wing-fins
    fin_l = PartBuilder("FinL", (-0.38, -0.04, 0.10))
    fin_l.leaf_blade((-0.36, -0.04, 0.10), (-0.78, -0.14, -0.08), 0.175, 0.042, OCEAN, AQUA, curl=0.22)
    fin_r = PartBuilder("FinR", (0.38, -0.04, 0.10))
    fin_r.leaf_blade((0.36, -0.04, 0.10), (0.78, -0.14, -0.08), 0.175, 0.042, OCEAN, AQUA, curl=0.22)

    # Articulated Crescent Tail Fluke + Floating Water Ring Halo
    tail = PartBuilder("Tail", (0.0, 0.05, -0.48))
    tail.loft([(0.0, 0.05, -0.46), (0.0, 0.08, -0.68)], [(0.14, 0.12), (0.08, 0.07)], DEEP, segs=12)
    tail.leaf_blade((0.0, 0.08, -0.66), (-0.38, 0.18, -0.84), 0.16, 0.036, OCEAN, AQUA, curl=0.18)
    tail.leaf_blade((0.0, 0.08, -0.66), (0.38, 0.18, -0.84), 0.16, 0.036, OCEAN, AQUA, curl=0.18)

    # Floating crown bubbles rising from the blowhole!
    bubbles = PartBuilder("Bubbles", (0.0, 0.46, 0.14))
    for bx, by, bz, br, bcol in [
        (0.0, 0.48, 0.18, 0.085, AQUA),
        (-0.11, 0.62, 0.12, 0.068, "c8fbff"),
        (0.10, 0.72, 0.16, 0.052, AQUA),
        (-0.04, 0.84, 0.10, 0.038, "ffffff"),
    ]:
        bubbles.ellipsoid((bx, by, bz), (br, br, br), bcol, u_seg=12, v_seg=8)

    export_pet("Pet2_BubbleWhale", [torso, eye_l, eye_r, fin_l, fin_r, tail, bubbles], "pet_2.glb")


# ==============================================================================
# PET 3: 铃羽雀 (Fire) — Hovering Ember Songbird / Mini-Phoenix with Flame Wings
# ==============================================================================
def build_pet_3():
    clear_scene()
    GOLD = "ffc247"
    AMBER = "ff8b30"
    FLAME = "f04c2b"
    CRIMSON = "c92a2a"
    CREAM = "fff4d6"
    BELL = "ffe46b"
    BLUSH = "ff745c"
    IRIS = "8f281b"

    torso = PartBuilder("Torso", (0.0, 0.0, 0.0))
    # Aerodynamic tilted songbird body (chesty front, sleek tapered rump)
    torso.loft(
        [
            (0.0, 0.18, 0.24),
            (0.0, 0.02, 0.12),
            (0.0, -0.10, -0.06),
            (0.0, -0.10, -0.28),
        ],
        [
            (0.24, 0.24),
            (0.32, 0.30),
            (0.28, 0.26),
            (0.15, 0.14),
        ],
        [GOLD, GOLD, AMBER, FLAME],
        segs=20, cap_start=True, cap_end=True
    )
    # Soft cream breast puff + fiery chest feather tuft + golden windbell charm!
    torso.ellipsoid((0.0, -0.04, 0.22), (0.23, 0.22, 0.18), CREAM, u_seg=16, v_seg=12)
    torso.ellipsoid((0.0, 0.08, 0.34), (0.075, 0.075, 0.065), BELL, u_seg=12, v_seg=8)
    torso.ellipsoid((0.0, 0.04, 0.365), (0.030, 0.024, 0.030), CRIMSON, u_seg=8, v_seg=6)

    # Proud Expressive Songbird Head with Pointed Beak & 3-Plume Flame Crown
    head = PartBuilder("Head", (0.0, 0.30, 0.10))
    head.ellipsoid((0.0, 0.34, 0.12), (0.31, 0.29, 0.30), GOLD, taper_y=0.06, u_seg=22, v_seg=14)
    # Sculpted curved coral beak (upper + lower)
    head.loft(
        [(0.0, 0.29, 0.37), (0.0, 0.28, 0.48), (0.0, 0.24, 0.56)],
        [(0.085, 0.068), (0.055, 0.045), (0.014, 0.014)],
        [AMBER, FLAME, FLAME], segs=10
    )
    # Cheek feathers & blush
    for s in [-1, 1]:
        head.ellipsoid((s * 0.22, 0.25, 0.30), (0.056, 0.032, 0.028), BLUSH, (0.0, s * 0.45, 0.0), 10, 6)
        head.leaf_blade((s * 0.26, 0.30, 0.10), (s * 0.44, 0.36, -0.06), 0.075, 0.022, AMBER, FLAME, curl=0.14)
    # Sweeping 3-plume Flame Crown Crest
    head.leaf_blade((0.0, 0.58, 0.14), (0.0, 0.90, -0.18), 0.11, 0.032, AMBER, CRIMSON, curl=0.26)
    head.leaf_blade((0.0, 0.56, 0.08), (-0.15, 0.80, -0.22), 0.085, 0.026, FLAME, CRIMSON, curl=0.22)
    head.leaf_blade((0.0, 0.56, 0.08), (0.15, 0.80, -0.22), 0.085, 0.026, FLAME, CRIMSON, curl=0.22)

    eye_l = PartBuilder("EyeL", (-0.155, 0.345, 0.36))
    add_anime_eye(eye_l, -1, (-0.155, 0.345, 0.36), scale=0.98, iris_col=IRIS)
    eye_r = PartBuilder("EyeR", (0.155, 0.345, 0.36))
    add_anime_eye(eye_r, 1, (0.155, 0.345, 0.36), scale=0.98, iris_col=IRIS)

    # Wide Layered Feathered Flame Wings (5 staggered primary plumes per wing!)
    wing_l = PartBuilder("WingL", (-0.28, 0.10, 0.04))
    wing_r = PartBuilder("WingR", (0.28, 0.10, 0.04))
    for s, wg in [(-1, wing_l), (1, wing_r)]:
        # Upper wing shoulder covert
        wg.ellipsoid((s * 0.40, 0.12, 0.02), (0.18, 0.085, 0.15), GOLD, (0.15, -s * 0.25, s * 0.22), 14, 10)
        # 5 fanned flame primary feathers
        for fi, (dx, dy, dz, w, col_a, col_b) in enumerate([
            (0.92, 0.30, -0.02, 0.115, GOLD, FLAME),
            (0.86, 0.18, -0.14, 0.110, AMBER, FLAME),
            (0.76, 0.06, -0.25, 0.102, AMBER, CRIMSON),
            (0.64, -0.04, -0.33, 0.092, FLAME, CRIMSON),
            (0.50, -0.10, -0.38, 0.080, FLAME, CRIMSON),
        ]):
            wg.leaf_blade((s * 0.28, 0.10, 0.04 - fi * 0.03), (s * dx, dy, dz), w, 0.024, col_a, col_b, curl=0.16)

    # Fanned 3-Feather Flame Tail
    tail = PartBuilder("Tail", (0.0, -0.10, -0.28))
    tail.leaf_blade((0.0, -0.10, -0.26), (0.0, 0.08, -0.84), 0.125, 0.026, GOLD, CRIMSON, curl=0.20)
    tail.leaf_blade((0.0, -0.10, -0.26), (-0.24, 0.02, -0.76), 0.105, 0.024, AMBER, FLAME, curl=0.18)
    tail.leaf_blade((0.0, -0.10, -0.26), (0.24, 0.02, -0.76), 0.105, 0.024, AMBER, FLAME, curl=0.18)

    # Cute golden bird feet tucked neatly below
    foot_l = PartBuilder("FootL", (-0.12, -0.32, 0.04))
    foot_l.ellipsoid((-0.12, -0.38, 0.08), (0.068, 0.048, 0.115), AMBER, u_seg=10, v_seg=8)
    foot_r = PartBuilder("FootR", (0.12, -0.32, 0.04))
    foot_r.ellipsoid((0.12, -0.38, 0.08), (0.068, 0.048, 0.115), AMBER, u_seg=10, v_seg=8)

    export_pet("Pet3_EmberFinch", [torso, head, eye_l, eye_r, wing_l, wing_r, tail, foot_l, foot_r], "pet_3.glb")


if __name__ == "__main__":
    build_pet_0()
    build_pet_1()
    build_pet_2()
    build_pet_3()
    print("[Pets] All 4 articulated original pets exported successfully!")

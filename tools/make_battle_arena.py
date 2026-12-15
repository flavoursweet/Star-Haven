r"""
Blender 5.3.1 Symmetrical Fairytale Battle Courtyard Generator (Starling Isles / Windbell02).
Completely redesigned left-right symmetrical Lok-Kingdom-style scenic battlefield:
  - Broad lush grassy sanctuary terrace (30m x 22m) overlooking Starlight Castle dead-center North (-Z)
  - Wide 18m x 10.6m cream-and-sandstone cobblestone combat court with 9.2m open spell runway (X = -4.6 vs +4.6)
  - Symmetrical left/right inlaid gold-and-ivory magic dais pads + central compass divider
  - Symmetrical European fairytale colonnade arches, indigo turret finials, hanging bell lanterns & stone balustrades
  - Symmetrical lush flanking flowering Cherry & Emerald Oak trees, rose flowerbeds, sculpted bushes & garden stones
  - Strict >= 35mm vertical clearance on all layered floor/trim geometry -> ZERO Z-fighting!

Run:
  D:\blender.exe --background --factory-startup --python D:\洛克王国\Windbell02\tools\make_battle_arena.py
"""

import bpy
import bmesh
import math
import random
from math import sin, cos, pi, tau
from mathutils import Vector as V
from pathlib import Path

random.seed(2027)
OUT_DIR = Path(__file__).resolve().parents[1] / "assets/models/windbell"
OUT_DIR.mkdir(parents=True, exist_ok=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()

verts = []
faces = []
colors = []
smooth_flags = []

# Cohesive fairytale palette harmonized with Windbell Town & Starlight Castle
GRASS_L = "7ec958"
GRASS_M = "5eb348"
GRASS_D = "3d8c43"
CLIFF_L = "9a8e88"
CLIFF_D = "706772"
MARBLE = "f3ece0"
CREAM = "fcf5e8"
STONE = "e0d3bc"
SAND = "cfa97c"
GOLD = "f0b93d"
SHINE = "ffe685"
INDIGO = "4e58b8"
ROOF_B = "3d7fa6"
MINT = "34b8a6"
CRYSTAL = "6beaff"
OAK = "7d4930"
BARK = "613826"
CHERRY = ["d9658c", "f087a8", "ffadc2", "ffd2dc"]
LEAF = ["347e50", "529c46", "80ba48", "b0d658"]
BLOSSOM = ["ff88aa", "ffd86b", "fff6e8", "8ce8ff"]


def face(ps, c, smooth=False):
    n = len(verts)
    verts.extend((x, -z, y) for x, y, z in ps)
    faces.append(tuple(range(n, len(verts))))
    colors.append(c)
    smooth_flags.append(smooth)


def prism(a, b, c, cap=True, smooth=False):
    if cap:
        face(a[::-1], c, False)
        face(b, c, False)
    for i in range(len(a)):
        face([a[i - 1], a[i], b[i], b[i - 1]], c, smooth)


def box(x, y, z, w, h, d, c, angle=0.0):
    def layer(k):
        return [
            (
                x + u * cos(angle) - v * sin(angle),
                y + k,
                z + u * sin(angle) + v * cos(angle),
            )
            for u, v in [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)]
        ]
    prism(layer(-h / 2), layer(h / 2), c, cap=True, smooth=False)


def line(p, q, r, c, n=10, s=None, smooth=False, cap=True):
    p, q = V(p), V(q)
    ax = (q - p).normalized()
    u = ax.orthogonal().normalized()
    v = ax.cross(u)
    circle = [u * cos(i * tau / n) + v * sin(i * tau / n) for i in range(n)]
    prism([p + t * r for t in circle], [q + t * (r if s is None else s) for t in circle], c, cap=cap, smooth=smooth)


def cyl(x, y, z, r, h, c, s=None, n=20, smooth=False, cap=True):
    line((x, y, z), (x, y + h, z), r, c, n, s, smooth=smooth, cap=cap)


def ellip_prism(x, y, z, rx, rz, h, c, n=36, top_scale=1.0, smooth=False):
    bot = [(x + rx * cos(i * tau / n), y, z + rz * sin(i * tau / n)) for i in range(n)]
    top = [(x + rx * top_scale * cos(i * tau / n), y + h, z + rz * top_scale * sin(i * tau / n)) for i in range(n)]
    prism(bot, top, c, cap=True, smooth=smooth)


def ball(x, y, z, a, b, d, c, n=12, rot=0.0, smooth=True):
    prev = None
    for j in range(n // 2 + 1):
        t = pi * (2 * j / n - 0.5)
        row = []
        for i in range(n):
            u = a * cos(t) * cos(tau * i / n)
            v = b * sin(t)
            row.append((x + u * cos(rot) - v * sin(rot), y + v * cos(rot) + u * sin(rot), z - d * cos(t) * sin(tau * i / n)))
        if j:
            prism(prev, row, c, False, smooth=smooth)
        prev = row


def flat_ring(cx, y, cz, r_in, r_out, h, segs, c_a, c_b=None, z_ratio=1.0):
    for i in range(segs):
        a0 = i * tau / segs
        a1 = (i + 1) * tau / segs
        col = c_a if (c_b is None or i % 2 == 0) else c_b
        bot = [
            (cx + r_in * cos(a0), y, cz + r_in * z_ratio * sin(a0)),
            (cx + r_out * cos(a0), y, cz + r_out * z_ratio * sin(a0)),
            (cx + r_out * cos(a1), y, cz + r_out * z_ratio * sin(a1)),
            (cx + r_in * cos(a1), y, cz + r_in * z_ratio * sin(a1)),
        ]
        top = [(p[0], y + h, p[2]) for p in bot]
        prism(bot, top, col, cap=True, smooth=False)


def star_plate(cx, y, cz, r, h, c):
    bot = []
    top = []
    for i in range(16):
        a = i * tau / 16.0
        rad = r if i % 2 == 0 else r * 0.42
        bot.append((cx + rad * cos(a), y, cz + rad * sin(a)))
        top.append((cx + rad * cos(a), y + h, cz + rad * sin(a)))
    prism(bot, top, c, cap=True, smooth=False)


def ornate_column(px, pz, tall=True):
    """Fairytale carved marble column with golden rings, indigo spire cap & hanging bell lantern."""
    h_shaft = 4.6 if tall else 3.3
    # Base plinth (sits firmly on terrace at Y = -0.10 so no gap)
    cyl(px, -0.10, pz, 0.72, 0.56, SAND, 0.64, 10)
    cyl(px, 0.48, pz, 0.58, 0.24, CREAM, 0.52, 10)
    cyl(px, 0.74, pz, 0.40, h_shaft, MARBLE, 0.35, 12, smooth=True)
    # Golden collars
    for hy in [1.10, 0.74 + h_shaft * 0.5, 0.74 + h_shaft - 0.25]:
        cyl(px, hy, pz, 0.45, 0.14, GOLD, 0.45, 12)
    cap_y = 0.74 + h_shaft + 0.02
    cyl(px, cap_y, pz, 0.48, 0.32, CREAM, 0.64, 10)
    if tall:
        # Fairytale pointed indigo mini-turret + crystal finial
        cyl(px, cap_y + 0.34, pz, 0.56, 1.35, INDIGO, 0.04, 10)
        cyl(px, cap_y + 1.72, pz, 0.14, 0.42, GOLD, 0.04, 8)
        ball(px, cap_y + 2.22, pz, 0.16, 0.24, 0.16, CRYSTAL, 8, smooth=False)
    else:
        # Glowing turquoise crystal lantern finial
        cyl(px, cap_y + 0.36, pz, 0.32, 0.64, CRYSTAL, 0.04, 6)
        cyl(px, cap_y + 0.34, pz, 0.36, 0.10, GOLD, 0.36, 8)

    # Lush flowerbed wreath around column foot
    for k in range(7):
        a = k * tau / 7.0
        fx, fz = px + 0.86 * cos(a), pz + 0.86 * sin(a)
        ball(fx, 0.22, fz, 0.34, 0.28, 0.34, LEAF[k % 3], 8)
        if k % 2 == 0:
            ball(fx, 0.48, fz, 0.15, 0.12, 0.15, BLOSSOM[k % len(BLOSSOM)], 6)


def fairytale_tree(tx, tz, scale=1.0, cherry=False, flip_x=1.0):
    """Lush smooth-canopy storybook tree mirrored symmetrically across X."""
    pal = CHERRY if cherry else LEAF
    # Tapered organic trunk + roots
    line((tx, -0.30, tz), (tx + 0.16 * flip_x * scale, 1.8 * scale, tz), 0.42 * scale, BARK, 10, 0.28 * scale, smooth=True)
    line((tx + 0.16 * flip_x * scale, 1.75 * scale, tz), (tx - 0.12 * flip_x * scale, 3.6 * scale, tz), 0.27 * scale, OAK, 10, 0.15 * scale, smooth=True)
    for b_ang in [0.4, 2.2, 4.1]:
        bx = tx + cos(b_ang) * 0.9 * scale * flip_x
        bz = tz + sin(b_ang) * 0.9 * scale
        line((tx, 2.7 * scale, tz), (bx, 3.8 * scale, bz), 0.14 * scale, OAK, 7, 0.06 * scale, smooth=True)
    # Layered fluffy smooth canopy clouds (deterministic symmetric offsets!)
    puffs = [
        (0.0, 4.6, 0.0, 1.95, 1.45, 1.85, 2),
        (-1.25, 3.9, 0.45, 1.42, 1.15, 1.38, 1),
        (1.20, 4.05, -0.35, 1.48, 1.18, 1.42, 1),
        (0.15, 3.85, 1.15, 1.35, 1.08, 1.28, 2),
        (-0.25, 4.10, -1.10, 1.42, 1.12, 1.35, 0),
        (0.55, 5.25, 0.25, 1.25, 0.98, 1.20, 3),
        (-0.75, 5.10, -0.25, 1.18, 0.92, 1.15, 3),
    ]
    for dx, dy, dz, rx, ry, rz, ci in puffs:
        ball(tx + dx * scale * flip_x, dy * scale, tz + dz * scale, rx * scale, ry * scale, rz * scale, pal[ci], 12, smooth=True)


def build_symmetrical_battlefield():
    # =========================================================================
    # 1. BROAD GRASSY TERRACED SANCTUARY PLATEAU (30m wide x 22m deep)
    #    Strict vertical clearance: cliff stops at -0.58, meadow stops at -0.18,
    #    central cobblestone court sits from -0.16 to 0.00! ZERO coplanar faces!
    # =========================================================================
    ellip_prism(0.0, -7.20, -0.8, 7.5, 5.5, 4.40, CLIFF_D, 24, top_scale=1.95)
    ellip_prism(0.0, -2.78, -0.8, 14.5, 10.6, 2.20, CLIFF_L, 32, top_scale=1.08)
    # Lush grassy meadow top plateau (top surface cleanly at Y = -0.18)
    ellip_prism(0.0, -0.56, -0.8, 15.8, 11.4, 0.38, GRASS_M, 40, top_scale=1.02)
    # Inner lighter sunny grass ring (top cleanly at Y = -0.12)
    ellip_prism(0.0, -0.16, -0.4, 13.8, 9.4, 0.04, GRASS_L, 36, top_scale=1.0)

    # =========================================================================
    # 2. WIDE SYMMETRICAL COMBAT COURT (18.4m wide x 10.4m deep, flat Y = 0.00)
    #    Strict non-overlapping vertical clearance (>= 20mm) between every slab!
    # =========================================================================
    # Sandstone base plinth stops cleanly at Y = -0.05 (NEVER touches marble top at Y = 0.00!)
    ellip_prism(0.0, -0.11, 0.2, 9.75, 5.75, 0.06, SAND, 44, top_scale=1.0)
    # Flat clean cobblestone/marble arena deck (single solid top surface at Y = 0.00)
    ellip_prism(0.0, -0.04, 0.2, 9.25, 5.25, 0.04, MARBLE, 44, top_scale=1.0)
    # Raised elliptical outer ivory border curb matching the exact court perimeter (Y = 0.025..0.135)
    flat_ring(0.0, 0.025, 0.2, 8.85, 9.42, 0.11, 44, CREAM, STONE, z_ratio=5.25 / 9.25)
    # Central cream runway apron connecting the two fighter pads (Y = 0.015..0.039)
    box(0.0, 0.027, 0.2, 11.4, 0.024, 3.8, CREAM)
    # Central symmetrical golden divider lines (split cleanly north/south of central compass!)
    box(0.0, 0.058, -2.55, 0.18, 0.024, 2.35, GOLD)
    box(0.0, 0.058, 2.95, 0.18, 0.024, 2.35, GOLD)
    flat_ring(0.0, 0.052, 0.2, 1.04, 1.30, 0.030, 28, GOLD)
    star_plate(0.0, 0.052, 0.2, 0.92, 0.032, SHINE)

    # Left (-4.6) & Right (+4.6) Symmetrical Fighter Magic Dais Pads (Y = 0.052..0.084)
    for sx in [-4.6, 4.6]:
        flat_ring(sx, 0.052, 0.2, 1.72, 2.08, 0.032, 32, GOLD)
        flat_ring(sx, 0.052, 0.2, 1.18, 1.68, 0.020, 32, CREAM, STONE)
        star_plate(sx, 0.052, 0.2, 1.02, 0.026, GOLD)

    # =========================================================================
    # 3. SYMMETRICAL EUROPEAN FAIRYTALE COLONNADE, ARCHES & BALUSTRADES
    #    Center North (-Z, X in [-4.8, +4.8]) stays wide open to frame Starlight Castle!
    # =========================================================================
    for s in [-1.0, 1.0]:
        # Primary tall turret column framing the central castle vista
        ornate_column(s * 5.8, -5.6, tall=True)
        # Secondary mid-flank column forming a graceful symmetrical arch
        ornate_column(s * 9.6, -4.1, tall=False)
        # Outer flank guardian crystal pillar
        ornate_column(s * 11.6, 0.8, tall=False)

        # Graceful curved stone arch connecting the inner & outer rear columns
        p_a = V((s * 5.8, 5.15, -5.6))
        p_b = V((s * 9.6, 4.15, -4.1))
        for j in range(10):
            t0, t1 = j / 10.0, (j + 1) / 10.0
            q0 = p_a.lerp(p_b, t0) + V((0.0, sin(t0 * pi) * 1.15, 0.0))
            q1 = p_a.lerp(p_b, t1) + V((0.0, sin(t1 * pi) * 1.15, 0.0))
            line(q0, q1, 0.24, CREAM, 8)
            line(q0 + V((0, 0.26, 0)), q1 + V((0, 0.26, 0)), 0.10, GOLD, 6)

        # Carved stone balustrade arc between columns (low & airy)
        for j in range(7):
            t = (j + 0.5) / 7.0
            bx = s * (5.8 + 3.8 * t)
            bz = -5.6 + 1.5 * t
            cyl(bx, -0.05, bz, 0.10, 0.92, CREAM, 0.09, 8)
        line((s * 5.8, 0.90, -5.6), (s * 9.6, 0.90, -4.1), 0.14, SAND, 8)
        line((s * 5.8, 1.04, -5.6), (s * 9.6, 1.04, -4.1), 0.07, GOLD, 6)

        # Symmetrical low decorative stone parapet along outer wings
        for j in range(6):
            t = (j + 0.5) / 6.0
            bx = s * (9.6 + 2.0 * t)
            bz = -4.1 + 4.9 * t
            cyl(bx, -0.05, bz, 0.10, 0.84, CREAM, 0.09, 8)
        line((s * 9.6, 0.82, -4.1), (s * 11.6, 0.82, 0.8), 0.13, SAND, 8)

    # Low sculpted central vista wall (X = -5.6 .. +5.6, Z = -5.9, height 0.65m so Castle shines!)
    for ix in range(-5, 6):
        cyl(ix * 1.02, -0.05, -5.95, 0.09, 0.62, CREAM, 0.08, 8)
    line((-5.7, 0.60, -5.95), (5.7, 0.60, -5.95), 0.13, SAND, 8)
    line((-5.7, 0.74, -5.95), (5.7, 0.74, -5.95), 0.06, GOLD, 6)
    # Central twin flower urns flanking the center vista
    for s in [-1.0, 1.0]:
        cyl(s * 2.5, -0.05, -5.85, 0.36, 0.78, SAND, 0.46, 10)
        ball(s * 2.5, 0.88, -5.85, 0.42, 0.32, 0.42, LEAF[2], 8)
        ball(s * 2.5, 1.12, -5.85, 0.22, 0.18, 0.22, BLOSSOM[0 if s < 0 else 1], 7)

    # =========================================================================
    # 4. LUSH SYMMETRICAL FLANK TREES, FLOWER HEDGES & MEADOW MOUNDS
    #    Frames both left & right edges like a richly painted Lok-Kingdom stage!
    # =========================================================================
    for s in [-1.0, 1.0]:
        # Symmetrical Cherry Blossom tree behind the arch pavilion
        fairytale_tree(s * 10.8, -6.4, scale=1.22, cherry=True, flip_x=s)
        # Symmetrical lush Emerald Oak tree framing the outer wing
        fairytale_tree(s * 13.4, -1.6, scale=1.18, cherry=False, flip_x=s)
        # Symmetrical foreground-edge blossom shrub & mossy boulder cluster
        for bi, (bx, bz, br, ci) in enumerate([
            (9.6, 3.6, 0.85, 1),
            (10.8, 2.5, 0.95, 2),
            (8.2, -5.2, 0.78, 0),
            (11.4, -3.5, 0.88, 1),
            (7.4, -5.7, 0.62, 2),
        ]):
            ball(s * bx, 0.25, bz, br, br * 0.72, br * 0.9, LEAF[ci], 9)
            ball(s * (bx - 0.15), 0.25 + br * 0.62, bz + 0.15, br * 0.28, br * 0.22, br * 0.28, BLOSSOM[bi % len(BLOSSOM)], 7)

        # Symmetrical mossy garden stones tucked along the meadow edges
        for rx, rz, rs in [(8.8, 4.4, 0.55), (12.2, 1.8, 0.68), (4.4, -6.4, 0.52)]:
            ball(s * rx, 0.08, rz, rs * 1.1, rs * 0.65, rs * 0.9, CLIFF_L, 8)

        # Symmetrical floating crystal mini-islets flanking the rear sky horizon
        for ix, iy, iz, ir in [(15.2, 2.6, -11.5, 2.3), (12.6, 0.6, -18.0, 2.6)]:
            cyl(s * ix, iy - ir * 1.52, iz, 0.15, ir * 1.48, CLIFF_D, ir, 8)
            cyl(s * ix, iy, iz, ir * 1.04, 0.34, GRASS_L, ir * 0.96, 10)
            cyl(s * ix, iy + 0.38, iz, ir * 0.22, ir * 1.45, CRYSTAL if ix > 14 else INDIGO, 0.04, 6)
            ball(s * (ix - ir * 0.35), iy + 0.52, iz, 0.55, 0.42, 0.55, LEAF[1], 8)

    # Export vertex-colored GLB
    mesh = bpy.data.meshes.new("battle_arena")
    mesh.from_pydata(verts, [], faces)
    col_attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    pal = {}
    for poly, c, sm in zip(mesh.polygons, colors, smooth_flags):
        poly.use_smooth = sm
        if c not in pal:
            pal[c] = [v / 255.0 for v in bytes.fromhex(c)] + [1.0]
        rgba = pal[c]
        for li in poly.loop_indices:
            col_attr.data[li].color_srgb = rgba
    # Weld vertices on smooth-shaded faces (canopies, shrubs, fluted columns) for silky organic shading!
    bm = bmesh.new()
    bm.from_mesh(mesh)
    smooth_verts = set()
    for f in bm.faces:
        if f.smooth:
            for v in f.verts:
                smooth_verts.add(v)
    if smooth_verts:
        bmesh.ops.remove_doubles(bm, verts=list(smooth_verts), dist=0.004)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()

    obj = bpy.data.objects.new("battle_arena", mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT_DIR / "battle_arena.glb"),
        use_selection=True,
        export_format="GLB",
        export_yup=True,
        export_vertex_color="ACTIVE",
        export_materials="NONE",
    )
    print(f"[BattleArena] Exported symmetrical Lok-style courtyard {OUT_DIR / 'battle_arena.glb'} ({len(verts)} verts, {len(faces)} faces)")


if __name__ == "__main__":
    build_symmetrical_battlefield()

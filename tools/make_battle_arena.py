r"""
Blender 5.3.1 Floating Starlight Duel Arena Generator (Windbell02).
Creates a dreamy fairytale circular floating marble & crystal arena with:
  - Sculpted tapered floating rock/crystal underside + stepped marble dais
  - Inlaid concentric gold & star-compass floor medallions
  - Open rear vista (North, -Z in Godot) framing the real Starlight Castle!
  - 6 ornate arched colonnade pillars with glowing turquoise crystal finials & flower beds
  - Flanking floating satellite crystal islets & golden windbell lanterns

Uses the same vertex-color ('Col', CORNER domain) + painted.gdshader pipeline as Windbell Town,
keeping WebGL 2 / GL Compatibility draw calls ultra low (single merged arena mesh!).

Run:
  D:\blender.exe --background --factory-startup --python D:\洛克王国\Windbell02\tools\make_battle_arena.py
"""

import bpy, bmesh, math, random
from math import sin, cos, pi, tau
from mathutils import Vector as V
from pathlib import Path

random.seed(2026)
OUT_DIR = Path(__file__).resolve().parents[1] / "assets/models/windbell"
OUT_DIR.mkdir(parents=True, exist_ok=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()

verts = []
faces = []
colors = []

# Cohesive fairytale marble, gold, indigo, mint & blossom palette
CREAM = "f4ead2"
IVORY = "fff7e4"
MARBLE = "e8e2d5"
SAND = "d8ba8c"
ROCK_L = "8c869c"
ROCK_D = "635e78"
GOLD = "f0b93d"
SHINE = "ffe585"
MINT = "34b8a6"
CRYSTAL = "6beaff"
INDIGO = "4e58b8"
VIOLET = "6c5cc2"
OAK = "8c5236"
LEAF_A = "4ea649"
LEAF_B = "78c452"
BLOSSOM = ["ff88aa", "ffd86b", "fff5e8", "92e8ff"]


def face(ps, c):
    n = len(verts)
    verts.extend((x, -z, y) for x, y, z in ps)
    faces.append(tuple(range(n, len(verts))))
    colors.append(c)


def prism(a, b, c, cap=True):
    if cap:
        face(a[::-1], c)
        face(b, c)
    for i in range(len(a)):
        face([a[i - 1], a[i], b[i], b[i - 1]], c)


def box(x, y, z, w, h, d, c, angle=0.0):
    def layer(k):
        return [
            (
                x + u * cos(angle) - v * sin(angle),
                y + u * sin(angle) + v * cos(angle),
                z + k,
            )
            for u, v in [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
        ]
    prism(layer(-d / 2), layer(d / 2), c)


def line(p, q, r, c, n=8, s=None):
    p, q = V(p), V(q)
    ax = (q - p).normalized()
    u = ax.orthogonal().normalized()
    v = ax.cross(u)
    circle = [u * cos(i * tau / n) + v * sin(i * tau / n) for i in range(n)]
    prism([p + t * r for t in circle], [q + t * (r if s is None else s) for t in circle], c)


def cyl(x, y, z, r, h, c, s=None, n=24):
    line((x, y, z), (x, y + h, z), r, c, n, s)


def ball(x, y, z, a, b, d, c, n=10, rot=0.0):
    prev = None
    for j in range(n // 2 + 1):
        t = pi * (2 * j / n - 0.5)
        row = []
        for i in range(n):
            u = a * cos(t) * cos(tau * i / n)
            v = b * sin(t)
            row.append((x + u * cos(rot) - v * sin(rot), y + v * cos(rot) + u * sin(rot), z - d * cos(t) * sin(tau * i / n)))
        if j:
            prism(prev, row, c, False)
        prev = row


def ring_flat(y, r_in, r_out, h, segs, c_a, c_b=None):
    for i in range(segs):
        a0 = i * tau / segs
        a1 = (i + 1) * tau / segs
        col = c_a if (c_b is None or i % 2 == 0) else c_b
        bot = [(r_in * cos(a0), y, r_in * sin(a0)), (r_out * cos(a0), y, r_out * sin(a0)),
               (r_out * cos(a1), y, r_out * sin(a1)), (r_in * cos(a1), y, r_in * sin(a1))]
        top = [(p[0], y + h, p[2]) for p in bot]
        prism(bot, top, col)


def star_inlay(x, y, z, r, c=GOLD):
    for i in range(8):
        a = i * tau / 8
        rad = r if i % 2 == 0 else r * 0.38
        an = (i + 1) * tau / 8
        rad_n = r if (i + 1) % 2 == 0 else r * 0.38
        face([(x, y, z), (x + rad * cos(a), y, z + rad * sin(a)), (x + rad_n * cos(an), y, z + rad_n * sin(an))], c)


def pillar(px, pz, yaw):
    # Carved marble pedestal, fluted column, golden capital, indigo mini-spire & crystal finial
    cyl(px, 0.0, pz, 0.68, 0.55, SAND, 0.62, 10)
    cyl(px, 0.55, pz, 0.56, 0.25, IVORY, 0.52, 10)
    cyl(px, 0.80, pz, 0.42, 3.35, CREAM, 0.37, 12)
    for hy in [1.1, 2.4, 3.85]:
        cyl(px, hy, pz, 0.46, 0.14, GOLD, 0.46, 12)
    cyl(px, 4.15, pz, 0.52, 0.32, IVORY, 0.64, 10)
    # Floating crystal diamond crowned above each pillar
    cyl(px, 4.30, pz, 0.03, 0.44, MINT, 0.34, 6)
    cyl(px, 4.76, pz, 0.34, 0.72, CRYSTAL, 0.03, 6)
    # Flower cluster wrapping the pillar foot
    for k in range(6):
        a = yaw + k * tau / 6
        fx, fz = px + 0.78 * cos(a), pz + 0.78 * sin(a)
        ball(fx, 0.24, fz, 0.28, 0.24, 0.28, LEAF_A if k % 2 else LEAF_B, 7)
        if k % 2 == 0:
            ball(fx, 0.44, fz, 0.13, 0.11, 0.13, BLOSSOM[k % len(BLOSSOM)], 6)


def build_arena():
    # 1. Floating crystalline underside (stops cleanly at Y = -0.24 so it NEVER Z-fights with the marble floor!)
    cyl(0, -6.44, 0, 0.55, 4.6, ROCK_D, 6.4, 16)
    cyl(0, -1.84, 0, 6.4, 1.0, ROCK_L, 8.2, 24)
    cyl(0, -0.84, 0, 8.2, 0.60, SAND, 8.5, 32)
    # Glowing crystal veins beneath the floating island
    for i in range(6):
        a = i * tau / 6 + 0.35
        line((cos(a) * 4.4, -3.0, sin(a) * 4.4), (cos(a) * 2.1, -5.8, sin(a) * 2.1), 0.45, CRYSTAL if i % 2 else VIOLET, 6, 0.06)

    # 2. Main circular marble duel floor (single clean top surface at Y = 0.00, well-separated inlays)
    cyl(0, -0.24, 0, 8.46, 0.24, MARBLE, 8.46, 40)
    ring_flat(0.02, 7.65, 8.52, 0.16, 40, IVORY, SAND)
    ring_flat(0.02, 3.88, 6.12, 0.026, 36, CREAM, MARBLE)
    ring_flat(0.02, 6.14, 6.44, 0.052, 40, GOLD)
    ring_flat(0.02, 3.64, 3.86, 0.052, 36, GOLD)
    # Central inlaid golden Star Compass emblem (generous vertical clearance, zero Z-fighting)
    star_inlay(0, 0.036, 0, 2.55, GOLD)
    star_inlay(0, 0.064, 0, 1.35, SHINE)

    # 3. Perimeter carved stone balustrades + 6 Colonnade Pillars
    # Keep the central North vista (-Z, angle around -pi/2) wide open so Starlight Castle shines unobstructed!
    pillar_angles = [
        -pi * 0.80, -pi * 0.65,   # NW arc
        -pi * 0.35, -pi * 0.20,   # NE arc
        pi * 0.08, pi * 0.92,     # East & West side anchors
    ]
    for a in pillar_angles:
        pillar(cos(a) * 7.85, sin(a) * 7.85, a)

    # Graceful arched stone lintels pairing the NW pillars and NE pillars
    for a0, a1 in [(-pi * 0.80, -pi * 0.65), (-pi * 0.35, -pi * 0.20)]:
        for j in range(10):
            t0, t1 = j / 10.0, (j + 1) / 10.0
            ang0 = a0 + (a1 - a0) * t0
            ang1 = a0 + (a1 - a0) * t1
            y0 = 4.2 + sin(t0 * pi) * 1.15
            y1 = 4.2 + sin(t1 * pi) * 1.15
            line((cos(ang0) * 7.85, y0, sin(ang0) * 7.85), (cos(ang1) * 7.85, y1, sin(ang1) * 7.85), 0.24, IVORY, 8)
            line((cos(ang0) * 7.85, y0 + 0.24, sin(ang0) * 7.85), (cos(ang1) * 7.85, y1 + 0.24, sin(ang1) * 7.85), 0.12, GOLD, 6)

    # Low sculpted stone parapet & flowering hedge arcs along the back/sides (leaving South camera arc open!)
    for i in range(28):
        a0 = -pi * 1.05 + i * (pi * 1.10) / 28.0
        a1 = -pi * 1.05 + (i + 1) * (pi * 1.10) / 28.0
        am = (a0 + a1) * 0.5
        # Keep the center-north castle window super low (height 0.42) so castle silhouette is completely unobstructed
        low_window = abs(am + pi * 0.5) < 0.38
        ph = 0.42 if low_window else 0.78
        p0 = (cos(a0) * 8.15, 0.0, sin(a0) * 8.15)
        p1 = (cos(a1) * 8.15, 0.0, sin(a1) * 8.15)
        line((p0[0], ph * 0.5, p0[2]), (p1[0], ph * 0.5, p1[2]), ph * 0.38, IVORY if i % 2 else CREAM, 6)
        line((p0[0], ph + 0.08, p0[2]), (p1[0], ph + 0.08, p1[2]), 0.12, GOLD, 6)
        if i % 3 == 0 and not low_window:
            ball(cos(am) * 7.55, 0.32, sin(am) * 7.55, 0.44, 0.34, 0.44, LEAF_A if i % 2 else LEAF_B, 7)
            ball(cos(am) * 7.48, 0.56, sin(am) * 7.48, 0.16, 0.14, 0.16, BLOSSOM[i % len(BLOSSOM)], 6)

    # 4. 4 Floating Satellite Crystal Islets orbiting gracefully outside the arena rim
    for ix, iy, iz, ir in [
        (-13.5, 1.4, -7.2, 2.2),
        (13.8, 2.1, -6.4, 2.4),
        (-11.8, -0.6, -15.5, 2.8),
        (12.2, 0.4, -14.8, 2.5),
    ]:
        cyl(ix, iy - ir * 1.47, iz, 0.15, ir * 1.45, ROCK_D, ir, 8)
        cyl(ix, iy, iz, ir * 1.04, 0.32, LEAF_B, ir * 0.96, 10)
        # Tall glowing obelisk crystal on each floating islet
        cyl(ix, iy + 0.34, iz, ir * 0.24, ir * 1.55, CRYSTAL if ix < 0 else INDIGO, 0.04, 6)
        ball(ix + ir * 0.4, iy + 0.5, iz, 0.55, 0.42, 0.55, LEAF_A, 7)

    # Export vertex-colored GLB
    mesh = bpy.data.meshes.new("battle_arena")
    mesh.from_pydata(verts, [], faces)
    col_attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    pal = {}
    for poly, c in zip(mesh.polygons, colors):
        if c not in pal:
            pal[c] = [v / 255.0 for v in bytes.fromhex(c)] + [1.0]
        for li in poly.loop_indices:
            col_attr.data[li].color_srgb = pal[c]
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
    print(f"[BattleArena] Exported {OUT_DIR / 'battle_arena.glb'} ({len(verts)} verts, {len(faces)} faces)")


if __name__ == "__main__":
    build_arena()

"""Shared tools for the art: sculpt shapes as smooth-blended volumes, then light and render them in Blender.

Space: x right, y away from the viewer, z up, one unit is about a metre. Needs `pip install bpy scikit-image`.
"""
import math
import bpy
import numpy as np
from skimage.measure import marching_cubes


def curve(points, n=6):
    """A smooth line through the points. Works on positions and on radii."""
    p = np.asarray(points, float)
    if p.ndim == 1:
        p = p[:, None]
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.arange(n) / n:
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    return np.array(out + [p[-1]])


class Sculpt:
    """A block of clay. Every call blends one more shape into it, or cuts one out."""

    def __init__(self, lo, hi, step=.008):
        self.lo, self.step = np.array(lo, float), step
        self.n = np.ceil((np.array(hi) - self.lo) / step).astype(int) + 1
        self.d = np.full(self.n, 9., np.float32)

    def _box(self, lo, hi):
        a = np.clip(((np.array(lo) - self.lo) / self.step).astype(int), 0, self.n)
        b = np.clip(((np.array(hi) - self.lo) / self.step).astype(int) + 2, 0, self.n)
        if (b <= a).any():
            return None, None
        axes = [(self.lo[i] + self.step * np.arange(a[i], b[i])).astype(np.float32) for i in range(3)]
        return tuple(slice(*s) for s in zip(a, b)), np.meshgrid(*axes, indexing='ij', sparse=True)

    def _join(self, where, new, k, cut):
        old = self.d[where]
        if cut:
            old, new = -old, new
        h = np.maximum(k - np.abs(old - new), 0) / k
        mix = np.minimum(old, new) - h * h * k * .25
        self.d[where] = -mix if cut else mix

    def cone(self, a, b, ra, rb, k=.02, cut=False):
        a, b = np.array(a, float), np.array(b, float)
        m = max(ra, rb) + k + 3 * self.step
        where, g = self._box(np.minimum(a, b) - m, np.maximum(a, b) + m)
        if where is None:
            return
        ab = b - a
        t = np.clip(sum((g[i] - a[i]) * ab[i] for i in range(3)) / max(ab @ ab, 1e-9), 0, 1)
        dist = np.sqrt(sum((g[i] - a[i] - t * ab[i])**2 for i in range(3)))
        self._join(where, (dist - (ra + (rb - ra) * t)).astype(np.float32), k, cut)

    def tube(self, points, radii, k=.02, mirror=False, cut=False, n=6):
        p = curve(points, n)
        r = np.maximum(curve(np.interp(np.linspace(0, 1, len(points)), np.linspace(0, 1, len(radii)), radii), n)[:, 0], .0015)
        for side in ((1, -1) if mirror else (1,)):
            for i in range(len(p) - 1):
                self.cone(p[i] * (side, 1, 1), p[i + 1] * (side, 1, 1), r[i], r[i + 1], k, cut)

    def ball(self, c, r, k=.02, turn=(0, 0, 0), mirror=False, cut=False):
        """An ellipsoid with radii r, turned by degrees around x, y and z."""
        r = np.broadcast_to(np.array(r, float), 3)
        for side in ((1, -1) if mirror else (1,)):
            at = np.array(c, float) * (side, 1, 1)
            rot = turning(turn[0], turn[1] * side, turn[2] * side)
            m = r.max() + k + 3 * self.step
            where, g = self._box(at - m, at + m)
            if where is None:
                continue
            q = [sum(rot[j, i] * (g[j] - at[j]) for j in range(3)) for i in range(3)]
            k0 = np.sqrt(sum((q[i] / r[i])**2 for i in range(3)))
            k1 = np.sqrt(sum((q[i] / r[i]**2)**2 for i in range(3))) + 1e-6
            self._join(where, (k0 * (k0 - 1) / k1).astype(np.float32), k, cut)

    def box(self, c, half, round=.02, k=.01, turn=(0, 0, 0), mirror=False, cut=False):
        half = np.array(half, float)
        for side in ((1, -1) if mirror else (1,)):
            at = np.array(c, float) * (side, 1, 1)
            rot = turning(turn[0], turn[1] * side, turn[2] * side)
            m = np.linalg.norm(half) + k + 3 * self.step
            where, g = self._box(at - m, at + m)
            if where is None:
                continue
            q = [np.abs(sum(rot[j, i] * (g[j] - at[j]) for j in range(3))) - (half[i] - round) for i in range(3)]
            out = np.sqrt(sum(np.maximum(v, 0)**2 for v in q)) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0)
            self._join(where, (out - round).astype(np.float32), k, cut)

    def ring(self, c, R, r, k=.01, turn=(0, 0, 0), cut=False, squash=1):
        """A torus lying flat, then turned."""
        at, rot = np.array(c, float), turning(*turn)
        m = R + r + k + 3 * self.step
        where, g = self._box(at - m, at + m)
        q = [sum(rot[j, i] * (g[j] - at[j]) for j in range(3)) for i in range(3)]
        self._join(where, (np.sqrt((np.sqrt(q[0]**2 + q[1]**2) - R)**2 + (q[2] / squash)**2) - r).astype(np.float32), k, cut)

    def rough(self, size, amount, seed=1):
        """Push the surface in and out with soft noise."""
        from scipy.ndimage import zoom
        small = np.random.default_rng(seed).normal(size=np.ceil(self.n * self.step / size).astype(int) + 4)
        big = zoom(small, (self.n + 2) / (np.array(small.shape) - 3), order=3)[tuple(slice(0, s) for s in self.n)]
        self.d += (big * amount).astype(np.float32)

    def mesh(self, material, name='part'):
        v, f, _, _ = marching_cubes(np.pad(self.d, 1, constant_values=9), 0, spacing=(self.step,) * 3)
        return add_mesh(v + self.lo - self.step, f[:, ::-1], material, name)


def turning(x=0, y=0, z=0):
    x, y, z = np.radians([x, y, z])
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return (np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
            @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]))


def add_mesh(v, f, material, name='part', smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(np.asarray(v).tolist(), [], np.asarray(f).tolist() if not isinstance(f, list) else f)
    me.materials.append(material)
    if smooth:
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def bead(c, r, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=c)
    ob = bpy.context.object
    ob.scale = np.broadcast_to(r, 3)
    bpy.ops.object.shade_smooth()
    ob.data.materials.append(material)
    return ob


def block(c, half, material, bevel=.01, turn=(0, 0, 0)):
    v = [(x * half[0], y * half[1], z * half[2]) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    ob = add_mesh(v, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]], material, smooth=False)
    ob.location, ob.rotation_euler = c, np.radians(turn)
    if bevel:
        m = ob.modifiers.new('bevel', 'BEVEL')
        m.width, m.segments = bevel, 2
    return ob


def pipe(a, b, r, material, sides=20):
    from mathutils import Vector
    a, b = np.array(a, float), np.array(b, float)
    half = np.linalg.norm(b - a) / 2
    turn = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    v = [(r * np.cos(t), r * np.sin(t), z) for z in (-half, half) for t in turn]
    walls = [[i, (i + 1) % sides, sides + (i + 1) % sides, sides + i] for i in range(sides)]
    ob = add_mesh(v, walls + [list(range(sides))[::-1], list(range(sides, 2 * sides))], material)
    for f in ob.data.polygons[-2:]:
        f.use_smooth = False
    ob.location = (a + b) / 2
    ob.rotation_euler = Vector(b - a).to_track_quat('Z', 'Y').to_euler()
    return ob


# Materials

def rgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055)**2.4 for x in c) + (1,)


def stuff(name, light, dark=None, rough=.4, metal=0, sss=0, sss_color=None, coat=0, bump=.3, grain=30, cells=0, wear=None, stretch=(1, 1, 1), glow=None, power=0, see=0):
    """One surface. light and dark are mixed by noise and by how sunken the spot is; wear shows on edges."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    N, L = t.nodes, t.links
    b = next(n for n in N if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = coat
    b.inputs['Coat Roughness'].default_value = .12
    if see:
        b.inputs['Transmission Weight'].default_value = see
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Radius'].default_value = rgb(sss_color or light)[:3]
        b.inputs['Subsurface Scale'].default_value = .06
    if glow:
        b.inputs['Emission Color'].default_value = rgb(glow)
        b.inputs['Emission Strength'].default_value = power
    co = N.new('ShaderNodeTexCoord')
    mp = N.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = stretch
    L.new(co.outputs['Object'], mp.inputs[0])
    noise = N.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = grain
    noise.inputs['Detail'].default_value = 7
    noise.inputs['Roughness'].default_value = .6
    L.new(mp.outputs[0], noise.inputs['Vector'])
    height = noise.outputs[0]
    if cells:
        v = N.new('ShaderNodeTexVoronoi')
        v.feature = 'SMOOTH_F1'
        v.inputs['Scale'].default_value = cells
        L.new(mp.outputs[0], v.inputs['Vector'])
        add = N.new('ShaderNodeMath')
        add.operation = 'MULTIPLY_ADD'
        L.new(v.outputs['Distance'], add.inputs[0])
        add.inputs[1].default_value = -1.6
        L.new(height, add.inputs[2])
        height = add.outputs[0]
    if dark:
        big = N.new('ShaderNodeTexNoise')
        big.inputs['Scale'].default_value = grain / 6
        big.inputs['Detail'].default_value = 5
        L.new(mp.outputs[0], big.inputs['Vector'])
        geo = N.new('ShaderNodeNewGeometry')
        edge = N.new('ShaderNodeMapRange')
        edge.inputs['From Min'].default_value, edge.inputs['From Max'].default_value = .43, .57
        L.new(geo.outputs['Pointiness'], edge.inputs[0])
        both = N.new('ShaderNodeMath')
        both.operation = 'MULTIPLY_ADD'
        L.new(big.outputs[0], both.inputs[0])
        both.inputs[1].default_value = 1.3
        less = N.new('ShaderNodeMath')
        less.operation = 'SUBTRACT'
        less.inputs[1].default_value = .65
        L.new(edge.outputs[0], less.inputs[0])
        L.new(less.outputs[0], both.inputs[2])
        ramp = N.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .2, .85
        ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = rgb(dark), rgb(light)
        L.new(both.outputs[0], ramp.inputs[0])
        col = ramp.outputs[0]
        if wear:
            sharp = N.new('ShaderNodeMapRange')
            sharp.inputs['From Min'].default_value, sharp.inputs['From Max'].default_value = .53, .6
            L.new(geo.outputs['Pointiness'], sharp.inputs[0])
            cut = N.new('ShaderNodeMath')
            cut.operation = 'MULTIPLY'
            L.new(sharp.outputs[0], cut.inputs[0])
            L.new(noise.outputs[0], cut.inputs[1])
            mix = N.new('ShaderNodeMix')
            mix.data_type = 'RGBA'
            L.new(cut.outputs[0], mix.inputs['Factor'])
            L.new(col, mix.inputs[6])
            mix.inputs[7].default_value = rgb(wear)
            col = mix.outputs[2]
        L.new(col, b.inputs['Base Color'])
    else:
        b.inputs['Base Color'].default_value = rgb(light)
    if bump:
        bp = N.new('ShaderNodeBump')
        bp.inputs['Strength'].default_value = bump
        bp.inputs['Distance'].default_value = .012
        L.new(height, bp.inputs['Height'])
        L.new(bp.outputs[0], b.inputs['Normal'])
    return m


def light(at, to, size, power, colour):
    from mathutils import Vector
    d = bpy.data.lights.new('light', 'AREA')
    d.size, d.energy, d.color = size, power, rgb(colour)[:3]
    ob = bpy.data.objects.new('light', d)
    ob.location = at
    ob.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.collection.objects.link(ob)
    return ob


def new_scene(width, height, samples, clear=True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 6
    s.cycles.caustics_reflective = s.cycles.caustics_refractive = False
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = width, height, 100
    s.render.film_transparent = clear
    s.view_settings.view_transform = 'AgX'
    s.view_settings.look = 'AgX - Medium High Contrast'
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA' if clear else 'RGB'
    s.world = bpy.data.worlds.new('w')
    s.world.use_nodes = True
    return s


def ambient(colour, power):
    bg = next(n for n in bpy.context.scene.world.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value, bg.inputs[1].default_value = rgb(colour), power


def camera(at, to, lens=85, ortho=None):
    from mathutils import Vector
    c = bpy.data.cameras.new('cam')
    if ortho:
        c.type, c.ortho_scale = 'ORTHO', ortho
    c.lens = lens
    ob = bpy.data.objects.new('cam', c)
    ob.location = at
    ob.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.collection.objects.link(ob)
    bpy.context.scene.camera = ob
    return ob


def shoot(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

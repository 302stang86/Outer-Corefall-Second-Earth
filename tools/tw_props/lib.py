"""Small modelling kit for the Test World props (Python + numpy + trimesh). Metres, Y up, flat origin on the ground.
Every part is built with its own normals and world-scale UVs, grouped by material name. Material names match the
roles in scripts/painted_look.gd (_role) so the painted textures are applied in the game."""
import numpy as np, trimesh
from trimesh.visual.material import PBRMaterial
from trimesh.visual import TextureVisuals

# base colours (only used if a role has no painted picture); linear-ish sRGB 0..1
BASE = {
 "wood_brown": (0.42, 0.30, 0.20), "wood_gray": (0.45, 0.42, 0.38), "wood_dark": (0.22, 0.16, 0.11),
 "metal_rust": (0.45, 0.25, 0.15), "metal_gray": (0.52, 0.55, 0.58), "steel_dark": (0.16, 0.17, 0.19),
 "rubber": (0.07, 0.07, 0.07), "tarp": (0.35, 0.40, 0.33), "brick": (0.55, 0.30, 0.24),
 "concrete": (0.55, 0.54, 0.52), "plaster_in": (0.72, 0.68, 0.60), "fabric_a": (0.55, 0.50, 0.42),
 "fabric_b": (0.18, 0.22, 0.30), "bark_char": (0.20, 0.16, 0.12), "plastic_white": (0.80, 0.78, 0.72),
 "ceramic": (0.85, 0.83, 0.78), "paint_red": (0.65, 0.18, 0.14), "paint_blue": (0.25, 0.40, 0.60),
 "paint_yellow": (0.80, 0.65, 0.20), "paint_green": (0.30, 0.50, 0.30), "paint_orange": (0.80, 0.45, 0.18),
 "MI_Props_Crates": (0.45, 0.40, 0.30), "cardboard": (0.55, 0.45, 0.32), "chrome": (0.70, 0.72, 0.74),
 "glass_dark": (0.10, 0.14, 0.16), "soil": (0.30, 0.22, 0.14), "straw": (0.62, 0.52, 0.30),
 "hull_sooty": (0.10, 0.09, 0.08), "toy_red": (0.70, 0.22, 0.18), "tile": (0.60, 0.58, 0.54),
}

def rotmat(rx=0.0, ry=0.0, rz=0.0):
    cx, sx = np.cos(rx), np.sin(rx); cy, sy = np.cos(ry), np.sin(ry); cz, sz = np.cos(rz), np.sin(rz)
    Rx = np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])
    Ry = np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])
    Rz = np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])
    return Ry @ Rx @ Rz   # yaw, then pitch, then roll (in local frame order)

class Model:
    def __init__(self, name, seed=1):
        self.name = name
        self.parts = {}     # material -> [V, F, N, UV] lists
        self.rng = np.random.default_rng(seed)

    # -------- raw adder
    def _add(self, mat, V, F, N, UV, pos=(0,0,0), rot=(0,0,0), scale=(1,1,1)):
        V = np.asarray(V, float) * np.asarray(scale, float)
        N = np.asarray(N, float)
        R = rotmat(*rot)
        V = V @ R.T + np.asarray(pos, float)
        N = N @ R.T
        n = np.linalg.norm(N, axis=1, keepdims=True); n[n == 0] = 1
        N = N / n
        # make every triangle's winding agree with its normals (front faces are what Godot draws)
        F = np.asarray(F, int).copy()
        gn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
        vn = N[F].mean(axis=1)
        flip = (gn * vn).sum(axis=1) < 0
        F[flip] = F[flip][:, [0, 2, 1]]
        d = self.parts.setdefault(mat, [[], [], [], []])
        base = sum(len(v) for v in d[0])
        d[0].append(V); d[1].append(np.asarray(F, int) + base); d[2].append(N); d[3].append(np.asarray(UV, float))

    # -------- primitives
    def box(self, mat, size, pos=(0,0,0), rot=(0,0,0), tile=1.0, taper=None):
        """Box centred on pos. taper=(kx, kz) scales the top face (a tapered block). Flat shaded, UV in metres."""
        sx, sy, sz = [s * 0.5 for s in size]
        kx, kz = taper if taper else (1.0, 1.0)
        c = np.array([[-sx,-sy,-sz],[sx,-sy,-sz],[sx,-sy,sz],[-sx,-sy,sz],
                      [-sx*kx,sy,-sz*kz],[sx*kx,sy,-sz*kz],[sx*kx,sy,sz*kz],[-sx*kx,sy,sz*kz]])
        quads = [(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7),(3,2,1,0)]
        V=[]; F=[]; N=[]; UV=[]
        for q in quads:
            p = c[list(q)]
            cen = p.mean(axis=0)
            nn = np.cross(p[1]-p[0], p[3]-p[0])
            if np.dot(nn, cen) < 0:
                p = p[::-1]; nn = -nn
            nn = nn / (np.linalg.norm(nn) + 1e-12)
            e1 = np.linalg.norm(p[1]-p[0]); e2 = np.linalg.norm(p[3]-p[0])
            # long edge runs along u so grain/panels follow the length
            if e1 >= e2: uv = [(0,0),(e1/tile,0),(e1/tile,e2/tile),(0,e2/tile)]
            else: uv = [(0,0),(e1/tile,0),(e1/tile,e2/tile),(0,e2/tile)]
            i = len(V); V.extend(p.tolist()); N.extend([nn]*4); UV.extend(uv)
            F.extend([(i,i+1,i+2),(i,i+2,i+3)])
        self._add(mat, V, F, N, UV, pos, rot)
        return self

    def cyl(self, mat, a, b, r0, r1=None, seg=16, caps=True, tile=1.0):
        """Cone/cylinder between points a and b (bottom radius r0 at a, r1 at b), smooth sides."""
        r1 = r0 if r1 is None else r1
        a = np.array(a, float); b = np.array(b, float)
        ax = b - a; L = np.linalg.norm(ax)
        if L < 1e-9: return self
        ax /= L
        up = np.array([0,1,0]) if abs(ax[1]) < 0.95 else np.array([1,0,0])
        u = np.cross(ax, up); u /= np.linalg.norm(u); v = np.cross(ax, u)
        V=[]; N=[]; UV=[]; F=[]
        slope = (r0 - r1) / L
        for k in range(seg+1):
            t = 2*np.pi*k/seg; d = np.cos(t)*u + np.sin(t)*v
            nn = d + ax*slope
            V.append(a + d*r0); N.append(nn); UV.append((t*max(r0,r1)/tile, 0))
            V.append(b + d*r1); N.append(nn); UV.append((t*max(r0,r1)/tile, L/tile))
        for k in range(seg):
            i = 2*k
            F.extend([(i, i+2, i+1), (i+1, i+2, i+3)])
        self._add(mat, V, F, N, UV)
        if caps:
            for c, r, s in ((a, r0, -1), (b, r1, 1)):
                if r <= 1e-6: continue
                Vc=[c]; Nc=[ax*s]; UVc=[(0,0)]; Fc=[]
                for k in range(seg+1):
                    t = 2*np.pi*k/seg; d = np.cos(t)*u + np.sin(t)*v
                    Vc.append(c + d*r); Nc.append(ax*s); UVc.append((np.cos(t)*r/tile, np.sin(t)*r/tile))
                for k in range(seg):
                    Fc.append((0, k+1, k+2) if s > 0 else (0, k+2, k+1))
                self._add(mat, Vc, Fc, Nc, UVc)
        return self

    def lathe(self, mat, profile, seg=20, pos=(0,0,0), rot=(0,0,0), scale=(1,1,1), tile=1.0, close_axis=True):
        """Surface of revolution about local Y. profile = [(radius, y), ...] bottom to top."""
        P = np.array(profile, float)
        n = len(P)
        V=[]; N=[]; UV=[]; F=[]
        # profile normals (outward = rotate tangent -90deg in (r,y) plane)
        T = np.gradient(P, axis=0)
        T /= (np.linalg.norm(T, axis=1, keepdims=True) + 1e-12)
        Np = np.stack([T[:,1], -T[:,0]], axis=1)
        arc = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        for k in range(seg+1):
            t = 2*np.pi*k/seg; c, s = np.cos(t), np.sin(t)
            for j in range(n):
                r, y = P[j]
                V.append((r*c, y, r*s)); N.append((Np[j,0]*c, Np[j,1], Np[j,0]*s))
                UV.append((t*max(P[:,0].max(), 0.05)/tile, arc[j]/tile))
        for k in range(seg):
            for j in range(n-1):
                i = k*n + j; i2 = (k+1)*n + j
                F.extend([(i, i2, i+1), (i+1, i2, i2+1)])
        self._add(mat, V, F, N, UV, pos, rot, scale)
        return self

    def sphere(self, mat, r, pos=(0,0,0), scale=(1,1,1), rot=(0,0,0), seg=14, tile=1.0):
        ring = 8 if seg < 14 else 10
        prof = [(r*np.sin(np.pi*j/ring), -r*np.cos(np.pi*j/ring)) for j in range(ring+1)]
        prof[0] = (0.0001, prof[0][1]); prof[-1] = (0.0001, prof[-1][1])
        return self.lathe(mat, prof, seg, pos, rot, scale, tile)

    def tube(self, mat, pts, r0, r1=None, seg=8, tile=1.0, cap_end=True):
        """Swept circle along a polyline/curve (list of points), radius tapering r0 -> r1."""
        r1 = r0 if r1 is None else r1
        pts = np.array(pts, float); m = len(pts)
        if m < 2: return self
        tang = np.gradient(pts, axis=0); tang /= (np.linalg.norm(tang, axis=1, keepdims=True) + 1e-12)
        ref = np.array([0,1,0]) if abs(tang[0][1]) < 0.9 else np.array([1,0,0])
        u = np.cross(tang[0], ref); u /= np.linalg.norm(u)
        V=[]; N=[]; UV=[]; F=[]
        dist = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
        rings=[]
        for i in range(m):
            tg = tang[i]
            u = u - tg*np.dot(u, tg); u /= (np.linalg.norm(u) + 1e-12)
            v = np.cross(tg, u)
            r = r0 + (r1 - r0) * i/(m-1)
            rings.append((u.copy(), v.copy(), r))
        for i in range(m):
            u_, v_, r = rings[i]
            for k in range(seg+1):
                t = 2*np.pi*k/seg; d = np.cos(t)*u_ + np.sin(t)*v_
                V.append(pts[i] + d*r); N.append(d); UV.append((t*max(r0,r1)/tile, dist[i]/tile))
        for i in range(m-1):
            for k in range(seg):
                a = i*(seg+1)+k; b = (i+1)*(seg+1)+k
                F.extend([(a, b, a+1), (a+1, b, b+1)])
        self._add(mat, V, F, N, UV)
        if cap_end and r1 > 1e-4:
            u_, v_, r = rings[-1]; tg = tang[-1]
            Vc=[pts[-1]]; Nc=[tg]; UVc=[(0,0)]; Fc=[]
            for k in range(seg+1):
                t = 2*np.pi*k/seg; d = np.cos(t)*u_ + np.sin(t)*v_
                Vc.append(pts[-1] + d*r); Nc.append(tg); UVc.append((np.cos(t)*r/tile, np.sin(t)*r/tile))
            for k in range(seg): Fc.append((0, k+1, k+2))
            self._add(mat, Vc, Fc, Nc, UVc)
        return self

    def torus(self, mat, R, r, pos=(0,0,0), rot=(0,0,0), seg=20, tseg=8, tile=1.0):
        """Ring in the local XZ plane (axis Y)."""
        pts = [(R*np.cos(2*np.pi*i/seg), 0, R*np.sin(2*np.pi*i/seg)) for i in range(seg+1)]
        m = Model("t"); m.tube(mat, pts, r, r, tseg, tile, cap_end=False)
        for mm, (V,F,N,UV) in m.parts.items():
            self._add(mat, np.vstack(V), np.vstack(F), np.vstack(N), np.vstack(UV), pos, rot)
        return self

    def grid(self, mat, nu, nv, fn, tile=1.0, pos=(0,0,0), rot=(0,0,0), double=False):
        """Parametric sheet: fn(u,v)->(x,y,z) for u,v in 0..1 (cloth, sheet metal). Smooth normals from differences."""
        P = np.zeros((nu+1, nv+1, 3))
        for i in range(nu+1):
            for j in range(nv+1):
                P[i,j] = fn(i/nu, j/nv)
        Nn = np.zeros_like(P)
        for i in range(nu+1):
            for j in range(nv+1):
                a = P[min(i+1,nu), j] - P[max(i-1,0), j]
                b = P[i, min(j+1,nv)] - P[i, max(j-1,0)]
                n = np.cross(b, a); l = np.linalg.norm(n)
                Nn[i,j] = n/l if l > 1e-12 else (0,1,0)
        V=P.reshape(-1,3); N=Nn.reshape(-1,3)
        UV=np.array([[P[i,j,0]/tile, P[i,j,2]/tile] for i in range(nu+1) for j in range(nv+1)])
        F=[]
        for i in range(nu):
            for j in range(nv):
                a=i*(nv+1)+j; b=(i+1)*(nv+1)+j
                F.extend([(a, a+1, b), (a+1, b+1, b)])
        self._add(mat, V, F, N, UV, pos, rot)
        if double:
            Fb = [(f[0], f[2], f[1]) for f in F]
            self._add(mat, V, Fb, -N, UV, pos, rot)
        return self

    def quad(self, mat, p0, p1, p2, p3, uvs=((0,0),(1,0),(1,1),(0,1)), double=True):
        V=[p0,p1,p2,p3]
        nn=np.cross(np.array(p1)-np.array(p0), np.array(p3)-np.array(p0)); nn/= (np.linalg.norm(nn)+1e-12)
        self._add(mat, V, [(0,1,2),(0,2,3)], [nn]*4, uvs)
        if double:
            self._add(mat, V, [(0,2,1),(0,3,2)], [-nn]*4, uvs)
        return self

    # -------- export
    def scene(self):
        sc = trimesh.Scene()
        for mat, (Vs, Fs, Ns, UVs) in self.parts.items():
            V = np.vstack(Vs); F = np.vstack(Fs); N = np.vstack(Ns); UV = np.vstack(UVs)
            base = BASE.get(mat, (0.5,0.5,0.5))
            pbr = PBRMaterial(name=mat, baseColorFactor=[base[0], base[1], base[2], 1.0], metallicFactor=0.0, roughnessFactor=1.0)
            m = trimesh.Trimesh(vertices=V, faces=F, vertex_normals=N, process=False)
            m.visual = TextureVisuals(uv=UV, material=pbr)
            sc.add_geometry(m, node_name=f"{self.name}_{mat}", geom_name=f"{self.name}_{mat}")
        return sc

    def tris(self):
        return sum(len(np.vstack(p[1])) for p in self.parts.values())

    def bounds(self):
        allv = np.vstack([np.vstack(p[0]) for p in self.parts.values()])
        return allv.min(axis=0), allv.max(axis=0)

    def save(self, folder):
        path = f"{folder}/{self.name}.glb"
        self.scene().export(path)
        return path

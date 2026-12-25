"""Quick software preview of a GLB: three views, flat shaded, colored by material base colour. Usage: preview.py out.png a.glb [b.glb ...]"""
import sys, numpy as np, trimesh
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.collections import PolyCollection
sys.path.insert(0, __file__.rsplit('/',1)[0])
from lib import BASE

def load(path):
    sc = trimesh.load(path)
    tris=[]; cols=[]; norms=[]
    for name, g in sc.geometry.items():
        mat = g.visual.material.name
        col = np.array(BASE.get(mat,(0.5,0.5,0.5)))
        T = g.vertices[g.faces]
        n = g.vertex_normals[g.faces].mean(axis=1)
        tris.append(T); cols += [col]*len(T); norms.append(n)
    return np.vstack(tris), np.array(cols), np.vstack(norms)

def render(ax, T, C, N, yaw, pitch, lim):
    cy, sy = np.cos(yaw), np.sin(yaw); cp, sp = np.cos(pitch), np.sin(pitch)
    Ry = np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]]); Rx = np.array([[1,0,0],[0,cp,-sp],[0,sp,cp]])
    R = Rx @ Ry
    P = T @ R.T; Nn = N @ R.T
    depth = P[:,:,2].mean(axis=1)
    order = np.argsort(depth)
    light = np.array([0.3,0.7,0.65]); light/=np.linalg.norm(light)
    shade = np.clip(Nn @ light, 0, 1)*0.7 + 0.3
    polys=[]; cols=[]
    for i in order:
        polys.append(P[i,:,:2]); cols.append(np.clip(C[i]*shade[i],0,1))
    ax.add_collection(PolyCollection(polys, facecolors=cols, edgecolors='none'))
    ax.set_xlim(-lim, lim); ax.set_ylim(-lim, lim); ax.set_aspect('equal'); ax.axis('off')

def main():
    out=sys.argv[1]; files=sys.argv[2:]
    fig, axs = plt.subplots(len(files), 3, figsize=(15, 5*len(files)), squeeze=False)
    for r, f in enumerate(files):
        T,C,N = load(f)
        ctr = (T.reshape(-1,3).max(axis=0)+T.reshape(-1,3).min(axis=0))/2
        T = T - ctr
        lim = np.abs(T).max()*0.95
        for c,(yaw,pitch) in enumerate([(0.0,0.0),(np.pi/2,0.0),(0.7,0.45)]):
            render(axs[r][c], T, C, N, yaw, pitch, lim)
        axs[r][0].set_title(f.rsplit('/',1)[-1])
    fig.tight_layout(); fig.savefig(out, dpi=50)
main()

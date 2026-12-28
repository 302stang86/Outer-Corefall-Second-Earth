"""Writes the LAYOUT table for scripts/tw_weapon_rack.gd from the exported models.
usage: python3 rack_layout.py MODELS_DIR   (prints GDScript)"""
import sys, numpy as np, trimesh
D = sys.argv[1]
# panel, row height of the hooks, center along the panel, direction, model, id
R = [
 (0,1.88,0,-1,'weapon_fireaxe','FireAxe'),(0,1.50,0,-1,'tw_gun_bolt_launcher','bolt_launcher'),(0,1.10,.30,-1,'tw_gun_rivet_gun','rivet_gun'),(0,1.10,-.38,-1,'weapon_hatchet','Hatchet'),
 (0,.80,.30,-1,'weapon_machete','Machete'),(0,.80,-.40,-1,'weapon_dagger','Dagger'),(0,.50,.10,-1,'weapon_shockbaton','ShockBaton'),
 (1,1.82,0,-1,'tw_gun_drum_shotgun','drum_shotgun'),(1,1.42,.36,-1,'tw_gun_sawed_off','sawed_off'),(1,1.42,-.40,-1,'tw_gun_machine_pistol','machine_pistol'),(1,.98,0,-1,'tw_gun_compact_smg','compact_smg'),(1,.55,0,-1,'tw_gun_security_smg','security_smg'),
 (2,1.90,0,-1,'tw_gun_tactical_carbine','tactical_carbine'),(2,1.58,0,-1,'tw_gun_battle_rifle','battle_rifle'),(2,1.27,0,-1,'tw_gun_marksman_rifle','marksman_rifle'),(2,.96,0,-1,'tw_gun_light_mg','light_mg'),(2,.60,0,-1,'tw_gun_heavy_gatling','heavy_gatling'),
 (3,1.86,0,-1,'tw_gun_scifi_sniper','scifi_sniper'),(3,1.50,0,-1,'tw_gun_scifi_rifle','scifi_rifle'),(3,1.12,0,-1,'tw_gun_arc_carbine','arc_carbine'),(3,.70,.36,-1,'tw_gun_scifi_pistol','scifi_pistol'),(3,.70,-.30,-1,'tw_gun_scifi_revolver','scifi_revolver'),
 (4,1.86,0,-1,'tw_gun_astral_judgment','astral_judgment'),(4,1.50,0,-1,'tw_gun_titanbreaker','titanbreaker'),(4,1.08,0,-1,'tw_gun_desperation','desperation'),(4,.70,.50,-1,'tw_gun_last_verdict','last_verdict'),(4,.70,.02,-1,'tw_gun_undertaker','undertaker'),(4,.70,-.46,-1,'tw_gun_paradox','paradox'),
]
print("# id: [panel, x, y, direction, [[along, underside] for each hook], middle along, middle up]\nconst LAYOUT := {")
for pan,y,x,d,f,i in R:
    s=trimesh.load(f"{D}/{f}.glb"); P=[]
    for n in s.graph.nodes_geometry:
        if any(q in n for q in ('Shell','Loader')): continue
        T,g=s.graph[n]; m=s.geometry[g].copy(); m.apply_transform(T); np.random.seed(1); P.append(trimesh.sample.sample_surface(m,20000)[0])
    P=np.vstack(P)
    if f.startswith('weapon_'): P=np.stack([P[:,0],-P[:,2],P[:,1]],1)          # along +Y with the edge at +Z: the edge hangs down
    lo,hi=P[:,2].min(),P[:,2].max(); L=hi-lo; zs=np.arange(lo+.03,hi-.02,.005); u=[]
    for z in zs:
        q=P[(abs(P[:,2]-z)<.012)]; u.append((q[:,1].min(),np.ptp([P[abs(P[:,2]-z-e)<.006][:,1].min() if (abs(P[:,2]-z-e)<.006).any() else 9 for e in(-.012,0,.012)])) if len(q) else (9,9))
    u=np.array(u); mid=np.median(P[:,2]); best=None
    for a in range(len(zs)):
        for b in range(a+1,len(zs)):
            if zs[b]-zs[a]<.34*L or not(zs[a]<mid<zs[b]): continue
            c=(u[a,1]+u[b,1])*8+abs(u[a,0]-u[b,0])*.6-(u[a,0]+u[b,0])*1.0-(zs[b]-zs[a])*.12
            if best is None or c<best[0]: best=(c,a,b)
    _,a,b=best; top=max(u[a,0],u[b,0]); c=(lo+hi)/2
    print('	"%s": [%d, %.3f, %.3f, %d, [[%.3f, %.3f], [%.3f, %.3f]], %.3f, %.3f],'%(i,pan,x-d*c,y-top,d,zs[a],u[a,0],zs[b],u[b,0],c,(P[:,1].min()+P[:,1].max())/2))
    sys.stderr.write('%-16s len %.2f below %.2f above %.2f\n'%(i,L,top-P[:,1].min(),P[:,1].max()-top))
print("}")

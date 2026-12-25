import sys, os, importlib
sys.path.insert(0, os.path.dirname(__file__))
out = sys.argv[1]
mods = sys.argv[2].split(",") if len(sys.argv) > 2 else ["set1"]
paths = []
for mn in mods:
    mod = importlib.import_module(mn)
    for fn in mod.ALL:
        mdl = fn()
        p = mdl.save(out)
        lo, hi = mdl.bounds()
        print(f"{mdl.name}: {mdl.tris()} tris, size {np.round(hi-lo,2) if False else (hi-lo).round(2)}, min {lo.round(2)}")
        paths.append(p)

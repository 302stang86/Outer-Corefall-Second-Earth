#!/usr/bin/env python3
"""Pull loose waists in to the body. Run after exporting lower-body models:
   python3 tools/snug_waist.py            (all pants-slot items that stand off more than LIMIT)
Each direction round the waist is moved in by one amount, so pockets, buttons and bands keep their stacking."""
import re
import gzip, json, struct, math, os, collections
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'equipment') + '/'
N, DY = 36, .02
TARGET, LIMIT = .0075, .0095        # metres between skin and the waistband (tights sit at about .007)

def read(f):
    b = gzip.open(D + f).read(); n = struct.unpack('<I', b[12:16])[0]
    g = json.loads(b[20:20 + n]); return bytearray(b), g, 28 + n

def prims(b, g, base):
    seen = set()
    for nd in g['nodes']:
        if 'mesh' not in nd: continue
        for pr in g['meshes'][nd['mesh']]['primitives']:
            i = pr['attributes']['POSITION']
            if i in seen: continue
            seen.add(i); a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]
            off = base + v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', 12)
            yield nd.get('name', ''), a, [off + k * st for k in range(a['count'])]

def ang(x, z): return math.atan2(x, z) / (2 * math.pi) * N

def skin_table(sex):
    b, g, base = read(f'base_{sex}.glb.gz'); t = collections.defaultdict(float)
    for name, a, at in prims(b, g, base):
        if not name.startswith('Skin'): continue
        for o in at:
            x, y, z = struct.unpack_from('<3f', b, o)
            if abs(x) < .3 and .6 < y < 1.3:
                k = (round(y / DY), int(round(ang(x, z))) % N); t[k] = max(t[k], math.hypot(x, z))
    return t

def nearest(t, j, a):
    for d in range(0, 6):
        c = [t[(j + dj, (a + da) % N)] for dj in range(-d, d + 1) for da in range(-d, d + 1) if (j + dj, (a + da) % N) in t]
        if c: return sum(c) / len(c)
    return None

def nearest1(t, i):
    for d in range(N):
        for k in ((i + d) % N, (i - d) % N):
            if k in t: return t[k]

def snug(f, skin):
    b, g, base = read(f); P = list(prims(b, g, base))
    bands, cloth = collections.defaultdict(list), collections.defaultdict(list)
    for name, a, at in P:
        band = name.startswith('BottomWaistband')
        if not (band or re.match(r'Bottom(B)?_\d', name)): continue
        for o in at:
            x, y, z = struct.unpack_from('<3f', b, o)
            if abs(x) < .3 and .95 < y < 1.2:
                i = int(round(ang(x, z))) % N
                (bands if band else cloth)[i].append(math.hypot(x, z) - nearest(skin, round(y / DY), i))
    ref = bands or cloth
    if not ref: return None
    med = {i: sorted(v)[len(v) // 2] for i, v in ref.items()}
    if sorted(med.values())[len(med) // 2] <= LIMIT: return None
    get = lambda i: nearest1(med, i)
    move = {i: max(0.0, (get(i - 1) + 2 * get(i) + get(i + 1)) / 4 - TARGET) for i in range(N)}
    for name, a, at in P:
        lo, hi = [1e9] * 3, [-1e9] * 3
        for o in at:
            x, y, z = struct.unpack_from('<3f', b, o)
            w = max(0.0, min(1.0, (y - .90) / .08))
            if w and abs(x) < .3 and y < 1.2:
                fa = ang(x, z) % N; i0 = int(fa); u = fa - i0
                d = move[i0 % N] * (1 - u) + move[(i0 + 1) % N] * u
                r = math.hypot(x, z); sk = nearest(skin, round(y / DY), int(round(fa)) % N)
                q = max(min(r, sk + .003), r - d * w)
                if name.startswith('BottomBeltLoop'): q = max(min(q, sk + TARGET + .004), sk + .004)     # loops lie on the band
                x, z = x * q / r, z * q / r; struct.pack_into('<3f', b, o, x, y, z)
            for c, val in enumerate((x, y, z)): lo[c] = min(lo[c], val); hi[c] = max(hi[c], val)
        a['min'], a['max'] = lo, hi
    js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    rest = bytes(b[base - 8:])
    out = struct.pack('<4sII', b'glTF', 2, 20 + len(js) + len(rest)) + struct.pack('<I4s', len(js), b'JSON') + js + rest
    open(D + f, 'wb').write(gzip.compress(out, 9, mtime=0))
    return True

if __name__ == '__main__':
    tables = {s: skin_table(s) for s in 'mf'}; done = []
    for it in json.load(open(D + 'items.json'))['items']:
        if it.get('slot') != 'pants': continue
        for sex, f in it['files'].items():
            if snug(f, tables[sex[0]]): done.append(f)
    print('snugged', len(done))
    open('/tmp/waist/done.txt', 'w').write('\n'.join(done))

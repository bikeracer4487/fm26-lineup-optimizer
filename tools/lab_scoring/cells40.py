"""The app's multiplier for each position and attribute, and the best value for each cell the design names.

    python3 cells40.py <the folder lab-scoring study40 wrote>

The best value is found by trying every 0.05 with the role share at 0.05 and the rating taken as it is (slope 1); the
range is where the squared error is within one error variance of the least. Needs numpy. Writes nothing.
"""
import json, sys, copy
import numpy as np
D = sys.argv[1].rstrip('/') + '/'
H = json.load(open(D + 'header.json'))
A = H['weighed']; nA = len(A); PER = H['perSlot']; RL = H['rowLength']
R = np.fromfile(D + 'rows.f32', dtype=np.float32).reshape(-1, RL).astype(np.float64)
n = len(R); ks = R[:, 0].astype(int); xpts = R[:, 1]
B = R[:, 7:].reshape(n, 10, PER)
S = B[:, :, :nA]; foot = B[:, :, 2 * nA]; rIP = B[:, :, 2 * nA + 1]; rOOP = B[:, :, 2 * nA + 2]
M = {m['match']: {s['place']: s for s in m['slots']} for m in H['matches']}
d = {k: np.mean([s['value'] - s['lowered'] for p, s in sl.items() if p]) for k, sl in M.items()}
sc = np.array([0.0338 / d[k] for k in ks])
w = np.array([[M[k][j]['ipWeight'] for j in range(1, 11)] for k in ks])
ipPos = np.array([[M[k][j]['ip'] for j in range(1, 11)] for k in ks]); oopPos = np.array([[M[k][j]['oop'] for j in range(1, 11)] for k in ks])
PW, FW = H['positionWeights'], H['footWeights']
POS = sorted(p for p in PW if p != 'GK')
base = {"Pace": 49.8, "Acceleration": 44.4, "Stamina": 31.5, "Jumping Reach": 25.9, "Anticipation": 20.4, "Pressure": 20.1, "Strength": 15.5, "Concentration": 15.3, "Balance": 13.0, "Work Rate": 11.3, "Dribbling": 9.2, "Finishing": 8.8, "Determination": 7.1, "Long Shots": 6.4, "Agility": 6.1, "Composure": 4.6, "Decisions": 4.3, "Vision": 3.7, "First Touch": 2.2}
key = {a: next(k for k in A if k.lower().replace(' ', '') == a.lower().replace(' ', '')) for a in base}
FOOT = 5.3
mult = {p: {a: (PW[p].get(key[a], 0) / FW[p]) / (base[a] / FOOT) for a in base} for p in POS}
used = sorted(set(ipPos.flatten()) | set(oopPos.flatten())); print('positions in the two tactics:', used)
print("The app's multiplier on each base weight, by position (weight / the foot's weight at the position, over base / the foot's base):")
print('%-8s' % '' + ' '.join('%6s' % a[:6] for a in base))
for p in used: print('%-8s' % p + ' '.join('%6.2f' % mult[p][a] for a in base))
def score(mult):
    out = np.zeros((n, 10))
    for p in used:
        raw = {a: base[a] * mult[p][a] for a in base}; total = sum(raw.values()) + FOOT
        W = np.zeros(nA)
        for a, v in raw.items(): W[A.index(key[a])] = v / total
        sc_ = 100 * (S @ W + FOOT / total * foot)
        for which, mw in ((ipPos, w), (oopPos, 1 - w)):
            out += np.where(which == p, 2 * mw * sc_, 0.0)
    return out
role = 2 * (w * rIP + (1 - w) * rOOP)
yd = xpts.copy()
for k in np.unique(ks): yd[ks == k] -= yd[ks == k].mean()
def sse1(x):
    X = x.sum(1) * sc
    for k in np.unique(ks): X[ks == k] -= X[ks == k].mean()
    e = yd - X; return e @ e          # the rating taken as it is (slope 1)
sig2 = None
def scan(ps, a, m0):
    global sig2
    grid = np.round(np.arange(0.0, 2.55, 0.05), 2); vals = []
    for g in grid:
        m = copy.deepcopy(m0)
        for p in ps: m[p][a] = g
        vals.append(sse1(0.95 * score(m) + 0.05 * role))
    vals = np.array(vals); i = int(vals.argmin())
    if sig2 is None: sig2 = vals.min() / (n - 40)
    inside = grid[vals <= vals.min() + sig2]            # one-SE range: SSE within sigma^2 of the minimum
    return grid[i], inside.min(), inside.max()
cells = [(['AM (L)', 'AM (R)'], 'Stamina'), (['DM'], 'Jumping Reach'), (['M (C)'], 'Jumping Reach'), (['DM', 'M (C)'], 'Jumping Reach'), (['D (C)'], 'Stamina'), (['DM'], 'Acceleration')]
print('Best multiplier for each cell, the others as now, role share 0.05 (range within one SE):')
for ps, a in cells:
    b, lo, hi = scan(ps, a, mult); print('  %-16s %-14s now %s  best %.2f  (%.2f to %.2f)' % ('/'.join(ps), a, '/'.join('%.2f' % mult[p][a] for p in ps), b, lo, hi))
m1 = copy.deepcopy(mult)
for it in range(2):
    for ps, a in [c for c in cells if c[0] != ['DM', 'M (C)']]:
        b, lo, hi = scan(ps, a, m1)
        for p in ps: m1[p][a] = b
        if it == 1: print('  jointly: %-16s %-14s best %.2f (%.2f to %.2f)' % ('/'.join(ps), a, b, lo, hi))

"""League points a 38-match season for one level of each attribute at the app's positions, from Study 40.

    python3 worth40.py <the folder lab-scoring study40 wrote>

Each starter's change in levels counts at a position by the share of his slot the position holds (the rating's phase
weight). Prints the cells from 2.5 standard errors with their t values; `resultsWorthRules` takes those from 3.
Needs numpy. Writes nothing.
"""
import json, sys
import numpy as np
D = sys.argv[1].rstrip('/') + '/'
H = json.load(open(D + 'header.json'))
A = H['weighed']; nA = len(A); PER = H['perSlot']; RL = H['rowLength']
R = np.fromfile(D + 'rows.f32', dtype=np.float32).reshape(-1, RL).astype(np.float64)
n = len(R); ks = R[:, 0].astype(int); xpts = R[:, 1]; gf = R[:, 4]; ga = R[:, 5]
pts = np.where(gf > ga, 3.0, np.where(gf == ga, 1.0, 0.0))
B = R[:, 7:].reshape(n, 10, PER); L = B[:, :, nA:2 * nA]
M = {m['match']: {s['place']: s for s in m['slots']} for m in H['matches']}
w = np.array([[M[k][j]['ipWeight'] for j in range(1, 11)] for k in ks])
ipPos = np.array([[M[k][j]['ip'] for j in range(1, 11)] for k in ks]); oopPos = np.array([[M[k][j]['oop'] for j in range(1, 11)] for k in ks])
tables = {'full back: D (L), D (R)': ['D (L)', 'D (R)'], 'D (C)': ['D (C)'], 'central midfield: DM, M (C)': ['DM', 'M (C)'],
          'AM (L), AM (R)': ['AM (L)', 'AM (R)'], 'AM (C)': ['AM (C)'], 'ST (C)': ['ST (C)']}
cols = []; names = []
for t, ps in tables.items():
    share = sum(np.where(ipPos == p, w, 0) + np.where(oopPos == p, 1 - w, 0) for p in ps)     # n x 10
    cols.append((share[:, :, None] * L).sum(1)); names += [(t, a) for a in A]
X = np.hstack(cols)
for k in np.unique(ks): X[ks == k] -= X[ks == k].mean(0)
def fit(y):
    y = y.copy()
    for k in np.unique(ks): y[ks == k] -= y[ks == k].mean()
    b = np.linalg.lstsq(X, y, rcond=None)[0]; e = y - X @ b
    se = np.sqrt(np.diag((e @ e / (n - X.shape[1] - 19)) * np.linalg.pinv(X.T @ X))); return b * 38, se * 38
bx, sx = fit(xpts); bp, sp = fit(pts)
print('League points a 38-match season for one level, at the app\'s positions (expected points; t in brackets); cells with t >= 2.5, and Finishing in real points:')
for t in tables:
    cells = []; 
    for i, (tt, a) in enumerate(names):
        if tt != t: continue
        if bx[i] / sx[i] >= 2.5: cells.append((bx[i], '%s %.2f (%.1f)' % (a, bx[i], bx[i] / sx[i])))
        if a == 'Finishing': fin = 'Finishing, real points %.2f (SE %.2f)' % (bp[i], sp[i])
    print('  %-30s SE about %.3f: ' % (t, np.mean([sx[i] for i, (tt, a) in enumerate(names) if tt == t])) + ', '.join(c for _, c in sorted(cells, reverse=True)) + ' | ' + fin)

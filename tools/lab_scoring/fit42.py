"""Sets the app's rating, and its familiarity cost, against FM27 Match Lab's Study 42 (men and roles drawn at each slot).

    python3 fit42.py <the folder lab-scoring study42 wrote>

Each configuration's ten outfield ratings are summed and turned into expected points a game (rating points x 0.0338 /
the rating points one attribute point is worth in that match), and the result is fitted on them with a constant for
each saved match. A slope of 1 means the term is right in size; the slope on what the familiarity cost takes off says
how large the cost should be. "+roles" adds a constant for each role at each position and phase. Needs numpy. Writes
nothing.
"""
import json, sys
import numpy as np
D = sys.argv[1].rstrip('/') + '/'
H = json.load(open(D + 'header.json')); PER = H['perSlot']; PS, RS = H['positionShare'], H['roleShare']
R = np.fromfile(D + 'rows.f32', dtype=np.float32).reshape(-1, 2 + 10 * PER).astype(np.float64)
n = len(R); ks = R[:, 0].astype(int); y0 = R[:, 1]; B = R[:, 2:].reshape(n, 10, PER)
pIP, pOOP, rIP, rOOP, base, lbase, value, fIP, fOOP, w = [B[:, :, i] for i in range(10)]
POINT = 0.0338
d = {k: (base[ks == k] - lbase[ks == k]).mean() for k in np.unique(ks)}
sc = np.array([POINT / d[k] for k in ks])
print('configs', n, '| one attribute point = %.2f rating points (%.2f to %.2f by match)' % (np.mean(list(d.values())), min(d.values()), max(d.values())))
pos = 2 * (w * pIP + (1 - w) * pOOP); role = 2 * (w * rIP + (1 - w) * rOOP)
attr = PS * pos + RS * role
short5 = w * (20 - np.maximum(fIP, 5)) + (1 - w) * (20 - np.maximum(fOOP, 5))
short1 = w * (20 - np.maximum(fIP, 1)) + (1 - w) * (20 - np.maximum(fOOP, 1))
famloss = value - base                       # what the app's familiarity cost takes off, in rating points (<= 0)
out = (np.minimum(fIP, fOOP) < 15)
print('places with a position rating under 15 in either phase: %.1f%% ; under 10: %.1f%% ; at 5 or under: %.1f%%' % (100 * out.mean(), 100 * (np.minimum(fIP, fOOP) < 10).mean(), 100 * (np.minimum(fIP, fOOP) <= 5).mean()))
# role dummies: phase x position x role
keys = {}
cols = []
for i, m in enumerate(H['configurations']):
    for j, (ip, oop, a, b) in enumerate(m['roles']):
        for key in (('ip', ip, a), ('oop', oop, b)):
            keys.setdefault(key, len(keys)); cols.append((i, keys[key]))
Dm = np.zeros((n, len(keys)))
for i, c in cols: Dm[i, c] += 1
print('role dummies:', len(keys))
def fit(cols, label, names, dummies=False):
    X = np.column_stack(cols + ([Dm] if dummies else [])); y = y0.copy(); X = X.copy()
    for k in np.unique(ks):
        s = ks == k; X[s] -= X[s].mean(0); y[s] -= y[s].mean()
    b, *_ = np.linalg.lstsq(X, y, rcond=None); e = y - X @ b
    cov = (e @ e / (n - np.linalg.matrix_rank(X) - len(np.unique(ks)))) * np.linalg.pinv(X.T @ X); se = np.sqrt(np.abs(np.diag(cov)))
    r2 = 1 - e @ e / (y @ y)
    print('%-60s share %.5f  ' % (label + (' +roles' if dummies else ''), r2) + '  '.join('%s %+.3f (%.3f)' % (nm, b[i], se[i]) for i, nm in enumerate(names)))
    return b, se
tot = lambda x: x.sum(1) * sc
print('\nSlope 1 = right in size. The app as it is now (role share %.2f):' % RS)
for dm in (False, True):
    fit([tot(value)], 'the whole rating, familiarity cost included', ['full'], dm)
    fit([tot(base)], 'the rating with no familiarity cost', ['attr'], dm)
    fit([tot(base), tot(famloss)], 'attributes, and what the familiarity cost takes off', ['attr', 'famcost'], dm)
    fit([tot(pos), tot(role)], 'position and role, each free', ['pos', 'role'], dm)
    fit([tot(pos), tot(role), tot(famloss)], 'position, role, familiarity cost', ['pos', 'role', 'famcost'], dm)
print('\nThe cost of a rating point below 20, in attribute points (the app charges %.3f, held at %d):' % (H['familiarityCostPerPoint'], H['familiarityCostHeldAt']))
for dm in (False, True):
    for nm, sh in (('held at 5', short5), ('held at 1', short1)):
        b, se = fit([tot(base), sh.sum(1)], 'attributes, and rating points short (%s)' % nm, ['attr', 'short'], dm)
        print('      -> %.4f attribute points a rating point (SE %.4f)' % (-b[1] / POINT, se[1] / POINT))
    b, se = fit([tot(pos), tot(role), short5.sum(1)], 'position, role, rating points short (held at 5)', ['pos', 'role', 'short'], dm)
    print('      -> %.4f attribute points a rating point (SE %.4f); role share %.3f' % (-b[2] / POINT, se[2] / POINT, b[1] / (b[0] + b[1])))
print('\nBy band of the man\'s position rating at the slot (cost in attribute points beside the attributes), with role dummies:')
low = np.minimum(fIP, fOOP)
bands = [(18, 19), (15, 17), (12, 14), (9, 11), (6, 8), (1, 5)]
cols = [tot(base)] + [((low >= lo) & (low <= hi)).sum(1).astype(float) for lo, hi in bands]
b, se = fit(cols, 'attributes and bands', ['attr'] + ['b%d-%d' % x for x in bands], True)
for i, (lo, hi) in enumerate(bands): print('   rated %2d to %2d: cost %.2f (SE %.2f) attribute points; places %d' % (lo, hi, -b[i + 1] / POINT, se[i + 1] / POINT, int(cols[i + 1].sum())))

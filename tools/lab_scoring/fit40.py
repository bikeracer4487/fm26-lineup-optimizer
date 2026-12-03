"""Sets the app's rating against the results of FM27 Match Lab's Study 40 (attribute values in the saved tactic).

    python3 fit40.py <the folder lab-scoring study40 wrote>

Each configuration's change in rating is turned into expected points a game (rating points x 0.0338 / the rating points
one attribute point is worth in that match) and the result is fitted on it with a constant for each saved match. A
slope of 1 means the rating is right in size. Needs numpy. Writes derived.npz beside the rows.
"""
import json, sys
import numpy as np
D = sys.argv[1].rstrip('/') + '/'
H = json.load(open(D + 'header.json'))
A = H['weighed']; nA = len(A); PER = H['perSlot']; RL = H['rowLength']
R = np.fromfile(D + 'rows.f32', dtype=np.float32).reshape(-1, RL).astype(np.float64)
n = len(R); ks = R[:, 0].astype(int); xpts = R[:, 1]; xgf = R[:, 2]; xga = R[:, 3]; gf = R[:, 4]; ga = R[:, 5]; gk = R[:, 6]
pts = np.where(gf > ga, 3.0, np.where(gf == ga, 1.0, 0.0))
B = R[:, 7:].reshape(n, 10, PER)
S = B[:, :, :nA]; L = B[:, :, nA:2 * nA]; foot = B[:, :, 2 * nA]; rIP = B[:, :, 2 * nA + 1]; rOOP = B[:, :, 2 * nA + 2]
pIP = B[:, :, 2 * nA + 3]; pOOP = B[:, :, 2 * nA + 4]; val = B[:, :, 2 * nA + 5]
POINT = 0.0338
M = {m['match']: {s['place']: s for s in m['slots']} for m in H['matches']}
d = {k: np.mean([s['value'] - s['lowered'] for p, s in sl.items() if p]) for k, sl in M.items()}
print('rows', n, '; weighed attributes', nA)
print('One attribute point = %.2f rating points (%.2f to %.2f by match); mean outfield rating %.1f'
      % (np.mean(list(d.values())), min(d.values()), max(d.values()), np.mean([s['value'] for sl in M.values() for p, s in sl.items() if p])))
sc = np.array([POINT / d[k] for k in ks])
w = np.array([[M[k][j]['ipWeight'] for j in range(1, 11)] for k in ks])
ipPos = np.array([[M[k][j]['ip'] for j in range(1, 11)] for k in ks]); oopPos = np.array([[M[k][j]['oop'] for j in range(1, 11)] for k in ks])
grp = np.array([[M[k][j]['group'] for j in range(1, 11)] for k in ks])
PW, FW = H['positionWeights'], H['footWeights']
POS = sorted(p for p in PW if p != 'GK')

def table(weights, footw):
    """position -> vector over A, and foot weight."""
    return {p: np.array([weights[p].get(a, 0.0) for a in A]) for p in POS}, footw

def posscore(Wt, Fw, X=S):
    """Rebuilt change in the blended position score for each config and slot."""
    out = np.zeros((n, 10))
    for p in POS:
        for which, mask_w in ((ipPos, w), (oopPos, 1 - w)):
            m = which == p
            if not m.any(): continue
            sc_ = 100 * (X @ Wt[p] + Fw[p] * foot)
            out += np.where(m, 2 * mask_w * sc_, 0.0)
    return out

Wapp, Fapp = table(PW, FW)
rebuilt = posscore(Wapp, Fapp); engine = 2 * (w * pIP + (1 - w) * pOOP)
print('rebuild check: max |rebuilt - engine| position score = %.5f' % np.abs(rebuilt - engine).max())
role = 2 * (w * rIP + (1 - w) * rOOP)

def demean(X, y):
    X = X.copy(); y = y.copy()
    for k in np.unique(ks):
        s = ks == k; X[s] -= X[s].mean(0); y[s] -= y[s].mean()
    return X, y

def fit(cols, y=xpts, label=None, names=None):
    X = np.column_stack(cols); X, yy = demean(X, y)
    b = np.linalg.lstsq(X, yy, rcond=None)[0]; e = yy - X @ b; df = n - X.shape[1] - len(np.unique(ks))
    cov = (e @ e / df) * np.linalg.pinv(X.T @ X); se = np.sqrt(np.diag(cov)); r2 = 1 - e @ e / (yy @ yy)
    if label: print('%-58s share %.5f  ' % (label, r2) + '  '.join('%s%+.3f (%.3f)' % ((nm + ' ') if names else '', bi, si) for nm, bi, si in zip(names or [''] * len(b), b, se)))
    return b, se, r2, cov

tot = lambda x: (x.sum(1)) * sc
PS, RS = H['positionShare'], H['roleShare']
print('\nxPts on the app\'s rating (slope 1 = right in size; share = share of variance within a match):')
fit([tot(val)], label='the whole rating as the app gives it')
fit([tot(PS * engine + RS * role)], label='position %.2f + role %.2f (no familiarity)' % (PS, RS))
fit([tot(engine)], label='position score alone')
fit([tot(role)], label='role score alone')
fit([tot(engine), tot(role)], label='position and role, each free', names=['pos', 'role'])
# blind: same weights everywhere = mean of app's tables
base = {a: np.mean([PW[p].get(a, 0) for p in POS]) for a in A}
Wb = {p: np.array([base[a] for a in A]) for p in POS}; Fb = {p: np.mean(list(FW.values())) for p in POS}
blind = posscore(Wb, Fb)
fit([tot(blind)], label='position score with one table for every position')
fit([tot(blind), tot(engine - blind)], label='one table, and what the emphasis adds', names=['blind', 'emphasis'])
fit([tot(blind), tot(engine - blind), tot(role)], label='one table, emphasis, role', names=['blind', 'emphasis', 'role'])
print('\nThe role score\'s share, (1 - s) x position + s x role:')
for s in (0, 0.05, 0.10, 0.15, 0.20, 0.30, 0.40, 0.50, 1.0):
    b, se, r2, _ = fit([tot((1 - s) * engine + s * role)]); print('  s %.2f: slope %.3f (SE %.3f), share %.5f' % (s, b[0], se[0], r2))
b, se, r2, cov = fit([tot(engine), tot(role)]); share = b[1] / (b[0] + b[1]); g = np.array([-b[1] / (b[0] + b[1]) ** 2, b[0] / (b[0] + b[1]) ** 2])
print('  best share: %.3f (SE %.3f)' % (share, float(np.sqrt(g @ cov @ g))))
print('\nBy group (emphasis part and role part beside the one-table score):')
for gname in ['FB', 'CB', 'MC/DM', 'DM', 'DM/MC', 'AMC/MC', 'W', 'ST']:
    m = grp == gname; t = lambda x: (np.where(m, x, 0).sum(1)) * sc
    fit([t(blind), t(engine - blind), t(role)], label=gname, names=['blind', 'emphasis', 'role'])
print('\nGoalkeeper: xPts and real points on the app\'s goalkeeper rating change (rating points)')
fit([gk], label='GK rating, xPts'); fit([gk], y=pts, label='GK rating, real points')
fit([tot(val)], y=pts, label='outfield whole rating, real points')
np.savez(D + 'derived.npz', blind=blind, engine=engine, role=role)

# Ceiling: free value per level for every group x attribute (linear in levels), and in the app's curve space
print('\nCeilings (in-sample and 2-fold out-of-sample share of variance):')
groups = ['FB', 'CB', 'MC/DM', 'DM', 'DM/MC', 'AMC/MC', 'W', 'ST']
def design(X):
    cols = []
    for gname in groups:
        m = (grp == gname)[:, :, None]; cols.append(np.where(m, X, 0).sum(1))
    return np.hstack(cols)
rng = np.random.default_rng(1); half = rng.random(n) < 0.5
def oos(X, y=xpts):
    X, yy = demean(X, y); r = []
    for tr in (half, ~half):
        b = np.linalg.lstsq(X[tr], yy[tr], rcond=None)[0]; e = yy[~tr] - X[~tr] @ b; r.append(1 - e @ e / (yy[~tr] @ yy[~tr]))
    b = np.linalg.lstsq(X, yy, rcond=None)[0]; e = yy - X @ b
    return 1 - e @ e / (yy @ yy), np.mean(r)
for nm, X in (('free value a level, group x attribute (152 terms)', design(L)), ('free value in curve space, group x attribute', design(S)),
              ('free value a level, team (19 terms)', L.sum(1)), ('free value in curve space, team (19 terms)', S.sum(1)),
              ('the app: one slope on the whole rating', tot(val)[:, None]), ('the app: position, role free', np.column_stack([tot(engine), tot(role)])),
              ('one table', tot(blind)[:, None])):
    a, b_ = oos(X); print('  %-52s in %.5f  out %.5f' % (nm, a, b_))

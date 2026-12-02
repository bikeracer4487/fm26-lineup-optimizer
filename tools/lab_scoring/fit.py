"""Sets the app's rating against the results of FM27 Match Lab's Study 38 (any squad member in any slot).

    python3 fit.py <pieces.json from lab-scoring> <the lab's runs/study38-any-slot folder>

Each configuration's ten outfield slots are rated from the pieces, less the unchanged eleven's, and every term is
turned into a predicted change in expected points a game: rating points x 0.0338 (the lab's value of one point on
every attribute of an outfield starter) / the rating points one attribute point is worth in that match. A slope of 1
means the term is right in size. Every fit has a constant for each saved match. Needs numpy. Writes nothing.
"""
import collections, json, sys
import numpy as np

pieces = json.load(open(sys.argv[1])); LAB = sys.argv[2].rstrip('/') + '/'
squads = json.load(open(LAB + 'squads.json'))
PS, RS, STEPS, FW = pieces['positionShare'], pieces['roleShare'], pieces['familiaritySteps'], pieces['footWeights']
POINT = 0.0338
LABPOS = {'GK': 'GK', 'DL': 'D (L)', 'DC': 'D (C)', 'DR': 'D (R)', 'WBL': 'WB (L)', 'WBR': 'WB (R)', 'DM': 'DM', 'ML': 'M (L)',
          'MC': 'M (C)', 'MR': 'M (R)', 'AML': 'AM (L)', 'AMC': 'AM (C)', 'AMR': 'AM (R)', 'ST': 'ST (C)'}
OUTFIELD = [p for p in LABPOS.values() if p != 'GK']
# The lab's Study 13b values (expected points a season for one level, by group), from its study37_real_swap.py.
V13 = {'Acceleration': {'ST': .20, 'AM': .15, 'DM': .15, 'FB': .17, 'CB': .20}, 'Pace': {'ST': .21, 'AM': .17, 'DM': .12, 'FB': .17, 'CB': .13},
       'JumpingReach': {'ST': .19, 'AM': .10, 'DM': .06, 'FB': .08, 'CB': .32}, 'Stamina': {'ST': .07, 'AM': .10, 'DM': .09, 'FB': .10, 'CB': .08},
       'Anticipation': {'ST': .10, 'AM': .07, 'DM': .07, 'FB': .07, 'CB': .10}, 'Balance': {'ST': .09, 'AM': .03, 'DM': .04, 'FB': .06, 'CB': .10},
       'Dribbling': {'ST': .05, 'AM': .07, 'DM': .02, 'FB': .08, 'CB': .03}, 'Concentration': {'ST': .06, 'AM': .03, 'DM': .02, 'FB': .07, 'CB': .05},
       'Vision': {'ST': .02, 'AM': .01, 'DM': .05, 'FB': -.00, 'CB': .03}, 'Strength': {'ST': .03, 'AM': .02, 'DM': .04, 'FB': .02, 'CB': .04}}
BANDS = [(20, 20), (18, 19), (15, 17), (12, 14), (9, 11), (6, 8), (1, 5)]


def step_factor(r): return next((f for mn, f in STEPS if r >= mn), STEPS[-1][1])
def band(r): return next(i for i, (lo, hi) in enumerate(BANDS) if lo <= r <= hi)


M = {}
for pm, sm in zip(pieces['matches'], squads['matches']):
    assert pm['match'] == sm['match']
    P = {p['number']: p for p in pm['players']}; Q = {p['number']: p for p in sm['players']}
    slots = {s['place']: s for s in pm['slots']}; own = {p['slot']: p['number'] for p in sm['players'] if p['starts']}
    rat = {n: {LABPOS[k]: v for k, v in q['ratings'].items()} for n, q in Q.items()}
    v0 = sum(P[own[j]]['std']['value'][str(j)][0] for j in slots if j); v1 = sum(P[own[j]]['std']['value'][str(j)][1] for j in slots if j)
    M[pm['match']] = dict(P=P, Q=Q, slots=slots, own=own, rat=rat, d=(v0 - v1) / 10, share=v1 / v0, mean=v0 / 10)
ds = [m['d'] for m in M.values()]
print('One attribute point is worth %.2f rating points for an outfield starter (%.2f to %.2f by match): x%.3f of a mean rating of %.1f.'
      % (np.mean(ds), min(ds), max(ds), np.mean([m['share'] for m in M.values()]), np.mean([m['mean'] for m in M.values()])))


def parts(m, j, a, r, prof):
    """Slot j's rating with a's attributes and r's ratings and feet, in pieces."""
    s = m['slots'][j]; w = s['ipWeight']; A, R = m['P'][a], m['P'][r]
    mix = lambda x: 2 * (w * x[0] + (1 - w) * x[1])
    pos = [A[prof]['pos'][s['ip']], A[prof]['pos'][s['oop']]]; role = A[prof]['role'][str(j)]
    foot = [100 * FW[s[ph]] * (R['footCurve'] - A['footCurve']) if prof == 'std' else 0.0 for ph in ('ip', 'oop')]
    f = [step_factor(m['rat'][r][s['ip']]), step_factor(m['rat'][r][s['oop']])]
    ps, rs = (PS, RS) if prof == 'std' else (pieces['carriedPositionShare'], pieces['carriedRoleShare'])
    return {'pos': mix(pos), 'role': mix(role), 'foot': ps * mix(foot), 'blind': 2 * float(np.mean([A[prof]['pos'][p] for p in OUTFIELD])),
            'attr': ps * mix(pos) + rs * mix(role), 'steps': w * f[0] + (1 - w) * f[1],
            'full': 2 * (w * (ps * (pos[0] + foot[0]) + rs * role[0]) * f[0] + (1 - w) * (ps * (pos[1] + foot[1]) + rs * role[1]) * f[1])}


cache = {}
def get(k, j, a, r, prof='std'):
    key = (k, j, a, r, prof)
    if key not in cache: cache[key] = parts(M[k], j, a, r, prof)
    return cache[key]


rows = []
for line in open(LAB + 'configs.jsonl'):
    if not line.strip(): continue
    c = json.loads(line); k = c['match']; m = M[k]; x = collections.defaultdict(float)
    for j in range(1, 11):
        a, r, o = c['attributes_of'][j], c['ratings_and_feet_of'][j], m['own'][j]
        if a == o and r == o: continue
        s = m['slots'][j]; g = s['group']; n, b = get(k, j, a, r), get(k, j, o, o); sc = POINT / m['d']
        for nm in ('pos', 'role', 'blind', 'attr', 'foot', 'full'): x[nm] += (n[nm] - b[nm]) * sc
        x['spec'] += ((n['pos'] - n['blind']) - (b['pos'] - b['blind'])) * sc
        x['steps'] += (n['steps'] - b['steps']) * b['attr'] * sc          # the present steps, on the own man's rating
        x['blind|' + g] += (n['blind'] - b['blind']) * sc; x['role|' + g] += (n['role'] - b['role']) * sc
        x['spec|' + g] += ((n['pos'] - n['blind']) - (b['pos'] - b['blind'])) * sc
        x['carried'] += (get(k, j, a, r, 'carried')['attr'] - get(k, j, o, o, 'carried')['attr']) * sc
        qa, qo = m['Q'][a], m['Q'][o]; x['ca'] += (qa['current_ability'] - qo['current_ability']) / 10
        for lab, v in V13.items(): x['13b'] += v[g] * (qa['attributes'][lab] - qo['attributes'][lab]) / 38
        for ph in ('ip', 'oop'):                                             # the position rating, half a slot a phase
            rn, ro = m['rat'][r][s[ph]], m['rat'][o][s[ph]]
            x['b%d' % band(rn)] += 0.5; x['b%d' % band(ro)] -= 0.5
            for held in (1, 5, 10): x['short%d' % held] += 0.5 * (max(ro, held) - max(rn, held))
        x['split' if s['ip'] != s['oop'] else 'same'] += 0.5 * sum(max(m['rat'][o][s[ph]], 5) - max(m['rat'][r][s[ph]], 5) for ph in ('ip', 'oop'))
    x['rule'] = -0.06 * POINT * x['short5']                                 # Study 35's slot term, slot only
    rows.append((k, c['xPts'], dict(x)))
print(len(rows), 'configurations')
ks = np.array([r[0] for r in rows]); y0 = np.array([r[1] for r in rows])


def fit(names, label=None):
    X = np.array([[r[2].get(n, 0.0) for n in names] for r in rows]); y = y0.copy()
    for k in np.unique(ks):
        s = ks == k; X[s] -= X[s].mean(0); y[s] -= y[s].mean()
    b = np.linalg.lstsq(X, y, rcond=None)[0]; e = y - X @ b; df = len(y) - len(names) - len(np.unique(ks))
    cov = (e @ e / df) * np.linalg.pinv(X.T @ X); se = np.sqrt(np.diag(cov)); r2 = 1 - e @ e / (y @ y)
    if label: print('%-44s share %.5f  ' % (label, r2) + '  '.join('%s %+.3f (%.3f)' % (n, bi, si) for n, bi, si in zip(names, b, se)))
    return b, se, r2, cov


print('\nWhat predicts the result (slope, SE; "share" is the share of the variance within a match):')
fit(['rule', '13b'], "the lab's Study 13b values")
fit(['rule', 'ca'], 'current ability, per 10 points')
fit(['rule', 'attr'], 'the standard profile (position and role)')
fit(['rule', 'pos'], 'its position score alone')
fit(['rule', 'role'], 'its role score alone')
fit(['rule', 'blind'], 'its position score, position taken out')
fit(['rule', 'carried'], 'the carried-over profile')
fit(['rule', 'pos', 'role'], 'position and role, each free')
fit(['rule', 'blind', 'spec', 'role'], 'position taken out, the position part, role')
fit(['rule', 'attr', 'foot'], 'the standard profile and its foot term')
fit(['rule', 'attr', 'ca'], 'the standard profile and current ability')
print('\nThe whole rating as the app has it, with the present familiarity steps:')
fit(['full'], 'the whole rating')
fit(['attr', 'steps'], 'attributes, and the present steps')
fit(['attr', 'rule', 'steps'], "attributes, Study 35's slot rule, the steps")
print('\nBy the slot\'s group (position taken out, the position part, role):')
for g in ('FB', 'CB', 'DM', 'AM', 'ST'): fit(['rule', 'blind|' + g, 'spec|' + g, 'role|' + g], g)
print('\nThe position rating a slot holds, in attribute points of cost, beside the standard profile:')
b, se, _, _ = fit(['attr'] + ['b%d' % i for i in range(1, 7)])
for i in range(1, 7): print('  rated %2d to %2d: %.2f (SE %.2f)' % (BANDS[i][0], BANDS[i][1], -b[i] / POINT, se[i] / POINT))
for held in (1, 5, 10):
    b, se, r2, _ = fit(['attr', 'short%d' % held]); print('  a rating point below 20, held at %2d: %.4f (SE %.4f), share %.5f' % (held, -b[1] / POINT, se[1] / POINT, r2))
b, se, _, _ = fit(['attr', 'same', 'split'])
print('  slots of one position %.4f (SE %.4f); slots of two %.4f (SE %.4f)' % (-b[1] / POINT, se[1] / POINT, -b[2] / POINT, se[2] / POINT))
print('\nThe role score\'s share of the rating, (1 - s) x position + s x role:')
for s in (0, 0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.40, 0.50, 1.0):
    for r in rows: r[2]['mix'] = (1 - s) * r[2].get('pos', 0) + s * r[2].get('role', 0)
    b, se, r2, _ = fit(['rule', 'mix']); print('  s %.2f: slope %.3f (SE %.3f), share %.5f' % (s, b[1], se[1], r2))
for nm in ('pos', 'blind'):
    b, se, r2, cov = fit(['rule', nm, 'role']); share = b[2] / (b[1] + b[2])
    grad = np.array([0, -b[2] / (b[1] + b[2]) ** 2, b[1] / (b[1] + b[2]) ** 2])
    print('  best share beside %s: %.3f (SE %.3f)' % (nm, share, float(np.sqrt(grad @ cov @ grad))))

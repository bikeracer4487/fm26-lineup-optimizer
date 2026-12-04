"""Fits what the days and matches of the owner's save did to condition, sharpness and jadedness, and scores the
engine's forecast against it.

    python3 fit.py <the folder save-study intervals wrote>     reads intervals.csv, prints the fits and writes fits.txt
    python3 fit.py --self-test                                 checks the fits on made-up rows; exits 0 when they hold

Each row of intervals.csv is one pair of consecutive readings of one player (see Sources/SaveStudy/Intervals.swift).
A row is left out of every fit, and counted, when the player was out on loan or injured at either end, or a holiday,
a rest by hand or an injury touches it. A fit of fewer than 30 rows prints "too few" in place of figures. A regression is ordinary
least squares with the standard error of each coefficient. Condition and sharpness are printed in points of 100.
Needs numpy. The folder lies outside the repository: its rows are the owner's save.
"""
import csv, math, sys
import numpy as np

TOO_FEW = 30
NUMBERS = ['age', 'naturalFitness', 'stamina', 'injuryProneness', 'startOrder', 'endOrder', 'days', 'minutes',
           'startCondition', 'startSharpness', 'startJadedness', 'endCondition', 'endSharpness', 'endJadedness']
MAYBE = ['endDaysSinceMatch', 'endLastMatchMinutes', 'planCondition', 'planSharpness', 'planJadedness',
         'knownCondition', 'knownSharpness', 'knownJadedness']


def read(path):
    rows = []
    with open(path, newline='') as file:
        for raw in csv.DictReader(file):
            row = dict(raw)
            for key in NUMBERS: row[key] = float(raw[key])
            for key in MAYBE: row[key] = float(raw[key]) if raw[key] != '' else None
            for key in raw:
                if key.startswith('sessions_'): row[key] = float(raw[key])
            row['startInjured'] = raw['startInjured'] == 'true'
            row['endInjured'] = raw['endInjured'] == 'true'
            row['loanedOut'] = raw['loanedOut'] == 'true'
            rows.append(row)
    return rows


def usable(rows):
    """The rows the fits may use, and how many were left out for each reason."""
    kept, left = [], {}
    for row in rows:
        reason = 'out on loan' if row['loanedOut'] else 'injured at either end' if row['startInjured'] or row['endInjured'] else row['event']
        if reason: left[reason] = left.get(reason, 0) + 1
        else: kept.append(row)
    return kept, left


def ols(y, columns):
    """Least squares of y on the named columns: {'rows': n, 'left out': [...], name: (coefficient, standard error)};
    None under TOO_FEW rows. The columns are taken in order, and one that adds nothing to those before it (it does
    not vary beside a constant, or it is made up of the others, as the last group of sessions is when every day has
    the same number) is left out and named under 'left out'. Too few rows for the columns kept gives 'tied'."""
    y = np.asarray(y, dtype=float)
    if len(y) < TOO_FEW: return None
    used, left = [], []
    for name, values in columns:
        values = np.asarray(values, dtype=float)
        trial = np.column_stack([v for _, v in used] + [values])
        if np.linalg.matrix_rank(trial) == trial.shape[1]: used.append((name, values))
        else: left.append(name)
    if not used or len(y) <= len(used): return {'rows': len(y), 'tied': True, 'left out': left}
    X = np.column_stack([values for _, values in used])
    beta, *_ = np.linalg.lstsq(X, y, rcond=None)
    residual = y - X @ beta
    spread = residual @ residual / (len(y) - X.shape[1])
    errors = np.sqrt(np.diag(spread * np.linalg.inv(X.T @ X)))
    fit = {'rows': len(y), 'left out': left}
    for (name, _), value, error in zip(used, beta, errors): fit[name] = (float(value), float(error))
    return fit


def col(rows, key, shift=0.0, scale=1.0):
    return np.array([(row[key] - shift) * scale for row in rows])


def session_columns(rows):
    keys = sorted({key for row in rows for key in row if key.startswith('sessions_')})
    return [(key, np.array([row.get(key, 0.0) for row in rows])) for key in keys]


def intensity_columns(rows):
    """None and double against normal, the base."""
    return [(level, np.array([1.0 if row['intensityGiven'] == level else 0.0 for row in rows])) for level in ['none', 'double']]


FULL = 0.99995


def day_condition_fit(rows):
    """Fit 2's regression: a day's change in condition, for days that did not end at full condition and whose
    training intensity is known."""
    rows = [r for r in rows if r['kind'] == 'day' and r['endCondition'] < FULL and r['intensityGiven'] != 'unknown']
    return ols(col(rows, 'endCondition') - col(rows, 'startCondition'),
               [('constant', np.ones(len(rows))), ('gap to full', 1 - col(rows, 'startCondition')),
                ('Natural Fitness above 10', col(rows, 'naturalFitness', 10))] + intensity_columns(rows) + session_columns(rows)
               + [('jadedness (per 1,000)', col(rows, 'startJadedness', 0, 0.001))])


def match_cost_fit(rows):
    """Fit 3's regression: the condition a match took an outfield player, for each 90 minutes, and how Stamina moves
    that. Goalkeepers are left out: they lose far less, and are printed apart."""
    rows = [r for r in rows if r['kind'] == 'match' and r['position'] not in ('', 'GK')]
    share = col(rows, 'minutes', 0, 1 / 90)
    return ols(col(rows, 'startCondition') - col(rows, 'endCondition'),
               [('90 minutes', share), ('Stamina above 10, for 90 minutes', col(rows, 'stamina', 10) * share)])


def lines_of(fit, scale=None, unit=''):
    """A regression in lines. `scale` gives a multiplier for a column's printing (100 turns a share into points)."""
    if fit is None: return ['  too few']
    if fit.get('tied'): return ['  %d rows: too few for the columns' % fit['rows']]
    scale = scale or {}
    lines = ['  %d rows' % fit['rows']]
    for name, value in fit.items():
        if name in ('rows', 'left out', 'tied'): continue
        k = scale.get(name, scale.get('*', 1.0))
        lines.append('  %-36s %+9.3f (SE %.3f)%s' % (name, value[0] * k, value[1] * k, unit))
    if fit['left out']: lines.append('  moves with the others, so left out: ' + ', '.join(fit['left out']))
    return lines


def mean_line(label, values, scale=1.0, signed=True):
    values = np.asarray(values, dtype=float) * scale
    if len(values) < TOO_FEW: return '  %-34s n=%-4d too few' % (label, len(values))
    return ('  %-34s n=%-4d mean ' + ('%+7.2f' if signed else '%7.2f') + ', SD %.2f, SE %.2f') % (
        label, len(values), values.mean(), values.std(ddof=1), values.std(ddof=1) / math.sqrt(len(values)))


def forecast_errors(rows):
    """Fit 6: each forecast's error (forecast less what happened) for each figure, by kind, and by days for the day
    kinds. Condition and sharpness in points."""
    lines = []
    for which in ['plan', 'known']:
        for figure, scale in [('Condition', 100.0), ('Sharpness', 100.0), ('Jadedness', 1.0)]:
            groups = {}
            for row in rows:
                forecast = row[which + figure]
                if forecast is None: continue
                error = (forecast - row['end' + figure]) * scale
                groups.setdefault(row['kind'], []).append(error)
                if row['kind'] in ('day', 'severalDays'):
                    days = '1 day' if row['days'] == 1 else '2 days' if row['days'] == 2 else '3 days or more'
                    groups.setdefault(row['kind'] + ', ' + days, []).append(error)
            for group in sorted(groups):
                errors = np.array(groups[group])
                label = '%s, %s, %s' % (which, figure.lower(), group)
                if len(errors) < TOO_FEW: lines.append('  %-44s n=%-4d too few' % (label, len(errors)))
                else: lines.append('  %-44s n=%-4d mean %+.1f, absolute %.1f' % (label, len(errors), errors.mean(), np.abs(errors).mean()))
    return lines or ['  no rows']


def report(rows):
    kept, left = usable(rows)
    out = ['%d rows; %d used.' % (len(rows), len(kept))]
    if left: out.append('Left out: ' + '; '.join('%s: %d' % item for item in sorted(left.items())) + '.')

    out += ['', '1. Condition on the mornings after a match (the level, in points of 100)']
    for played, test in [('60 minutes or more', lambda m: m >= 60), ('under 60 minutes', lambda m: m < 60)]:
        for label, days in [('1 day after', lambda d: d == 1), ('2 days after', lambda d: d == 2), ('3 days after', lambda d: d == 3),
                            ('4 days or more after', lambda d: d >= 4)]:
            values = [r['endCondition'] for r in kept if r['endOrder'] == 1 and r['endDaysSinceMatch'] is not None
                      and days(r['endDaysSinceMatch']) and test(r['endLastMatchMinutes'])]
            out.append(mean_line('%s, %s' % (played, label), values, 100, signed=False))

    out += ['', "2. A day's condition (change in points; the gap's figure is the share of the gap to full given back)"]
    days = [r for r in kept if r['kind'] == 'day']
    for low in range(50, 100, 5):
        band = [r for r in days if low <= r['startCondition'] * 100 < low + 5 and r['endCondition'] < FULL]
        if band: out.append(mean_line('from %d to %d' % (low, low + 5), [r['endCondition'] - r['startCondition'] for r in band], 100))
    reached = [r for r in days if r['endCondition'] >= FULL and r['startCondition'] < FULL]
    if reached: out.append(mean_line('reached full: recovered at least', [r['endCondition'] - r['startCondition'] for r in reached], 100))
    unknown = sum(1 for r in days if r['intensityGiven'] == 'unknown' and r['endCondition'] < FULL)
    if unknown: out.append('  intensity not known, so left out of the regression: %d' % unknown)
    out += lines_of(day_condition_fit(kept), {'gap to full': 1.0, '*': 100.0})

    out += ['', "3. The match's condition cost (points)"]
    matches = [r for r in kept if r['kind'] == 'match' and r['position'] != '']
    out += lines_of(match_cost_fit(kept), {'*': 100.0})
    keepers = [r for r in matches if r['position'] == 'GK' and r['minutes'] > 0]
    out.append(mean_line('goalkeepers, lost for each 90 minutes', [(r['startCondition'] - r['endCondition']) * 90 / r['minutes'] for r in keepers], 100))
    for position in sorted({r['position'] for r in matches}):
        own = [r for r in matches if r['position'] == position]
        out.append(mean_line(position + ', lost', [r['startCondition'] - r['endCondition'] for r in own], 100))
        engine = [r['startCondition'] - r['knownCondition'] for r in own if r['knownCondition'] is not None]
        out.append(mean_line(position + ", the engine's cost", engine, 100))

    out += ['', '4. Sharpness (points)']
    out.append('  either end at full sharpness, so left out: %d' % sum(
        1 for r in kept if r['kind'] in ('day', 'match', 'matchAndNight') and (r['startSharpness'] >= FULL or r['endSharpness'] >= FULL)))
    still = [r for r in kept if r['kind'] == 'day' and r['startSharpness'] < FULL and r['endSharpness'] < FULL]
    for low in range(30, 100, 10):
        band = [r for r in still if low <= r['startSharpness'] * 100 < low + 10]
        if band: out.append(mean_line('a day, from %d to %d' % (low, low + 10), [r['endSharpness'] - r['startSharpness'] for r in band], 100))
    out.append('  A day without a match:')
    out += lines_of(ols(col(still, 'endSharpness') - col(still, 'startSharpness'),
                        [('constant', np.ones(len(still))), ('Natural Fitness above 10', col(still, 'naturalFitness', 10))]
                        + session_columns(still)), {'*': 100.0})
    played = [r for r in kept if r['kind'] in ('match', 'matchAndNight') and r['startSharpness'] < FULL and r['endSharpness'] < FULL]
    out.append('  A match (for each minute, and how the starting sharpness moves that):')
    out += lines_of(ols(col(played, 'endSharpness') - col(played, 'startSharpness'),
                        [('a minute', col(played, 'minutes')), ('a minute, times starting sharpness', col(played, 'minutes') * col(played, 'startSharpness'))]),
                    {'*': 100.0})

    out += ['', '5. Jadedness']
    out.append('  either end at -500, so left out: %d' % sum(1 for r in kept if r['startJadedness'] <= -500 or r['endJadedness'] <= -500))
    free = [r for r in kept if r['startJadedness'] > -500 and r['endJadedness'] > -500]
    played = [r for r in free if r['kind'] in ('match', 'matchAndNight')]
    out.append('  A match:')
    out += lines_of(ols(col(played, 'endJadedness') - col(played, 'startJadedness'),
                        [('constant', np.ones(len(played))), ('90 minutes', col(played, 'minutes', 0, 1 / 90)), ('a year of age', col(played, 'age')),
                         ('Natural Fitness above 10', col(played, 'naturalFitness', 10)), ('Stamina above 10', col(played, 'stamina', 10))]))
    rested = [r for r in free if r['kind'] in ('day', 'nightAfter') and r['intensityGiven'] != 'unknown']
    out.append('  A day, and the night after a match:')
    out += lines_of(ols(col(rested, 'endJadedness') - col(rested, 'startJadedness'),
                        [('constant', np.ones(len(rested)))] + intensity_columns(rested) + session_columns(rested)))
    out.append(mean_line('a day, every intensity', [r['endJadedness'] - r['startJadedness'] for r in free if r['kind'] == 'day']))
    out.append(mean_line('the night after a match', [r['endJadedness'] - r['startJadedness'] for r in free if r['kind'] == 'nightAfter']))
    out.append(mean_line('a match alone', [r['endJadedness'] - r['startJadedness'] for r in free if r['kind'] == 'match']))

    out += ['', "6. The forecasts' error (forecast less what happened; condition and sharpness in points)"]
    out += forecast_errors(kept)
    return '\n'.join(out)


def made(kind='day', **over):
    """One made-up row, sound unless told otherwise."""
    row = dict(player='test:1', name='Player A', squad='firstTeam', age=25.0, naturalFitness=10.0, stamina=10.0,
               injuryProneness=10.0, startDay='2030-01-27', startOrder=1.0, endDay='2030-01-28', endOrder=1.0, days=1.0,
               kind=kind, minutes=0.0, position='', endDaysSinceMatch=None, endLastMatchMinutes=None,
               startCondition=0.8, startSharpness=0.9, startJadedness=100.0, endCondition=0.9, endSharpness=0.9,
               endJadedness=90.0, startInjured=False, endInjured=False, loanedOut=False, event='', band='good', intensityGiven='normal',
               sessions='', planCondition=0.9, planSharpness=0.9, planJadedness=84.0, knownCondition=0.9,
               knownSharpness=0.9, knownJadedness=84.0)
    row.update(over)
    return row


def self_test():
    rng = np.random.default_rng(27)
    # 400 days that give back 0.3 of the gap to full condition, and 0.01 more for each Natural Fitness point above 10.
    rows = []
    for _ in range(400):
        start = rng.uniform(0.5, 0.85); fitness = float(rng.integers(6, 15))
        change = 0.3 * (1 - start) + 0.01 * (fitness - 10) + rng.normal(0, 0.005)
        rows.append(made(startCondition=start, endCondition=start + change, naturalFitness=fitness,
                         startJadedness=float(rng.integers(0, 300)), intensityGiven=str(rng.choice(['none', 'normal', 'double'])),
                         sessions_physical=float(rng.integers(0, 3))))
    kept, left = usable(rows)
    assert len(kept) == 400 and left == {}, left
    fit = day_condition_fit(kept)
    assert fit is not None, 'fit 2 gave no figures for 400 rows'
    gap, gap_se = fit['gap to full']; per_point, per_point_se = fit['Natural Fitness above 10']
    assert abs(gap - 0.3) <= 2 * gap_se, 'the recovery of the gap, %.4f (SE %.4f), is not the 0.3 made' % (gap, gap_se)
    assert abs(per_point - 0.01) <= 2 * per_point_se, 'Natural Fitness, %.5f (SE %.5f), is not the 0.01 made' % (per_point, per_point_se)
    for name in ['none', 'double', 'sessions_physical', 'jadedness (per 1,000)']:
        value, se = fit[name]
        assert abs(value) <= 3 * se, '%s has an effect, %.4f (SE %.4f), that was not made' % (name, value, se)

    # Under 30 rows there are no figures, in the fit or in the report.
    assert day_condition_fit(kept[:29]) is None
    assert 'too few' in report(rows[:29])
    assert 'too few' not in report(rows).split('2. A day')[1].split('3. The match')[0]

    # Injured rows and rows an event touches are counted and left out.
    spoiled = rows[:50] + [made(startInjured=True), made(endInjured=True), made(event='holiday'), made(event='injury'),
                           made(loanedOut=True), made(loanedOut=True, startInjured=True)]
    kept, left = usable(spoiled)
    assert len(kept) == 50 and left == {'out on loan': 2, 'injured at either end': 2, 'holiday': 1, 'injury': 1}, left
    assert 'injured at either end: 2' in report(spoiled)

    # A reading that reached full condition says only "at least this much", and is kept out of the fit.
    full = rows + [made(startCondition=0.97, endCondition=1.0) for _ in range(5)]
    assert 'recovered at least' in report(full)
    assert day_condition_fit(usable(full)[0])['rows'] == 400

    # A forecast that is 2 points of condition high on every day shows as +2.0.
    high = [made(startCondition=0.8, endCondition=0.88, planCondition=0.90, knownCondition=0.90) for _ in range(40)]
    lines = forecast_errors(usable(high)[0])
    assert any('day' in line and '+2.0' in line for line in lines), lines

    # A match's cost: 24 points for 90 minutes, 0.6 less for each Stamina point above 10.
    matches = []
    for _ in range(200):
        minutes = float(rng.integers(20, 91)); stamina = float(rng.integers(6, 17))
        cost = (0.24 - 0.006 * (stamina - 10)) * minutes / 90 + rng.normal(0, 0.004)
        matches.append(made(kind='match', endDay='2030-01-27', endOrder=2.0, days=0.0, minutes=minutes, stamina=stamina,
                            position='ST (C)', startCondition=0.98, endCondition=0.98 - cost, knownCondition=0.74))
    fit = match_cost_fit(usable(matches)[0])
    full_match, full_match_se = fit['90 minutes']
    assert abs(full_match - 0.24) <= 3 * full_match_se + 0.01, 'a full match, %.4f, is not the 0.24 made' % full_match

    # Every man played the whole match: the minutes do not vary, and they are still the level of the cost.
    whole = [dict(row, minutes=90.0, endCondition=0.98 - (0.24 - 0.006 * (row['stamina'] - 10))) for row in matches]
    fit = match_cost_fit(usable(whole)[0])
    assert '90 minutes' in fit and abs(fit['90 minutes'][0] - 0.24) < 0.005, fit

    # A goalkeeper loses far less and is not an outfield player: the outfield fit leaves him out, and he is printed apart.
    keepers = [dict(row, position='GK', stamina=6.0, endCondition=0.98 - 0.10 * row['minutes'] / 90) for row in matches[:30]]
    fit = match_cost_fit(usable(matches + keepers)[0])
    assert fit['rows'] == 200 and abs(fit['90 minutes'][0] - 0.24) <= 3 * fit['90 minutes'][1] + 0.01, fit
    assert abs(fit['Stamina above 10, for 90 minutes'][0] + 0.006) <= 3 * fit['Stamina above 10, for 90 minutes'][1] + 0.002, fit
    assert 'goalkeepers, lost for each 90 minutes' in report(matches + keepers)

    # Three sessions every day: the groups' counts add up to the constant. One is left out, by name, and the rest are fitted.
    three = []
    for row in rows:
        physical = float(rng.integers(0, 3)); rest = float(rng.integers(0, 4 - int(physical)))
        three.append(dict(row, sessions_physical=physical, sessions_rest=rest, sessions_technical=3 - physical - rest))
    fit = day_condition_fit(usable(three)[0])
    assert not fit.get('tied') and 'gap to full' in fit, fit
    assert fit['left out'] == ['sessions_technical'], fit['left out']
    assert abs(fit['gap to full'][0] - 0.3) <= 2 * fit['gap to full'][1]
    assert 'moves with the others, so left out: sessions_technical' in report(three)

    # Rows a fit cannot use are counted where it is printed.
    held = [made(startJadedness=-500.0, endJadedness=-500.0) for _ in range(3)] + [made(startSharpness=1.0, endSharpness=1.0) for _ in range(4)]
    text = report(rows + held)
    assert 'either end at -500, so left out: 3' in text, text
    assert 'either end at full sharpness, so left out: 4' in text


if __name__ == '__main__':
    if len(sys.argv) == 2 and sys.argv[1] == '--self-test':
        self_test()
        print('The fits hold on the made-up rows.')
    elif len(sys.argv) == 2:
        folder = sys.argv[1].rstrip('/') + '/'
        text = report(read(folder + 'intervals.csv'))
        print(text)
        with open(folder + 'fits.txt', 'w') as file: file.write(text + '\n')
    else:
        sys.exit(__doc__)

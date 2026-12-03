# Study design: the size of the familiarity cost, and the app as it is now, in play

Written 3 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here is run. It is the lab's Study 41 again, on the app as it is now, with the size of one cost as the arms, and two small parts beside it.

## 1. The question

**How much should a man's position rating cost him when the app chooses an eleven: nothing, a quarter, a half, three quarters, all, or one and a half times what the app charges now?**

And, from the same replays: do the four emphasis cells the app took from Study 40 pick better elevens than the profile without them?

## 2. Why this is the gap

- **The app charges 0.05 attribute points for each point of position rating below 20, held at 5** (`familiarityCost`), so 0.75 points, about ×0.92, for a man rated 5 or less. It is the number that decides how readily the plan plays a man out of position. On the owner's squad on 3 December 2026, with a centre-back banned and a right back injured, it put a striker rated 1 at centre-back there.
- **Two studies give two sizes, about three standard errors apart.** Both were scored with the app's own engine (`tools/lab_scoring`):

  | Study | What was drawn | Cost a rating point (SE) | At 5 and below (SE) |
  |---|---|---|---|
  | 38, any squad member in any slot | attributes and ratings, together and apart | 0.047 (0.005) | 0.69 (the band 1 to 5) |
  | 42, a man's fit to his role | a whole man, his attributes and ratings together | 0.025 (0.006) | 0.41 (0.09) |

  Weighted by their errors they give 0.038 (SE 0.004). On Study 42 the app's whole rating predicts at 0.81 (SE 0.045) with the cost in and 1.10 (SE 0.06) with it out, and what the cost takes off fits at 0.52 of its size (SE 0.12): about half.
- **The lab's own fit of Study 42 is lower still** (0.27 of Study 35's rule, 0.016 a point), beside its harness's scores from the app before 3 December.
- **Study 41 tested the cost only on and off.** Off lost 0.051 expected points a game (SE 0.011). It did not vary the size, and it ran the app as it was before the role score's share, the four cells and the floors changed.
- **A fit does not say which size picks the best eleven.** The app's use for the number is a choice between a weaker natural and a better man out of place. Playing the elevens each size picks answers that directly, on real men, which is the case Study 42 has and Study 38 only partly has.
- **The four cells have not been played.** They were chosen from Study 40's fit and checked on Study 38's; neither is the app's selection in play.

## 3. Part 0: the game's role names (no replays)

The lab found three role names in the app's roles file that differ from the game's catalogue ("Half Back", "Wide Covering Central Midfielder", "Wide Covering Defensive Midfielder"); the app's scoring tool had met a fourth ("Box-To-Box" against the lab's "Box-to-Box").

**Wanted:** every role the game's catalogue offers, by phase and position, with its name exactly as the game spells it, as a file in the lab's `docs/app-findings/` (names only; nothing from a save). The app will set its `fm27_roles.json` against it.

## 4. Part A: the cost's size, in play

Study 41's design, with these changes.

**The app:** the lineup app's selector at its commit of the day the run starts (5dc1d92 or later; the engine has not changed since fd9edbd): the standard profile with the role score at 0.05 and the four cells, `conditionFloor` 0.70, `injuryProneFloor` as it is, importance high.

**Arms.** Each picks an eleven for each state; only `familiarityCost.perPoint` differs, `heldAt` staying 5.

| Arm | `perPoint` | A man rated 5 or less costs |
|---|---|---|
| `fam000` | 0 | nothing |
| `fam0125` | 0.0125 | 0.19 attribute points |
| `fam025` | 0.025 | 0.38 (Study 42's fit) |
| `fam0375` | 0.0375 | 0.56 (the two studies weighted) |
| `fam050` | 0.05 | 0.75 (the app now; Study 38's fit) |
| `fam075` | 0.075 | 1.13 |

**States, two kinds, half each.** The cost matters only where the app must choose between a natural and a better or fresher man out of place, so both kinds are built to make that choice come up.

- **Tired, as Study 41's Part B:** every outfield squad member's condition, sharpness and jadedness drawn as there. The goalkeeper is fit.
- **Fit, with men missing:** everyone at full fitness, and two, three or four of the saved eleven's outfield starters, drawn at random, not available to any arm (as injured or banned). This is the case the owner met.

**Matches:** Study 37's 19 saved matches, both saves, the saved tactic, the assistant managing.

**Replays:** each distinct eleven of a state on the state's seeds, four seeds a state, as Study 41. Arms that pick the same eleven share its replays.

**Pilot,** on 200 states of each kind:

- the checks of Study 41's pilot;
- **how often the arms' elevens differ:** `fam025` against `fam050` must differ in at least a quarter of the states of each kind, or that kind is made harder (more tired; more men missing) before the run;
- **the size of the run** is set from the pilot's standard error for `fam025` against `fam050`: enough states to bring it to about 0.004 expected points a game. From Study 41's figures that is about 7,000 states, some 100,000 replays, a night. No more than 150,000.

**Report, for each kind of state and for both together:**

- **Each arm against `fam050`:** expected points a game with its standard error, expected goal difference, real points, the share of states whose eleven differs and the places changed.
- **The best size:** the arm with the highest mean, and every arm within one standard error of it.
- **Where the gain or loss comes from:** for the states where `fam025` and `fam050` differ, the difference by the pair of positions involved (the man's best position and the slot he is put in), for the pairs with enough states.
- **Who is fielded out of position:** for each arm, the starters a match with a position rating under 10 at their slot, and under 6.

## 5. Part B: the four cells, in play (one more arm on the same states)

| Arm | How it differs from `fam050` |
|---|---|
| `nocells` | the standard profile with `labEmphasis` empty: Stamina at AM (L) and AM (R), Jumping Reach and Acceleration at DM and Stamina at D (C) at their former multipliers |

**Report:** `nocells` against `fam050`, as in Part A, and the share of states whose eleven differs.

## 6. Part C: the choice of role, again (only if the owner wants advice on roles)

Study 42 found that which role a slot has is worth up to 0.03 to 0.05 expected points a game, and called each single figure provisional: 18 of 59 reached |t| 2, and duties were not varied.

**Design:** Study 42's draw of roles on fresh seeds, the men as saved in every replay (the fit is already measured), with each role's duty drawn too where the game allows more than one. About 24,000 replays.

**Report:** each role's effect at each slot group and phase, by duty, beside Study 42's figure for the same role, and which of them hold in both runs (the same sign, and |t| of 2 or more in each).

## 7. What the app needs back

**A findings file** in the lab's `docs/app-findings/`, in its usual layout, with:

- **The tables of sections 4 and 5,** with standard errors, for each kind of state and together.
- **A plain statement:** which size of the cost picks the best elevens, how sure that is, and what the app's present 0.05 loses or gains against it in points a 46-match season.
- **For the striker-at-centre-back kind of pick:** whether fielding a man rated under 6 at his slot gained or lost, in the states where the arms disagree about it.
- **The app's commit** the harness ran.

**The data file** for the app's own scoring, in the study's folder under the lab's git-ignored `runs/`, with no names: for each state its kind, the match, each squad member's fitness and whether he was missing; for each arm the eleven it picked (the man at each place); and for each distinct eleven and seed the result (expected points, expected goals for and against, goals for and against).

**The parameters this bears on:** `familiarityCost` (its `perPoint`; `heldAt` stays 5, which both fits support); the standard profile's `labEmphasis`; and, from Part 0, the role names in `fm27_roles.json`.

**What would change the app:**

- **`familiarityCost.perPoint`** moves to the best arm's size when that arm beats `fam050` by two standard errors or more in the two kinds of state together. When no size from 0.025 to 0.05 is separated from the others, results do not decide, and the app takes the two fits weighted by their errors, 0.04 (this design's call, the owner's to change).
- **A cell of `labEmphasis`** is taken out only if `nocells` beats the app by two standard errors or more, and then Study 40 is looked at again before any is.
- **A role name** is changed where the game's spelling differs, with the old spelling still read from saved tactics and training marks.

**What would not change the app:** `fam050` within one standard error of the best arm and no other size ahead of it by two; `nocells` within two standard errors of the app either way.

## 8. Not in this study, and why

- **The injury-prone floor.** It trades a little rating for fewer injuries, and a match's injuries are too few to see in a night: at 70 to 74% condition an injury-prone starter is hurt about 19 times in 1,000. Its basis stays Study 39's bands.
- **The planner.** The lab plays one match at a time; fitness carried between matches, and what a rest is worth three days on, are out of its reach.
- **The cost's shape.** Both fits support a straight line held at 5, and a study of the shape would need many men rated 6 to 14 at a slot, whom real squads have few of (971 places at 6 to 8 in Study 42's 240,000).

## 9. Limits

- **Two saves, one tactic each.**
- **Importance high in every state,** so the rule that rests a jaded player never applies.
- **The assistant manages,** and takes off a man whose slot's ratings are far from it earlier than others (the lab's Study 37): a manager who leaves him on pays a little more than is measured.
- **The best size for results in one match** is not the whole of the cost of playing a man out of position: the game's own view of a player out of position (his morale, his development) is not in a replay.

# Study design: what each attribute is worth in each slot of the saved tactic

Written 2 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here is run. It is the lab's Study 13b again, on the owner's own squads and tactic instead of a synthetic squad and a preset.

## 1. The question

**On the owner's two saves, with the tactic and roles he plays, what is one level of each attribute worth for each slot?**

## 2. Why this is the gap

- **The app's rating is built from other people's tactics.** Its base weights are a forum test of four tactics. How a weight differs by position comes from another forum campaign on a 3-4-2-1, for six positions and seven attributes.
- **The other seven outfield positions take their emphasis from FM26,** carried over. The full backs and the wide attacking midfielders of the owner's tactic are among them.
- **Study 13b measured positions on a synthetic Premier League squad, two presets and game version 27.0.1.** It found that the style changes the sizes (the two presets agree at 0.85) and that a deep block's defenders gain less from speed. The owner's tactic is neither preset, and its midfielders play one position in possession and another out of it.
- **The app's league-points figure** (`resultsWorthRules`) is the forum campaign's table, "one club and one tactic, so a guide to size".
- **The feet were left out of Study 13b.** The app gives the weaker foot the same share at every outfield position; whether it is worth more on a flank is not measured.
- **It also tests the app's rating directly.** With the file of section 5, the app can rate every configuration's eleven and see how well its rating follows the results, attribute by attribute.

This study says what each attribute is worth. The study of `2026-12-02-fm27-squad-member-in-any-slot-lab-study-design.md` says whether adding those up predicts real players. Run that one first: if it is cut short, it is the one the app needs more.

## 3. Design

Study 13b's, with these changes:

- **Matches:** Study 37's 19 saved matches from the two saves, the squads as saved, the saved tactic with its roles and instructions, every player of the team at 100% condition and sharpness and 0 jadedness, the assistant managing.
- **The draw:** every attribute of every starter up or down at random in every replay, as in Study 13b, the goalkeeping attributes for the goalkeeper only. Three levels (−4, unchanged, +4, a third each) in place of 13b's two, so that a bend can be seen where the app's curves have one; the lab may keep ±5 if its own tools need two levels, and should say so.
- **The feet are drawn too:** each starter's weaker foot −4, unchanged or +4. On a flank, say whether the stronger foot is on the flank's side.
- **Groups, by the slot as the saved tactic has it:** full backs; centre backs; the two midfielders (by their position in each phase where the two differ); wide attacking midfielders; the central attacking midfielder where the eleven has one; strikers; the goalkeeper.
- **Size: 40,000 configurations,** about six hours. Study 13b reached about ±0.03 expected points a season for a level at 50,000 on two levels.
- **The pilot,** as Study 13b's: every configuration played with every change accepted, and the analysis recovering known effects from fabricated results.

**Report:**

- **Study 13b's table for this tactic:** expected points a season for one level in one player of each group, for every attribute above the noise, with standard errors, and beside it Study 13b's Gegenpress figure and whether the two differ.
- **The team's value** of each attribute (one player, any outfield slot), beside the forum's four-tactic order.
- **The bend:** for the attributes that matter, the gain from −4 to unchanged against unchanged to +4.
- **The weaker foot,** by group and by flank.
- **Goals for and against apart,** as Study 13b did, since a defender's and a goalkeeper's attributes work at the other end.

## 4. What the app needs back

**A findings file** in the lab's `docs/app-findings/`, in its usual layout, with:

- **For each group, each attribute's value over the team's value,** with its standard error. This is the multiplier the app's profile applies to a base weight for a position.
- **Which of those differ from 1** by two standard errors or more, and which the app now has the other way.
- **League points a season for a level,** by group, for `resultsWorthRules`.
- **A plain statement** of how far the owner's tactic departs from Study 13b and from the forum's order, and whether any slot of it wants a kind of player the app does not now favour.

**The parameters this bears on:** the standard `RatingProfile`'s measured emphasis (six positions, seven attributes, from the forum) and its FM26 emphasis (seven positions, carried over); its curves, if the bend shows; `weakerFootWeights`; `resultsWorthRules`.

**What would not change the app:** an attribute in a group whose value is within two standard errors of the team's value.

## 5. The data file

In the study's folder under the lab's git-ignored `runs/`, named in the findings file, with no names: `squads.json` in the layout of the other study, and `configs.jsonl`, one line a configuration: the match, the seed, each starter's change to each attribute, and the outcome (expected points, expected goals for and against, goals for and against).

## 6. Limits

- **Two saves and one tactic a save.** The values are for these roles in these shapes.
- **Every attribute moves at once,** so each value is measured among ten other changed players, as in Study 13b.
- **A level is taken as worth the same from any start,** apart from the bend looked for above.
- **Fitness is full.**

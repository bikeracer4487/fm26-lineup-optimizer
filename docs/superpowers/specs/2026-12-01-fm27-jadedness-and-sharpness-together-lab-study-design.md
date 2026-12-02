# Study design: a jaded player who is also unsharp

Written 1 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here is run. It changes the lab's Study 34 before it starts (`runs/study34-others-jadedness` was built and not started when this was written) and adds a reading that needs no replays. The lineup app is holding its jadedness numbers until this is in.

## 1. The question

The lab found on 1 December 2026 that the engine lowers a jaded player's match sharpness at kick-off, by about 1 percentage point for every 20 jadedness above about 390 (`docs/app-findings/2026-12-01-jadedness.md`, "Mechanism"). It proposes that the app drop its separate jadedness cost and read its sharpness cost at

    effective sharpness = saved sharpness − max(0, jadedness − 390) ÷ 20 points.

**The question: is that formula right for a player whose saved sharpness is below 94%, and is the lowered sharpness the whole of what jadedness costs in a match?**

## 2. Why this is the gap

- **The drop was read only at high sharpness.** The 33 starters it was read from were saved at 94% to 100%. Nothing shows whether a player at 60% loses the same number of points, a share of what he has, or stops at a floor.
- **Study 34 as built cannot show it.** `study31_player_condition.py` with `--jadedness` gives every jaded starter his saved sharpness (the line `d['sharp'] = [100 if jd else v ...]`), because a written sharpness failed the host's readback once the engine had lowered it. So jadedness and low sharpness never meet in the design.
- **That is the case where the app's two choices differ in kind.** The app now multiplies a sharpness factor by a jadedness factor (`sharpnessCost`, `jadednessCost`). The formula instead moves the player along the sharpness curve, which is steeper lower down and untested below 35%. A player back from injury in a tired squad is at 60% sharpness and 600 jadedness, not at 100%.
- **A third of Study 32's cost is unexplained.** Through Study 31's sharpness costs the drop gives 0.5 attribute points at 700 and 1.25 at 1,000; Study 32's whole-squad figures divided by eleven give 0.9 and 1.8. Study 34 is to say whether the rest belongs to one player. It can only say so cleanly if the sharpness part is known at every level.

## 3. What the study measures

1. **The drop, at every saved sharpness.** For saved sharpness of 100, 90, 75, 60, 50 and 35% and jadedness of 0, 300, 400, 500, 600, 700, 850 and 1,000: the sharpness in the player's record after the engine's preparation.
2. **Its form.** The same number of points at every sharpness, a share of the saved sharpness, or something else; and where it stops (the lowest sharpness the engine will set, if there is one).
3. **What else moves it.** Whether the drop depends on the player's condition (100% against 70%), on his Natural Fitness or Stamina, on his age, and whether a substitute's sharpness is lowered at kick-off too.
4. **The cost of the two together.** For one outfield starter, the cost in expected points at each jadedness crossed with each sharpness.
5. **Whether effective sharpness explains the cost.** Whether Study 31's sharpness cost, read at the effective sharpness from points 1 and 2, predicts the cost in point 4, and what is left over at each jadedness.

Out of scope: jadedness's effect on recovery and injury, how jadedness builds up and falls (both between matches), and the goalkeeper as a separate case unless he differs at |t| ≥ 3.

## 4. Part 1: the reading (no replays)

The readings that found the mechanism, taken on purpose.

- **Matches.** Three or four of the saved matches Study 34 uses, from both saves.
- **What is written.** For each starter and each substitute, a saved sharpness and a jadedness from the levels in point 1 of section 3, so that every pair of levels is written for at least five players. Half the players at 100% condition, half at 70%. Both sharpness fields are written, as Study 31 does.
- **What is read.** Each player's condition, both sharpness fields and jadedness (profile fields 15 to 18) after preparation, with what was written, his Natural Fitness, Stamina and age, and whether he starts.
- **No match needs to be played.** If the host can stop after preparation, do that; otherwise the reading is taken from the first lines of an ordinary replay.

About 48 pairs of levels, five players each: a few dozen preparations, minutes of work once the reading is logged.

**Report:** a table of the drop by saved sharpness and jadedness (the mean and the spread over players), the formula that fits it with its floor, and a line for each of the things in point 3 saying whether it moves the drop.

## 5. Part 2: the cost (Study 34, rebuilt)

Study 34 as designed, with one change: **a jaded starter's sharpness is drawn like everyone else's** (100% half the time, otherwise 90, 75, 60, 50 or 35%).

- **The readback.** The pilot's check must expect the engine's value: for a jaded starter's sharpness, the written value less Part 1's drop, within Part 1's spread. The other checks stay as they are.
- **Everything else stays as built:** 18,000 replays on the two clubs' own squads, not levelled; each starter's condition, slot rating, cap on his other position ratings and attribute shift drawn as now; jadedness 0 half the time, otherwise 400, 500, 600, 700, 850 or 1,000; substitutes at 0.
- **Analysis, on top of what the script reports now.** Two fits of the same replays, both with a constant per saved match:
  - **Separate costs:** a term for each sharpness level, a term for each jadedness level, and their interaction pooled to unsharp (75% and below) with jaded (600 and above). This is the app's present form.
  - **Effective sharpness:** each starter's sharpness replaced by his effective sharpness from Part 1, with the sharpness cost as a curve through Study 31's levels extended below 35% by terms of its own, and then a term for each jadedness level. Those jadedness terms are what is left over once the lowered sharpness is counted.
- **Size.** Half the starters are jaded and half of those are drawn below 100% sharpness, so about a quarter of all starter-replays carry both. Study 31's standard error for one sharpness level was 0.08 to 0.13 attribute points on 15,000 replays; the left-over terms here should come to about 0.15 to 0.2 at each jadedness level, enough to tell 0.4 (Study 32's unexplained part at 700) from nothing. If the pilot's noise says otherwise, raise the replays rather than drop a factor.

## 6. What the app needs back

The findings file `docs/app-findings/2026-12-01-jadedness.md`, updated in place, with:

- **The drop's formula,** as the app should apply it: the threshold, the rate, the form (points or share), the floor, and the levels it was read at. The app imports the stored sharpness from FMRTE, before the drop.
- **E for one outfield starter at each jadedness** (400 to 1,000) at 100% saved sharpness, with standard errors: the figure Study 34 was built to give, in attribute points.
- **What is left over at each jadedness** once effective sharpness is counted, with standard errors, and a plain statement of which of these the app should build:
  - effective sharpness alone (nothing solid is left over);
  - effective sharpness and a smaller jadedness cost of its own (give that cost per level);
  - separate costs as now (the formula does not predict the unsharp case).
- **The sharpness cost below 35%,** if effective sharpness reaches there and the run can measure it: the app labels that part of its curve as untested (`sharpnessCostUntested`, 2.8 attribute points at 0%).
- **Whether the costs add up over players,** which Study 32 could not check: one player at a time here against its whole-squad figures.

**The parameters this bears on:** `jadednessCost` (0 at 400; 0.2, 0.7, 0.9, 1.3 and 1.8 attribute points at 500, 600, 700, 850 and 1,000; FM27 measured, from Study 32 divided by eleven); `sharpnessCost` and `sharpnessCostUntested`; `jadedThreshold` (400). If the result is effective sharpness, the app gains two parameters (the threshold and the rate of the drop) and loses `jadednessCost` or shrinks it.

**What would not change the app:** a difference under about 0.3 attribute points between the two forms at every pair of levels a real player reaches.

## 7. Limits

- **Two saves,** lower leagues and one Championship club, as in Studies 33 to 35.
- **Jadedness is written, not earned.** A player written to 700 has not played the matches that would put him there, so anything else those matches change in him is not in the replay.
- **Substitutes are at 0** in Part 2, so a tired bench's share of Study 32's cost is not measured, only ruled in or out by the difference.
- **Below 35% sharpness** the cost may be measured here for the first time. The app's research has stored sharpness stopping at about 35% (`sharpnessFloor`), so a lower figure exists only after the kick-off drop.

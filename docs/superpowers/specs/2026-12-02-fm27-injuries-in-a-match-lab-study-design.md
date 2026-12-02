# Study design: injuries in a match

Written 2 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here is run. Its Part 0 needs no replays and decides whether the rest can be run at all.

## 1. The question

**Is a tired, jaded, unsharp or injury-prone player injured more often in a match, and by how much?**

## 2. Why this is the gap

- **Two of the app's hard rules rest on injury risk, and neither has an FM27 figure behind it.**
  - `conditionFloor` (0.85, carried over from the old app's "never field players below 85% condition"): the planner does not start a player below it, whatever he is worth.
  - The rule that leaves a player above jadedness 400 (`jadedThreshold`) out of lesser matches, and Rest's advice around it.
- **The lab has measured the other half.** A starter at 85% condition plays about 1.7 attribute points worse, and jadedness up to 400 costs nothing in the match. The app's rating already charges those costs. What is left to justify the two rules is the risk of losing the player, which no study has looked at.
- **Rest's limits move with Injury Proneness and age** (`restLimitRules`, carried over), on no measurement.
- **Either answer changes the app.** If tiredness does not move the injury rate in a match, the floor and the 400 rule are only worth their cost in the match, and the planner can weigh them like any other cost. If it does, the app gets its first measured risk to set against a player's worth.
- **The lab may already hold the replays.** Studies 31, 34 and 36 drew condition, sharpness and jadedness at random on real squads. A saved configuration replays the same on its seed, so those runs can be read again with injuries logged.

## 3. Part 0: can the host see an injury? (no replays, or a few hundred)

- **Find it.** An injury in the engine's events, in the reason for a substitution, in a player leaving the pitch with no substitute, or in the player's record after the match. Look also for what the engine decides about it: the minute, whether he plays on, and any measure of how bad it is.
- **Check it against the game,** as Study 36 checked condition: a saved match in which a player of either side was injured, replayed on its own seed, must show that injury on that player at that minute.
- **Count it.** Replay 2,000 configurations already run (Study 36's will do) with the log on, and count injuries for the team and for the opponent.
- **Stop here if the host cannot see injuries, or if fewer than about 1 starter in 200 is injured a match.** Say so in a findings file and go on to the next study. At that rate no run of a night's length could tell a tired player's risk from a fresh one's.

## 4. Part A: the run

**Matches.** Study 34's: the two saves' matches with the squads as saved, the saved tactic, the assistant managing.

**The draw, one configuration a replay on its own seed, for every starter of the team, the goalkeeper included:**

- **condition** evenly from 50% to 100%;
- **sharpness** evenly from 35% to 100%;
- **jadedness** 0 half the time, otherwise evenly from 400 to 1,000 (a jaded starter keeps the sharpness drawn; the engine lowers it at kick-off, as Study 34 Part 1 found);
- **Injury Proneness** evenly from 1 to 20, written to his record;
- everything else as saved, his age and Natural Fitness among it.

Substitutes and the opponent are as saved. The opponent's players, whom nothing touches, give the rate with nothing changed.

**Size.** Enough for about 3,000 injuries to the team's starters, from Part 0's count: at 1 starter in 100 a match, that is about 27,000 replays, four hours. No more than 40,000.

**The pilot** checks the written values in the engine's input, as Study 34's did, and that Injury Proneness is read: the whole team at 20 against the whole team at 1 on a few hundred seeds must differ in injuries, or the findings say that the engine does not read it in a match.

**Fit.** Injuries for each minute on the pitch (a player taken off early has had less time to be hurt), against the starter's condition, sharpness, jadedness, Injury Proneness, age, Natural Fitness and position group, with a constant for each match. If Study 36's log of condition during the match is cheap to keep on, the condition he had when injured is reported too.

**Report:**

- **The rate in bands,** injuries for each 1,000 starters a match, with standard errors: condition 95 to 100, 85 to 95, 75 to 85, 65 to 75 and 50 to 65; jadedness 0, 400 to 600, 600 to 800 and 800 to 1,000; sharpness in four bands; Injury Proneness 1 to 5, 6 to 10, 11 to 15 and 16 to 20; age in the bands the squads allow.
- **Each band against the first** as a ratio, and the fit's ratio for 10 points of condition, 100 of jadedness and one point of Injury Proneness.
- **Whether the risks multiply:** a tired and injury-prone player against each alone.
- **Substitutes:** injuries a minute for men who came on against men who started. If the two agree, half a match is half the risk.
- **How bad,** if the engine says: the share that end the player's match, and whatever it holds about the length of the absence.

## 5. What the app needs back

**A findings file** in the lab's `docs/app-findings/`, in its usual layout, with:

- **The rates and ratios** of section 4, with standard errors.
- **A plain statement:** how many more injuries a season one starter picks up if he is played at 80% condition every match instead of 100%, the same for jadedness 700 against 0, and for Injury Proneness 15 against 5.
- **What the engine does not decide,** if Part 0 found it: for example that the length of an absence is set by the game afterwards.

**The parameters this bears on:** `conditionFloor`; `jadedThreshold` as the planner's rest rule (not the kick-off rule, which stands); `restLimitRules` (its Injury Proneness and age steps); and, if substitutes are hurt at the same rate a minute, nothing about minutes.

**What would not change the app:** a ratio under about 1.2 between 100% and 70% condition, or between jadedness 0 and 800. The floor and the 400 rule would then rest on their cost in the match alone, and whether to keep them as hard rules is the owner's call.

## 6. Limits

- **A match only.** Injuries in training, which FM27 ties to load and condition too, are out of the lab's reach, and so is anything jadedness does over weeks.
- **The engine may not decide how long he is out.** The count of injuries is then the whole result.
- **Injuries are rare.** Small ratios will not be seen, and the bands at the ends will have wide errors.
- **Hidden causes.** The save may hold a player's past injuries or weak spots, which stay as saved and are not drawn.
- **Two saves,** in the lower leagues and the Championship.

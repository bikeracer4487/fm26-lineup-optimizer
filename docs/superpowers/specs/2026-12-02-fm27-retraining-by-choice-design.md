# Retraining by choice: design (2 December 2026)

## 1. What the owner asked

On 2 December 2026, the evening the lab's familiarity figures went in, the owner found the Retraining tab recommending nobody: a low position rating now costs so little that no slot is thin. His words:

> What I'd like is for me to be able to use the retraining tab to look at players and see their potential ratings in different positions/roles in my primary tactic if their familiarity with that position were 20, and to be able to manually select a position for any given player for them to be retrained in, which would change the individual training recommendation and what positions they're recommended at for Match Selection. I'd also like it to give me a short list of the top 5 retraining options that would be the most beneficial for my team. The only limit to retraining players should be not letting the users retrain a player in a position where they already have full familiarity.

He has not read this design: he asked for it while the Individual tab was being built and the build went on from his words.

## 2. What it does

The Retraining tab, for the primary tactic:

1. **Top five.** The five retrainings that would raise the squad's two best elevens most, each a card with Accept and Not him, as recommendations are shown today.
2. **Being retrained.** As today.
3. **Every player.** A table: one row a player, one column for each different slot of the tactic, each cell his rating there if he were natural at the slot's positions. Pressing a cell chooses that position for him to learn; the cell of a position he is learning is marked.
4. **Turned down.** As today.

## 3. Goals, and what it is not

- **Goal:** the owner can see at a glance where each player would rate best if he learnt the position, and choose it.
- **Goal:** a chosen retraining is one thing everywhere: the Individual tab advises a role under that position, and Match Selection favours him there for minutes, as an accepted recommendation already does.
- **Not a goal:** judging how long a retraining takes or whether it will stall. The estimate and the track that exist are kept as they are.
- **Would make it a failure:** a choice the game would refuse (a goalkeeper outfield, an outfield player in goal), or a list that hides a player the owner wants to retrain.

## 4. Approaches to "most beneficial for my team"

1. **The gap at one slot:** his rating there if natural, less the rating of the player he would replace. Cheap, but it ignores that he leaves another slot empty, so it overrates moving a first-eleven player sideways.
2. **The two elevens solved again** (chosen): with his rating at the position set to 20, the first and second elevens are worked out afresh, and the benefit is the rise in the sum of their ratings. It counts what he vacates. It costs one solve a candidate, so candidates are first cut to those who could enter an eleven.
3. **A season's league points**, through the planner. Nothing measured links one retraining to points closely enough.

## 5. The rules

### Who can learn what

- Any player the club can train (not out on loan), at any position the primary tactic uses in either phase, where his rating is under 20.
- The game's own limits: a goalkeeper (rated 10 or more in goal) only in goal, and nobody else in goal.
- A player learns one position at a time; choosing another replaces it. This is the game's rule and the app's today.

### The rating if natural

For a slot: his rating with the slot's In Possession and Out of Possession positions both at 20, everything else as it is. The table shows it for every slot he may learn, and his rating there now beside his position rating.

### The position a cell chooses

The slot's In Possession position when he is under 20 there; otherwise its Out of Possession position. A slot where he is 20 at both cannot be chosen.

### Columns

Two slots with the same positions and roles in both phases are one column, named by the position ("D C"); slots that differ keep their own names ("D CL", "D CR").

### The top five

- **Candidates:** each player with no retraining under way, and each position he can learn that is not turned down, where his rating if natural at a slot using the position beats the second eleven's rating at that slot now, or beats his own rating at the slot he holds in an eleven.
- **Benefit:** the two elevens solved with his rating at that one position set to 20: the rise in the first eleven's total rating plus the rise in the second's.
- **Order:** benefit, largest first; then the first eleven's rise; then name. Only benefits above nothing are listed, a player once at the position that helps most, at most five.
- Each card says what he would add to each eleven, his rating at the position now, and the existing estimate of weeks and cautions.

### Match Selection

The planner already favours a player learning a position for minutes there in low and medium fixtures, between two position ratings. Those lines were carried over from FM26, when a rating under 10 was unplayable. With the lab's cost of a rating (at most 0.75 attribute points), they become: from 1 in a low or sharpness fixture, from 10 in a medium fixture, until 20. This design's call, the owner's to change.

## 6. What stays as it is, and the limits

- **The track and its sentences still aim at "solid" (10),** so a retraining chosen from 12 reads as arrived. Changing the target to 20 is a follow-up.
- **"Recruit instead"** is dropped from the tab: it listed thin slots no player could be retrained for, and no slot is thin on the shipped lines.
- **The old recommendations for thin slots** are no longer shown; the top five takes their place.
- **The benefit counts ratings only:** not age, not how long he would take, not what the retraining costs his other training.
- **The cut of candidates is a rule of thumb,** so a retraining that would help only through a chain of moves among other players can be missed. The table shows every player whatever the list holds.

## 7. As built (2 December 2026)

- The engine's `RetrainingOptions.report` gives the columns, the rows and the top list; the app's `RetrainingTable` shows them, and `AppModel.chooseRetraining` starts or stops a retraining from a pressed figure through the same `accept` and `stopRetraining` the cards use.
- The two elevens are solved again from the ratings already made, changing only the candidate's own at the slots that use the position, so the list costs assignment solves and no re-rating.
- A retraining under way is no longer called unneeded for want of a thin slot.
- On the captured squads the top five are all players rated 1 at the position, each lifting the second eleven by 8 to 10 rating points in all, one of them the first eleven too.
- Not run on the owner's own squad before the install.

## 8. After the review (2 December 2026)

One fresh reviewer read the two commits. The benefit figure was found to be what it claims (the same solve as the elevens', checked against a fresh one), and the game's limits to hold on every path. Fixed the same evening, with tests that failed first:

- **A filled figure could switch a retraining instead of stopping it,** where he was learning the slot's Out of Possession position. The filled figure now stops whichever of the slot's positions he is learning.
- **A stray press could replace a retraining and forget what had been read of it.** With one under way, another figure now only says to stop it first.
- **The cards had lost their cautions.** A suggestion carries them again: that he may never become natural there (rated under 10), that the timings are older games', and low Versatility. The weeks are worded as what they are, the time to be rated 10 there.
- **A player Player Removal advises moving on is not suggested** (he stays in the table).
- **Two columns could share a title** (a back three with a different middle centre back): a column is named by its position only when no other column has that position, and otherwise by its slots ("D CL/CR").
- **The columns' titles are written again every eight rows,** and each figure has a tip saying what it is.
- **A gain no larger than the noise of a sum is not listed.**

Left, small and the owner's to change: the cut of candidates can miss a retraining that helps only through other players' moves; the table's figure counts both of a split slot's positions as learnt while one press learns one; a figure pressed within half a second of the last training action is ignored; the old thin-slot report still runs unseen.

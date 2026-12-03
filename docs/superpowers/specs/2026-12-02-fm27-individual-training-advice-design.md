# Individual training advice: design (2 December 2026)

## 1. What the owner asked

On 2 December 2026 the owner asked for the Training screen to give "the optimal selections for every player": the Individual Training Focus, the In Possession role and the Out of Possession role to set in the game. He read the game's training screen out the same day (`docs/Research/fm27-individual-training-focuses-and-roles.md`), and then said to start building on the best guess the research supports, without waiting for the three points he could not check or for a measurement of how fast each option trains. This design is that best guess. He has not read it; he asked for the build to run while he was away.

## 2. What it does

A third tab on the Training screen, "Individual", lists every player the club can train. For each it shows the slot he is judged at and three settings: a focus, an In Possession role and an Out of Possession role, with one line naming the attributes worth most to him there.

## 3. Goals, and what it is not

- **Goal:** for each player, the option in each of the three menus whose attributes are worth most to his rating at the slot he plays.
- **Goal:** every choice follows from the app's own rating, so it moves when the rating profile, the tactic or the player changes.
- **Not a goal:** training intensity, team training, or schedules.
- **Not a goal:** a forecast of how much a player will grow. Nothing measured supports one.
- **Not a goal:** knowing what is set in the game. FMRTE's grids do not carry a player's training settings, so the screen lists what to set and cannot say what has changed.
- **Would make it a failure:** advice that contradicts the app's own retraining advice, or a list the owner cannot act on in the game's menus.

## 4. What it rests on

| Reading | Evidence |
|---|---|
| A focus moves growth toward its attributes and does not add to the total | FM27, one tester's 409 player-seasons (the research document, section 4) |
| A focus's attributes and an In Possession role's key and preferable attributes are the ones the training screen marks | FM27 observation: the owner's reading |
| "Playing position" trains the role the tactic gives the player | FM27 observation: the owner's confirmation of 2 December 2026 |
| The marked attributes are the ones trained | The owner's presumption; not measured |
| An Out of Possession role trains its key and preferable attributes, though the screen marks none | Carried over from FM26: Sports Interactive's FM26 advice treats both roles as attribute training |
| Each marked attribute gets the same push, and what is pushed comes off the player's other attributes evenly | This tool's estimate. The tester's goalkeepers gained as much on each of a four-attribute focus as outfield players on a two-attribute one, which favours a push per attribute over one push shared |

## 5. Approaches considered

1. **A fixed table by position** (the tester's rules: Quickness by default, Resistance for centre backs, and so on). Simple, but it ignores the player's own attributes and the app's rating profile, and gives no In Possession role.
2. **The mean value of an option's attributes.** Ranks short focuses above long ones whatever they hold; contradicted by the tester's goalkeeper figures.
3. **The value of an option's attributes above the player's average attribute, summed** (chosen). It follows from "a focus moves growth": each marked attribute gains what an average attribute loses. It reproduces the tester's rules on the captured squad (Quickness for 21 of 23 players, Resistance and GK Shot Stopping for the others; Chance Creation always negative) without a table.

## 6. The rule

For one player at one slot of the primary tactic:

- **What an attribute is worth to him:** his rating at the slot (`RatingEngine.rating`, both phases) with that attribute one point higher, less his rating now. An attribute at 20 is worth 0.
- **His trainable attributes:** every attribute of a focus offered to him, and every key or preferable attribute of the roles he could be given (below).
- **His average:** the mean worth over his trainable attributes.
- **What an option is worth:** the sum, over its attributes, of the attribute's worth less his average. It is in rating points: what he would gain if each of its attributes rose a point and that many points came off average ones.
- **Focus:** of the focuses offered to him (a goalkeeper: the four goalkeeper focuses and the eight shared; an outfield player: the twenty outfield focuses and the eight shared), the one worth most; the game's menu order breaks a tie.
- **In Possession role:** of the roles the catalogue offers at the slot's In Possession position, the one worth most. Its attributes are its key and preferable attributes as the training screen marks them. The tactic's own role wins a tie and is then shown as "Playing position".
- **Out of Possession role:** of the roles the catalogue offers at the slot's Out of Possession position, the one worth most, the tactic's own winning a tie. The game lets any outfield player take any outfield Out of Possession role; the app keeps to his position's, because nothing shows what such a role trains and a role he could play is the smaller risk. This design's call.
- **Worth most to him:** up to four trainable attributes worth more than his average, most first.

### The slot a player is judged at

In this order:

1. **A retraining he has accepted:** the slot of the tactic at that position where he rates best, a slot that has the position in possession before one that has it only out of possession. The game sets the trained position through the In Possession role menu, so the two must agree: where the tactic uses the position only out of possession, his In Possession roles are the learned position's and the row says to choose the role under that position (added after the review, section 11).
2. **His place in the first eleven,** when it is one of his own slots (both position ratings 10 or more, `Depth.isOwnSlot`).
3. **His place in the second eleven,** on the same condition.
4. **His best-rated own slot.**
5. **With no own slot in the tactic, the slot he rates best at** among those he is an option at; the row says he is out of position at every slot.

A player out on loan is left out: his club trains him. An injured player is kept.

### The training screen's lists

A new resource, `fm27_training.json`, holds the 28 focuses in menu order with who is offered each and its attributes, and the three In Possession roles the training screen marks differently from `fm27_roles.json`: Deep-Lying Playmaker (no Agility) and the Ball-Playing and No-Nonsense Goalkeeper (both as Goalkeeper). Every other role is marked as the catalogue has it. The catalogue itself is not changed, so no rating moves.

## 7. The three points the owner could not check

Researched online on 2 December 2026 (FM26 role lists on FM Sidekick, a page titled FM27 on FootballGPT, and search summaries of sortitoutsi and a Sports Interactive forum thread; no first-hand FM27 source was found):

- **Inside Wing-Back at D (R) and D (L):** three sources offer it there, one does not. The catalogue, which offers it, stands.
- **Wide Forward's preferable attributes:** the catalogue's list is confirmed.
- **The goalkeeper roles:** the sources give Ball-Playing and No-Nonsense Goalkeeper their own lists, as the catalogue does. The training screen showed all three alike, and for training the screen is followed. The three therefore tie for every goalkeeper, and he is shown "Playing position".

All three stay on the list to check in the game.

## 8. What the screen shows

- The Training screen's tabs become Retraining, Mentoring, Individual.
- Under the tab's explanation, one part per squad with players, each row: the player's name and age; the slot's token; Focus; In Possession role; Out of Possession role; and under them the line "Worth most to him at centre back: Jumping Reach, Anticipation, Acceleration and Pace".
- Rows run in the tactic's slot order, then by name.
- The explanation says what the advice assumes and that the app cannot see what is set in the game. Every sentence is the engine's.
- While the advice is not ready the tab shows what is missing, as the other advisor screens do.
- `lineup-cli advise` prints the same list.

## 9. Left to the builder

The types' names, the row's layout within the screen's existing measures, and the tests' scenarios.

## 10. Limits known at the start

- How much any option trains is not measured, so the worths order the options and forecast nothing.
- A role and a focus are chosen apart. Whether training an attribute through both doubles the push is not known.
- Age is not used. Growth slows from 20, and older posts say Pace and Acceleration hardly rise after 24 or 25.
- What an attribute costs in ability at each position is not used.
- A role familiarity, if the game keeps one, is not modelled: the advised role is often not the one the tactic gives him.
- The owner's wish to follow players' attributes over time under the chosen settings is not built. The app does not keep attribute histories.

## 11. After the review

One fresh reviewer read the whole change on 2 December 2026. It found the rule, its fixed order, the cache and the screen correct, and one fault, fixed the same day with tests that failed first:

- **A retraining to a position the tactic uses only out of possession was ignored.** The retraining advisor can recommend such a position (a winger learning left midfield, where the left attacking midfielder defends). The tab judged the player at his old slot and advised a role of his old position, and following it in the game would have ended the retraining. He is now judged at the slot that defends at the learned position, his In Possession roles are that position's, and the row says under which position to choose the role.
- **The sentence for a player with no own slot was not always true.** A player natural at a slot's In Possession position and rated under 10 at its Out of Possession position has no own slot, yet the tactic has his position. The sentence now says he is out of position at every slot.

Left as they are, small and the owner's to change: the list in the plan's closing section.

## 12. Later the same day: "None", and marking a player as set

The owner came back, checked the three open points in the game (the research document has them), and asked for two things. Built the same evening with no plan.

- **No focus at all.** His note: a player need not have a focus if none particularly helps him. No focus moves nothing, so it is worth 0, and a focus is advised only when it is worth more than that; otherwise the row says "None", the game's own word. With the rule of section 6 some focus is nearly always worth more, so "None" is rare: a player with nothing left to gain in what his rating reads. A bar higher than 0 would need a number nothing supports; it is his to ask for.
- **A Set button on each row, and Show all.** His words: "buttons next to each player, which tell the app that I've set the training as indicated, which then hide the player until" his recommended options change, he changes squads, or he comes back from loan; and "a button to clear those selections and go back to showing ALL players' training options again".
  - Pressing Set records what the advice is for him then (the focus, the position the In Possession role is chosen under, the role or "Playing position", and the Out of Possession role) and the squad he is in.
  - He is hidden while the advice for him is what was recorded. Two slots of one position are one setting, and so are two tactic roles both set as "Playing position", since the game's menus hold the same in each case.
  - When the advice changes he is shown again, and the row says what changed and what it was. If the advice goes back to what he was set to, he is hidden again: the record is of what the game holds.
  - After each import, and when the club's name changes, the record is dropped for a player who is in another squad than when he was set, out on loan, or in no squad. So a player back from a loan is listed, and one moved between squads is listed.
  - Show all drops every record.
  - A line over the list says how many players are hidden.
  - Set is ignored within half a second of the last training action, as Accept and Not him are, because the row goes at once and the next row's button moves under the pointer.
- **This design's calls:** the record is kept with the retrainings in the training file; a player absent from every squad at an import loses his record at once, with no wait for the other squads to be imported, since the cost of a wrong guess is only that he is listed again.

## 13. The date and the attributes with each Set

The owner, the same evening: "you'll want to store the in-game date alongside the set training when I mark it, so you can measure the improvement over time. This will also be how we can slowly [learn] more information about how training works." He also asked for research on how long to keep a focus that shows no rise; the research document has what was found, which is no measured answer.

- **With each Set** the app keeps the game's date, the player's name and a reading of him: his age, current and potential ability and every attribute on his record (the hidden ones too, since personality decides how fast a player grows), as his squad's last import had them.
- **At each import** of his squad a reading is added if any of those figures differs from the last one kept; a second import the same day replaces that day's reading. If the game's date is moved back, readings after it go.
- **When a setting ends** (he is set again with other advice, an import finds him moved or out on loan, or Show all is pressed) it is kept as past: who, what was set, from when to when by the game's date, and its readings, with a last one of him as he is then.
- **A mark made by the first build with the button,** which kept no date, is dated by the game's date at the app's next start and given its first reading then.
- **Nothing new is shown yet.** What has moved since a player was set, and advice to change a focus that has stopped paying, wait for enough readings and for a rule the data can support.
- **This design's calls:** readings are kept only when something has changed, to keep the file small; all of it lives in the training file with the retrainings.
- **A limit from the review:** a player who goes out on loan and comes back between two imports of his own squad is never seen away, so he stays hidden unless the advice for him changes. The screen's sentence says an import must find him out on loan.
- **Another:** importing one squad's paste as the other squad ends the settings of every player it moves or leaves out, and importing again correctly does not bring them back as set (they are kept as past).

## 14. Changing a focus, named roles and positions (2 December 2026, evening)

Four more things from the owner, built with no plan.

- **The game says when a focus is spent; the app does not try to.** His words: "let me expand the 'hidden' players and click a button that indicates that I need to change/remove their individual training focus and you then recommend the NEXT most beneficial option, even if that's 'None', and we do away with the idea of you trying to determine if the training focus isn't helping."
  - The line saying how many players are hidden has a button that lists them: each with his position, what is set, the game's date it was set, and two buttons.
  - **Change focus** rules the focus he is set to out for him, with the game's date. The advice for him then takes the best of the focuses left, or none when none of them is worth more than nothing, and he is listed again to be set, with the line saying what changed.
  - **Not set** takes back a Set pressed by mistake; the setting is kept as past.
  - A part at the foot of the tab lists who has moved on from which focuses, with **Offer again**, which lets all of them be advised for him once more. This design's call: a focus stays ruled out until then, since nothing says how long a player stays tired of one.
- **No "Playing position" for an outfield player.** His words: "the game can't be counted [on] to always consider them to be in the position you think they're in." Every outfield player's In Possession role is named. A goalkeeper, who plays one position, keeps "Playing position". A player set earlier to "Playing position" is listed again, with the line saying so.
- **Positions, not slots.** Training has one D (C), one M (C) and one ST (C). The row's token and its sentences name the position the role is chosen under ("D C", "centre-back"), not the side of the tactic. The worths are still taken at the slot he is judged at, whose role may differ from the other side's.
- **Any outfield player can train at any outfield position;** only a goalkeeper is held to his own, and no outfield player trains in goal. The app's rule for which position follows from the slot he is judged at or a retraining; choosing a position by hand is the Retraining tab's work (its own design).

## 15. Deep-Lying Playmaker's Agility (3 December 2026)

The owner sent a screenshot of the training screen with Deep-Lying Playmaker set and no focus: nine preferable attributes, Agility not among them. Section 6 kept that difference in the training file and left the role catalogue alone so that no rating moved. On his evidence the catalogue itself now leaves Agility out, and the training file's entry for the role is gone, since the two agree. The rating at a Deep-Lying Playmaker slot moves by under a tenth of a rating point (measured on the captured squad's 22 outfield players: 0.04 on average, 0.09 at most, their order at the slot unchanged): preferable attributes are a twentieth of the role score, the role score three tenths of the rating, and Agility was one of ten. The position score's own weight for Agility is untouched. The two goalkeeper roles remain the only ones the training screen marks differently.

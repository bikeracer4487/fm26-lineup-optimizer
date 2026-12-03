# Four areas in the top row, and Settings checked against the lab: design (3 December 2026)

## 1. What the owner asked

On 3 December 2026 the owner said the app had begun to feel overloaded after many new screens and tabs, and that the navigation was no longer working "even after we put in that overflow menu". He asked for a few options to pivot to. He also asked, as a small separate job, for every control in Settings to be checked against the lab's studies and the research, and for any that should change or go to be named.

He was shown three directions (four areas across the top; a sidebar; a Today board on top of the four areas) and the Settings findings, and chose:

- **Navigation:** four areas across the top.
- **Training intensity:** reword it now, and propose measuring recovery from his own imports so the setting can go later.
- **Condition floor:** say what was measured.
- **Lineup stability:** keep it, and show its figure.

## 2. Why

- **Navigation.** The app has 13 screens: eight pills and five under "More". Four of them hold ten tabs between them, so there are about 19 places. The pills are in the order the screens were built, not grouped by what the owner is doing. "More" hides five screens, one of them Settings. At the default window the header takes two rows (the club and the date; the pills) before the screen's own title row.
- **Settings.** Nine controls were written when most of the engine's figures were carried over from FM26. Since then the lab has measured the condition floor, the fitness costs and the familiarity cost, and the research has described the game's own training controls. One control no longer matches the game, and two explain themselves less well than the evidence now allows.

## 3. Goals, and what this is not

**Goals**

- Every screen is reached from a top row of four areas and Settings, with nothing in a menu.
- The screens are grouped by what the owner is doing: the next match, the squad he has, training, and who comes and goes.
- The part of the window that stays in place above a screen (today the club and date, then the pills) takes no more height than today at the default window. That holds only if row 1 fits one line there (6.2); the pictures of 6.3 settle it.
- Every Settings control says what it does in words that match FM27 and the evidence.

**Not in this design**

- No screen is merged, split or removed, and nothing a screen works out changes. The same pictures show the same content under a new header.
- No Today board. It was the third direction and can be added on top of the areas later; it is recorded in section 9.
- No keyboard shortcuts for the areas.
- No trimming of the long explanations on some screens (the Individual tab has six paragraphs above its first player). That is a separate matter, recorded in section 9.
- No change to any engine figure. The recovery figures behind Training intensity stay as they are until recovery is measured (section 7.2).
- The condition floor's range (50% to 100%) stays. The owner may still set any floor.

**What would make it a failure**

- A screen that is harder to find than it is today.
- Two rows of tabs that look alike, so the owner cannot tell the area's tabs from a screen's own switch.
- A sentence that names a screen by a name the top row no longer shows.

## 4. Approaches

Three were shown to the owner, each with the same four groups.

1. **Four areas across the top (chosen).** Four pills replace the eight and "More"; the chosen area's screens are tabs under them. Tables keep the window's full width, the board's look stays, and it extends what Training, Scouting and Elevens already do with tabs. Going to a screen in another area takes two clicks unless it was the one last used there.
2. **A sidebar.** Every screen listed down the left under four headings. One click to anything and room to grow, but it takes about 180 points of width from the wide tables (Squad, Player Removal, Contracts, League) and departs most from the Tactics board.
3. **A Today board on top of the four areas.** The app opens on the next match and a list of what needs doing. It is the only one that tells the owner where to go, but it is a new screen with new logic, every advisor would run at launch, and it adds before it trims.

The owner chose the first.

## 5. The areas

| Area (pill) | Tabs, in order | What each tab shows |
|---|---|---|
| Match day | Match Selection, Fixtures, League, Rest | the screens of those names |
| Squad | Players, Tactics, Elevens, Depth | Players is the Squad screen; Elevens is the Elevens screen's First XI and Second XI; Depth is the Elevens screen's Depth view |
| Training | Retraining, Mentoring, Individual | the Training screen's three tabs, in today's order |
| Transfers | Scouting, Player Removal, Contracts, Offers | the screens of those names |
| Settings | none | the Settings screen |

Calls this design makes, the owner's to change:

- **A tab keeps its screen's name,** so every sentence that names a screen stays true. The one exception is the Squad screen, whose tab reads "Players" because the area is "Squad". The two sentences that say "on the Squad screen" are reworded to name the tab ("on Players, under Squad", or better words of the builder's), and the button under them, and on Mentoring's empty state, reads "Go to Players": a button that leads to a screen is named from its tab's title, not from `Screen.title`, which stays "Squad".
- **Player Removal's tab is written in full.** The pill was shortened to "Removal" for room; a row of four tabs has the room. `Screen.pillTitle` goes.
- **Transfers' order** is the order of use: what the squad needs, who should go, who to renew, then offers for those marked.
- **Depth is a tab of its own.** It answers a different question from the two elevens (who covers each slot, not who starts). The Elevens tab keeps a switch between First XI and Second XI.
- **Settings is a pill at the end of the row,** drawn as the other pills are and reading "Settings", not a symbol.
- **The app opens where it does today,** on the Squad screen (now Squad, Players): a session starts with an import.
- **The Contracts count** ("Contracts 12" today) is shown on the Contracts tab, and on the Transfers pill so it is in sight from every area ("Transfers 12"). Assistive technology hears on the Contracts tab what it hears on the pill today, and on the Transfers pill that the players are Contracts' ("Transfers, 12 players on Contracts").

## 6. How it works

### 6.1 The model (`LineupAppCore`)

- `Navigation.screen` stays the one truth for what is shown, with `elevensView` and `trainingView` as today. Everything that sends the owner to a screen (`ShowScreen`, a notice's button) is unchanged.
- A new type names the areas, and another the fifteen tabs. Each tab knows its area, its title, the `Screen` it shows and, for Elevens, Depth and Training's three, the view it sets.
- The tab shown is worked out from `screen`, `elevensView` and `trainingView`; it is not stored. First XI and Second XI are the Elevens tab; Depth is the Depth tab.
- Choosing a tab sets the screen and its view. Choosing Elevens while the view is Depth shows the eleven last looked at (First XI before any was).
- Each area remembers the tab last shown in it while the app is open; choosing an area's pill goes to that tab, and to the area's first tab before any was shown. Nothing of this is saved between launches. The screen is also set from outside the top row (`ShowScreen`, a notice's button), so what an area remembers is recorded whenever `screen`, `elevensView` or `trainingView` changes, not in the pill's action.
- `Screen.isInMenu`, `rowScreens`, `menuScreens`, `moreTitle`, `moreAccessibilityLabel`, `morePillTitle` and `pillTitle` go, with their tests; the new types get tests for the table in section 5, for the tab worked out from every screen and view, and for what an area remembers.
- Area and tab names are plain labels, which Core may hold.

### 6.2 The header (`LineupAppUI`)

- **Row 1:** the club's name, the five pills, then the date note at the end. By this design's estimate from today's pictures, four area pills and Settings are a little over half the width of today's nine, so at the default window the row should be one line where today it is two; the pictures of 6.3 settle it. `TopRow` keeps its fallback for a narrow window: the club and the date on one line, the pills under them.
- **Row 2:** the chosen area's tabs. They are drawn larger than a screen's own switch: the display face at the size of today's screen title, the chosen one in ink with the marker-blue underline, the others muted. Each screen's large title goes. On Settings the row is the heading "Settings" alone.
- **What that does to the height.** Today two rows stay in place above every screen at the default window, the club and the date, then the pills. Row 1 on one line and row 2 are two rows again. On Squad, Training, League and Offers the title was inside the scrolling part and went out of sight; it is now gone from there. Match Selection drew no title once it had a plan, so there row 2 is a new row and the height is the same as today only because row 1 has lost a line.
- **A screen's own first row** keeps what shared the title's row: Squad's squads and Find; Fixtures' "Add fixture" and the league situation; the tactic menu and the switch on Elevens and Scouting; Mentoring's squad menu; Player Removal's filter. A screen that had only a title starts with its content.
- **A screen's own switch** stays `BoardTabs` at its present size: Team sheet and Starts; First XI and Second XI; Needs and Candidates; the squads on Players; Player Removal's filter. The Training screen's `BoardTabs` goes, since its three are now the area's tabs.
- `MorePill` goes. `PillLabel` keeps drawing the pills.
- Every measure and face comes from `Theme`.

### 6.3 What the owner sees first

The header is built first, with two screens moved under it (Match Selection, which has a switch of its own and no title to give up, and one without a switch), and its pictures are shown to the owner before the other screens are moved. If row 1 does not fit one line at the default window, what gives is his to choose then, from the pictures: a taller header, a smaller date note, or the tabs sharing row 1 with the pills. He found the plain look ugly once and judges by what the app shows; the difference between the area's tabs and a screen's switch is the part most likely to need a second try.

### 6.4 Checks

- The pictures of every screen change. Each screen's main picture and its smallest-window picture are looked at; the dark pictures are the same drawing, since the board is white in both.
- The scroll check is run: every screen's first row moves.
- The smallest window (760 points) is checked for the tabs row: the longest is Transfers' four with the count.
- `docs/notes/app.md`, "The top row and the More menu", is rewritten for the areas, and `docs/notes/history.md` gets the entry.

## 7. Settings

What was checked: each control against the lab's thirteen findings for the app (its Studies 31 to 43), the FM27 research, and the plan it gives on the captured squad's five fixtures at each end of its range.

| Control | Verdict | Why |
|---|---|---|
| Training intensity | reword (7.1), then measure (7.2) | FM27 has no Low, Medium or High; its figures are carried over from FM26; it moves the plan more than any other control |
| Condition floor | keep, say more (7.3) | 70% is measured (Study 39) and confirmed in play (Study 41) |
| Lineup stability | keep, show its figure (7.4) | no study tested it; at most 5% on a rating |
| Saving players | keep | no study bears on it: the lab plays one match at a time |
| Development | keep | the lab does not measure growth |
| Fixtures to plan | keep | not a matter of the game's engine |
| Training facilities | keep | its effect is still this tool's estimate, and the help text says so |
| Your club, FMRTE's settings file | keep | not a matter of the game's engine |

On the captured squad, against the standard settings, the number of the eleven starters that change in each of the five fixtures: Training intensity High 3, 2, 3, 3, 2 and Low 0, 1, 0, 1, 1; Lineup stability at 0: 1, 1, 1, 1, 2 and at 1: 0, 0, 0, 1, 2; Saving players at 0: 1, 1, 1, 1, 1 and at 2: 1, 1, 1, 1, 2; Development at 0: 1, 1, 0, 0, 0.

### 7.1 Training intensity, reworded

- **What is wrong.** The control says "Set this to the intensity you train at in the game." FM27 has no single intensity: its Training Intensity tab has five condition bands, each set to No pitch or gym work, Half, Normal or Double (`docs/Research/fm27-training-intensity-by-condition.md`). The engine's figures (recovery ×1.2, ×1.0, ×0.8) are the old app's, where Low meant light training and High meant double intensity; FM27's testers report the direction and no size, and the lab does not measure recovery between matches.
- **The name** stays "Training intensity": it is the name of the game's tab.
- **The choices** read "Half or less", "Normal" and "Double", the game's words. What is saved (`low`, `medium`, `high`) does not change, so no saved setting moves.
- **The explanation** becomes a sentence of the engine's, built from `trainingIntensityRecovery`: what to set it to, what it changes, and what the figures rest on. For example: "Set it to what your players in Good and Excellent condition train at, on the game's Training Intensity tab. The plan brings condition back a fifth faster between matches at Half or less and a fifth slower at Double, and does the same to the jadedness of a player whose own rate your imports have not yet measured. These figures are carried over from FM26; FM27's testers report the direction, not the size."
- **A call this design makes:** that the Good and Excellent bands are the ones to read. The engine has one figure for every condition, so one band's setting has to stand for all five; these two are this design's guess at where a player spends most days between matches, with no measurement behind it.

### 7.2 Recovery measured from the imports (a proposal, not built here)

A new entry goes in `docs/notes/proposed-changes-from-research.md`: measure how fast condition comes back from the owner's own imports, as jadedness already is (`JadednessRates`). Each import keeps every player's condition with its day and the matches since (`FitnessReading`). With a measured rate the setting would stop applying, as it already stops applying to a player's jadedness once his rates are measured, and it could then be removed. Whether the readings are enough to fit a rate that depends on condition is not checked; the entry says so.

### 7.3 Condition floor, saying what was measured

The explanation becomes a sentence of the engine's that adds two things:

- **The measurement.** Injured starters in 1,000 a match by condition at kick-off, from the source of `conditionFloor`: about 9 when fresh, 13 at 70 to 74%, 23 at 65 to 69% and 52 at 60 to 64% (FM27 measured, Study 39).
- **What a floor of his own does.** Today: "With the engine's floor, a player with Injury Proneness 15 or over is left out below 75%." It gains: a floor of his own is the floor for everyone, so those players lose the higher one. That was the call of the design of 3 December 2026 (`2026-12-03-fm27-injury-floor-role-share-and-emphasis-design.md`, section 8.5); the words only implied it.

### 7.4 Lineup stability, with its figure

- The slider gets the figure the others have: "Off" at 0, else the share in whole percent, as Development reads. Its ends read "Off" and "Full" in place of "Pure optimisation" and "Maximum stability", and it moves in steps of 0.05 as Development does. A saved value between steps is shown rounded and is not changed until the owner moves the slider.
- The explanation becomes a sentence of the engine's built from `stabilityRecentBonus`, `stabilityAnchorBonus` and `stabilityAnchorRun`: at Full a player who held the slot in his last start is rated 2% higher there, and 5% higher after holding it in each of his last starts of the run; a lower setting gives that share; Off picks the best eleven each time.

### 7.5 Where the words live

The new explanations are evidence and advice, so they are the engine's (`AdvisorText`, as `trainingFacilitiesHelp` is), each with a test that pins it. The figures a sentence prints come from `EngineParameters`; the injury counts of 7.3 are a measurement, not a tunable, and are written in the sentence as the parameter's source writes them.

## 8. Left to the builder

- The names of the new types, and how the header hands a screen its place under row 2.
- The tabs row's exact size and spacing, within `Theme`, subject to the owner's look at the pictures (6.3).
- The exact words of every sentence in section 7, keeping what each must say.
- Whether the tabs row wraps or shrinks at the smallest window.
- Which pictures are added or renamed.

## 9. The reviewer's reading (3 December 2026)

A fresh reviewer read this design against the code as a builder would. Its points are in the text above: what the fixed tabs row does to the height and what happens if row 1 does not fit (3, 6.2, 6.3); "Go to Players" (5); what the Transfers pill says to assistive technology (5); where an area's remembered tab is recorded (6.1); and that Training intensity also scales jadedness for a player without measured rates (7.1). It confirmed from the code that the intensity names are shown only in Settings, that 7.3 and 7.4 match what the engine does, and that no sentence names "More" or the short "Removal".

## 10. What the owner said of the header (3 December 2026)

He was shown the header on Match Selection, Rest and Settings at the default window, Match Selection in a narrow window and Contracts at the smallest, and chose it as drawn.

- **Row 1 fits one line at the default window:** the club's name, the five pills and the date. Match Selection's fixtures start at the height they did before.
- **The tabs are at the size of the old screen title** (28 points, the display face).
- **At the smallest window Transfers' four tabs take two lines,** "Offers" on the second; nothing is clipped. He was offered tabs one size down, which should fit one line there, and kept the larger.

## 11. Recorded for later

- **A Today board** on top of the areas: the next match and what needs doing, each line leading to its screen.
- **Long explanations** above a screen's content, to be folded away or shortened.
- **Recovery measured from the imports** (7.2), after which Training intensity can go.

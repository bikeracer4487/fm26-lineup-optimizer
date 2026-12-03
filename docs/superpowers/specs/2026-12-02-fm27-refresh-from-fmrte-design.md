# Refresh from FMRTE: design

Written 2 December 2026. Nothing here is built. Two throwaway tests of the approach ran the same day, the second after the owner had moved the game on a day and played a match; what they found is in section 7.

## 1. Intent

Each time the owner updates the optimizer, they copy five grids out of FMRTE by hand and paste each into the app: the first team, the U21s, the U18s, the league standings and the next opponent's main squad. They asked for a way that does not need the copy and paste.

FMRTE and Football Manager offer no export the app could read (searched on 2 December 2026: FMRTE's game plugin only reads and writes the game's memory for FMRTE, FMRTE has no command line, network port or file export of a grid, and the game's save files are undocumented). FMRTE's window can, though, be driven through macOS Accessibility: the tests in section 7 switched FMRTE's tabs and sections, chose each squad, pressed FMRTE's refresh, copied each grid and imported the copies, with FMRTE left in the background.

So the app gets one button, **Refresh from FMRTE**, that does the five copies itself and imports each through the importers it already has.

## 2. What the owner decided

- **The five things to fetch:** the three squads, the league standings and the upcoming opponent's main squad (2 December 2026).
- **The opponent's squad relies on its tab being open in FMRTE.** When it is not, the app says the opponent was not found and imports everything else.
- **Every part succeeds or fails on its own.** The owner is told of everything that could not be found or read, and everything else is still imported.
- **FMRTE's refresh button is pressed before every copy,** so that no copy is of stale data. The second test showed why: without the press, League One's tab still showed the table from before the owner's match (section 7).
- **A button only** (the owner's choice between approaches, section 5): no watching of the clipboard. The paste buttons stay as they are.
- **The build script signs the app with the owner's Apple Development certificate** (the one of the two on this Mac they chose), in place of ad hoc signing.
- **FMRTE's window is normally on screen** while the owner plays. When it was not readable during the test, the screen had probably gone to sleep (the owner, 2 December 2026).

## 3. Goals

- One press fetches and imports all five, in about 20 seconds, while the owner may use other apps.
- What came in and what did not is listed after the run, each failure in a plain sentence that says what to do.
- The owner's clipboard, and the tab and section FMRTE was showing, are as they were before the press.
- The Accessibility permission, granted once, survives each rebuild and install of the app.

## 4. Non-goals and anti-goals

Non-goals:

- **Watching the clipboard,** and guessing which squad a hand-made paste is.
- **Opening tabs in FMRTE.** The app uses tabs that are already open; it does not type in FMRTE's search box. (Untested; a later change could add it.)
- **Scouting searches.** The owner did not name them; they stay a paste.
- **Running by itself** on a timer or when the game's day changes. FMRTE's window does not show the game's date (checked on 2 December 2026), so the app cannot tell when a day has passed.
- **Reading the game's date.** A refresh is dated with "Today in the game", as a paste is.
- **Waking the screen, restoring a minimised window, or bringing FMRTE to the front** to make its window readable (section 6.2).

Anti-goals: what would make this a failure even if it ran:

- **A change to the game or the save.** The app only selects tabs, sections and squads, presses FMRTE's screen refresh, and copies. It never presses Save, never edits a field, and never sends FMRTE any keystroke but Command-A and Command-C to a grid that has focus.
- **One failure that loses the rest.** A missing tab or a refused paste must not stop the other parts.
- **A silent half-refresh.** Whatever did not come in is said, every time.
- **An import of stale or wrong rows,** for example the previous squad's rows still on the clipboard taken as the next squad's. A copy counts only when the clipboard changed after the keystrokes were sent, and only when its shape is that of the grid asked for.
- **The owner's clipboard lost** or FMRTE left on another tab.

## 5. Approaches

1. **A "Refresh from FMRTE" button only.** Chosen. The app chooses each tab and squad, so it always knows what each copy is. The paste buttons are the fallback.
2. **The button plus clipboard watching.** The app would also import FMRTE rows copied by hand, guessing the squad by matching names. Not chosen: it helps only when the button cannot run, brings back the guess, and has the app read everything the owner copies.

Ruled out before the choice:

- **Talking to FMRTE's game plugin.** It serves raw memory; where the players are in the game's memory is FMRTE's own knowledge, which would have to be rebuilt for each game patch.
- **Reading the save file.** Undocumented compressed binary of the whole game world, and only as fresh as the last save.
- **A separate helper program holding the permission.** macOS charges a helper's Accessibility use to the app that starts it, so the app needs the permission either way.

## 6. The design

### 6.1 What one press does

In this order, each step its own part with its own result:

| Part | FMRTE tab | Section of that tab | On that section | Then |
|---|---|---|---|---|
| First team | the tab named as the owner's club (`ownClub`) | Squads | the squad row named as the club ("Oxford City") | imported as the first team |
| U21s | the same tab | Squads | the row named club + " U21" | imported as the U21s |
| U18s | the same tab | Squads | the row named club + " U18" | imported as the U18s |
| League table | the league's tab (6.3) | Information | its standings grid | read as the league table |
| Opponent | the tab named as the next fixture's opponent (6.4) | Squads | the first squad row, the club's main squad | read onto that fixture as a squad paste is |

Names are compared after `PlayerID.normalise` (capitals and accents ignored): the tab against the club, the squad rows against the club, club + " U21" and club + " U18".

Before the copy in every part: select the tab, select the section if another is showing (the section showing is the side rail's `AXRadioButton` holding a `PART_SelectedPipe`; setting `AXSelected` on another switches to it), select the squad row (squads only), press FMRTE's refresh button and let it settle, give a cell of the grid focus, send Command-A then Command-C to FMRTE's process, and wait for the clipboard to change.

**Copies first, imports after.** The run makes all its copies, then applies them together on the main actor, so that a run of 20 seconds cannot interleave with what the owner does in the app. The text goes through the same code as a paste of that kind:

- **squads:** `Importer.importPlayers` and what `importSquad` does after it: book, fitness, familiarity, personality, marks and contracts;
- **the league table:** `LeagueTableImporter.read` and what `pasteLeagueTable` does after it;
- **the opponent:** `pasteOpponentSquad(into:)` on the fixture's draft (`fixtureDraft(for:)`), then `save(_:)`. As with a paste, the fixture's importance becomes the one suggested with the new strength (the owner's rule of 25 November 2026).

The paste functions read the clipboard themselves today. The builder splits each into a part that reads and a part that takes text, so the refresh and the paste share the second.

**Planning:** the app plans once after the squads and the league table are applied, then applies the opponent, so the opponent's suggested importance is worked out on fresh advice. My call: three squads would otherwise plan three times.

**While it runs,** the Refresh button and the paste buttons are disabled.

### 6.2 What stops the whole run, and what stops one part

Some failures stop everything, each in one sentence, because no part could run without the thing that is missing:

- FMRTE is not running.
- The app has no Accessibility permission. The sentence says where to grant it (System Settings › Privacy & Security › Accessibility), and a button opens that pane. On the first press the app asks macOS to show its own prompt.
- **FMRTE's window cannot be read:** Accessibility shows FMRTE's menu bar and no window. This happened in the first test when the screen went to sleep; a minimised window or one on another desktop is likely the same. The sentence asks the owner to show FMRTE's window and refresh again. The app does not wake the screen or move the window itself (my call, from the owner's answer that FMRTE is normally on screen).
- FMRTE has no game loaded: no tabs are open.
- FMRTE's window has none of the controls the app looks for (`MainTabStrip`, `btnRefresh`): FMRTE has probably changed. The sentence says to use the paste buttons.
- FMRTE's settings file cannot be read: every importer needs it. This uses the same sentence as a paste.
- **The app does not know the owner's club yet** (no squad has been imported): the sentence says to import a squad by pasting first, as the app says elsewhere ("The club is not known yet. Import a squad first.").

Everything else fails one part only, with a sentence naming what was not found and what was not fetched. Examples of the shape:

- "No FMRTE tab for Oxford City is open, so none of the three squads was fetched. Open the club in FMRTE and refresh again." (One line for the three squad parts, since they share the tab.)
- "FMRTE shows no Oxford City U18 squad; the U18s were not fetched."
- "No FMRTE tab for Wycombe is open, so their squad was not fetched for the match on Sat 21 Nov."
- "There is no fixture to come, so no opponent was fetched."
- "The match against Wycombe is open for editing, so their squad was not fetched. Close it and refresh again." (My call: a draft the owner is editing is not changed under them.)
- "FMRTE did not copy the U21s' rows; they were not fetched." (The clipboard did not change after the keystrokes.)
- "What was copied for the U21s was not FMRTE's squad rows; they were not fetched." (The clipboard changed, but not to the grid's shape, for example because the owner copied something during the run.)
- A copy that the importer refuses: the importer's own sentence, after the part's name ("U21s: …").

A part that fails changes nothing: the squad, table or fixture held stays as it was, as after a refused paste.

### 6.3 Finding the league's tab

The app does not know the league's name. Settings gains **League's tab in FMRTE**, empty at first. With it empty, the run looks for the league among the open tabs that are competitions: a competition's tab has a "Stages / Fixtures" section in its side rail, which a club's tab has not (seen on League One's tab, section 7). It selects each in turn and keeps the first whose standings grid (its column headings include "Team" and "Points") copies to a table that includes the owner's club. It then saves that tab's name in the setting and says so ("Found the league as Sky Bet League One in FMRTE; it is kept in Settings."). The search happens only when the setting is empty or names a tab that is no longer open. The owner can correct the name in Settings.

This is my call. The other way, asking for the name before the first refresh, is a step the owner would not otherwise need.

### 6.4 The opponent

The next fixture is the earliest planned fixture: neither confirmed nor missed, the one Match Selection opens on (`MatchPresentation.initialFixture`). Its tab is the open FMRTE tab whose name matches the fixture's opponent, compared after `PlayerID.normalise`. FMRTE often has two tabs of one club open: on 2 December 2026 six clubs had two each, the next opponent among them. Both show the same club, so the first is used. No match is the part's failure (6.2).

A confirmed fixture is never changed. The paste refuses those too.

### 6.5 Leaving things as they were

- **The clipboard:** before the run, all of the clipboard's items are kept, every type, not only text, with the clipboard's change count. After the run they are put back, whether the run succeeded, failed or was stopped. If something other than the run wrote to the clipboard in the meantime (the owner copied something), the owner's copy is left in place instead.
- **FMRTE:** the tab it was showing before the run is selected again at the end, and on each tab the run used, the section that tab showed before. Which squad row the club's tab showed is not put back (my call; minor).
- **The other apps:** FMRTE is never brought to the front. Keystrokes go to FMRTE's process alone, so the owner may type elsewhere during a run. While it runs, the app says not to click in FMRTE or copy anything: a click in FMRTE could move the focus the keystrokes rely on, and a copy would land between the run's.

### 6.6 On screen

The button is on the Squad screen, above the three squad cards, with one line saying what it fetches. The line names the opponent when there is one: "Fetches the three squads, the league table and Wycombe's squad from the tabs open in FMRTE." While a run is going, the button is disabled and the line gives the part being fetched: "Fetching the U21s from FMRTE (2 of 5). Don't click in FMRTE or copy anything until it's done." Afterwards a note takes the place of the last import's note: one line for each part, those that came in first, then those that did not. Each squad's own warnings (players out on loan, matches with no confirmed lineup) follow, as a paste's note shows them now.

```
 ┌──────────────────────┐  Fetches the three squads, the league table and
 │ Refresh from FMRTE   │  Wycombe's squad from the tabs open in FMRTE.
 └──────────────────────┘
 [First team card] [U21s card] [U18s card]      ┌ Refreshed from FMRTE, dated Fri 14 Nov ┐
                                                 │ First team: 38 players, 12 out on loan  │
                                                 │ U21s: 18 players                        │
                                                 │ League table: 24 teams                  │
                                                 │ Not fetched                             │
                                                 │ U18s: FMRTE shows no Oxford City U18…   │
                                                 │ Wycombe: no FMRTE tab for Wycombe is…   │
                                                 │ Dismiss                                 │
                                                 └─────────────────────────────────────────┘
```

The look (placement, the note's colours, the order of lines) follows the board in `specs/2026-11-13-fm27-app-visual-direction.md`. It is the owner's to change when they see the pictures.

The paste instructions under the cards stay, since the paste buttons stay.

### 6.7 Where the code goes

- **Core** (`LineupAppCore`) runs the refresh: which parts, in what order, matching tab and squad names, the sentences, and applying each copy through the shared import code. It talks to FMRTE through a small interface in `AppEnvironment` (for example: say whether the window can be read, list the open tabs, select a tab, list and select a section, list the squad rows, select one, press refresh, copy the grid, read and restore the clipboard, say which tab and section are showing). Tests drive it with a fake FMRTE: tabs missing, squads missing, a copy that never arrives, a copy of the wrong shape, a refused copy, the clipboard changed by the owner, the league found by searching.
- **The live interface** sits beside `LiveEnvironment` in `LineupAppUI`, where the app already meets the outside world: Accessibility calls and keystrokes, using what section 7 found. It runs off the main actor; Accessibility calls block.
- **The sentences** live in Core, beside the paste's sentences ("The clipboard is empty. Copy the rows in FMRTE first."), which they follow. This is my call against CLAUDE.md's "sentences are the engine's": these sentences are about FMRTE's window, which the engine knows nothing of, and the paste's sentences set the precedent. The plan should name it.
- **Tests, pictures and the sample-data run** never touch the real FMRTE or the clipboard (CLAUDE.md). The sample environment has a fake FMRTE, so the pictures can show a run in progress, a report with failures, and no permission.

### 6.8 Signing

`tools/build_app.sh` signs with the owner's Apple Development certificate instead of ad hoc (`--sign -`). macOS's Accessibility permission is keyed to an app's signature. An ad hoc signature changes with every build, so the permission would have to be granted again after every install; a certificate signature keeps it.

The repository is public. The certificate's name carries the owner's name and team ID, so it is not written into the script. My call: the script takes the identity from an environment variable (`LINEUP_SIGNING_IDENTITY`) or from a file kept out of git (`tools/signing-identity`, ignored by `.gitignore`), and with neither it signs ad hoc as now and says the Accessibility permission will need granting again. The check after signing (`codesign --verify --deep --strict`) stays. CLAUDE.md's "It is signed for this Mac only" is reworded to match.

After the first install signed this way, the owner grants the permission once.

## 7. What the tests found (2 December 2026)

Throwaway programs in the session's scratch folder, run from the terminal, which has the Accessibility permission. Nothing was changed in the game or in FMRTE beyond which tab and section it showed, and the refresh presses.

The first test, in the morning:

- FMRTE (built with Avalonia) exposes its whole window through Accessibility, about 1,300 elements. Its controls carry their names as `AXIdentifier`: `MainTabStrip` (the open tabs), `btnRefresh` (tooltip "Reload current FMRTE Screen data"), `dataGrid` (a club's player grid), `MainSearchBox`, `ClubSubTabs`.
- **Tabs** are `AXRow` elements titled `Fmrte.Mvvm.ViewModels.MainTabItemViewModel` inside `MainTabStrip`. The tab's name is the value of the static text inside it, and its `AXSelected` says which is showing. Setting `AXSelected` to true switches the tab. `AXPress` on the row reports success and does nothing.
- **A club's squads** are `AXRow`s titled with the squad's name ("Oxford City", "Oxford City U21", "Oxford City U18", "Oxford City Youth Candidates") in a list beside `dataGrid`; setting `AXSelected` chooses one.
- **Copying:** set `AXFocused` on an `AXCell` of the grid, then post Command-A and Command-C as key events to FMRTE's process (`CGEvent.postToPid`). Every row came, not only the rows on screen. The first team gave 38 rows, the U21s 18 and the U18s 14, each of 107 tab-separated fields with CRLF line ends (FMRTE's team grid). About 2.4 seconds a squad, including a 1.5-second wait after selecting. FMRTE stayed in the background throughout.
- **The standings** on League One's tab (its Information section) copied the same way: 24 rows of 9 quoted fields, as the app's league-table capture.
- **The engine read the copies:** `lineup-cli select` with FMRTE's settings file imported both squads as `TeamPlayersColumns`, found the 12 players out on loan and picked a lineup.
- **Buttons:** FMRTE's buttons list no actions, but `AXPress` works on them (it folded and unfolded the side rail).
- FMRTE's window shows no in-game date.
- **The window dropped out of reach** midway: Accessibility showed only FMRTE's menu bar, and the window server listed FMRTE's windows as off screen. The owner thinks the screen had gone to sleep. When it was back on, the window was readable again.

The second test, in the afternoon, after the owner had continued a day in the game and played a match:

- **FMRTE's refresh is real, and needed.** League One's tab, selected but not refreshed, still copied the table from before the match: Oxford City on 17 games and 32 points. After `AXPress` on `btnRefresh` and a 6-second wait, it copied 18 games and 35 points, with every club's row moved on. The grid's cells were not rebuilt, so nothing in the window marks the refresh as done.
- **The club's tab was already fresh** (the owner had been using FMRTE): a copy before the refresh and one after were the same, and against the morning's copy condition and jadedness had changed for 34 of the 38 players. So the club's tab could not show the press working, but the league's did.
- **Sections:** the side rail's sections are `AXRadioButton`s titled with the section's name ("Information", "Squads", "Finances" and so on on a club's tab; "Information", "Prize Money", "Rules", "Stages / Fixtures" on a competition's). The one showing holds a child with the identifier `PART_SelectedPipe`. Setting `AXSelected` on another switches to it; `AXPress` reports success and does nothing, as on the tabs. Switching the club's tab to Information and back to Squads worked, and the U21s copied after it.
- **Duplicate tabs:** 33 tabs were open, with two each of Bolton, Shrewsbury, Salford, Wycombe, QPR and Stockport.

## 8. Left to the builder

- **The waits:** after selecting a tab, section or squad, and after pressing refresh. The tests used 1.5 seconds after selecting and 6 seconds after a refresh, and found no sign that marks a refresh as done. Prefer waiting for a condition where there is one (the grid present, the clipboard changed), with a time limit that turns into the part's failure. If the refresh's wait makes a run much longer than 20 seconds, say so in the plan.
- **How the interface to FMRTE is cut,** the names of the new types, and how the run reports progress to the screen.
- **How each paste function is split** into reading the clipboard and taking text.
- **The shape check** of a copy before it is taken: the field count of FMRTE's team grid and of the standings grid, read from FMRTE's settings file as the importers do.

## 9. How it is checked

- Core's tests over the fake FMRTE: each part alone failing while the others import; each stopping failure; the clipboard and the tab and section put back on every path, a thrown error among them; the owner's own copy during a run left in place; the league search saving the setting; a confirmed fixture left alone; a fixture open for editing left alone; no fixture to come.
- The pictures of the Squad screen: before a run, during one, after one with failures, and with no permission, light and dark; the scroll check.
- **On the owner's Mac, with the game running:**
  1. With the build installed and the permission granted, press Refresh. All five parts come in, the clipboard is unchanged, and FMRTE shows the tab and section it showed before.
  2. Close the opponent's tab in FMRTE and press again: the opponent's line says not found, and the other four come in.
  3. **That the refresh is real in the app:** after continuing a day in the game without touching FMRTE, press Refresh. The league table and the players' condition change as the game shows them.
  4. Rebuild and install again: the permission is still granted.

## 10. Notes to update when built

CLAUDE.md (the build script's signing line, and this design in the list), `docs/notes/app.md` (the Squad screen and the pictures checked), `docs/notes/history.md` (what was asked, what it showed on the real squad), and `LineupApp/Sources/LineupAppCore`'s sample environment.

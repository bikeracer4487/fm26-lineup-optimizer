# FM27 Lineup Optimizer: fetch the next five or ten opponents

Date: 4 December 2026
Status: approved by the owner on 4 December 2026. A small change; a plan follows.

It builds on `2026-12-02-fm27-refresh-from-fmrte-design.md`, whose run, window checks, clipboard and tab handling it reuses unchanged.

## Intent

The owner buys young, lower-rated players with potential and trains them, so his side gains a good deal of strength on its opponents as the season goes on. An opponent's strength read weeks ago, or carried from an earlier meeting, undersells his side, and the suggested importance of a fixture rests on that strength. He wants two buttons on the Squad screen that fetch the squads of the next five, or the next ten, opponents at once, so the importance of each coming match can be set properly.

## Goals

1. Two buttons beside Refresh from FMRTE on the Squad screen: "Fetch next 5 opponents" and "Fetch next 10 opponents".
2. Each reads the squad of every opponent among the next five or ten fixtures onto its fixture, as a paste into the fixture's editor and "Save changes" would: the strength measured, the reading kept.
3. A fixture whose importance was the one suggested moves to the new suggestion.

## Non-goals

- Opening tabs in FMRTE. The owner opens each opponent's tab himself first (his choice of 4 December 2026, over a spike of typing into FMRTE's search box).
- Refreshing his own three squads or the league table. Each opponent is measured against his squads as last imported.
- Changing Refresh from FMRTE. It still fetches the next fixture's opponent with the squads and the table.

## Anti-goals

- A priority he set by hand overwritten.
- A second snapshot of his squads for the date, or the "already has a refresh" question, from fetching opponents.
- The clipboard or FMRTE's shown tab left changed.

## Approaches considered

- **The app opens each opponent's tab through FMRTE's search box** (a spike against the real FMRTE first). Saves opening up to ten tabs by hand, but untested and riskier. Not chosen by the owner.
- **Tabs the owner opens** (chosen). Built on the opponent part that already works; a club with no open tab is listed as not fetched.
- One button with a five-or-ten choice, or a setting on Refresh: set aside, since the owner asked for two buttons.

## The design

- **Which fixtures.** The next five or ten fixtures on or after today in the game with no confirmed record, in date order, every competition. A club met twice among them is copied once and read onto each of its fixtures. A fixture open in the editor is skipped with Refresh's sentence for it.
- **The run.** As Refresh's opponent part, once per club: the club's tab found among FMRTE's open tabs by `PlayerID.normalise`, selected, its Squads section selected, FMRTE's refresh pressed, the first squad row selected, the grid copied. Every stop before touching FMRTE (club not known, FMRTE's settings file, FMRTE not running, the permission, the keyboard layout, no game loaded) and the clipboard and tab put back on every way out are Refresh's. A copy the same as an earlier club's is refused, as Refresh refuses a squad copied twice.
- **Applying.** Each copy is read onto its fixtures as Refresh reads the opponent today, with the same checks when applied (the fixture gone, confirmed, given another opponent, or open in the editor is left alone, with its sentence). No squad import, no snapshot, no replan from the squads.
- **Importance.** Before the new reading, the fixture's importance is compared with the suggestion for it as it stands; when equal, the fixture takes the suggestion with the new strength, otherwise it keeps its importance and Fixtures shows the new suggestion beside it, as now. (The builder's call how "as it stands" is worked out; the rule is the owner's.)
- **While it runs.** The line beside the buttons names the club being fetched and its place: "Fetching Wycombe's squad from FMRTE (3 of 10). Don't click in FMRTE, copy anything or switch to Football Manager until it's done." Refresh, both new buttons and every paste button are disabled, as during a refresh.
- **The report.** Refresh's note: a heading ("Opponents fetched from FMRTE, dated Fri 13 Nov", or "Not fetched" when nothing came in), a line for each opponent read ("Wycombe: their squad read for Sat 21 Feb"), then "Not fetched" with a sentence for each that was not ("No FMRTE tab for Wycombe is open, so their squad was not fetched for the match on Sat 21 Feb."). With fewer fixtures to come than the button's number, it fetches those there are; with none, it says there is no fixture to come.
- **Sentences** are Core's (`RefreshText`), as Refresh's are: they are about FMRTE's window.

## Checks

Core's tests over the scripted FMRTE (each club alone failing while the others are read; a club met twice; a hand-set importance kept and a suggested one moved; a fixture open in the editor; the stops; the clipboard and tab put back); the sample window's scripted FMRTE given opponents' tabs; the Squad screen's pictures looked at, light and dark, narrow; the scroll check; a dry run against the real FMRTE, timing each club, before the install. Notes and history updated.

## Left to the builder

The buttons' placement and wording within the Theme; whether the dry run takes a "--opponents N" option; how the fetcher's opponent part is generalised to a list.

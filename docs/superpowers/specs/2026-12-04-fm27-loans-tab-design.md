# FM27 Lineup Optimizer: a Loans tab

Date: 4 December 2026
Status: approved by the owner on 4 December 2026, with the calls marked "my call" and his choice on home-grown status (6.6). A project: a plan follows.

Research behind it: `docs/Research/fm27-league-level-minutes-and-development.md` (L1) and `docs/Research/fm27-loan-playing-time.md` (L2); the proposals they raised are P32 to P35 in `docs/notes/proposed-changes-from-research.md`.

## 1. Intent

The owner's club (Oxford City, League One in the 2029/30 save) has training facilities and coaching rated best in the world. He wants a Loans tab under Transfers that finds the young players of his own who need regular first-team football they are not getting at the club, and who would grow more by playing it on loan than by staying, training with his staff and playing only U21 and U18 matches. For each one it should say how much playing time a loan must give before it beats staying. He loans for two reasons, both in scope: to develop a player who is likely to play for his first team, and to raise the value of one he will sell.

What makes it hard is that staying is not worthless: the best facilities, and for a player of 18 or under a credit of match experience the game gives whether he plays or not. And a loan offer only promises a playing-time status, which the loan club's manager may not keep.

## 2. What was learned on 4 December 2026

- **Growth reads a month's match points in bands** (L1, carried over from the FM24 code; not re-measured in FM27). The step that matters is at about 125 points a month; above about 150 more points add almost nothing. A full senior match is worth about 36 to 50 points to a young player from the National League to the Championship, a youth match or friendly about 25. League level enters only through the points a match gives, and is capped: for a player not yet established at a senior level, a League Two match is worth about 40 and a Championship match about 50.
- **The youth floor.** To about 18, a player is credited a minimum band each month whether or not he plays: band 4 (100 to 124) at Professionalism 15 or more, band 3 (80 to 99) at 6 to 14, otherwise band 3 at 17 or under and band 2 at 18. Matches help him only above it.
- **The established level.** A player's "played level" is the highest league level at which he made 11 or more league appearances in a season; a later season at a lower level pulls it down. A league below it gives about half the points a match. A loan ladder goes level or upward.
- **Staying at this club, measured in the owner's save** (2029/30, fifteen players): U21-based players aged 17 to 22 played a median of 6.3 competitive full games a season (1.9 to 10.6), with 1.5 to 5 full games' worth of friendlies; U18-based players far more (one 26.5). The first-team bench takes their games: several sat unused 13 to 18 times. FMRTE's paste never holds youth games.
- **A promised status is not a measurement** (L2). No version measures the games a status delivers; Sports Interactive defines a Regular Starter as featuring "in the majority of matches in the starting eleven". Loan clubs often break the promise. FM27 lets the owner raise a broken promise with the loan manager. A loanee's starts and appearances at the loan club are in the FMRTE paste (`StatsContainer.OverallClub.*`).
- **Home-grown status** (L1, from FM26 rules, to check in FM27): a loan abroad before he qualifies breaks his progress towards both statuses; a loan in England keeps "Home Grown in Nation" and breaks "Home Grown at Club".

## 3. Goals

1. A **Loans** tab in the Transfers area.
2. For each player of the club's own who is a candidate (section 6.1), the engine says whether a loan beats staying, and if it does: the **minimum** and the **optimal** tier of league, named with example leagues; the **lowest status to accept** (Regular Starter or better) and the **starts a month** a loan must give at each of the two tiers; whether the loan must be **in England** or may be **abroad**, and why; and the working behind it.
3. For each player already out on loan: his starts at the loan club this season against what the bar needed by now, with a plain line when he is behind (talk to the loan manager, or recall him).
4. Players checked and found better staying are listed briefly with the reason, so the owner sees none was missed.
5. Player Removal's "Loan for matches" verdict comes from the same rule, so the app never gives two answers (section 9).

## 4. Non-goals

- Finding a loan club. The tab names tiers and leagues; the owner looks for offers in the game.
- Measuring or fixing the reach estimate's assumption that a young player plays (P34); it is used as it is.
- Changing the planner's favour to young players in lesser fixtures (part of P33); left for a later decision.
- Fetching more columns from FMRTE. If FMRTE turns out to show youth appearances, a home-grown flag or competition reputation, Refresh can fetch them later; nothing here waits on it.
- Running the FM27 test of the match-points model (P35). The tab labels its thresholds as carried over from FM24 until it is run.

## 5. Anti-goals

- A loan recommended where staying is as good: a thin loan for a player of 18 or under, or a loan below his established level.
- A future first-eleven player sent abroad before he is home-grown.
- A figure shown as measured that is not. Every threshold carries its evidence label (carried over from FM24, measured in the owner's save, derived, this tool's estimate).
- Player Removal and Loans disagreeing about the same player.
- A league placed on a guessed reputation. A league the research could not place is left out of the list, not guessed.

## 6. The rule

All of it is in the engine (`LineupEngine`), as a new advisor beside the others, handed the data; every number lives in `EngineParameters` or a resource with an evidence label and a source, every sentence in `AdvisorText`. The app shows what the engine returns.

### 6.1 Who is considered

Every player of the club's own (not on loan at the club), in any of the three squads, sorted into one of these, the first that applies:

1. **Out on loan** (`loanedTo` set): the loan check (6.7).
2. **Not considered**, with the reason as a short line: 24 or over ("At 24 a loan adds little growth; loan him for fitness, value or squad space, not development"); on a youth contract (cannot be loaned out); first choice at a slot of the primary tactic; needed as cover by the rule Player Removal uses today (`RemovalNeed`); getting his matches here (`Development.matchesHere` says enough).
3. **Candidate**: everyone else. Each candidate is either **Loan him out** (6.2 to 6.6 find a tier where a loan beats staying) or **Better staying** (none does), with the reason.

A player with 12 or fewer months left (or unknown) who would be loaned carries the line Player Removal gives today: renew his contract first. (My call: kept from `loanForMatchesMonthsAbove`, since a loan into a contract's last months is the same problem it was.)

**The two purposes use one test** (my call, from L1 and the earlier research `fm27-selling-and-loans.md`: playing time barely moves a fee by itself; value follows ability). A loan to raise a player's value is worth it only where it grows him more than staying, as a development loan is. The row says which purpose it serves: "to develop him" when he is worth developing (`Removal.isWorthDeveloping`), "to raise his value" when not.

### 6.2 Staying: match points a month if he stays

- **On the youth path** (18 or under; the late-developer extension by player id that L1 reports is not read, since FM27's ids are not known to follow it; my call): his floor band by Professionalism, as in section 2. Staying is that band.
- **19 and over:** his competitive full games a season at the club, youth and first team together (6.3 by default, the measured median, which already includes first-team games, labelled "measured in your save, 2029/30"; or the owner's figure for him, 7.3) × the points of a youth full game (25, carried over: L1's measured 23 to 29) ÷ the months of a season (10, my call: August to May). Staying is the band of that total. (My call: first-team games are not costed apart at their higher points; staying stays far below 125 either way, and the line says "about".)

### 6.3 The leagues and their tiers

A resource file (`loan_leagues.json` beside the other resources) lists each league the research placed: name, nation, competition reputation on the 0 to 200 scale, the source and its label (FM26 database, or FM27 /99 × 2 marked as this project's conversion), and its league games a season and months of a season (the league's published format, each with its source; my call, needed by 6.5). Level is reputation ÷ 10 rounded down. Tiers are bands of level, as L1 sets them, held in `EngineParameters`: Tier 1 at 17 and above, 2 at 15 to 16, 3 at 13 to 14, 4 at 11 to 12, 5 at 9 to 10, 6 at 7 to 8, 7 at 6 and below. England's pyramid is in it from the Premier League to the National League (North and South are not, as the research has no reputation for them). **Tier 7 has no league placed** and is named by description, "below the National League (National League North or South, or the like abroad)", never by a guessed league. It can still be costed for a player established in youth football only: at levels this low F sits at its floor of 1.0 whatever the exact level, so a full match gives floor(1.0 × 2.0 × 18) = 36 points. For a player with an established senior level it is never offered (it would be below him). (My call.) The club's own league is found in the file by FMRTE's league tab name in Settings (`fmrteLeagueTab`); a name not in the file is a stated problem, not a guess.

### 6.4 Points a full match at a tier, and the starts a month to beat staying

For a league of level L and a player whose established level is P (0 for youth only):

- r = L ÷ P (2.0 when P is 0), with the new-level bonus when L ≥ P, then held between 1.0 and 2.0 (L1's formula). A league with L < P is **not offered** (5, anti-goals), whatever r gives. The bonus is 1.5 − 0.5 × appearances at that level ÷ 60, and the app does not know the count, so (my call, labelled this tool's estimate): above his established level he has none there (×1.5); at his established level he is taken to have one season of that league's games (×1.12 for a 46-game league).
- F = (floor(typical CA on the pitch ÷ 10) + L + floor(typical opponent reputation ÷ 500)) ÷ 40 + 0.5, at least 1.0. The typical CA on the pitch is the middle of the tier's starter CA range (L1's table); the typical opponent reputation is L1's for the English divisions and, abroad, the tier's English one (my call; labelled this tool's estimate).
- Points a full match = floor(F × r × 18) (a drawn full match, 18 steps).
- **Starts a month needed** = the fewest whole starts whose points reach the first band above staying and at least 125. When that is more than the status can give (6.5), the tier does not beat staying.

### 6.5 The status to accept

The status is always **Regular Starter or better, with a recall clause**; Squad Player and below are never enough, by definition ("some game time"). What a Regular Starter is expected to get depends on the league: **0.8 of its league matches**, spread over its months (my call, labelled this tool's estimate: Sports Interactive's "the majority of matches in the starting eleven", set at 0.8 by the owner's loanees on full-season loans in 2029/30, who started 22 to 46 games; L2 found no measurement). A 46-game English league over 10 months gives about 3.7 starts a month; a 34-game league over 10 months about 2.7. A tier is offered only where expected starts × points a full match reach the needed total (6.4). The row shows both: "needs 4 starts a month; a regular starter there gets about 3.7".

### 6.6 Which tiers, and England or abroad

- **Where he would start.** L1's CA → tier table, in `EngineParameters`, gives for his current ability a **comfortable** tier (where he is likely a regular starter) and a **stretch** tier, one stronger (where he might start). (My call, following L1's own worked example, where a CA 115 player gets optimal Tier 5 and minimum Tier 6.)
  - The **optimal tier** is his comfortable tier, if it passes 6.4 and 6.5 and is not below his established level.
  - The **minimum tier** is one tier weaker than the optimal, if it passes the same tests (for a player with an established senior level it is never below that level, so minimum and optimal can be the same tier).
  - The **stretch tier** is shown as a line, not a recommendation: "A stretch: Tier 4, if a club there will start him."
  - If the comfortable tier fails and the minimum passes, the minimum is named alone. When neither passes, he is **Better staying**, with the reason the first failing test gives ("At 18 and Professionalism 16 he is credited 100 to 124 points a month here; no league where he would start gives more than that as a regular starter").
- **England or abroad** (the owner's choice of 4 December 2026). He is **for England only** when his reach could pass the first choice at a slot he can play (`ReachLevel.couldPassFirst` from `Development.outlooks`) and he is not yet home-grown at the club; otherwise abroad is allowed. A loan in England keeps his progress towards Home Grown in Nation; any loan, in England too, breaks his progress towards Home Grown at Club (FM26 rules as L1 reports them, to check in FM27). So his row also carries a warning: "Any loan, in England too, sets back his progress towards home-grown at your club." The loan is still recommended where it beats staying. Home-grown at the club is worked out from FMRTE's `JoinedClubDate` and his age: three seasons at the club before his 21st birthday. The age at joining is taken from today's age and the years since, so it can be a year out, and the line says "about". The app cannot see years at earlier English clubs, so it never claims he is home-grown in nation. The row says which way it called him: "Projected to pass your first choice at left back, and not yet home-grown at your club: England only." Abroad, the tiers list the research's leagues abroad as well as England's.

### 6.7 Out on loan: the check

For a player with `loanedTo` set: his starts at the loan club this season from the paste, and the bar: the starts a month his loan club's league needs (by the owner's choice of that league, 7.3; if not chosen, a 46-game English league's) × the season's months since the loan began. **When the loan began** (my call): the app records, in `loans.json`, the day an import first shows him on loan at that club, from the build onwards (`SnapshotArchive` stays write-only). For a loan already running at the first import after the build, the start is taken as 1 August, the season's first month (6.2), and the line says so. Months before 1 August, or before the first import showing the loan, are not counted. Three lines: on course; behind ("By now he needed about 12 starts at Bradford and has 7. Raise his playing time with their manager, or recall him if the loan allows it."); or not enough to say (under a month of the season). A loan's stats reset at the season's turn as FMRTE's do; the check reads only this season.

## 7. The tab

### 7.1 Place

Transfers' tabs become Scouting, Player Removal, **Loans**, Contracts, Offers (by order of use: after deciding who goes, how). `Screen.loans` and `AreaTab.loans` are added the way the other screens are; a sentence that names the screen names the tab.

### 7.2 Layout

Four sections, each a plain stack in a scroll view (no lazy stacks; the scroll check passes), headings in the screen's style:

```
Loans
──────────────────────────────────────────────────────────────────────
Loan him out (3)
  A. Striker       19 · ST · CA 104
  Loan him out to raise his value: abroad allowed (projected cover at best)
  Optimal  Tier 6 · League Two, National League, Championnat National …
           Regular Starter or better, recall clause
           needs 4 starts a month; a regular starter there gets about 3.7
  Minimum  Tier 7 · below the National League (National League North or
           South, or the like abroad)
  A stretch: Tier 5, if a club there will start him.
  Staying here: about 6 full games a season, about 15 points a month.
  On loan at Tier 6 as a regular starter: about 148 a month.
  Full games this season [ 5.6 ]   Established at [ Youth only ▾ ]
  Thresholds carried over from FM24; not yet measured in FM27.

Out on loan (8)
  B. Defender      18 · at Barnet       25 starts · on course
  …

Better staying (6)
  C. Wing-back     18 · Professionalism 18: credited 100 to 124 a month
                   here; no loan where he would start gives more.
  …

Not considered (21)
  First choice at a slot (11) · Needed as cover (4) · Youth contract (4) · 24 or over (2)
```

(Names are placeholders: no player of the owner's save goes in this repository. The picture run uses the captured squad.)

### 7.3 What the owner can set, per player

- **Full games this season** (19 and over only, where it changes the result): his competitive full games at the club, youth and first team, blank meaning the measured default. Shown on his row.
- **Established at**: a menu of the English leagues and the leagues placed abroad, plus "Youth only" (the default). For a player who has spent a season of 11 or more league games somewhere the app cannot see (a past loan). The app also sets it itself to the club's league when his appearances for the club this season (FMRTE's `StatsContainer.OverallClub.Appearances`) reach 11, and never lowers it on its own. (My call: that column counts cup games too, so it can set the level a few games early; the paste has no league-only column. If the club's league is not known, 9, it is not set.)
- **For a player out on loan: the loan club's league** (the same menu), to set his bar.

With the day each loan was first seen (6.7), kept in a new store file, `loans.json`, versioned like the others, with the usual notice and fresh start if unreadable. Keyed by player id; an entry for a player no longer in any squad is kept and ignored.

### 7.4 Words and look

Every sentence is the engine's (`AdvisorText`), shown as written. Every colour, face and measure from `Theme`; no new colours (the verdict lines use the advice colours the other advisor screens use). Nothing the owner reads is a code: tiers are "Tier 6" with leagues named, never a level number alone; slots are positions in words.

## 8. Evidence labels

| Figure | Label |
|---|---|
| The bands, 125 and 150, the formula for F and r, the 11-appearance rule, the youth floor's bands | carried over from FM24 (L1, E2 and E5) |
| Points of a youth full game, 25 | carried over from FM24 (L1, E1: 23 to 29 measured) |
| Youth games a season, 6.3 | measured in the owner's save, 2029/30 |
| League reputations | FM26 database, or FM27 /99 × 2 (this project's conversion), each with its source |
| Tier bands; the CA → tier table; starter CA ranges; typical opponent reputation | derived (L1's reasoning; no test) |
| A Regular Starter starts 0.8 of league matches; months of a season 10; the new-level bonus at his established level taken as one season's games | this tool's estimate (0.8 informed by the owner's loanees, 2029/30) |
| League games a season and months, per league | the league's published format, with its source |
| Home-grown after three seasons before 21 | carried over from FM26 (L1, E14), to check in FM27 |

The tab's foot says once that the match-points model is decoded from FM24 and not yet measured in FM27, and names the test that would settle it (P35).

## 9. Player Removal's "Loan for matches"

Today Player Removal gives `.loanForMatches` at 18 to 23 to a player worth developing who is not getting his matches, not needed as cover, not on a youth contract and with more than 12 months left (`Removal.youngAction`). With this design (my call, recommended to the owner on 4 December 2026 and to confirm on review): **the verdict comes from the Loans advisor.** A player the Loans tab says to loan out is "Loan for matches" in Player Removal, with a line "See Loans for where and on what terms"; one the Loans tab finds better staying is kept to develop, with a new keep reason, "Staying is better: see Loans". The age rule (`loanForMatchesFromAge`, 18) gives way to the youth-floor test. A player not worth developing is still never loaned for development by Player Removal, but the Loans tab may advise loaning him out to raise his value (the owner's second purpose); Player Removal's verdict for him is unchanged and his row points to Loans. Everything that reads `.loanForMatches` today (Contracts' wording, Scouting's "going" rule, which does not count a loan for matches as going) keeps reading it.

**When the club's league is not known** (Settings has no FMRTE league tab, the name is not in `loan_leagues.json`, or the command line's `advise`, which has no such setting): the Loans advisor still runs, since the club's league is needed only to set "Established at" automatically (7.3). That step is skipped, with one line on the tab saying why, and Player Removal reads the Loans advisor as always. (My call: Player Removal never falls back to the old age rule, so the two cannot disagree.)

## 10. Approaches considered

- **A match-points advisor fed by the app's data, with the owner filling gaps (chosen by the owner, 4 December 2026).** Faithful to the research, every number shown, buildable now; the cost is a little typing where the defaults are wrong.
- **The same, with Refresh fetching youth appearances, home-grown status and competition reputation from FMRTE.** Less upkeep, but rests on columns not yet known to exist; left as a later step (section 4).
- **A lookup table from age and CA to a tier.** Quickest, but it cannot weigh the youth floor against a thin loan or catch the established-level trap, the two things the owner's question turns on.

## 11. Left to the builder

- The advisor's name and types, and how the app hands it the squads, the outlooks, the snapshots and the owner's entries.
- The exact shape of `loan_leagues.json` and its loader's errors (unknown nation, reputation out of range: errors naming the league, per the engine's rules).
- Tests: every rule gets one where it changes the outcome and one where it does not; the captured squad gives a picture run.
- The sample data's entries, so the pictures show every section.
- Where the "Established at" menu's leagues are grouped (England first, then by tier).

## 12. Checks before it is called done

- `swift test` for the engine and `tools/test_app.sh` for the app, clean; the unoptimized app run once in the background.
- The pictures of the Loans tab, light and dark, and of Player Removal's changed rows, looked at; the scroll check passes.
- The owner sees the tab on his own squad (the installed app) and checks three or four players he knows against what it says.
- `docs/notes/engine.md`, `docs/notes/app.md`, `docs/notes/history.md`, CLAUDE.md's list and P32/P33 in the proposed changes updated.

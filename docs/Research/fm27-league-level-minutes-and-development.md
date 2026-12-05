# League level, minutes and loan development in FM27: what is measured, what is inferred, and rules for a loan tool

Researched on 4 December 2026, with FM27 at 27.1.x, from a prompt written for the Loans tab the owner asked for that day; the owner ran the research and supplied this report, which is kept here as given apart from this header, the section on the owner's save, and the closing note on what this project has not checked. Evidence from FM24 or later is taken to apply to FM27 unless something shows FM27 changed it (the owner's rule).

For a young loanee, minutes matter far more than league level. Under the match-points code FM-Arena users decoded from FM24 (the best evidence available; no one has yet re-measured it in FM27), a full senior match is worth about 36–50 "match points" to a young player anywhere from the National League to the Championship. Growth only steps up once a month's total reaches about 125. A loan tool should therefore pick **the strongest league in which the player will actually start 3–4 times a month**, and never one below the level he has already "established" himself at.

## TL;DR

- **The formula is basically right, with corrections** [CARRY-OVER, FM24 code]. "Level" is competition reputation ÷ 10, rounded down (Premier League 18, Championship 13, League One 10, League Two 8, National League 7 on FM26 reputations). For anyone not yet established at a senior level the level ratio is capped at 2.0, so League Two and Championship games are worth almost the same per minute to an 18–20-year-old: about 40 against 50 points per full match. Both are well above a youth game (about 25).
- **The conflict resolves in favour of "reputation matters only through match points".** No one has found a "division-reputation hard cap" in code or in a test. The "85% division reputation" weighting is an untested estimate made before any simulation; its author has said his loan-facilities share was "pre-simulation". In the owner's example, 5 full League Two games beat 2 Championship games for an 18- or 20-year-old (about 200 against 100 points). If he is already established in League One, they tie (about 100 against 98). If the games are spread one a month, none of these totals reaches the band where growth moves.
- **Tool rule** [SPECULATION built on CARRY-OVER mechanics and FM27-DATA baselines]. At 17–18, staying is close to optimal unless the loan delivers at least 4 senior starts a month, because a youth credit of 60–100 points a month makes thin loans worthless. From 19, any loan with ≥3–4 starts a month beats staying. In Troodon's FM27 study on FM-Arena (27 Nov 2026; 409 player-seasons at Man City, Benfica and Barcelona, all with maxed staff and top youth facilities), "Players aged 20+ remaining in youth/B-team squads grew only +1.67 to +2.00 CA/year (6.5%–8.7% of PA gap)". Never loan below the player's established level, and test the model in FM27 with the save-and-reload design at the end.

## Key findings

1. **What feeds monthly growth is the month's match-points total, read in bands. Ratings, goals and the league's prestige do not feed it directly** [CARRY-OVER]. The bands are <20, 20–39, 40–59, 60–79, 80–99, 100–124, 125–149 and 150+. Above about 125–150 points a month extra points do little: "150 points from 1 match and 150 points from 6 matches gave the same development" (E3).
2. **League level enters in two places, and both are small or capped** [CARRY-OVER]: the match-weight term F rises by 0.025 (about 1.5–2% more points) for each extra league level, each extra 10 average CA on the pitch, and each extra 500 of opponent reputation; the level ratio r is capped at 2.0, and for a youngster established only in youth football any senior league already hits that cap (E2).
3. **The "established level" trap is real but heals itself** [CARRY-OVER]. A player established at level L who is loaned below L gets r = 1.0 (the competitive floor), about half the points per match. A later season with 11+ appearances at a lower level "pull[s] it down" (E2).
4. **FM27 has no published test of match points, league level or loans** [FM27-DATA absent]. The only FM27 measurement of development is Troodon's 409 player-seasons, which shows growth collapsing for players aged 20+ kept in youth or B squads (+1.67 to +2.00 CA a year), supporting a loan from 19–20 (E8).
5. **FM27 competition reputations exist only on third-party sites** [FM27-DATA, partial]. FM27's league reputation runs from 1 to 190 and moves by up to ±5 a year with UEFA coefficients, so a tool must read it live (E9).

## Evidence register

| Key | Source | Game version | Date |
|---|---|---|---|
| E1 | LightningFlik, "Some training and development conventional wisdom for FM24", fm-arena.com/thread/20900 | FM24 (memory/code) | Nov 2026 |
| E2 | LightningFlik, post #11 "Points for one match", in "Summary of recent findings for optimal play in FM24", fm-arena.com/threads/summary-of-recent-findings-for-optimal-play-in-fm24.152/ | FM24 code | 16 Nov 2026 |
| E3 | Forsti37, posts #3 and #7, same thread (408 harness runs, about 27,000 player-months, plus 160,000 players' match points) | FM24 development routine (match engine modded) | 15–16 Nov 2026 |
| E4 | GeorgeFloydOverdosed, opening post, same thread (also the "FM24 & FM26" version, fm-arena.com/thread/15934) | FM24/FM26 | 15 Nov 2026, edited 27 Nov 2026 |
| E5 | GeorgeFloydOverdosed and LightningFlik, posts #107–108, same thread, page 6 | FM24 code | 24–25 Nov 2026 |
| E6 | harvestgreen22, thread 13975 (training facilities, matches, league reputation and growth) | FM24 | FM24 cycle; exact date not shown |
| E7 | EBFM figures as summarised in thread 15934, page 2 | FM24/FM26 | 2025–26 |
| E8 | Troodon, "FM27 Youth Development Research", fm-arena.com/threads/fm27-youth-development-research-optimal-u18-u21-training-schedules-progression-guide.549/ | FM27 | 27 Nov 2026 |
| E9 | "FM 27 – Beyond the match engine: player values, transfers, reputation and recruiting", fm-arena.com/threads/...742/ | FM27 | Nov 2026 |
| E10 | FM26 competition reputations: fmplayer.net and sortitoutsi FM26 competition pages | FM26 database | read via search results, Dec 2026 |
| E11 | footballmanagerblog.org FM27 database (competitions pages; reputation on a /99 scale, ability and potential on /100) | FM27 database 27.1.1 | Dec 2026 |
| E12 | sortitoutsi FM27 pages: England nation page (average club reputation, average rating) and Kazakhstan Premier League (reputation 113) | FM27 | Nov–Dec 2026 |
| E13 | Sports Interactive's FM27 feature reveal, as summarised by sortitoutsi (content/77912) and FMScout | FM27 | Oct–Nov 2026 |
| E14 | FMTweak, "FM27 Squad Registration Explained", fmtweak.com/fm27-squad-registration/ | FM27 (rules carried over from FM26) | Nov 2026 |
| E15 | harvestgreen22's corrigendum, thread 14456 | FM24 | FM24 cycle |

## Part 1. How minutes and league level combine

### Q1. The match-points formula, in numbers

LightningFlik's later post (E2) corrects the version in thread 20900 (E1); in his words it is his "best, sober explanation" from rechecked notes [CARRY-OVER, FM24 code]:

- **Steps (minutes).** Minutes on the pitch, capped at 90, divided by 5 and rounded down, minimum 1. With 45+ minutes played, add 1 for a win, subtract 1 for a defeat, add 1 for player of the match. Extra time is still capped at 90. There is no 60-minute threshold.
- **Match weight.** F = (floor(avgCA/10) + level + floor(oppRep/500)) / 40 + 0.5, floored at 1.0 in a competitive match. avgCA is the average CA of everyone who played, both teams, weighted by minutes; when a senior player turns out for his club's reserves or U21s his CA is first scaled down by up to 19%.
- **Level ratio.** r = level ÷ playedLevel (r = 1 if playedLevel = 0). If the level is at least playedLevel and the player has 59 or fewer appearances at that level, r is multiplied by (1.5 − 0.5 × apps/60), a "new-level bonus" of up to ×1.5. r is then clamped to 1.0–2.0 in competitive matches and 0.85–2.0 in non-competitive ones.
- **Points = floor(F × r × steps).**
- **"Competitive"** means neither team is flagged as a reserve or youth side and the fixture is not a friendly. U21, U18 and B-team games, friendlies and even internationals are therefore non-competitive (E5).

**What "level" is.** The competition's reputation ÷ 10, rounded down, minimum 1: "The Premier League is 18 and Serie A is 17. Friendlies with no competition count as 1" (E2). It is the database's competition-reputation figure, the 0–200 number the editor shows, not a hidden value.

| Competition | Reputation | Level | Evidence |
|---|---|---|---|
| Premier League | 187 (FM26); 94/99 on the FM27 site's scale | 18 | [CARRY-OVER/FM27-DATA, E10, E11] |
| Championship | 135 (FM26); 67/99 (FM27) | 13 | [CARRY-OVER/FM27-DATA, E10, E11] |
| League One | 107 (FM26) | 10 | [CARRY-OVER, E10] |
| League Two | 86 (FM26); 43/99 (FM27) | 8 | [CARRY-OVER/FM27-DATA, E10, E11] |
| National League | 72 (FM26) | 7 | [CARRY-OVER, E10] |
| National League North/South | not found | probably ≤6 | [SPECULATION] |
| Premier League 2, U21 and U18 leagues | not found | none: youth sides are non-competitive, so F loses its 1.0 floor and r's floor drops to 0.85 | [CARRY-OVER, E2] |

On six leagues where both figures exist, footballmanagerblog's FM27 /99 reputation × 2 is within 2 points of the FM26 0–200 value, a reasonable but unverified bridge [SPECULATION, E10/E11]. One FM27 value on the raw scale was found: Kazakhstan Premier League 113 [FM27-DATA, E12].

**Match weight.** The per-player value is CA (E2). A stronger league raises F through three terms (CA on the pitch, the level, opponent reputation), each step of 10 CA, 1 level or 500 reputation adding only 0.025. Worked example from E2: a Premier League match with average CA 150 and opponent reputation 9000 gives F = 1.775; a veteran (r = 1.0) earns 33 points for a full win, a youth (r = 2.0) 67.

**The monthly cap and the youth credit** [CARRY-OVER, E2, E5]. Development reads the month's band, not the raw total; 125+ is the target band and 150+ "gains almost nothing" more. For players on the youth path (to about 18), the game stores a minimum band whether or not they play: band 4 (100–124) at Professionalism 15+; band 3 (80–99) at Professionalism 6–14; otherwise band 3 at 17 or under (if projected ability ≥80) or band 2 at 18. Match time "only helps him above that". The credit is a band floor, not points added on top. A late developer stays on the youth path longer, shifted by "id % 4 + 1 years, so up to 4 years later" (E5).

**When the cap binds** [SPECULATION on the inputs: average CA on the pitch National League ≈80, League Two ≈95, League One ≈110, Championship ≈125, Premier League ≈145; opponent reputation from sortitoutsi FM27's average club reputation (League Two 4,335, League One 5,098, Championship 5,902, Premier League 7,323, E12) and about 3,000 assumed for the National League; drawn full matches of 18 steps]:

| League (level) | F | Points a full match, r = 2.0 | Points, r = 1.0 | Full starts a month to reach 125 (r 2.0 / 1.0) | To reach 150 |
|---|---|---|---|---|---|
| National League (7) | 1.025 | 36 | 18 | 4 / 7 | 5 / 9 |
| League Two (8) | 1.125 | 40 | 20 | 4 / 7 | 4 / 8 |
| League One (10) | 1.275 | 45 | 22 | 3 / 6 | 4 / 7 |
| Championship (13) | 1.40 | 50 | 25 | 3 / 5 | 3 / 6 |
| Premier League (18) | 1.65 | 59 | 29 | 3 / 5 | 3 / 6 |
| U21 or U18 league, or a friendly | <1.0 | ≈23–29 measured | — | 5–6 | 6 |

The youth figures come from E1: a U21 friendly gave 29 points, and a Premier League game gave a 17-year-old 2.5× his U21 game. A 46-game English season has about 4.8 league games a month, so a regular starter in any English league reaches the top bands. **Level only matters for a part-time player at 2–3 games a month, or for one already established above the league.**

**Cross-check** [CARRY-OVER, E3]. Forsti37's medians per full match across 160,000 players in one save: about 15 points for professional sides, 20 for a top first team, 16.5 for an academy U19 side, 27.9 for Salzburg's first team (Austrian Bundesliga, reputation 152) and 19.0 for its B team (2. Liga, reputation 109). His conclusion: "Playing at all matters far more than the level." His medians include established adults (r = 1.0), which is why they sit below the r = 2.0 figures above.

### Q2. Does division reputation change growth?

- **harvestgreen22 (E6)** [CARRY-OVER]: "50,100,150,200 reputation makes no difference." The test's age, CA, PA, Professionalism and number of runs are not in the thread text (they sit in a linked spreadsheet). His 0-match baseline of 65.9% of full growth fits a player under 19 on the youth-path floor [SPECULATION]; if so, "no difference" is what the formula predicts. In the FM24 corrigendum thread someone stated that "Starting at age 24… the Reputation of the official games began to affect growth" (E15), which fits too: adults have r ≈ 1 and level then acts mainly through F.
- **GeorgeFloydOverdosed (E4)** [COMMUNITY]: "21% Competitive matches ---> 85% Division Reputation… CA growth hard-capped by division reputation". No test attached; he called the post "Work in progress", and of the loan-facilities share said "I came up with this figure pre-simulation testing… I can remove it if testing shows training facilities don't influence CA growth".
- **Code and harness readings** [CARRY-OVER]: Forsti37, "Morale, determination, facilities, coaching and reputation showed no clear effect on growth" (E3). LightningFlik lists the caps actually in the growth code: the hidden ceiling (0.70–1.00 × PA), Professionalism/Ambition ≤3 caps, and "facilities <15 and CA ≥110 → CA target capped at facilities + 110" (E5). None is a division-reputation cap.

**Verdict.** The code reading and harvestgreen22's test are trusted over the "hard cap" claim: division reputation affects growth only through match points (level in F and in r), which matters only when a player sits below the 125-point band or is established above the league. The likely origin of the "hard cap" is the facilities cap: a club with facilities 14 caps a 110+ CA player's target at 124, and lower-league clubs tend to have both poor facilities and low reputation [SPECULATION]. Whether that cap reads the loan club's or the parent club's facilities is not established; Forsti37 thinks facilities matter only through a ceiling re-roll on a transfer or contract, "which a loan doesn't trigger" (E3).

### Q3. The owner's example, worked both ways

Full drawn matches; points from the table above; growth per band from LightningFlik's single-player FM24 simulator runs (E1: a 17-, a 21- and a 23-year-old), illustrative, not population averages [CARRY-OVER mechanics, SPECULATION arithmetic; no test compares these directly in any version].

| Player | 5 full League Two games | 2 full Championship games | Verdict |
|---|---|---|---|
| 18-year-old, established only in youth football | r capped at 2.0; 5 × 40 = 200 | r capped at 2.0; 2 × 50 = 100 | League Two gives 2× the points, but one game a month (40–50) is below his youth floor, so both add nothing over staying unless the games fall in one month (then about +1.5 CA that month: the 17-year-old grew +1.26 at the floor against +2.76 at 150) |
| 20-year-old, same history, off the youth path | 200 | 100 | No floor. Spread one a month, both land in band 1 (growth 0 at 40 points for the 21-year-old). Bunched: 3 League Two games (120) → +0.42 CA, 4 (160) → +1.80; 2 Championship games (100) → +0.42, 3 (150) → +1.80. League Two wins on these totals |
| 22-year-old, never established senior | 200 | 100 | The 23-year-old grew +0.12 at 40 points, +1.06 at 100, +1.40 at 125+. League Two wins narrowly; neither matters unless bunched |
| Established in League One (playedLevel 10) | r floored at 1.0; 5 × 20 = 100 | r = 1.3 × 1.5 new-level bonus = 1.95; 2 × 49 = 98 | A tie per game. As a starter, League Two gives about 4.8 × 20 = 96 a month (band 3) against the Championship's 4.8 × 49 = 235 (band 6): the Championship is far better |

### Q4. Does playing above his level hurt?

Through the formula, barely: match rating, goals and assists do not count; a loss costs one step of about 19 (about −5%); player of the match adds one (E1, E2, E5). Morale, training rating and form have "no effect on growth, except morale on ability cap" (E5); Forsti37 found no clear morale effect (E3). The real route is minutes: a player among the weakest in his squad gets dropped. One FM27-specific route [SPECULATION grounded in FM27-DATA]: FM27's senior squads train for match preparation [OFFICIAL, E13], and in Troodon's paired study the tactical-understanding-heavy schedule gave +9.61 CA in a season against +13.14 to +13.94 for the development-led ones ("lost -3.5 to -4.3 CA, drove U21 raw attribute totals negative (-4.74)", E8). A loanee in an AI senior squad may get less training growth than in a youth set-up; unmeasured for loans.

### Q5. The "established level" trap

Yes [CARRY-OVER, E2]: playedLevel is "the highest competition level at which the player has made 11 or more appearances in a season. Later seasons at a lower level pull it down." Below that level r is floored at 1.0 in competitive games, with no new-level bonus, so points a match roughly halve. Cup and European games "give him competitive points without moving his played level". **Rules:** the loan ladder should go level or upward; and coming back to the owner's League One first team after a Championship loan lowers his r in League One games, a reason not to loan a player above the club's own level unless he will stay above it [SPECULATION].

### Q6. FM27-specific

- [OFFICIAL, E13] "The old Units system is gone. Team training now focuses on the next match"; individual training remains; senior squads focus on "match preparation, tactical understanding and team cohesion", youth teams "remain more development-led". SI's FM27 pages say nothing about match experience, league level or loans and development.
- [FM27-DATA, E8] In Troodon's paired study, U18s (15–17) at Man City gained +18.1 to +19.5 CA in a season and U21s (17–19) +8.4 to +9.8; the 18–19 cohorts at Man City, Benfica and Barcelona +6.25 to +7.21; players 20+ in youth or B squads +1.67 to +2.00 CA a year: "Promote or loan out by age 19–20."
- [FM27-DATA/COMMUNITY, E9] "League reputation | 1-190 | once a year, from the nation's continental coefficient"; "each nation's figure moves by up to +5 or −5".
- No FM27 re-derivation of the match-points formula, the bands or the youth floor has been published.

## Part 2. A tier list of European leagues for development

**What defines a tier.** The formula reads level = floor(reputation ÷ 10), each level worth about 1.5–2% more points a match plus its effect on r, so tiers are two-level bands (finer cuts would be false precision); the CA of starters decides whether he plays. Tier Y is apart because youth and reserve matches are non-competitive.

Reputations on the 0–200 scale; "≈" marks footballmanagerblog's FM27 /99 figure × 2 [SPECULATION]. "Squad ability" is footballmanagerblog's FM27 average over all registered players on its /100 scale (× 2 ≈ CA, an unverified reading). Starter CA ranges are [SPECULATION], anchored on those averages, fminside FM27 best-player ratings and Forsti37's top-11 CA bands.

| Tier | Level | Leagues (reputation, source) | Squad ability /100 (FM27) | Typical regular-starter CA |
|---|---|---|---|---|
| 1 | 17–18 | Premier League 187; LaLiga 178; Serie A 180; Bundesliga 174 (FM26) | PL 70, LaLiga 69, Bundesliga 66 | ~145–190 |
| 2 | 15–16 | Eredivisie 164; Ligue 1 161; Primeira Liga 161 (FM26); Greek Super League ≈150 and Ekstraklasa ≈150 at the bottom edge | Eredivisie 60; Greece 56; Poland 57 | ~125–165 (Greece, Poland ~110–140) |
| 3 | 13–14 | Süper Lig 148; Belgian Pro League 147; Championship 135 (FM26); Eliteserien ≈146; Danish Superliga ≈146; Swiss Super League ≈140; Austrian Bundesliga ≈138; Scottish Premiership ≈136; Croatian HNL ≈132; Allsvenskan ≈132 | 55–58 for the smaller leagues | ~110–150 |
| 4 | 11–12 | Ligue 2 117; LaLiga 2 116 (FM26); Kazakhstan Premier League 113 (FM27, not playable by default) | — | ~105–130 |
| 5 | 9–10 | League One 107; Liga Portugal 2 104; 3. Liga 95; Liga 3 (Portugal) 94 (FM26) | — | ~95–125 |
| 6 | 7–8 | League Two 86; Primera Federación 87; Campeonato de Portugal 86; Championnat National 85; National League 72 (FM26) | League Two 47 | ~80–110 |
| 7 | ≤6 | National League North/South and smaller nations' lower divisions (not found) | — | ~60–90 |
| Y | non-competitive | Premier League 2, U21 and U18 leagues, B-team "reserve" fixtures | — | — |

**Not found anywhere** (FM26 or FM27, raw scale): Serie B, 2. Bundesliga, Eerste Divisie, Challenger Pro League, Scottish Championship, and the top divisions of Czechia, Serbia, Ukraine, Russia, Romania, Hungary, Ireland, Wales and Northern Ireland. They are not placed rather than guessed; a tool should read their reputation from the live game and apply the bands.

**An asymmetry** [SPECULATION]: Greece, Poland, Norway and Denmark sit high on reputation (about levels 14–15) but low on squad ability (about 56–57/100), so a youngster can start there at lower CA and still score a high level; but 11+ appearances there would set his playedLevel near 15, above the Championship (13), penalising a later loan back to England below that level.

### CA → tier

No test exists [SPECULATION]: a loanee is taken to start reliably when his CA is at or above the median starter of the league's lower half.

| Loanee CA | Lowest tier where he is likely a comfortable starter | Highest tier where he might start (stretch) |
|---|---|---|
| <70 | 7 | 7 (no senior loan likely to beat staying at ≤18) |
| 70–79 | 7 | 6 (National League) |
| 80–89 | 7 | 6 |
| 90–99 | 6 | 5 |
| 100–109 | 6 | 5 (League One, 3. Liga) |
| 110–119 | 5 | 4, or a weaker Tier 3 (Scotland, Croatia, Sweden) |
| 120–129 | 5 / 4 | 3 (Championship, Austria, Denmark) |
| 130–139 | 4 | 3, or a weaker Tier 2 (Greece, Poland) |
| 140–149 | 3 | 2 |
| 150+ | 3 / 2 | 1 |

### Practical limits

- **Home-grown status** [CARRY-OVER/COMMUNITY, E14]: "A loan abroad before the player qualified broke progress towards both statuses" (Home Grown at Club and in Nation); "A loan to a club in the same country kept progress towards Home Grown in Nation but ruled out Home Grown at Club." FMTweak describes this as FM26 behaviour and advises checking it in FM27.
- **Work permits** apply to players entering England (a foreign signing "can't play until they have" a Governing Body Endorsement, E14). Older advice is to loan non-permit youngsters to top European divisions abroad until they qualify (SI topic 576604, FM24 era) [COMMUNITY].
- **Foreign-player limits at the receiving club** vary by nation; an FM23 report says that "due to Brexit this means in game all English/GB players are treated as foreign/Non EU" [COMMUNITY, earlier version, not confirmed for FM27].
- **Loans between levels**: clubs regularly take loans from clubs in higher divisions, and higher-division clubs also bid for loans of good players from smaller clubs; no rule forbids either direction [COMMUNITY].
- **Inactive leagues**: one post says a player in a league "not run in detail develops the same whether they play every match or none", and E4 recommends inactive divisions for loans; neither is tested [COMMUNITY]. Avoid them until verified.

## Part 3. What a tool should do

**Core rule** [SPECULATION on CARRY-OVER mechanics]. For each candidate league, monthly points = (expected full starts a month) × floor(F × r × 18), with F from the league's level, typical CA on the pitch and average opponent reputation, and r = clamp(level ÷ playedLevel × new-level bonus, 1.0, 2.0). Recommend the loan only if the estimate reaches ≥125 and beats staying; among qualifying leagues prefer the largest margin over 125 at the lowest risk of being dropped, usually the highest tier where his CA makes him a comfortable starter; never a league below his playedLevel. **Playing-time status**: only statuses that imply ≥4 starts a month in a 46-game league, or ≥3 a month at level 10+; in practice Regular Starter or above (a judgement; no data link status to minutes).

**Staying baselines for the owner's club.** U21-based players average about 6 competitive games a season plus friendlies; at about 23–29 points a youth game that is about 15–30 points a month (band −1 or 0). At ≤18 the youth floor applies, so staying is band 2–4 automatically. At 19–20 staying gives roughly "10–25%" of match-supported growth (E5); in FM27, 18–19-year-olds at elite academies gained +6.25 to +7.21 CA a season (E8). At 21+, "about 0%" (E5); +1.67 to +2.00 CA a year at 20+ in FM27 youth or B squads (E8).

| Age | Minimum tier worth loaning to | Optimal tier | Full starts needed | Evidence |
|---|---|---|---|---|
| 17 | Any competitive senior league where he will start ≥4 a month and level ≥ 2 × his playedLevel; usually Tier 6–7 by CA. If he won't start ≥4 a month, stay. At Professionalism 15+ (floor 100) a loan must reliably reach 125+, or it gains nothing | The highest tier where he is a comfortable starter; prefer England (keeps Home Grown in Nation progress) | ≥4 a month (about 38 a season) at levels 7–8; ≥3 a month (about 29) at level 10+ | Floor and bands [CARRY-OVER, E2/E5]; FM27 U18 staying +18–19.5 CA a season [FM27-DATA, E8]; thresholds [SPECULATION] |
| 18 | As at 17 (the floor still applies); slightly more worth loaning, given FM27 18–19 staying growth of only about +6–7 CA | Same | Same | [CARRY-OVER, E2]; [FM27-DATA, E8] |
| 19–20 | Any competitive senior league where he starts ≥3–4 a month. Even band 3–4 beats staying, but the real jump is at 125 (+0.42 at 100 against +1.62 at 125 for the 21-year-old) | The highest comfortable-starter tier with level ≥ playedLevel | ≥4 a month at Tier 6; ≥3 a month at Tier 5 and above | [CARRY-OVER, E1/E5]; EBFM 20–30 matches ≈ 14 CA a season [CARRY-OVER, E7] |
| 21–23 | Any regular-starter loan beats staying (≈0). Never below playedLevel: there r = 1.0 needs 5–7 starts a month, which is impossible | The lowest-appearance level ≥ playedLevel where he starts (keeps the ×1.5 new-level bonus) | ≥3 a month at r ≈ 2.0; ≥5 a month at r = 1.0 | [CARRY-OVER, E2]; EBFM ≈ 12 CA a season at 20–30 matches [CARRY-OVER, E7] |
| 24+ | Development loans are of low value: measured monthly gains at band 6 were at most about +1 CA (+1.04 at 24, +0.84 and −0.02 at 26) | Loan for fitness, sale value or squad space, not growth | — | [CARRY-OVER, E1] |

Examples: a 19-year-old of CA 115 → minimum Tier 6 (League Two, if he will start every week), optimal Tier 5 (League One level), or a weaker Tier 3–4 club abroad if home-grown status does not matter. A 22-year-old of CA 125 established in League One → minimum Tier 5 (level 10, his playedLevel), optimal the Championship (Tier 3, r = 1.95 if he would start).

**Can FMRTE 27 data drive this?** Mostly, though no source gives FMRTE 27's field names. A tool needs competition reputation (0–200 → level); club reputation (0–10,000 → floor/500); the player's CA, age, Professionalism and id (the youth-path extension for late developers is "id % 4 + 1 years", E5); season-by-season league appearances, to rebuild playedLevel; and the receiving club's training facilities, as a precaution against the facilities + 110 cap for CA ≥110 (E5). The FM24 memory offsets (E1, E2) must not be assumed for FM27.

## Caveats and gaps

- **Version gap (the biggest).** The formula, bands, youth floor and per-band growth are all decoded from FM24. FM26 moved to the Unity engine (SEGA, 11 September 2025) and FM27 rebuilt training ("Training is rebuilt. The old Units are gone", SI's fifth deep dive, 9 October 2026, as summarised by FMScout) [OFFICIAL, E13]. No one has published an FM27 check.
- The per-band growth figures come from about a dozen named players in single-player simulator runs (E1), not population averages.
- harvestgreen22's test conditions are not in the thread text.
- Forsti37's match-engine numbers used a modded engine (FM TWEAK v1.4); his development numbers used FM's unmodified routine (E3).
- **Not found:** raw FM27 reputations for most leagues (Tier 2–4 placements partly rest on a ×2 scale conversion); National League North/South and youth-league reputations; any measured link between promised playing-time status and minutes; whether the facilities cap reads the loan club or the parent club; FMRTE 27 field names.
- GeorgeFloydOverdosed's opening post still carries the "85% Division Reputation" line as of its 27 November 2026 edit; treat it as unverified.

## A test to settle the key question in the owner's save

**Question:** in FM27, does the same number of minutes produce more growth at a higher competitive level, and is there a jump near 125 points a month? Save-and-reload, 10 runs a branch, at the owner's League One club:

1. Pick 3–4 players aged 19–20 (off the youth floor, unless the id-based late-developer rule says otherwise), CA 90–110, Professionalism 10–14, with no season of 11+ senior league appearances.
2. Save on the last day of a month, before a calendar month of 4 fixtures.
3. Branch A: each plays 90 minutes in 3 League One matches that month and nothing else.
4. Branch B: each plays 90 minutes in 3 U21 matches (or friendlies) and nothing else.
5. Branch C: each plays 2 League One matches (≈90 points; tests the threshold).
6. Branch D: 0 minutes.
7. Advance to the 5th of the month after next, so every player's development day has passed; record CA, with Pace and Acceleration as sub-checks, in FMRTE; reload and repeat 10 times a branch.

FM24-code predictions (a 21-year-old as the proxy): A ≈ 135 points → about +1.6 CA; C ≈ 90 → about +0.3; B ≈ 75 → about +0.3; D → about 0. If A ≈ B, level and competitiveness do not matter in FM27: optimise for minutes alone. If A ≫ C, the 125 cliff is real: require ≥3 starts a month. If A ≈ C, the bands changed: re-fit the thresholds before trusting the tool. Differences of about 1 CA should show at 10 runs a branch if the run-to-run spread is below about 1 CA; if not, run two months.

## What the owner's save measured (added by this project, 4 December 2026)

From the owner's Matches screens and the three squads' fixture lists for 2029/30, fifteen young players chosen as a cross-section (their names stay out of this repository). The season had 53 competitive first-team fixtures, 26 for the U21s and 31 for the U18s.

- **Eleven U21-based players aged 17 to 22** played 1.9 to 10.6 competitive full games in the season (competitive minutes ÷ 90, first team included), median 6.3, with 1.5 to 5 full games' worth of friendlies on top. None got half the U21s' competitive fixtures.
- **U18-based players** played far more: one 26.5 full games over a full season, one 11.5 from November, one almost every fixture after joining in March.
- **A 16-year-old goalkeeper** played 8 full games, two of them first-team league starts.
- **The first-team bench takes their games:** several sat unused 13 to 18 times; one started for the first team at 15:00 and was an unused U21 substitute at 20:00 the same day.
- FMRTE's `StatsContainer.OverallClub` columns matched competitive first-team games for seven of ten first-team-listed players and never held youth games.

## What this project has not checked

The report's sources were not re-read here. The FM-Arena threads it cites from November 2026 (E2 to E5, E8, E9) and the third-party FM27 database figures (E11, E12) are taken as the report gives them; one source it lists for FM27's features is an encyclopedia entry, used only for Sports Interactive's training announcement, which FMScout and sortitoutsi also carry.

# Playing time on loan in FM24 to FM27: what a promised status delivers

Researched on 4 December 2026, with FM27 at 27.1.x, for the Loans tab the owner asked for that day. Evidence from FM24 or later is taken to apply to FM27 unless something shows FM27 changed it (the owner's rule).

**Nobody has measured how many games or minutes an AI loan club gives a loanee under each agreed playing-time status, in any version.** No test, spreadsheet or FM-Arena study was found. What exists is Sports Interactive's general definitions of the statuses, bug-tracker and Steam reports that loan clubs often break the promise, and FM27's release notes. Sports Interactive's forums and bug tracker, sortitoutsi and FMInside returned HTTP 403, and the Wayback Machine could not be fetched, so every SI item below was seen only as a search engine's summary ("snippet only"); titles and addresses are confirmed, quoted text is a search excerpt.

## What a loan offer shows

A loan deal has an "Agreed Playing Time" clause, kept apart from options such as "Can Be Recalled". FMRTE's documentation lists "Loan Clauses | Agreed Playing Time" beside "Loan Options… Can Be Recalled or Can play in cup matches" ([docs.fmrte.com/players/transfers](https://docs.fmrte.com/players/transfers/), version not stated) [tool-documented]. The owner's own reading of 4 December 2026: **the status is the only playing time an offer shows, and whether the loanee plays is the loan club manager's choice** [FM27 observation].

Statuses named in a loan context: Squad Player (the AI's usual ask), Regular Starter ("or higher"), Important Player, Fringe Player, and Surplus to Requirements (an FM26 beta bug report, SI bug tracker r30833, snippet only). Younger players have extra tiers in the general playing-time system, such as Breakthrough Prospect (FMInside guide, snippet only). **The exact list offered in an FM24+ loan was not confirmed; check it in the game.**

## What each status means

Not specific to loans [official, FM21 manual, snippet only]: a Regular Starter "can be expected to feature in the majority of matches in the starting eleven"; a Squad Player "will get some game time over the course of the season" ([manual](https://community.sports-interactive.com/manual/football-manager-2021/players-r768)). Agreed time is a promise and actual time a separate measure: a Breakthrough Prospect who plays every game reads as an actual Regular Starter (videogamer.com FM24 guide, now 404, snippet only).

| Agreed status | Games or minutes actually given in a season | Source |
|---|---|---|
| Star or Important Player | nothing measured | none |
| Regular Starter | nothing measured; officially "the majority of matches in the starting eleven"; reports of loanees on it getting few or no games | FM21 manual; SI bug r11080 (FM23) |
| Squad Player | nothing measured; officially "some game time over the season" | FM21 manual |
| Fringe, Impact Sub, youth tiers | nothing measured | none |

Generic guidance only: "50%" to "60–90%" of matches for development (Passion4FM, [passion4fm.com/?p=5605](https://www.passion4fm.com/?p=5605), no version stated).

## Whether loan clubs keep the promise

- **Often not** [many reports, FM23 and older]. SI bug "Extremely High Number of Loan Players Not Played Enough" (FM23, r11080, snippet only): many loanees agreed as regular starters went largely unplayed over three seasons, and "even when a player hasn't made a single appearance, the manager will respond by saying 'He's playing enough.'" SI topic 353014 (older): AI managers "will completely ignore the squad status they promised"; "there is no rule to say a loan player must play x amount of games". SI topic 555024: "clubs will not honor negotiated playing time".
- **What drives it** [anecdote]: whether the loanee is good enough for the loan club and has little competition at his position. One FM24 user guessed the AI "probably ranks the player based on the agreed playing time" (SI bug r17587), unconfirmed.
- **What the parent club can do**: ask the loan manager about his playing time (the answer above shows he can brush it off) [many reports]; recall him where the loan allows it [official]; a loan with a fee was reported to block recall (FM19) and AI bids sometimes drop the recall clause, so check the clauses before accepting [anecdote]. No "minimum games before recall" setting was found. AI parent clubs recall their own loanees "as the player 'has not been played in agreed/preferred position and role'" (FM22 bug r820), so the game tracks a broken promise [anecdote].
- **Unhappiness**: loanees' playing time, plans and targets are shown in purple from FM24 [official]; no measured link between a broken promise and unhappiness was found.

## FM27

- [Official, "FM27: 2D Match Engine, In-Game Editor and Deeper World Upgrades", footballmanager.com/node/1120] "You'll also see AI managers be a little more lenient when they're looking to recall a loanee"; monthly reports now cover "the performances of your young players out on loan"; "loan reports giving deeper information at a glance".
- [Official, "A Deeper, More Immersive Football World", footballmanager.com/node/1101] "young players will now consider game time a lot more when looking at a transfer".
- [Official, 27.1.0 patch notes via RealSport101, 17 November 2026] "Fixed a freeze during loan interactions when discussing a loan playing time promise": FM27 has a conversation for raising a loan's playing-time promise.
- **No FM27 test of development on loan against staying** was found.

## What clubs accept

The AI's default loan ask is Squad Player or even Fringe Player (FM24 early-access reports, SI r20208 and r20822, snippet only). Insisting on "Regular Starter or higher" is accepted by AI clubs ([Steam, FM24, 20 October 2023](https://steamcommunity.com/app/2252570/discussions/0/3879346999818738725)); a Regular Starter offer can come with no room to negotiate the fee ([Steam, FM24, February 2024](https://steamcommunity.com/app/2252570/discussions/0/4306075118776965880)).

## What the owner's save shows

The FMRTE squad paste holds, for a player out on loan, his season's appearances, starts and substitute appearances at the loan club (`StatsContainer.OverallClub.*`); on 16 June 2030 the owner's loanees on full-season loans had 22 to 46 starts. For players at the club the same columns matched competitive first-team games for seven of ten players checked and never held youth games, so they are not a reading of youth minutes.

## What this means for the tool

A minimum playing time can only be shown as a status, and a status is a promise. Anything above "some game time" means Regular Starter or higher; the link from status to games is Sports Interactive's definition and this tool's estimate, not a measurement. The check that matters is his games during the loan, which the paste carries for a loanee.

## Not found

Any measured games or minutes per agreed loan status; how often loanees are benched; the exact FM24+ loan dropdown; SI staff answers on the FM23 and FM24 loan bugs; any FM27 test of loan against staying; whether FM27 changed how loan clubs keep the promise.

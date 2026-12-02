# FM27 individual training: the focuses, the two roles, and what each trains (as of 2 December 2026)

Written for the owner's plan to have the Training screen suggest an individual training setting for every player. It gathers what each option trains. **It is not complete:** nine of the 28 focuses have no attribute list from any source found, and nobody has measured what training a role does.

## TL;DR

- **Each player has four individual settings:** a focus (one at a time, "None" by default), an intensity, an In Possession role and an Out of Possession role.
- **FM27 has 28 focuses:** 16 for outfield players, 4 for goalkeepers and 8 for everyone. Six are new in FM27.
- **The attributes are known for 8 focuses in FM27 and for 11 more from FM23 or FM24;** 9 are unknown. The game shows them: picking a focus lights up its attributes on the player's panel.
- **A focus moves growth, it does not add to it.** In the one FM27 data set found, young players with and without focuses gained about the same ability, and those on Quickness gained about twice the Pace and Acceleration.
- **With no focus, growth drifts to attributes the app's rating gives little or nothing:** Decisions, Positioning, Marking and Off The Ball.
- **What a role trains is not measured.** The game highlights a role's key and preferable attributes, and the lists for all 79 roles are already in `fm27_roles.json`. How training is shared between the In Possession role, the Out of Possession role and the focus is not stated anywhere found.

## 1. The four settings

| Setting | Choices | Notes |
|---|---|---|
| Individual Training Focus | "None" or one of 28 | One focus is active at a time. A goalkeeper sees the goalkeeper and shared focuses; an outfield player the outfield and shared ones.\[1\]\[2\] |
| Training Intensity | Overrides the team's setting for one player\[2\] | A forum reply puts Double Intensity at 1.25 times the workload, not twice; no measurement is given.\[3\] |
| IP Role | "Playing Position", or a role of the position (40 roles in all) | Listed by position.\[2\] |
| OOP Role | One of 39 roles, grouped as Defenders (12), Midfielders (9), Attackers (15) and Goalkeepers (3) | \[1\]\[2\] |

Learning a new position is a separate setting from the roles: training a role builds that role's attributes and the player's familiarity with the role, and does not by itself teach the position (a forum reply).\[3\]

## 2. The focuses and their attributes

Sources are marked: **FM27** is one tester's reading of the game's own highlights in FM27;\[3\] **FM27 guide** is a general guide;\[2\] **FM23/24** is an older list that FM27 may have changed.\[4\]

### For everyone

| Focus | Attributes | Source |
|---|---|---|
| Quickness | Pace, Acceleration | FM27 |
| Agility and Balance | Agility, Balance | FM27 |
| Resistance (called Strength before FM27) | Strength, Jumping Reach | FM27 |
| Endurance (one page calls it Stamina)\[1\] | Stamina, Work Rate | FM27 |
| Free Kick Taking | Free Kick Taking, Technique | FM23/24 |
| Corner Taking | Corners, Technique | FM23/24 |
| Penalty Taking | Penalty Taking, Technique | FM23/24 |
| Long Throws | Long Throws | FM23/24 |

### Outfield players

| Focus | Attributes | Source |
|---|---|---|
| Chance Conversion (new) | Finishing, Heading, Long Shots, Technique, Composure, Off The Ball, Anticipation | FM27 |
| Chance Creation (new) | Crossing, Passing, Technique, Flair, Decisions, Vision | FM27 |
| Ball Retention (new) | **not known** | |
| Ball Progression (new) | **not known** | |
| Pressing (new) | **not known** | |
| Containment (new) | **not known** | |
| Defensive Positioning | Marking, Decisions, Positioning | FM23/24; an official FM26 article gives the same three\[5\] |
| Attacking Movement | Anticipation, Decisions, Off The Ball | FM23/24 |
| Final Third | Composure, Decisions | FM27 guide and FM23/24 agree |
| Shooting | Finishing, Long Shots, Technique | FM23/24 |
| Passing | Passing, Technique, Vision | FM23/24 |
| Crossing | Crossing, Technique | FM23/24 |
| Ball Control | Dribbling, First Touch, Technique | FM23/24 |
| Tackling | **not known** | |
| Marking | **not known** | |
| Aerial | Heading, Bravery | FM27 and FM23/24 agree |

### Goalkeepers

| Focus | Attributes | Source |
|---|---|---|
| GK Shot Stopping | Reflexes, Anticipation, Positioning, Agility | FM27 |
| GK Handling | **not known** (FM23/24's "GK Technique" was Handling, Technique, Composure) | |
| GK Sweeping | **not known** in FM27 (FM23/24: Command Of Area, One On Ones, Rushing Out) | |
| GK Distribution | **not known** in FM27 (FM23/24 had two: long was Kicking, Throwing; short was First Touch, Passing, Vision) | |

## 3. The roles

- **A role's attributes are its key and preferable attributes,** which the game highlights. `docs/Research/fm27_roles.json` holds them for all 79 roles (40 In Possession, 39 Out of Possession), and three community sources agree on them.
- **A role has many more attributes than a focus:** 3 to 12 key attributes (usually 6 to 8) and 2 to 14 preferable ones, against 2 or 3 for most focuses.
- **"Playing Position" is the default** for the In Possession role. No source says what it trains.
- **Nobody has measured what a role does to growth.** One FM27 tester ran every branch on "natural role focus only".\[3\] An older forum remark says players with no role training grow faster; it is untested.
- **Advice conflicts.** One FM27 method leaves the In Possession role on Playing Position and sets the Out of Possession role to Defensive Midfielder for defenders, wing backs and defensive midfielders and to Attacking Midfielder for everyone else.\[6\] An FM26 guide says always to train a specific role.\[7\] Sports Interactive's FM26 advice is the position for ages 15 to 17, a role from 18, and that the two roles already cover the technical attributes, so a physical focus adds more than a technical one.\[5\]

## 4. What a focus does, measured

One FM27 study, from a tester's own saves: 409 player-seasons of youth players at three clubs with the best staff, one simulated season each.\[3\] The clubs differ, so the comparison of focuses on and off is across clubs and not a controlled one.

| Group | Focuses | Ability gained | Pace and Acceleration gained (raw 1 to 100 scale, the two together) |
|---|---|---|---|
| Ages 15 to 17, club A (22 players) | on | +17.8 | +17.2 |
| Ages 15 to 17, club B (46) | on | +13.2 | +13.2 |
| Ages 15 to 17, club C (39) | off | +17.1 | +8.7 |
| Ages 18 to 19, club A (14) | on | +7.2 | +10.8 |
| Ages 18 to 19, club B (20) | on | +6.3 | +7.8 |
| Ages 18 to 19, club C (23) | off | +6.8 | +2.9 |

- **Total growth is about the same with and without; where it goes differs.**
- **Jumping Reach:** players with no focus lost a little (−1.3 to −1.8); those on Resistance gained 3.2 to 6.6.
- **Goalkeepers:** with a focus, Agility rose 8.6 to 11.0 and Reflexes 4.2 to 8.2; without, 1.1 and 0.3.
- **With no focus,** the growth went mostly to Decisions (+5.2), Positioning (+3.8), Off The Ball (+3.4) and Marking (+3.4).
- **Growth slows sharply from 20:** +2.0 and +1.7 ability for the two groups of 20 and over.
- **The tester's rules:** Quickness by default; Resistance for centre backs and players short of Jumping Reach, never Aerial; Endurance for full backs and wing backs until Stamina and Work Rate are sound; Chance Conversion for a striker once Pace and Acceleration are 15 or more; never "None" and never Chance Creation.

## 5. The focuses beside the app's attribute weights

The standard rating profile's base weights (harvestgreen22's four-tactic test) for the attributes each focus trains. Higher means the focus trains attributes the rating values more. This says nothing about how fast an attribute grows, what it costs in ability, or the player's age.

| Focus | Its attributes' weights | Mean weight |
|---|---|---|
| Quickness | Pace 49.8, Acceleration 44.4 | 47.1 |
| Endurance | Stamina 31.5, Work Rate 11.3 | 21.4 |
| Resistance | Jumping Reach 25.9, Strength 15.5 | 20.7 |
| Agility and Balance | Balance 13.0, Agility 6.1 | 9.6 |
| Attacking Movement | Anticipation 20.4, Decisions 4.3, Off The Ball 0 | 8.2 |
| Chance Conversion | Anticipation 20.4, Finishing 8.8, Long Shots 6.4, Composure 4.6, three at 0 | 5.7 |
| Shooting | Finishing 8.8, Long Shots 6.4, Technique 0 | 5.1 |
| Final Third | Composure 4.6, Decisions 4.3 | 4.4 |
| Ball Control | Dribbling 9.2, First Touch 2.2, Technique 0 | 3.8 |
| Defensive Positioning, Chance Creation, Passing | one or two small weights | 1.2 to 1.4 |
| Crossing, Aerial | none | 0 |

- **Three attributes the rating values have no focus that is known to train them:** Concentration (15.3), Pressure (20.1, a personality attribute) and Determination (7.1).
- **The roles differ as much.** The key attributes of the wide and overlapping roles (Wing-Back, Wide Forward, Winger, Tracking Winger, Overlapping Centre-Back) average 15 to 17 on the same weights; those of the central playmaking roles (Central Midfielder, Advanced Playmaker, Deep-Lying Playmaker, Attacking Midfielder) average 1 to 2.

## 6. What is not known

- **The attributes of nine focuses:** Ball Retention, Ball Progression, Pressing, Containment, Tackling, Marking, GK Handling, GK Sweeping and GK Distribution.
- **Whether FM27 kept the FM23/24 lists** for the eleven focuses taken from them.
- **How training is shared** between the In Possession role, the Out of Possession role and the focus, and whether a role's key attributes get more than its preferable ones.
- **What "Playing Position" trains,** and whether a role with fewer attributes trains each one harder.
- **Whether a focus works the same at every age.** Older forum posts say Pace and Acceleration hardly rise after about 24 or 25.
- **What each attribute costs in ability at each position,** which decides how much rating a given amount of growth buys.
- **Whether a player complains** about a focus or a role. FM26 users reported unhappiness with Out of Possession training.

## 7. How to close the gaps

- **The nine focuses:** in the game, pick each one for a player and read the attributes that light up. One screenshot each would do.
- **The split between the roles and the focus:** FM27 Match Lab does not run training. A save experiment would: the same young players for a season under different settings, read with FMRTE before and after.

## What was not seen

- The fm-arena thread of harvestgreen22's FM27 training test and eight forum posts on training weights returned "not found"; a SortitoutSI article refused the request. Their tables are not in this document.
- Two long pages were read in part, with the rest summarised by the fetching tool: the FM23/24 focus list comes from such a summary.
- Sports Interactive publishes no list of what a focus or a role trains.

## Sources

1. [FM27 individual training focus and role (MacLibero, 1 November 2026)](https://maclibero.com/blog/individual-training/): the 28 focuses and the grouping of the Out of Possession roles; no attributes.
2. [FM27 Training Guide (allthings.how, updated 30 November 2026)](https://allthings.how/fm27-training-guide/): the four menus, the roles by position, Final Third's attributes.
3. [FM27 Youth Development Research (fm-arena, Troodon)](https://fm-arena.com/threads/fm27-youth-development-research-optimal-u18-u21-training-schedules-progression-guide.549/): the attributes of eight focuses, and the measured figures.
4. [The Ultimate Youth Development Guide (Passion4FM, FM23 or FM24)](https://www.passion4fm.com/football-manager-youth-development-guide/): the older focus list.
5. [Top Tips for Youth Development in FM26 (Sports Interactive)](https://www.footballmanager.com/the-dugout/top-tips-youth-development-fm26): the three slots, the advice by age, Defensive Positioning's attributes.
6. [FM27 training schedules (FMPortugal)](https://fmportugal.net/en/planos-treino-fm27/): the Zergos settings.
7. [FM26 Training Guide (FM Scout, JonasMorais)](https://www.fmscout.com/a-fm26-training-guide-and-schedules-by-jonasmorais.html): "always train a specific position/role".
8. [Football Manager 27 Features (Passion4FM, 15 October 2026)](https://www.passion4fm.com/football-manager-27-features/): the six new focuses, attributes "yet to be discovered".

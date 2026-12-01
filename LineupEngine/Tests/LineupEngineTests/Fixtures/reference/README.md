# Reference files

These two files hold what the old FM26 Python app produced, so that the tests need no Python.

| File | What it is | How it was made |
|---|---|---|
| `rating_reference_fm26.json` | 594 cases: one for each player and active slot of the old app's squad, with the attributes and familiarity that went in and the ratings `rating_calculator.py` gave (in possession, out of possession and combined, as the Python returned them, which rounds them itself, and not rounded further) | written once on 12 November 2026 by `tools/export_rating_reference.py`, from `rating_calculator.py` and `players-current.csv` |
| `fm26_roles.json` | the FM26 role list the old app rated with | a copy of the old app's `docs/FM26_Roles_Attributes.json`, unchanged |

`RatingReferenceTests` reads both: it rates every case with `RatingConfiguration.fm26Reference` and the carried-over profile and holds the result to the Python's (the port check). `RoleCatalogTests` also loads `fm26_roles.json`, to test the reader of the FM26 role list. Nothing else uses them.

The same tool also wrote `Sources/LineupEngine/Resources/rating_tables.json`, the FM26 position weights, role bonuses and thresholds that the carried-over profile reads and the standard profile takes its positional emphasis from.

## Where the Python is now

The old app was removed from the tree at the clean-up (1 December 2026).

- `rating_calculator.py`, `players-current.csv` and `docs/FM26_Roles_Attributes.json` are at the tag `fm26-final`: `git show fm26-final:rating_calculator.py`.
- `tools/export_rating_reference.py` was written on this branch, so it is not at the tag. It is in this branch's history: `git log --diff-filter=D --format=%H -1 -- tools/export_rating_reference.py` names the commit that removed it, and the file is in that commit's parent.

Neither file is to be made again without a reason. Making them again needs the tool and the Python checked out together, and would change what the port check holds the rating core to.

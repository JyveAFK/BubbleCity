# BubbleCity: notes for Claude

- Read [CODEMAP.md](CODEMAP.md) first: what each script does and how they connect. Open only the scripts it points to.
- Read [handover.md](handover.md) for status, rules and open items (never run a build without Jyve's OK, PRs only, explicit types, no `:=`).
- No shadowed names (Jyve): a parameter or local variable never has the same name as a class member, a function or anything else
  that sets off Godot's `SHADOWED_*` warnings, static functions included.
- No GDScript warnings of any kind (Jyve, 2026-12-30). Before opening a PR, run `godot --headless --path . -s tools/check_warnings.gd`: it lists
  every warning and must end in "ALL GOOD". Fix the cause; use `@warning_ignore("...")` only on a single line that means it, such as a whole-number
  division that drops the remainder on purpose. Never turn a warning off in the project settings.
- The city, the vehicles and the pizza game stay apart (Jyve, 2027-01-01): the city (`game/city`, `terrain`, `world`, `traffic`, `air`, `camera`, `sound`,
  `decals`) and the vehicles (`game/kit`, `player`, `models`) never name each other or the game; `game/shared` names only itself. Before opening a PR, run
  `godot --headless --path . -s tools/check_layers.gd`: it must end in "ALL GOOD". How to join them up: CODEMAP.md, "Four parts that stay apart".
- Design: [docs/DESIGN.md](docs/DESIGN.md).
- A PR that adds, moves, renames or repurposes a script must update CODEMAP.md in the same PR.

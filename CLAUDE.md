# BubbleCity: notes for Claude

- Read [CODEMAP.md](CODEMAP.md) first: what each script does and how they connect. Open only the scripts it points to.
- Read [handover.md](handover.md) for status, rules and open items (never run a build without Jyve's OK, PRs only, explicit types, no `:=`).
- No shadowed names (Jyve): a parameter or local variable never has the same name as a class member, a function or anything else
  that sets off Godot's `SHADOWED_*` warnings, static functions included.
- No GDScript warnings of any kind (Jyve, 2026-12-30). Before opening a PR, run `godot --headless --path . -s neon_shared/tools/check_warnings.gd`: it lists
  every warning and must end in "ALL GOOD". Fix the cause; use `@warning_ignore("...")` only on a single line that means it, such as a whole-number
  division that drops the remainder on purpose. Never turn a warning off in the project settings.
- The city, the vehicles and the game stay apart (Jyve, 2027-01-01): `bubble_city/` and `neon_vehicles/` never name each other or `game/`; `neon_shared/` names only
  itself. Before opening a PR, run `godot --headless --path . -s neon_shared/tools/check_layers.gd`: it must end in "ALL GOOD". How to join them up: CODEMAP.md, "Four parts
  that stay apart".
- `neon_vehicles/`, `neon_shared/` and `addons/model_override/`: fixed copies from their own repositories (`parts.cfg`). Never change them here. Make the change there, then bring it in with
  `godot --headless --path . -s neon_shared/tools/parts.gd -- --update=<folder>`. Before opening a PR, run the same without the part after `--`: it must end in "ALL GOOD".
- The pizza game's new home is the private repository NeonPizza (Jyve, 2027-01-01). `game/` is here only until Jyve has checked it there: build nothing new in it, and never
  copy anything from NeonPizza into this repository, which is public.
- Design: [bubble_city/docs/DESIGN.md](bubble_city/docs/DESIGN.md).
- A PR that adds, moves, renames or repurposes a script must update CODEMAP.md in the same PR.

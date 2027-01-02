# BubbleCity: notes for Claude

- Read [CODEMAP.md](CODEMAP.md) first, then the part of [bubble_city/CODEMAP.md](bubble_city/CODEMAP.md) you need. Open only the scripts it points to.
- Read [handover.md](handover.md) for status, rules and open items (never run a build without Jyve's OK, PRs only, explicit types, no `:=`).
- No shadowed names (Jyve): a parameter or local variable never has the same name as a class member, a function or anything else
  that sets off Godot's `SHADOWED_*` warnings, static functions included.
- No GDScript warnings of any kind (Jyve, 2026-12-30). Before opening a PR, run `godot --headless --path . -s neon_shared/tools/check_warnings.gd`: it lists
  every warning and must end in "ALL GOOD". Fix the cause; use `@warning_ignore("...")` only on a single line that means it, such as a whole-number
  division that drops the remainder on purpose. Never turn a warning off in the project settings.
- This is the city alone (Jyve, 2027-01-01): `bubble_city/` never names the vehicles or a game, and `neon_shared/` names only itself. Before opening a PR, run
  `godot --headless --path . -s neon_shared/tools/check_layers.gd`: it must end in "ALL GOOD". How a game joins in: CODEMAP.md, "Four parts that stay apart".
- Vehicle designs go in NeonVehicles, not here (Jyve, 2027-01-02); a game hands them to the city (`TrafficFleet`, `SkyFleet`, `BoatFleet`). The exception is the ferries (`bubble_city/ferries/`), because their decks and ramps have to fit
  the docks. In any doubt about where a vehicle belongs, ask Jyve.
- `neon_shared/` and `addons/model_override/`: fixed copies from NeonShared (`parts.cfg`). Never change them here. Make the change there, then bring it in with
  `godot --headless --path . -s neon_shared/tools/parts.gd -- --update=neon_shared`. Before opening a PR, run the same without the part after `--`: it must end in "ALL GOOD".
- Games hold fixed copies of `bubble_city/` and `addons/land_surveys/`, so everything of the city stays inside those. After a merge here, each game needs a PR to take the new version.
- This repository is public: never copy anything from the private NeonPizza into it.
- Design: [bubble_city/docs/DESIGN.md](bubble_city/docs/DESIGN.md).
- A PR that adds, moves, renames or repurposes a script must update bubble_city/CODEMAP.md in the same PR.

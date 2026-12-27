# BubbleCity: notes for Claude

- Read [CODEMAP.md](CODEMAP.md) first: what each script does and how they connect. Open only the scripts it points to.
- Read [handover.md](handover.md) for status, rules and open items (never run a build without Jyve's OK, PRs only, explicit types, no `:=`).
- No shadowed names (Jyve): a parameter or local variable never has the same name as a class member, a function or anything else
  that sets off Godot's `SHADOWED_*` warnings, static functions included. Check for these warnings before opening a PR.
- Design: [docs/DESIGN.md](docs/DESIGN.md).
- A PR that adds, moves, renames or repurposes a script must update CODEMAP.md in the same PR.

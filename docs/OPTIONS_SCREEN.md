# The options screen, and using it in another game

Jyve picked this layout on 2026-12-29 and may make it the standard for other games too. This page says what the
layout is, how it is made here, and what to copy.

## The layout

One card in the middle of the screen, always the same size:

1. The title, "Options".
2. A row of tabs, always in this order. The open one is light with dark words and a thick edge; the others are dark.
3. The open tab's settings. If they ever don't fit, only this part scrolls.
4. **Back**, across the whole bottom.

The title, the tabs and Back never scroll, so they are always in view.

| Tab | In BubbleCity | In another game |
| --- | --- | --- |
| Sound | Master, music and effects volume | The same |
| Picture | Quality, detail, road reflections, traffic, road vehicles, screen shake, puddles, searchlight shadows, fullscreen | What changes how it looks or how fast it runs |
| Driving | Steering, crashes, spoiled pizzas, vehicle damage | Swap for that game's own play settings, and name the tab after them |
| Controls | Keys and pad, reset, touch buttons, fly camera | The same, without what the game doesn't have |
| Testing | All vehicles, boxes and trinkets | Whatever helps trying things out; leave the tab out if there is nothing |

Swapping Driving is Claude's suggestion; Jyve has only seen the BubbleCity version.

Rules it follows:

- A change is applied and saved at once. There is no Apply button, and Back only closes.
- One setting to a row: its name on the left, the control on the right. Tick boxes have their name beside them.
- A small line under a setting only where its name doesn't say enough.
- A long list (the keys) scrolls by itself, with the tab's other settings beside it, never under it.
- An empty tick box has a light outline; a ticked one is filled and has a tick (`Ui.tick_boxes`, for any theme).
- The keys start with the ones you need first (moving, phone, map, menu). They are only here, not on the title.
- Works by mouse, touch, keys (arrows and Enter) and pad (LB and RB change tab). Esc closes it.

## How it is made

- `game/ui/tabbed_card.gd` (`TabbedCard`): the card, title, tabs, scrolling and Back. It knows nothing about the game.
- `game/ui/options_menu.gd` (`OptionsMenu`, extends `TabbedCard`): the settings, with one function for each tab.
- `neon_shared/ui.gd` (`Ui`): the shared look and the rows: `row`, `options`, `slider`, `check`, `soft`, `side_button`,
  `pick_button`.
- `game/settings/game_settings.gd` (`GameSettings`): the values, and loading, saving and applying them.

There is no scene file; the title and pause menus make the card in code:

```gdscript
nodOptions = OptionsMenu.new()
add_child(nodOptions)
nodOptions.closed.connect(_show_menu)
```

**Add a setting:** give it a variable in `GameSettings`, with a line in both `save_settings` and `load_settings`, then a
row in the tab's function in `options_menu.gd`:

```gdscript
nodColumn.add_child(Ui.check("Puddles on the roads", GameSettings.bolPuddles, func(bolOn: bool) -> void:
	GameSettings.bolPuddles = bolOn
	_changed()))
```

**Add a tab:** one line in `_ready` and its function. The tabs share the width evenly.

```gdscript
_make_language(add_tab("Language"))
```

`add_tab("Controls", 0.0)` makes a tab as wide as the card, for two columns side by side.

## Using it in another game

1. Copy `tabbed_card.gd` and `ui.gd`. If the game already has its own `Ui`, give it `card_style`, `title`, `side_button`
   and `pick_button` instead: that is all the card uses. Colours are the constants at the top of `ui.gd`.
2. Copy `options_menu.gd`, and cut the rows and tabs that game doesn't have.
3. Point what is left at that game's settings script. For the keys it needs `DIC_ACTIONS`, `rebind`, `reset_controls`
   and `binding_text`.
4. Set the project's stretch as here: a 1600 x 900 view, mode `canvas_items`, aspect `expand`. The card is 1100 x 760
   (`VC2_CARD`) and gets smaller if the view is; with another view size, change that number to suit.

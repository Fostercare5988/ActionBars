# ActionBars

Modern action bars for World of Warcraft 1.12.1, with named profiles of what is
on them.

## Features

- **The stock bars as new buttons:** Main (paged by stance, stealth and the bar
  page, as the game does), Bottom Left, Bottom Right, Right, Left and Extra 1, on
  the same action slots and the same keys. Each button redraws only when its
  slot changes: no work every frame.
- **Up to 10 extra bars:** first on the slot pages your class never uses, then
  bars of their own past the 120 action slots. They all hold spells, items,
  macros and equipment sets; drag and drop between any two buttons; each gets its
  keys in Key Bindings.
- **Each button:** cooldown countdown, a red loss-of-control swipe while a stun,
  fear, silence or school lockout blocks its spell, range and mana colours (a red
  icon while the target is out of range, a switch on the page), reagent counts,
  equipped border, auto-attack flash, macro names, key text, tooltips.
- **Keys** work as on the stock bars: holding Shift or something on the cursor
  never moves a button.
- **Countdown numbers on every other cooldown in the game too:** pet and
  stance bars, bags, spellbook, character sheet, and addons that use the
  game's own cooldown sweep. They follow the game's `countdownForCooldowns`
  setting.
- **Profiles:** save what is on every bar under a name and load it again, also
  from Brainwasher when a talent spec changes. Every button is set, items you
  have none of too: such an item is moved from another button that holds it, or
  its button shows it greyed, as an item you ran out of, until it reaches your
  bags (also after a logout). Shift-right-click clears such a button. The profile in use (the last one loaded or saved) is
  marked, and the settings page opens on it.
- **Minimap button:** click it for your profiles: load one (the one in use is
  ticked), save your bars as a new profile, save over the one in use, or delete
  one (you are asked first). Right-click opens the settings; drag it round the
  minimap. A switch on the settings page hides it.
- **Layout:** per bar shown, size, buttons per row, spacing and empty buttons;
  Move bars drags them. Hide the gryphons, the bar art, the bag and menu buttons
  and the stance bar.

Everything is on its page in AddOn Options. Chat commands (they work in macros too):

- `/ab` opens the page (`/actionbars` and `/fbars` do the same).
- `/ab load <name>` loads a profile, `/ab save <name>` saves your bars under that name.

## Requirements

WoW 1.12.1 (build 5875) with **[ClassicAPI](https://github.com/brues-code/ClassicAPI)** loaded.

## Installation

Download `ActionBars.zip` from the
[latest release](https://github.com/Fostercare5988/ActionBars/releases/latest),
extract it into `Interface/AddOns` and enable it in the game's AddOns list. The
folder must contain `Interface/AddOns/ActionBars/ActionBars.toc`. It
replaces ActionBarProfiles and the action bars of Tweaks before 1.0.0:
turn those off.

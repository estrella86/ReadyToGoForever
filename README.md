# ReadyToGoForever

A lightweight World of Warcraft Forever addon that shows a quick summary at the top of your screen:

- **Vendor Sell** — estimated vendor value of items in your backpack and equipped bags, filtered by item quality.
- **Repair** — current repair cost for equipped gear.
- **Hearthstone** — whether you have a Hearthstone and whether its cooldown is ready.

The summary bar can be moved by dragging it with the left mouse button.

## Slash commands

Use `/rtg` or `/readytogo`:

| Command | Description |
| --- | --- |
| `/rtg vpadd <quality>` | Include a quality in the vendor sell total. |
| `/rtg vpremove <quality>` | Exclude a quality from the vendor sell total. |
| `/rtg vplist` | List which qualities are included. |

Supported quality names include `poor`, `common`, `uncommon`, `rare`, and `epic`. Color names are also accepted, such as `gray`, `green`, `blue`, and `purple`.

Poor (gray) items are always included and cannot be removed. By default, the other qualities are excluded.

## Feature Improvement TODOs
- Add an options menu
- Shorten words in bar to symbols or initials to make smaller / more compact.
  - When hearth is ready just a checkmark
- Add more toggle options:
  - Bag spaces left
  - Show current Hearthstone bind location
- Dynamic bar size based on settings selected
- Toggles for symbols vs words
  
## Reported / Known bugs
- Hearthstone timer bug
  - Reproduce: Be in combat with the Hearthstone ready; observe the bar as it refreshes.
  - Expected: It continues to show Hearth ready.
  - Actual: It briefly changes to Hearth 1m, then returns to Hearth ready.
  - Frequency: Consistent during combat

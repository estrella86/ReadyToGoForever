# ReadyToGoForever

A lightweight World of Warcraft Forever addon that shows a quick summary at the top of your screen:

- **Vendor Sell** — estimated vendor value of items in your backpack and equipped bags, filtered by item quality.
- **Repair** — estimated repair cost for equipped gear and repairable items in your bags.
- **Hearthstone** — whether you have a Hearthstone and whether its cooldown is ready.

The summary bar can be moved by dragging it with the left mouse button. It automatically resizes to fit the current summary. Its display mode is saved between sessions and defaults to `compact`.

## Slash commands

Use `/rtg` or `/readytogo`:

| Command | Description |
| --- | --- |
| `/rtg` | Show the summary, followed by your Hearthstone bind location in parentheses. |
| `/rtg help` | Show available commands and quality names. |
| `/rtg vp add <quality>` | Include a quality in the vendor sell total. |
| `/rtg vp remove <quality>` | Exclude a quality from the vendor sell total. |
| `/rtg vp list` | List which qualities are included. |
| `/rtg display list` | Show the current display mode and available modes. |
| `/rtg display compact` | Show icons and values without text labels. |
| `/rtg display words` | Show text labels and values without icons. |
| `/rtg display expanded` | Show icons, text labels, and values. |
| `/rtg debug [on|off]` | Toggle diagnostic logging to chat, including refresh details, repair costs by equipped and bag slot, and Hearthstone cooldown data. |

Invalid commands suggest `/rtg help`. Quality aliases include `poor`/`gray`/`grey`/`trash`, `common`/`white`, `uncommon`/`green`/`greens`, `rare`/`blue`/`blues`, and `epic`/`purple`/`purples`.

Poor (gray) items are always included and cannot be removed. By default, the other qualities are excluded.

In `compact` mode, vendor value uses bag and coin icons, repair cost uses the repair icon, and Hearthstone status uses its item icon with a ready checkmark, red cooldown timer, or red X when no Hearthstone is present. `words` mode shows “Vendor Sell,” “Repair,” and Hearthstone status as text; cooldown time and “No Hearth” are red. `expanded` mode combines the icons with those text labels.

## Test builds

Pushes to `feat/**` and `bugfix/**` branches, and pull requests targeting `main`, build a packaged addon ZIP without uploading it to CurseForge. Download the artifact from the successful GitHub Actions run; it contains the addon package rather than the full repository and is retained for 14 days.

## Feature Improvement TODOs
- Add an options menu
- Add more toggle options:
  - Bag spaces left
- Add a repair estimate option for undiscounted vs. Honored (10% discounted).
- Add hover tooltips to individual bar sections for extra details, including the alternate repair estimate, and the current Hearthstone bind location.

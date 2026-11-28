# Aiko BiS Tracker

A lightweight, compact dungeon loot browser and wishlist tracker built **exclusively for World of Warcraft: Forever** (inspired by KeystoneLoot).

---

## Highlights

* **Built Exclusively for WoW Forever:** Complete drop coverage for all 35 dungeons, including Forever-exclusive instances (*Hall of Thanes*, *Ruins of Lordaeron*, *City of Dalaran*, *Excavation Site: Wetlands*, *The Drowned City*, *Krol'dok Stronghold*, *Alcaz Prison*, *Blackmaw Hold*, *Shaper's Terrace*).
* **Owned Item Tracking:** Automatically displays a green checkmark (`✔ Already collected`) and dims items (40% opacity) that you already have equipped, in your bags, or in your bank.
* **3-Tier Wishlist (Per-Character):**
  * ★ **Tier 1: BiS** (Best in Slot)
  * ❤ **Tier 2: Alternative** (High priority)
  * 👍 **Tier 3: Pre-BiS** (Nice to have / situational)
  * Each character maintains their own independent wishlist.
* **KeystoneLoot-Style Tooltip Integration:** Adds clean, non-intrusive drop source, boss name, tier badge, and collected status to item tooltips in bags, bank, chat links, paperdoll, and dungeon journal.
* **Full Dual-Language Support (EN / RU):**
  * English interface on `enUS` / `enGB` clients.
  * Complete Russian localization on `ruRU` clients without truncation or unsightly ellipses.
* **Minimap & Addon Compartment:** Includes a draggable minimap button (`LibDBIcon`) and native Dragonflight Addon Compartment menu integration.

---

## Slash Commands

You can use `/abt`, `/abis`, `/aikobis`, or `/aikobistracker`:

| Command | Description |
| :--- | :--- |
| `/abt` | Toggle the main tracker window |
| `/abt minimap` | Show or hide the minimap button (account-wide) |
| `/abt tooltip` | Enable or disable item tooltip integration (account-wide) |
| `/abt test` | Run database integrity verification |
| `/abt help` | Display available commands |

---

## Installation

1. Download or clone this repository into your WoW directory:  
   `World of Warcraft\_forever_\Interface\AddOns\AikoBiSTracker`
2. Start or restart the game client.
3. Open the tracker in-game via the minimap button or `/abt`.

---

## License

MIT © Aiko

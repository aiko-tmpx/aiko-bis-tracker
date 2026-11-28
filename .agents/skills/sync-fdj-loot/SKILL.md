---
name: sync-fdj-loot
description: Synchronize AikoBiSTracker loot and bosses database with neighboring ForeverDungeonJournal. Use whenever ForeverDungeonJournal is updated or when auditing loot tables.
---

# Sync FDJ Loot

Synchronizes dungeon bosses and loot drops from `ForeverDungeonJournal` (`../ForeverDungeonJournal/Data/Dungeons.lua`) into `AikoBiSTracker` (`Data/Dungeons.lua`).

## How It Works

1. Reads the neighboring `ForeverDungeonJournal` database at `../ForeverDungeonJournal/Data/Dungeons.lua`.
2. Compares all 35 dungeons, bosses, and drop entries.
3. Automatically detects:
   - Newly added or missing bosses with valid loot.
   - Forever-exclusive custom loot, recipes, random enchantments, and mounts.
   - Blue dungeon trash drops (`allTrash = true`).
4. Maps item slots to AikoBiSTracker filter categories (`TRINKET`, `RING`, `NECK`, `BACK`, `WEAPON`, `CLOTH`, `LEATHER`, `MAIL`, `PLATE`, `RECIPE`, `OTHER`).
5. Validates Lua 5.1 syntax using `luaparse` before writing.

## Commands

```bash
# Preview changes without modifying files (Dry Run):
node scripts/sync-loot.js --dry-run

# Run synchronization:
npm run sync-loot

# Verify integrity and Lua syntax across all addon files:
npm test
```

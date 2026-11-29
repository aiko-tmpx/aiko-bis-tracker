const fs = require('fs');
const path = require('path');
const luaparse = require('luaparse');

const AIKO_DUNGEONS_FILE = path.resolve(__dirname, '../Data/Dungeons.lua');
const FDJ_DUNGEONS_FILE = path.resolve(__dirname, '../../ForeverDungeonJournal/Data/Dungeons.lua');

function isEquippable(slot, quality) {
    if (!slot) return false;
    const s = slot.toLowerCase();

    // Explicit non-equippables
    if (s.includes('consumable') || s.includes('drink') || s.includes('food') || s.includes('potion')) return false;
    if (s.includes('quest item') || s.includes('key')) return false;
    if (s.includes('reagent')) return false;
    if (s.includes('recipe') || s.includes('pattern') || s.includes('plans') || s.includes('schematic') || s.includes('formula') || s === 'blueprint' || s === 'engineering' || s.includes('leatherworking recipe')) return false;
    if (s.includes('bag') || s.includes('quiver') || s.includes('ammo pouch')) return false;
    if (s.includes('projectile') || s.includes('arrow') || s.includes('bullet')) return false;
    if (s === 'mount' || s === 'miscellaneous') return false;

    // Minimum quality green+ (2+)
    if (quality !== undefined && quality < 2) return false;

    const validSlots = [
        'head', 'neck', 'shoulder', 'back', 'chest', 'wrist', 'hands', 'waist', 'legs', 'feet',
        'finger', 'trinket', 'one-hand', 'two-hand', 'main hand', 'off hand', 'held in off-hand',
        'shield', 'ranged', 'bow', 'crossbow', 'gun', 'wand', 'thrown', 'relic', 'libram', 'idol', 'totem'
    ];
    for (const vs of validSlots) {
        if (s.includes(vs)) return true;
    }

    return false;
}

function determineCategory(slot, name) {
    if (!slot) return 'OTHER';
    if (slot === 'Trinket') return 'TRINKET';
    if (slot === 'Finger') return 'RING';
    if (slot === 'Neck') return 'NECK';
    if (slot === 'Back' || slot.startsWith('Back,')) return 'BACK';

    if (slot.endsWith('Cloth')) return 'CLOTH';
    if (slot.endsWith('Leather')) return 'LEATHER';
    if (slot.endsWith('Mail')) return 'MAIL';
    if (slot.endsWith('Plate')) return 'PLATE';

    if (slot.includes('Sword') || slot.includes('Axe') || slot.includes('Mace') ||
        slot.includes('Dagger') || slot.includes('Staff') || slot.includes('Polearm') ||
        slot.includes('Bow') || slot.includes('Crossbow') || slot.includes('Gun') ||
        slot.includes('Wand') || slot.includes('Thrown') || slot.includes('Fist Weapon') ||
        slot.includes('Shield') || slot.includes('Off-hand') || slot.includes('Off-Hand') ||
        slot.includes('Relic') || slot.includes('Idol') || slot.includes('Totem') || slot.includes('Libram')) {
        return 'WEAPON';
    }

    return 'OTHER';
}

function normalizeBossName(name) {
    if (!name) return '';
    let n = name.trim();
    if (n === '\\"Pyromancer\\" Braxton' || n === '"Pyromancer" Braxton') {
        return 'Pyromancer Braxton';
    }
    return n;
}

function parseFDJ(fdjContent) {
    const dungeons = {};
    const lines = fdjContent.split('\n');
    let curDung = null;
    let curBoss = null;
    let inBosses = false;
    let inLoot = false;

    for (let i = 0; i < lines.length; i++) {
        const line = lines[i];
        const trimmed = line.trim();

        const dm = trimmed.match(/^(?:FDJ\.DB|DB)?\["([^"]+)"\]\s*=\s*\{/);
        if (dm) {
            curDung = dm[1];
            dungeons[curDung] = { bosses: [] };
            curBoss = null;
            inBosses = false;
            inLoot = false;
            continue;
        }

        if (trimmed.startsWith('bosses = {')) {
            inBosses = true;
            continue;
        }

        if (inBosses) {
            // Match boss name, taking into account possible escaped characters
            const bm = trimmed.match(/^name\s*=\s*("([^"\\]*(?:\\.[^"\\]*)*)"|'([^'\\]*(?:\\.[^'\\]*)*)')/);
            if (bm && !inLoot) {
                let rawName = bm[2] || bm[3] || '';
                let bossName = normalizeBossName(rawName);

                let npcID = 0;
                for (let j = Math.max(0, i - 2); j < Math.min(lines.length, i + 5); j++) {
                    const idm = lines[j].match(/npcID\s*=\s*(\d+)/);
                    if (idm) {
                        npcID = parseInt(idm[1], 10);
                        break;
                    }
                }
                curBoss = {
                    name: bossName,
                    npcID: npcID,
                    items: []
                };
                if (curDung && dungeons[curDung]) {
                    dungeons[curDung].bosses.push(curBoss);
                }
                continue;
            }

            if (trimmed.startsWith('loot = {')) {
                inLoot = true;
                continue;
            }

            if (inLoot) {
                const itemMatch = trimmed.match(/\{\s*(\d+)\s*,\s*"([^"]+)"\s*,\s*"([^"]*)"\s*,\s*(\d+)/);
                if (itemMatch) {
                    const id = parseInt(itemMatch[1], 10);
                    const name = itemMatch[2];
                    const slot = itemMatch[3];
                    const quality = parseInt(itemMatch[4], 10);

                    // Only equippable character gear
                    if (isEquippable(slot, quality)) {
                        if (curBoss) {
                            curBoss.items.push({
                                id,
                                name,
                                slot,
                                quality,
                                category: determineCategory(slot, name)
                            });
                        }
                    }
                } else if (trimmed.startsWith('},')) {
                    inLoot = false;
                }
            }
        }
    }

    // Filter out bosses with 0 items
    for (let dungName in dungeons) {
        dungeons[dungName].bosses = dungeons[dungName].bosses.filter(b => b.items.length > 0);
    }

    return dungeons;
}

function parseAiko(aikoContent) {
    const dungeons = [];
    const lines = aikoContent.split('\n');
    let currentDungeon = null;
    let currentBoss = null;
    let inItems = false;

    for (let i = 0; i < lines.length; i++) {
        const line = lines[i];
        const trimmed = line.trim();

        // Dungeon header check
        const isDungHeader = trimmed.startsWith('name = "') && lines.slice(i, i + 6).some(l => l.includes('minLevel =') || l.includes('maxLevel ='));
        if (isDungHeader) {
            const nameM = trimmed.match(/^name\s*=\s*"([^"]+)"/);
            const levelM = lines.slice(i, i + 6).find(l => l.includes('level = "'));
            const minM = lines.slice(i, i + 6).find(l => l.includes('minLevel ='));
            const maxM = lines.slice(i, i + 6).find(l => l.includes('maxLevel ='));

            currentDungeon = {
                name: nameM ? nameM[1] : '',
                level: levelM ? levelM.match(/level\s*=\s*"([^"]+)"/)[1] : '',
                minLevel: minM ? parseInt(minM.match(/minLevel\s*=\s*(\d+)/)[1], 10) : 0,
                maxLevel: maxM ? parseInt(maxM.match(/maxLevel\s*=\s*(\d+)/)[1], 10) : 0,
                bosses: []
            };
            dungeons.push(currentDungeon);
            currentBoss = null;
            inItems = false;
            continue;
        }

        // Boss header check
        const isBossHeader = currentDungeon && trimmed.startsWith('name = "') && lines.slice(i, i + 5).some(l => l.includes('npcID =') || l.includes('items = {'));
        if (isBossHeader) {
            const bNameM = trimmed.match(/^name\s*=\s*"([^"]+)"/);
            const npcM = lines.slice(i, i + 5).find(l => l.includes('npcID ='));
            currentBoss = {
                name: bNameM ? bNameM[1] : '',
                npcID: npcM ? parseInt(npcM.match(/npcID\s*=\s*(\d+)/)[1], 10) : 0,
                items: []
            };
            currentDungeon.bosses.push(currentBoss);
            inItems = false;
            continue;
        }

        if (trimmed.startsWith('items = {')) {
            inItems = true;
            continue;
        }

        if (inItems && trimmed.startsWith('{') && trimmed.includes('id =') && trimmed.includes('name =')) {
            const idM = trimmed.match(/id\s*=\s*(\d+)/);
            const nameM = trimmed.match(/name\s*=\s*"([^"]+)"/);
            const slotM = trimmed.match(/slot\s*=\s*"([^"]+)"/);
            const qualM = trimmed.match(/quality\s*=\s*(\d+)/);
            const catM = trimmed.match(/category\s*=\s*"([^"]+)"/);

            if (idM && nameM && currentBoss) {
                const slot = slotM ? slotM[1] : '';
                const quality = qualM ? parseInt(qualM[1], 10) : 3;
                if (isEquippable(slot, quality)) {
                    currentBoss.items.push({
                        id: parseInt(idM[1], 10),
                        name: nameM[1],
                        slot: slot,
                        quality: quality,
                        category: catM ? catM[1] : determineCategory(slot, nameM[1])
                    });
                }
            }
        } else if (inItems && trimmed.startsWith('},')) {
            inItems = false;
        }
    }

    // Filter out bosses with 0 items
    for (const d of dungeons) {
        d.bosses = d.bosses.filter(b => b.items.length > 0);
    }

    return dungeons;
}

function serializeAiko(dungeons) {
    let out = `local ADDON_NAME, NS = ...

-- Category definitions
NS.CATEGORIES = {
    ALL = "All",
    TRINKET = "Trinkets",
    RING = "Rings",
    NECK = "Necks",
    BACK = "Cloaks",
    WEAPON = "Weapons",
    CLOTH = "Cloth",
    LEATHER = "Leather",
    MAIL = "Mail",
    PLATE = "Plate",
    OTHER = "Other",
}

-- Dungeons list (sorted by recommended level)
NS.Dungeons = {
`;

    for (const dung of dungeons) {
        out += `    {\n`;
        out += `        name = "${dung.name}",\n`;
        out += `        level = "${dung.level}",\n`;
        out += `        minLevel = ${dung.minLevel},\n`;
        out += `        maxLevel = ${dung.maxLevel},\n`;
        out += `        bosses = {\n`;

        for (const boss of dung.bosses) {
            out += `            {\n`;
            out += `                name = "${boss.name}",\n`;
            out += `                npcID = ${boss.npcID},\n`;
            out += `                items = {\n`;

            for (const item of boss.items) {
                out += `                    { id = ${item.id}, name = "${item.name}", slot = "${item.slot}", quality = ${item.quality}, category = "${item.category}" },\n`;
            }

            out += `                },\n`;
            out += `            },\n`;
        }

        out += `        },\n`;
        out += `    },\n`;
    }

    out += `}

-- Fast lookup index: itemID -> item details
NS.ItemIndex = {}
for _, dungeon in ipairs(NS.Dungeons) do
    for _, boss in ipairs(dungeon.bosses) do
        for _, item in ipairs(boss.items) do
            if not NS.ItemIndex[item.id] then
                NS.ItemIndex[item.id] = {
                    id = item.id,
                    name = item.name,
                    slot = item.slot,
                    quality = item.quality,
                    category = item.category,
                    dungeon = dungeon.name,
                    boss = boss.name,
                }
            end
        end
    end
end
`;

    return out;
}

function sync() {
    if (!fs.existsSync(FDJ_DUNGEONS_FILE)) {
        console.error(`[ERROR] ForeverDungeonJournal not found at: ${FDJ_DUNGEONS_FILE}`);
        process.exit(1);
    }

    const fdjContent = fs.readFileSync(FDJ_DUNGEONS_FILE, 'utf8');
    const aikoContent = fs.readFileSync(AIKO_DUNGEONS_FILE, 'utf8');

    const fdjDungeons = parseFDJ(fdjContent);
    const aikoDungeons = parseAiko(aikoContent);

    console.log(`=== SYNC REPORT ===`);
    console.log(`Aiko dungeons: ${aikoDungeons.length}`);
    console.log(`FDJ dungeons: ${Object.keys(fdjDungeons).length}`);

    let totalBossesAdded = 0;
    let totalItemsAdded = 0;

    for (const aikoDung of aikoDungeons) {
        const fdjDung = fdjDungeons[aikoDung.name];
        if (!fdjDung) {
            continue;
        }

        // Map existing bosses in Aiko
        const aikoBossMap = new Map();
        for (const b of aikoDung.bosses) {
            aikoBossMap.set(b.name, b);
        }

        // For Sunken Temple: if "Altar Bosses" has the 6 Atal'ai items, we don't need 6 duplicate individual troll bosses
        // Let's check if the individual troll bosses have identical items to Altar Bosses
        const isSunkenTemple = (aikoDung.name === 'Sunken Temple');

        // Iterate FDJ bosses
        for (const fdjBoss of fdjDung.bosses) {
            // In Sunken Temple, skip individual troll bosses (Gasher, Hukku, Loro, Mijan, Zolo, Zul'Lor) in favor of "Altar Bosses"
            if (isSunkenTemple && ['Gasher', 'Hukku', 'Loro', 'Mijan', 'Zolo', "Zul'Lor"].includes(fdjBoss.name)) {
                continue;
            }

            let aikoBoss = aikoBossMap.get(fdjBoss.name);

            if (!aikoBoss) {
                // New boss with items!
                aikoBoss = {
                    name: fdjBoss.name,
                    npcID: fdjBoss.npcID || 0,
                    items: []
                };
                // Insert before Trash Drops if Trash Drops exists
                const trashIdx = aikoDung.bosses.findIndex(b => b.name === 'Trash Drops');
                if (trashIdx !== -1 && fdjBoss.name !== 'Trash Drops') {
                    aikoDung.bosses.splice(trashIdx, 0, aikoBoss);
                } else {
                    aikoDung.bosses.push(aikoBoss);
                }
                aikoBossMap.set(aikoBoss.name, aikoBoss);
                totalBossesAdded++;
                console.log(`  [+BOSS] ${aikoDung.name} -> "${aikoBoss.name}" (npcID: ${aikoBoss.npcID})`);
            }

            // Existing item IDs for this boss
            const existingItemIds = new Set(aikoBoss.items.map(it => it.id));

            for (const fdjItem of fdjBoss.items) {
                if (!existingItemIds.has(fdjItem.id)) {
                    aikoBoss.items.push(fdjItem);
                    existingItemIds.add(fdjItem.id);
                    totalItemsAdded++;
                    console.log(`  [+ITEM] ${aikoDung.name} -> ${aikoBoss.name} -> [${fdjItem.id}] "${fdjItem.name}" (${fdjItem.slot}, Q${fdjItem.quality})`);
                }
            }
        }
    }

    // Final cleanup: remove any bosses that have 0 equippable items
    for (const d of aikoDungeons) {
        d.bosses = d.bosses.filter(b => b.items.length > 0);
    }

    console.log(`\nSync Summary: Added ${totalBossesAdded} bosses and ${totalItemsAdded} items.`);

    // Generate updated Lua
    const newLua = serializeAiko(aikoDungeons);

    // Validate with luaparse
    try {
        luaparse.parse(newLua, { luaVersion: '5.1' });
        console.log('[PASS] Generated Lua syntax is 100% valid Lua 5.1.');
    } catch (e) {
        console.error(`[FAIL] Syntax validation error at line ${e.line}, col ${e.column}: ${e.message}`);
        process.exit(1);
    }

    const isDryRun = process.argv.includes('--dry-run') || process.argv.includes('--check');
    if (!isDryRun) {
        fs.writeFileSync(AIKO_DUNGEONS_FILE, newLua, 'utf8');
        console.log(`[SUCCESS] Written updated database to ${AIKO_DUNGEONS_FILE}`);
    } else {
        console.log(`[DRY RUN] No files modified.`);
    }
}

sync();

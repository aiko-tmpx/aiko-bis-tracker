local ADDON_NAME, NS = ...

local FilterService = {}
NS.FilterService = FilterService

-- Primary armor and weapon capability per class in Classic / Forever
FilterService.CLASS_RULES = {
    WARRIOR = {
        armor = { MAIL = true, PLATE = true },
        weapons = { "Axe", "Sword", "Mace", "Polearm", "Dagger", "Fist", "Staff", "Shield", "Bow", "Crossbow", "Gun", "Thrown" },
    },
    PALADIN = {
        armor = { MAIL = true, PLATE = true },
        weapons = { "Axe", "Sword", "Mace", "Polearm", "Shield", "Libram" },
    },
    HUNTER = {
        armor = { LEATHER = true, MAIL = true },
        weapons = { "Axe", "Sword", "Dagger", "Polearm", "Staff", "Fist", "Bow", "Crossbow", "Gun" },
    },
    ROGUE = {
        armor = { LEATHER = true },
        weapons = { "Dagger", "Sword", "Mace", "Fist", "Bow", "Crossbow", "Gun", "Thrown" },
    },
    PRIEST = {
        armor = { CLOTH = true },
        weapons = { "Dagger", "Mace", "Staff", "Wand", "Held In Off-hand" },
    },
    SHAMAN = {
        armor = { LEATHER = true, MAIL = true },
        weapons = { "Axe", "Mace", "Dagger", "Staff", "Fist", "Shield", "Held In Off-hand", "Totem" },
    },
    MAGE = {
        armor = { CLOTH = true },
        weapons = { "Dagger", "Staff", "Sword", "Wand", "Held In Off-hand" },
    },
    WARLOCK = {
        armor = { CLOTH = true },
        weapons = { "Dagger", "Staff", "Sword", "Wand", "Held In Off-hand" },
    },
    DRUID = {
        armor = { LEATHER = true },
        weapons = { "Dagger", "Mace", "Staff", "Polearm", "Fist", "Held In Off-hand", "Idol" },
    },
}

-- Literal equipment slots (Singular Character Sheet standard)
FilterService.SLOT_OPTIONS = {
    { key = "ALL", label = "All" },
    { key = "HEAD", label = "Head" },
    { key = "NECK", label = "Neck" },
    { key = "SHOULDER", label = "Shoulder" },
    { key = "BACK", label = "Back" },
    { key = "CHEST", label = "Chest" },
    { key = "WRIST", label = "Wrist" },
    { key = "HAND", label = "Hand" },
    { key = "WAIST", label = "Waist" },
    { key = "LEG", label = "Leg" },
    { key = "FOOT", label = "Foot" },
    { key = "RING", label = "Ring" },
    { key = "TRINKET", label = "Trinket" },
    { key = "WEAPON", label = "Weapon" },
}

-- Tier 1 token class groups (matching ForeverDungeonJournal TierSets.lua)
local TIER_TOKEN_CLASSES = {
    TIER_WARDEN = { HUNTER = true, MAGE = true, DRUID = true },
    TIER_SENTINEL = { PALADIN = true, ROGUE = true, PRIEST = true },
    TIER_HARBINGER = { WARRIOR = true, SHAMAN = true, WARLOCK = true },
}

-- Check if item can be equipped by class
function FilterService.CanClassEquipItem(classKey, item)
    if not classKey or classKey == "ALL" then return true end
    local rules = FilterService.CLASS_RULES[classKey]
    if not rules then return true end

    local cat = item.category
    if TIER_TOKEN_CLASSES[cat] then
        return TIER_TOKEN_CLASSES[cat][classKey] == true
    end
    if cat == "CLOTH" or cat == "LEATHER" or cat == "MAIL" or cat == "PLATE" then
        return rules.armor[cat] == true
    end

    if cat == "WEAPON" then
        local slotText = item.slot or ""
        for _, allowed in ipairs(rules.weapons) do
            if string.find(slotText, allowed) then
                return true
            end
        end
        return false
    end

    if cat == "TRINKET" or cat == "RING" or cat == "NECK" or cat == "BACK" or (item.slot and item.slot:find("Head")) then
        return true
    end

    return false
end

-- Match item to literal equipment slot
function FilterService.ItemMatchesSlot(item, slotKey)
    if not slotKey or slotKey == "ALL" then return true end
    local slot = item.slot or ""
    local cat = item.category or ""

    if slotKey == "HEAD" then return slot:find("Head", 1, true) ~= nil end
    if slotKey == "NECK" then return cat == "NECK" or slot:find("Neck", 1, true) ~= nil end
    if slotKey == "SHOULDER" then return slot:find("Shoulder", 1, true) ~= nil end
    if slotKey == "BACK" then return cat == "BACK" or slot:find("Back", 1, true) ~= nil end
    if slotKey == "CHEST" then return slot:find("Chest", 1, true) ~= nil end
    if slotKey == "WRIST" then return slot:find("Wrist", 1, true) ~= nil end
    if slotKey == "HAND" then return cat ~= "WEAPON" and (slot:find("Hands", 1, true) ~= nil or slot:find("Hand", 1, true) ~= nil) end
    if slotKey == "WAIST" then return slot:find("Waist", 1, true) ~= nil end
    if slotKey == "LEG" then return slot:find("Leg", 1, true) ~= nil end
    if slotKey == "FOOT" then return slot:find("Feet", 1, true) ~= nil or slot:find("Foot", 1, true) ~= nil end
    if slotKey == "RING" then return cat == "RING" or slot:find("Finger", 1, true) ~= nil or slot:find("Ring", 1, true) ~= nil end
    if slotKey == "TRINKET" then return cat == "TRINKET" or slot:find("Trinket", 1, true) ~= nil end

    if slotKey == "WEAPON" then
        return cat == "WEAPON"
            or slot:find("Weapon", 1, true) ~= nil
            or slot:find("Main Hand", 1, true) ~= nil
            or slot:find("One-Hand", 1, true) ~= nil
            or slot:find("Two-Hand", 1, true) ~= nil
            or slot:find("Ranged", 1, true) ~= nil
            or slot:find("Relic", 1, true) ~= nil
            or slot:find("Shield", 1, true) ~= nil
            or slot:find("Off-hand", 1, true) ~= nil
            or slot:find("Off Hand", 1, true) ~= nil
            or slot:find("Bow", 1, true) ~= nil
            or slot:find("Gun", 1, true) ~= nil
            or slot:find("Crossbow", 1, true) ~= nil
            or slot:find("Wand", 1, true) ~= nil
            or slot:find("Thrown", 1, true) ~= nil
            or slot:find("Dagger", 1, true) ~= nil
            or slot:find("Sword", 1, true) ~= nil
            or slot:find("Mace", 1, true) ~= nil
            or slot:find("Axe", 1, true) ~= nil
            or slot:find("Staff", 1, true) ~= nil
            or slot:find("Polearm", 1, true) ~= nil
            or slot:find("Fist", 1, true) ~= nil
            or slot:find("Totem", 1, true) ~= nil
            or slot:find("Idol", 1, true) ~= nil
            or slot:find("Libram", 1, true) ~= nil
    end

    return false
end

-- Filter dungeon items and return grouped by boss
function FilterService.FilterDungeonBosses(dungeon, options)
    local relevantBosses = {}
    local totalItemCount = 0
    local wishlistCount = 0

    local classKey = options.classKey or "ALL"
    local slotKey = options.slotKey or "ALL"
    local search = options.search and options.search:lower() or ""
    local wishlistOnly = options.wishlistOnly == true
    local favorites = AikoBiSTrackerCharDB and AikoBiSTrackerCharDB.favorites or {}

    for _, boss in ipairs(dungeon.bosses or {}) do
        local matchingItems = {}

        for _, item in ipairs(boss.items or {}) do
            local pass = true

            -- Filter out recipes and non-gear
            if item.category == "RECIPE" or item.category == "OTHER" then
                pass = false
            end

            -- BiS Quality Filter: only Rare (3) and Epic (4+) by default!
            -- Greens are only shown if explicitly searched or in wishlist
            if pass and item.quality and item.quality < 3 and search == "" and not wishlistOnly then
                pass = false
            end

            -- Wishlist filter
            if pass and wishlistOnly and not favorites[item.id] then
                pass = false
            end

            -- Literal equipment slot filter
            if pass and slotKey ~= "ALL" and not FilterService.ItemMatchesSlot(item, slotKey) then
                pass = false
            end

            -- Class equipment filter
            if pass and classKey ~= "ALL" and not FilterService.CanClassEquipItem(classKey, item) then
                pass = false
            end

            -- Search filter
            if pass and search ~= "" then
                local nameMatch = (item.name or ""):lower():find(search, 1, true)
                local bossMatch = (boss.name or ""):lower():find(search, 1, true)
                local slotMatch = (item.slot or ""):lower():find(search, 1, true)
                if not nameMatch and not bossMatch and not slotMatch then
                    pass = false
                end
            end

            if pass then
                if favorites[item.id] then
                    wishlistCount = wishlistCount + 1
                end
                table.insert(matchingItems, {
                    id = item.id,
                    name = item.name,
                    slot = item.slot,
                    quality = item.quality,
                    category = item.category,
                    boss = boss.name,
                    dungeon = dungeon.name,
                })
            end
        end

        if #matchingItems > 0 then
            table.insert(relevantBosses, {
                name = boss.name,
                items = matchingItems,
            })
            totalItemCount = totalItemCount + #matchingItems
        end
    end

    return relevantBosses, totalItemCount, wishlistCount
end

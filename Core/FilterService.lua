local ADDON_NAME, NS = ...

local FilterService = {}
NS.FilterService = FilterService

-- Primary armor and weapon/off-hand rules per class in Classic / Forever
-- Weapon subClassID (classID == 2):
--   0=Axe1H, 1=Axe2H, 2=Bow, 3=Gun, 4=Mace1H, 5=Mace2H, 6=Polearm,
--   7=Sword1H, 8=Sword2H, 10=Staff, 13=Fist, 15=Dagger, 16=Thrown, 18=Crossbow, 19=Wand
-- Off-hand / Relic subClassID (classID == 4):
--   6=Shield, 7=Libram, 8=Idol, 9=Totem; heldInOffhand via itemEquipLoc == "INVTYPE_HOLDABLE"
local GetItemInfoInstantFn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

FilterService.CLASS_RULES = {
    WARRIOR = {
        armor = { MAIL = true, PLATE = true },
        weaponSub = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true, [10] = true, [13] = true, [15] = true, [16] = true, [18] = true },
        offhandSub = { [6] = true },
    },
    PALADIN = {
        armor = { MAIL = true, PLATE = true },
        weaponSub = { [0] = true, [1] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true },
        offhandSub = { [6] = true, [7] = true },
        holdable = true,
    },
    HUNTER = {
        armor = { LEATHER = true, MAIL = true },
        weaponSub = { [0] = true, [1] = true, [2] = true, [3] = true, [6] = true, [7] = true, [8] = true, [10] = true, [13] = true, [15] = true, [18] = true },
        offhandSub = {},
    },
    ROGUE = {
        armor = { LEATHER = true },
        weaponSub = { [0] = true, [2] = true, [3] = true, [4] = true, [7] = true, [13] = true, [15] = true, [16] = true, [18] = true },
        offhandSub = {},
    },
    PRIEST = {
        armor = { CLOTH = true },
        weaponSub = { [4] = true, [10] = true, [15] = true, [19] = true },
        offhandSub = {},
        holdable = true,
    },
    SHAMAN = {
        armor = { LEATHER = true, MAIL = true },
        weaponSub = { [0] = true, [1] = true, [4] = true, [5] = true, [10] = true, [13] = true, [15] = true },
        offhandSub = { [6] = true, [9] = true },
        holdable = true,
    },
    MAGE = {
        armor = { CLOTH = true },
        weaponSub = { [7] = true, [10] = true, [15] = true, [19] = true },
        offhandSub = {},
        holdable = true,
    },
    WARLOCK = {
        armor = { CLOTH = true },
        weaponSub = { [7] = true, [10] = true, [15] = true, [19] = true },
        offhandSub = {},
        holdable = true,
    },
    DRUID = {
        armor = { LEATHER = true },
        weaponSub = { [4] = true, [5] = true, [6] = true, [10] = true, [13] = true, [15] = true },
        offhandSub = { [8] = true },
        holdable = true,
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
        if not GetItemInfoInstantFn or not item.id then return false end
        local _, _, _, itemEquipLoc, _, classID, subClassID = GetItemInfoInstantFn(item.id)
        if not classID then return false end
        if classID == 2 then
            return rules.weaponSub[subClassID] == true
        end
        if classID == 4 then
            if itemEquipLoc == "INVTYPE_HOLDABLE" then
                return rules.holdable == true
            end
            return rules.offhandSub[subClassID] == true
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

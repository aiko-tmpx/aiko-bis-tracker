local ADDON_NAME, NS = ...

local MatrixView = {}
NS.MatrixView = MatrixView

local UI_CONFIG = {
    HEADER_HEIGHT = 52,
    BOSS_ROW_HEIGHT = 44,
    ITEM_BUTTON_SIZE = 36,
    ITEM_GAP = 5,
    ITEMS_PER_ROW = 6,
    CARD_GAP = 6,
}
NS.MatrixConfig = UI_CONFIG

local HEADER_HEIGHT = UI_CONFIG.HEADER_HEIGHT
local BOSS_ROW_HEIGHT = UI_CONFIG.BOSS_ROW_HEIGHT
local ITEM_BUTTON_SIZE = UI_CONFIG.ITEM_BUTTON_SIZE
local ITEM_GAP = UI_CONFIG.ITEM_GAP
local ITEMS_PER_ROW = UI_CONFIG.ITEMS_PER_ROW
local CARD_GAP = UI_CONFIG.CARD_GAP
local HEART_TEXTURE = "Interface\\AddOns\\AikoBiSTracker\\Assets\\heart.tga"

-- High-contrast vibrant rarity colors calibrated to authentic Blizzard palette
local VIBRANT_QUALITY_COLORS = {
    [0] = { r = 0.62, g = 0.62, b = 0.62 }, -- Poor (#9d9d9d)
    [1] = { r = 0.95, g = 0.95, b = 0.95 }, -- Common (#ffffff)
    [2] = { r = 0.10, g = 0.90, b = 0.10 }, -- Uncommon (#1eff00)
    [3] = { r = 0.00, g = 0.40, b = 0.95 }, -- Rare (Authentic Blizzard #0070dd)
    [4] = { r = 0.50, g = 0.10, b = 0.95 }, -- Epic (Authentic Blizzard #a335ee)
    [5] = { r = 1.00, g = 0.48, b = 0.00 }, -- Legendary (#ff8000)
}

local function GetVibrantQualityColor(quality)
    local c = VIBRANT_QUALITY_COLORS[quality]
    if c then return c.r, c.g, c.b end
    if GetItemQualityColor then
        return GetItemQualityColor(quality or 3)
    end
    return 0.5, 0.5, 0.5
end

-- Thematic dungeon icons mapping (Dragonflight/Baganator style)
local DUNGEON_ICONS = {
    ["Blackrock"]   = "Interface\\Icons\\Spell_Fire_Volcano",
    ["Scholomance"] = "Interface\\Icons\\Spell_Shadow_DarkSummoning",
    ["Stratholme"]  = "Interface\\Icons\\Spell_Shadow_DeathScream",
    ["Dire Maul"]   = "Interface\\Icons\\Achievement_Reputation_Ogre",
    ["Sunken"]      = "Interface\\Icons\\INV_Misc_Head_Dragon_Green",
    ["Maraudon"]    = "Interface\\Icons\\INV_Misc_Gem_Emerald_01",
    ["Zul'Farrak"]  = "Interface\\Icons\\INV_Misc_Idol_02",
    ["Razorfen"]    = "Interface\\Icons\\INV_Misc_MonsterClaw_04",
    ["Scarlet"]     = "Interface\\Icons\\Spell_Holy_PrayerOfHealing",
    ["Shadowfang"]  = "Interface\\Icons\\Spell_Shadow_UnholyFrenzy",
    ["Wailing"]     = "Interface\\Icons\\Spell_Nature_Regeneration",
    ["Deadmines"]   = "Interface\\Icons\\INV_Pick_02",
    ["Gnomeregan"]  = "Interface\\Icons\\INV_Misc_Gear_08",
    ["Uldaman"]     = "Interface\\Icons\\INV_Misc_Rune_06",
    ["Alcaz"]       = "Interface\\Icons\\INV_Misc_Key_03",
    ["Blackmaw"]    = "Interface\\Icons\\Ability_Racial_BearForm",
    ["Ragefire"]    = "Interface\\Icons\\Spell_Fire_Fire",
    ["Stockade"]    = "Interface\\Icons\\INV_Misc_Key_01",
    ["Shaper"]      = "Interface\\Icons\\Ability_Mount_Raptor",
    ["Krol'dok"]    = "Interface\\Icons\\Spell_Shadow_Twilight",
    ["Drowned"]     = "Interface\\Icons\\INV_Misc_MonsterHead_02",
    ["Dalaran"]     = "Interface\\Icons\\Spell_Arcane_TeleportDalaran",
    ["Wetlands"]    = "Interface\\Icons\\Ability_Hunter_Pet_Crocolisk",
    ["Blackfathom"] = "Interface\\Icons\\INV_Misc_NagaMale",
    ["Lordaeron"]   = "Interface\\Icons\\INV_Shield_1H_Lordaeron_D_01",
    ["Thanes"]      = "Interface\\Icons\\INV_Misc_Head_Dwarf_01",
    ["Onyxia"]      = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
    ["Molten Core"] = "Interface\\Icons\\Spell_Fire_LavaSpawn",
}

local function GetDungeonIcon(name)
    if not name then return "Interface\\Icons\\INV_Misc_GroupLooking" end
    for keyword, icon in pairs(DUNGEON_ICONS) do
        if string.find(name, keyword, 1, true) then
            return icon
        end
    end
    return "Interface\\Icons\\INV_Misc_GroupLooking"
end

-- Collapsed state store
NS.collapsedDungeons = {}

-- Returns true if at least one dungeon is currently expanded
function NS.HasExpandedDungeons()
    local dungeons = NS.Dungeons or {}
    for _, d in ipairs(dungeons) do
        if not (NS.collapsedDungeons and NS.collapsedDungeons[d.name]) then
            return true
        end
    end
    return false
end
NS.AreAllDungeonsExpanded = NS.HasExpandedDungeons

function NS.ToggleCollapseAll(collapse)
    for _, dungeon in ipairs(NS.Dungeons or {}) do
        NS.collapsedDungeons[dungeon.name] = collapse
    end
    if AikoBiSTrackerCharDB then
        AikoBiSTrackerCharDB.collapsedDungeons = NS.collapsedDungeons
    end
    if NS.MatrixView and NS.MatrixView.Refresh then
        NS.MatrixView.Refresh()
    end
end

-- Tier configurations and KeystoneLoot textures
-- Note: in KeystoneLoot assets, tier_must is the Gold Star, tier_bis is the Red Heart, tier_nice is the Flame
local TIER_TEXTURES = {
    [1] = "Interface\\AddOns\\AikoBiSTracker\\Assets\\tier_must", -- Gold Star (Best in Slot)
    [2] = "Interface\\AddOns\\AikoBiSTracker\\Assets\\tier_bis",  -- Red Heart (Must have)
    [3] = "Interface\\AddOns\\AikoBiSTracker\\Assets\\tier_nice", -- Flame (Nice to have)
}

local TIER_NAMES = {
    [1] = "Best in Slot",
    [2] = "Must have",
    [3] = "Nice to have",
}

function NS.GetFavoriteTier(itemID)
    if not (AikoBiSTrackerCharDB and AikoBiSTrackerCharDB.favorites) then return nil end
    local tier = AikoBiSTrackerCharDB.favorites[itemID]
    if tier == true then return 1 end
    return tier
end

function NS.SetFavoriteTier(itemID, tier)
    if not AikoBiSTrackerCharDB then return end
    AikoBiSTrackerCharDB.favorites = AikoBiSTrackerCharDB.favorites or {}
    AikoBiSTrackerCharDB.favorites[itemID] = tier
    if NS.MatrixView and NS.MatrixView.Refresh then
        NS.MatrixView.Refresh()
    end
end

-- Toggle favorite helper (default to BiS)
function NS.ToggleFavorite(itemID)
    if not AikoBiSTrackerCharDB then return end
    local current = NS.GetFavoriteTier(itemID)
    if current then
        NS.SetFavoriteTier(itemID, nil)
    else
        NS.SetFavoriteTier(itemID, 1)
    end
end

-- Context menu for selecting item favorite tier (Right-click, clean Blizzlike radio text)
local function OpenItemContextMenu(btn)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    MenuUtil.CreateContextMenu(btn, function(owner, rootDescription)
        local L = NS.L or {}
        rootDescription:CreateTitle(L["Set Favorite"] or "Set Favorite")

        local currentTier = NS.GetFavoriteTier(btn.itemID)

        rootDescription:CreateRadio(
            L["Best in Slot"] or "Best in Slot",
            function() return currentTier == 1 end,
            function()
                NS.SetFavoriteTier(btn.itemID, 1)
            end
        )

        rootDescription:CreateRadio(
            L["Must have"] or "Must have",
            function() return currentTier == 2 end,
            function()
                NS.SetFavoriteTier(btn.itemID, 2)
            end
        )

        rootDescription:CreateRadio(
            L["Nice to have"] or "Nice to have",
            function() return currentTier == 3 end,
            function()
                NS.SetFavoriteTier(btn.itemID, 3)
            end
        )

        if currentTier then
            rootDescription:CreateDivider()
            rootDescription:CreateButton(L["Remove"] or "Remove", function()
                NS.SetFavoriteTier(btn.itemID, nil)
            end)
        end
    end)
end

-- Check if item is owned (equipped, in bags, or in bank)
function NS.IsItemOwned(itemID)
    if not itemID then return false end
    return C_Item.IsEquippedItem(itemID) or (C_Item.GetItemCount(itemID, true) > 0)
end

-- Unified BiS Tooltip Renderer (KeystoneLoot style)
function NS.AddTooltipLines(tooltip, itemID, dungeonName, bossName, isInternal)
    if not itemID then return end

    local info = NS.ItemIndex and NS.ItemIndex[itemID]
    dungeonName = dungeonName or (info and info.dungeon)
    bossName = bossName or (info and info.boss)
    local tier = NS.GetFavoriteTier(itemID)

    -- For external tooltips: only show if item is a favorite OR has a known drop source in our DB
    if not isInternal and not tier and not info then
        return
    end

    local L = NS.L or {}
    local locDungeon = dungeonName and NS.LocDungeon(dungeonName)
    local locBoss = bossName and NS.LocBoss(bossName)

    tooltip:AddLine(" ")
    tooltip:AddLine("|cffA330C9Aiko BiS Tracker|r")

    if tier and TIER_NAMES[tier] and TIER_TEXTURES[tier] then
        local colorStr = (tier == 1 and "cffffd100") or (tier == 2 and "cffff4060") or "cff00ff00"
        local tierLabel = L[TIER_NAMES[tier]] or TIER_NAMES[tier]
        tooltip:AddLine(string.format("|T%s:14:14:0:0|t |%s%s|r", TIER_TEXTURES[tier], colorStr, tierLabel))
    end

    if locDungeon and locBoss then
        tooltip:AddLine(string.format("|A:questlog-questtypeicon-dungeon:14:14:0:0|a |cffffd100%s - %s|r", locDungeon, locBoss))
    elseif locBoss then
        tooltip:AddLine(string.format("|A:questlog-questtypeicon-dungeon:14:14:0:0|a |cffffd100%s|r", locBoss))
    end

    if NS.IsItemOwned(itemID) then
        tooltip:AddLine(string.format("|A:common-icon-checkmark:14:14:0:0|a |cff00ff00%s|r", L["Already collected"] or "Already collected"))
    end

    if isInternal then
        tooltip:AddLine(string.format("|cff808080%s|r", L["Right-Click: Set tier"] or "Right-Click: Set tier"))
    end
end

-- Create a clean item button inside a boss row (crisp 36x36)
local function CreateItemButton(parent, index)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(ITEM_BUTTON_SIZE, ITEM_BUTTON_SIZE)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    -- Cropped icon (10% zoom, 2px inset)
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.10, 0.90, 0.10, 0.90)
    btn.icon = icon

    -- Native Dragonflight rounded quality border (2px outset, dual pass for rich vibrancy)
    local iconBorder = btn:CreateTexture(nil, "OVERLAY", nil, 1)
    iconBorder:SetPoint("TOPLEFT", btn, "TOPLEFT", -2, 2)
    iconBorder:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 2, -2)
    iconBorder:SetAtlas("Professions-Slot-Frame")
    iconBorder:SetBlendMode("BLEND")
    btn.IconBorder = iconBorder
    btn.border = iconBorder

    -- Second pass (ADD mode on same hollow frame) to double color intensity and ignite brightness
    local iconBorderGlow = btn:CreateTexture(nil, "OVERLAY", nil, 2)
    iconBorderGlow:SetPoint("TOPLEFT", btn, "TOPLEFT", -2, 2)
    iconBorderGlow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 2, -2)
    iconBorderGlow:SetAtlas("Professions-Slot-Frame")
    iconBorderGlow:SetBlendMode("ADD")
    btn.IconBorderGlow = iconBorderGlow

    -- Subtle hover highlight
    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.2)

    -- Favorite tier badge: 18x18 at (5, 5) top right
    local tierBadge = btn:CreateTexture(nil, "OVERLAY", nil, 7)
    tierBadge:SetSize(18, 18)
    tierBadge:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 5, 5)
    tierBadge:Hide()
    btn.tierBadge = tierBadge

    -- Owned checkmark (from KeystoneLoot): 18x18 at (-4, 4) top left
    local ownedCheck = btn:CreateTexture(nil, "OVERLAY", nil, 7)
    ownedCheck:SetSize(18, 18)
    ownedCheck:SetPoint("TOPLEFT", btn, "TOPLEFT", -4, 4)
    ownedCheck:SetAtlas("common-icon-checkmark")
    ownedCheck:Hide()
    btn.ownedCheck = ownedCheck

    -- Tooltip & Click
    btn:SetScript("OnEnter", function(self)
        if not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip.AikoBiSTrackerInternal = true
        GameTooltip:SetItemByID(self.itemID)
        NS.AddTooltipLines(GameTooltip, self.itemID, self.dungeonName, self.bossName, true)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip.AikoBiSTrackerInternal = nil
        GameTooltip:Hide()
    end)

    btn:SetScript("OnClick", function(self, button)
        if not self.itemID then return end
        if button == "RightButton" then
            OpenItemContextMenu(self)
        elseif IsModifierKeyDown and IsModifierKeyDown() then
            local link = (C_Item and C_Item.GetItemInfo and select(2, C_Item.GetItemInfo(self.itemID))) or (GetItemInfo and select(2, GetItemInfo(self.itemID)))
            if link and HandleModifiedItemClick then
                HandleModifiedItemClick(link)
            end
        end
    end)

    return btn
end

-- Get or create an item button inside a boss row
local function GetBossItemButton(bossRow, index)
    if not bossRow.itemButtons[index] then
        bossRow.itemButtons[index] = CreateItemButton(bossRow, index)
    end
    return bossRow.itemButtons[index]
end

-- Get or create a boss sub-row inside a dungeon card (Flat Blizzlike, full-width)
local function GetBossRow(dungeonRow, index)
    if not dungeonRow.bossRows[index] then
        local f = CreateFrame("Frame", nil, dungeonRow)
        f:SetHeight(44)
        f:EnableMouse(true)

        -- Full-width zebra background
        local zebra = f:CreateTexture(nil, "BACKGROUND")
        zebra:SetAllPoints()
        f.zebra = zebra

        -- Soft hover highlight
        local hover = f:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.04)
        f.hover = hover

        -- 1px divider line at the bottom (black with alpha = 0.35)
        local divider = f:CreateTexture(nil, "BORDER")
        divider:SetHeight(1)
        divider:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        divider:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        divider:SetColorTexture(0, 0, 0, 0.35)
        f.divider = divider

        -- Boss Icon: 18x18 px, 18px left indentation
        local icon = f:CreateTexture(nil, "ARTWORK")
        icon:SetSize(18, 18)
        icon:SetPoint("LEFT", f, "LEFT", 18, 0)
        f.icon = icon

        -- Boss Name font: 13 px, warm light gray (0.88, 0.86, 0.82), 9px from icon
        local name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        local fontPath, _, fontFlags = name:GetFont()
        if fontPath then
            name:SetFont(fontPath, 13, fontFlags)
        end
        name:SetPoint("LEFT", icon, "RIGHT", 9, 0)
        name:SetTextColor(0.88, 0.86, 0.82)
        name:SetWidth(170)
        name:SetJustifyH("LEFT")
        name:SetWordWrap(false)
        f.name = name

        f:SetScript("OnEnter", function(self)
            self.name:SetTextColor(1.0, 1.0, 1.0)
        end)
        f:SetScript("OnLeave", function(self)
            self.name:SetTextColor(0.88, 0.86, 0.82)
        end)

        f.itemButtons = {}
        dungeonRow.bossRows[index] = f
    end
    return dungeonRow.bossRows[index]
end

-- Create a dungeon card frame (Flat container without nested outer borders)
local function CreateDungeonRow(parent)
    local row = CreateFrame("Frame", nil, parent)

    -- Clickable Accordion Header Banner
    local banner = CreateFrame("Button", nil, row)
    banner:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    banner:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
    banner:SetHeight(HEADER_HEIGHT)
    banner:RegisterForClicks("LeftButtonUp")

    -- Thematic warm dark-gold gradient banner
    local bannerBg = banner:CreateTexture(nil, "BACKGROUND")
    bannerBg:SetAllPoints()
    bannerBg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bannerBg:SetGradient("HORIZONTAL", CreateColor(0.24, 0.17, 0.05, 0.85), CreateColor(0.08, 0.08, 0.09, 0.95))
    banner.bg = bannerBg

    -- Top 1px subtle bronze/gold highlight
    local topLine = banner:CreateTexture(nil, "ARTWORK")
    topLine:SetHeight(1)
    topLine:SetPoint("TOPLEFT", banner, "TOPLEFT", 0, 0)
    topLine:SetPoint("TOPRIGHT", banner, "TOPRIGHT", 0, 0)
    topLine:SetColorTexture(0.35, 0.28, 0.14, 0.85)
    banner.topLine = topLine

    -- Bottom 1px subtle bronze/gold line
    local botLine = banner:CreateTexture(nil, "ARTWORK")
    botLine:SetHeight(1)
    botLine:SetPoint("BOTTOMLEFT", banner, "BOTTOMLEFT", 0, 0)
    botLine:SetPoint("BOTTOMRIGHT", banner, "BOTTOMRIGHT", 0, 0)
    botLine:SetColorTexture(0.22, 0.18, 0.10, 0.85)
    banner.botLine = botLine

    -- Thematic Dungeon Icon Frame (38x38 with native rounded border at LEFT 12px)
    local iconFrame = CreateFrame("Frame", nil, banner)
    iconFrame:SetSize(38, 38)
    iconFrame:SetPoint("LEFT", banner, "LEFT", 12, 0)
    banner.iconFrame = iconFrame

    local dungeonIcon = iconFrame:CreateTexture(nil, "ARTWORK")
    dungeonIcon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 2, -2)
    dungeonIcon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -2, 2)
    dungeonIcon:SetTexCoord(0.10, 0.90, 0.10, 0.90)
    banner.dungeonIcon = dungeonIcon

    local iconBorder = iconFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    iconBorder:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", -2, 2)
    iconBorder:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", 2, -2)
    iconBorder:SetAtlas("Professions-Slot-Frame")
    iconBorder:SetVertexColor(0.55, 0.45, 0.30)
    banner.iconBorder = iconBorder

    -- Dungeon Name (Large, crisp)
    local titleText = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    titleText:SetPoint("LEFT", iconFrame, "RIGHT", 12, 0)
    titleText:SetJustifyH("LEFT")
    banner.titleText = titleText

    -- Tier badges container on banner (★ N  ❤ N  👍 N)
    local function CreateBannerBadge(parent, tier)
        local badge = CreateFrame("Frame", nil, parent)
        badge:SetSize(32, 20)

        local icon = badge:CreateTexture(nil, "OVERLAY")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", badge, "LEFT", 0, 0)
        icon:SetTexture(TIER_TEXTURES[tier])
        badge.icon = icon

        local count = badge:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        count:SetPoint("LEFT", icon, "RIGHT", 3, 0)
        count:SetTextColor(1.0, 0.82, 0.0)
        badge.count = count

        badge:Hide()
        return badge
    end

    banner.badges = {
        [1] = CreateBannerBadge(banner, 1),
        [2] = CreateBannerBadge(banner, 2),
        [3] = CreateBannerBadge(banner, 3),
    }

    -- Right Metadata (Level only in Blizzard gold)
    local infoText = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    infoText:SetPoint("RIGHT", banner, "RIGHT", -16, 0)
    infoText:SetJustifyH("RIGHT")
    banner.infoText = infoText

    -- Full-banner hover highlight
    local highlight = banner:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 0.82, 0, 0.06)

    -- Separator line under banner
    local headerLine = row:CreateTexture(nil, "ARTWORK")
    headerLine:SetHeight(1)
    headerLine:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -HEADER_HEIGHT)
    headerLine:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -HEADER_HEIGHT)
    headerLine:SetColorTexture(0.20, 0.18, 0.14, 0.9)
    row.headerLine = headerLine

    banner:SetScript("OnEnter", function(self)
        if self.bg.SetGradient then
            self.bg:SetGradient("HORIZONTAL", CreateColor(0.32, 0.22, 0.08, 0.95), CreateColor(0.12, 0.12, 0.14, 0.98))
        else
            self.bg:SetColorTexture(0.16, 0.14, 0.10, 0.95)
        end
    end)
    banner:SetScript("OnLeave", function(self)
        if self.bg.SetGradient then
            self.bg:SetGradient("HORIZONTAL", CreateColor(0.24, 0.17, 0.05, 0.85), CreateColor(0.08, 0.08, 0.09, 0.95))
        else
            self.bg:SetColorTexture(0.12, 0.10, 0.08, 0.95)
        end
    end)

    row.banner = banner
    row.bossRows = {}
    return row
end

-- Initialize MatrixView
function MatrixView.Init(parentFrame)
    MatrixView.parent = parentFrame
    MatrixView.rows = {}

    local container = parentFrame.Inset or parentFrame
    local scrollFrame = CreateFrame("ScrollFrame", "AikoBiSTrackerScrollFrame", container, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", container, "TOPLEFT", 2, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -23, 4)

    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(scrollFrame:GetWidth() or 561, 1)
    scrollFrame:SetScrollChild(content)

    -- Native Dragonflight MinimalScrollBar
    local scrollBar = CreateFrame("EventFrame", "AikoBiSTrackerScrollBar", container, "MinimalScrollBar")
    scrollBar:SetPoint("TOPRIGHT", container, "TOPRIGHT", -9, -4)
    scrollBar:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -9, 4)

    local oldBar = _G["AikoBiSTrackerScrollFrameScrollBar"]
    if oldBar then oldBar:Hide() end

    ScrollUtil.InitScrollFrameWithScrollBar(scrollFrame, scrollBar)

    MatrixView.scrollFrame = scrollFrame
    MatrixView.scrollBar = scrollBar
    MatrixView.content = content
end

-- Refresh and render the matrix grouped by boss
function MatrixView.Refresh()
    if not MatrixView.content then return end

    local scrollWidth = MatrixView.scrollFrame and MatrixView.scrollFrame:GetWidth()
    MatrixView.content:SetWidth((scrollWidth and scrollWidth > 100) and scrollWidth or 561)

    if AikoBiSTrackerCharDB and AikoBiSTrackerCharDB.collapsedDungeons then
        NS.collapsedDungeons = AikoBiSTrackerCharDB.collapsedDungeons
    end

    local options = NS.CurrentFilterOptions or {
        classKey = "ROGUE",
        slotKey = "ALL",
        search = "",
        sortBy = "LVL_DESC",
        tab = "dungeons",
    }

    local dungeons = NS.Dungeons or {}
    local filteredList = {}

    for _, dungeon in ipairs(dungeons) do
        local relevantBosses, totalItems, wishlistCount = NS.FilterService.FilterDungeonBosses(dungeon, {
            classKey = options.classKey,
            slotKey = options.slotKey,
            search = options.search,
            wishlistOnly = (options.tab == "wishlist"),
        })

        if #relevantBosses > 0 then
            table.insert(filteredList, {
                data = dungeon,
                bosses = relevantBosses,
                totalItems = totalItems,
                wishlistCount = wishlistCount,
            })
        end
    end

    -- Sorting
    local sortBy = options.sortBy or "LVL_DESC"
    table.sort(filteredList, function(a, b)
        if sortBy == "LVL_DESC" then
            if a.data.maxLevel ~= b.data.maxLevel then
                return a.data.maxLevel > b.data.maxLevel
            end
            return a.data.name < b.data.name
        elseif sortBy == "LVL_ASC" then
            if a.data.minLevel ~= b.data.minLevel then
                return a.data.minLevel < b.data.minLevel
            end
            return a.data.name < b.data.name
        else
            return a.data.name < b.data.name
        end
    end)

    local totalVisibleItems = 0
    local currentY = 0

    for i, entry in ipairs(filteredList) do
        local row = MatrixView.rows[i]
        if not row then
            row = CreateDungeonRow(MatrixView.content)
            MatrixView.rows[i] = row
        end

        local d = entry.data
        local bosses = entry.bosses
        local totalItems = entry.totalItems
        local wishlistCount = entry.wishlistCount
        local isCollapsed = (NS.collapsedDungeons[d.name] == true)

        totalVisibleItems = totalVisibleItems + totalItems

        row.banner.titleText:SetText(NS.LocDungeon(d.name))
        row.banner.dungeonIcon:SetTexture(GetDungeonIcon(d.name))
        row.banner.infoText:SetText(string.format("|cffffd100%s|r", d.level or "??"))

        -- Wishlist favorite badges on banner (★ N  ❤ N  👍 N)
        local tierCounts = { [1] = 0, [2] = 0, [3] = 0 }
        for _, boss in ipairs(bosses) do
            for _, item in ipairs(boss.items) do
                local tier = NS.GetFavoriteTier(item.id)
                if tier and tierCounts[tier] then
                    tierCounts[tier] = tierCounts[tier] + 1
                end
            end
        end

        local lastAnchor = row.banner.titleText
        local isFirst = true
        for tier = 1, 3 do
            local badge = row.banner.badges[tier]
            local c = tierCounts[tier]
            if c > 0 then
                badge.count:SetText(tostring(c))
                badge:ClearAllPoints()
                if isFirst then
                    badge:SetPoint("LEFT", lastAnchor, "RIGHT", 10, 0)
                    isFirst = false
                else
                    badge:SetPoint("LEFT", lastAnchor, "RIGHT", 8, 0)
                end
                badge:SetWidth(16 + 3 + badge.count:GetStringWidth())
                badge:Show()
                lastAnchor = badge
            else
                badge:Hide()
            end
        end

        -- Banner click logic (Click to toggle, Shift+Click to toggle all)
        row.banner:SetScript("OnClick", function()
            if IsShiftKeyDown() then
                NS.ToggleCollapseAll(not isCollapsed)
            else
                NS.collapsedDungeons[d.name] = not isCollapsed
                if AikoBiSTrackerCharDB then
                    AikoBiSTrackerCharDB.collapsedDungeons = NS.collapsedDungeons
                end
                MatrixView.Refresh()
            end
        end)

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", MatrixView.content, "TOPLEFT", 0, -currentY)
        row:SetPoint("RIGHT", MatrixView.content, "RIGHT", 0, 0)
        row:Show()

        if isCollapsed then
            row.headerLine:Hide()
            row:SetHeight(HEADER_HEIGHT)
            for bIdx = 1, #row.bossRows do
                row.bossRows[bIdx]:Hide()
            end
            currentY = currentY + HEADER_HEIGHT + CARD_GAP
        else
            row.headerLine:Show()
            local bossOffsetY = HEADER_HEIGHT

            for bIdx, bossData in ipairs(bosses) do
                local bossRow = GetBossRow(row, bIdx)
                bossRow.name:SetText(NS.LocBoss(bossData.name))
                bossRow.name:SetTextColor(0.88, 0.86, 0.82)

                -- Icon: DungeonSkull or Greed Coin for Trash (18x18 px, native Blizzard colors)
                bossRow.icon:SetSize(18, 18)
                if string.find(bossData.name or "", "Trash") then
                    bossRow.icon:SetAtlas("lootroll-icon-greed")
                else
                    bossRow.icon:SetAtlas("DungeonSkull")
                end

                -- Full-width zebra background (r=0.11, g=0.10, b=0.09 even / r=0.15, g=0.14, b=0.13 odd)
                if (bIdx % 2 == 0) then
                    bossRow.zebra:SetColorTexture(0.11, 0.10, 0.09, 0.85)
                else
                    bossRow.zebra:SetColorTexture(0.15, 0.14, 0.13, 0.85)
                end

                bossRow.divider:Show()

                -- Multi-row item calculation (items per row, 44px row height)
                local numItems = #bossData.items
                local numLines = math.max(1, math.ceil(numItems / ITEMS_PER_ROW))
                local bossRowHeight = (numLines == 1) and BOSS_ROW_HEIGHT or (BOSS_ROW_HEIGHT + (numLines - 1) * (ITEM_BUTTON_SIZE + ITEM_GAP))

                bossRow:ClearAllPoints()
                bossRow:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -bossOffsetY)
                bossRow:SetPoint("RIGHT", row, "RIGHT", 0, 0)
                bossRow:SetHeight(bossRowHeight)

                -- Keep boss icon & name aligned (at top if items wrap to 2+ lines, else centered)
                bossRow.icon:ClearAllPoints()
                bossRow.name:ClearAllPoints()
                if numLines > 1 then
                    bossRow.icon:SetPoint("TOPLEFT", bossRow, "TOPLEFT", 18, -14)
                    bossRow.name:SetPoint("LEFT", bossRow.icon, "RIGHT", 9, 0)
                else
                    bossRow.icon:SetPoint("LEFT", bossRow, "LEFT", 18, 0)
                    bossRow.name:SetPoint("LEFT", bossRow.icon, "RIGHT", 9, 0)
                end
                bossRow:Show()

                -- Place item buttons aligned from RIGHT to LEFT, reading left-to-right (gap 5px, right offset 12px)
                for itemIdx = 1, numItems do
                    local btn = GetBossItemButton(bossRow, itemIdx)
                    local rowIdx = math.floor((itemIdx - 1) / ITEMS_PER_ROW)
                    local colInRow = (itemIdx - 1) % ITEMS_PER_ROW
                    local itemsInThisRow = math.min(ITEMS_PER_ROW, numItems - rowIdx * ITEMS_PER_ROW)
                    local colFromRight = (itemsInThisRow - 1) - colInRow

                    btn:ClearAllPoints()
                    btn:SetPoint("TOPRIGHT", bossRow, "TOPRIGHT", -12 - colFromRight * (ITEM_BUTTON_SIZE + ITEM_GAP), -4 - rowIdx * (ITEM_BUTTON_SIZE + ITEM_GAP))

                    local item = bossData.items[itemIdx]
                    btn.itemID = item.id
                    btn.bossName = bossData.name
                    btn.dungeonName = d.name

                    local iconTex = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item.id) or GetItemIcon(item.id)
                    btn.icon:SetTexture(iconTex or "Interface\\Icons\\INV_Misc_QuestionMark")

                    local r, g, b = GetVibrantQualityColor(item.quality or 3)
                    if btn.IconBorder then
                        btn.IconBorder:SetVertexColor(r, g, b)
                    end
                    if btn.IconBorderGlow then
                        btn.IconBorderGlow:SetVertexColor(r, g, b)
                    end

                    local tier = NS.GetFavoriteTier(item.id)
                    if tier and TIER_TEXTURES[tier] then
                        btn.tierBadge:SetTexture(TIER_TEXTURES[tier])
                        btn.tierBadge:Show()
                    else
                        btn.tierBadge:Hide()
                    end

                    local isOwned = NS.IsItemOwned(item.id)
                    if isOwned then
                        btn.ownedCheck:Show()
                        btn.icon:SetAlpha(0.4)
                        if btn.IconBorder then btn.IconBorder:SetAlpha(0.6) end
                        if btn.IconBorderGlow then btn.IconBorderGlow:SetAlpha(0.3) end
                    else
                        btn.ownedCheck:Hide()
                        btn.icon:SetAlpha(1.0)
                        if btn.IconBorder then btn.IconBorder:SetAlpha(1.0) end
                        if btn.IconBorderGlow then btn.IconBorderGlow:SetAlpha(1.0) end
                    end

                    btn:Show()
                end

                for itemIdx = numItems + 1, #bossRow.itemButtons do
                    bossRow.itemButtons[itemIdx].itemID = nil
                    bossRow.itemButtons[itemIdx]:Hide()
                end

                bossOffsetY = bossOffsetY + bossRowHeight
            end

            -- Hide unused boss sub-rows
            for bIdx = #bosses + 1, #row.bossRows do
                row.bossRows[bIdx]:Hide()
            end

            local totalCardHeight = bossOffsetY
            row:SetHeight(totalCardHeight)
            currentY = currentY + totalCardHeight + CARD_GAP
        end
    end

    -- Hide unused dungeon card rows
    for j = #filteredList + 1, #MatrixView.rows do
        MatrixView.rows[j]:Hide()
    end

    MatrixView.content:SetHeight(math.max(currentY, 1))

    if NS.UpdateStatusText then
        NS.UpdateStatusText(totalVisibleItems, #filteredList)
    end
    if NS.UpdateToggleAllButton then
        NS.UpdateToggleAllButton()
    end
end

-- Global Tooltip Hook (bags, chat links, character frame, dungeon journal, etc.)
local function OnTooltipSetItemGlobal(tooltip, tooltipData)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then
        return
    end
    if tooltip.AikoBiSTrackerInternal then
        return
    end
    if AikoBiSTrackerDB and AikoBiSTrackerDB.showTooltips == false then
        return
    end

    local itemID = tooltipData and tooltipData.id
    if not itemID and tooltip.GetItem then
        local _, link = tooltip:GetItem()
        if link then
            itemID = tonumber(link:match("item:(%d+)"))
        end
    end

    if itemID then
        NS.AddTooltipLines(tooltip, itemID, nil, nil, false)
    end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnTooltipSetItemGlobal)
elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
        OnTooltipSetItemGlobal(tooltip)
    end)
    if ItemRefTooltip and ItemRefTooltip.HookScript then
        ItemRefTooltip:HookScript("OnTooltipSetItem", function(tooltip)
            OnTooltipSetItemGlobal(tooltip)
        end)
    end
end

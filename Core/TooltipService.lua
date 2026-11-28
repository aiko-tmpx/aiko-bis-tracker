local ADDON_NAME, NS = ...

local TooltipService = {}
NS.TooltipService = TooltipService

-- Unified BiS Tooltip Renderer (KeystoneLoot style)
function TooltipService.AddTooltipLines(tooltip, itemID, dungeonName, bossName, isInternal)
    if not itemID then return end

    local info = NS.ItemIndex and NS.ItemIndex[itemID]
    dungeonName = dungeonName or (info and info.dungeon)
    bossName = bossName or (info and info.boss)
    local tier = NS.GetFavoriteTier and NS.GetFavoriteTier(itemID)

    -- For external tooltips: only show if item is a favorite OR has a known drop source in our DB
    if not isInternal and not tier and not info then
        return
    end

    local L = NS.L or {}
    local locDungeon = dungeonName and NS.LocDungeon and NS.LocDungeon(dungeonName) or dungeonName
    local locBoss = bossName and NS.LocBoss and NS.LocBoss(bossName) or bossName

    tooltip:AddLine(" ")
    tooltip:AddLine("|cffA330C9Aiko BiS Tracker|r")

    local tierNames = NS.TIER_NAMES or {}
    local tierTextures = NS.TIER_TEXTURES or {}

    if tier and tierNames[tier] and tierTextures[tier] then
        local colorStr = (tier == 1 and "cffffd100") or (tier == 2 and "cffff4060") or "cff00ff00"
        local tierLabel = L[tierNames[tier]] or tierNames[tier]
        tooltip:AddLine(string.format("|T%s:14:14:0:0|t |%s%s|r", tierTextures[tier], colorStr, tierLabel))
    end

    if locDungeon and locBoss then
        tooltip:AddLine(string.format("|A:questlog-questtypeicon-dungeon:14:14:0:0|a |cffffd100%s - %s|r", locDungeon, locBoss))
    elseif locBoss then
        tooltip:AddLine(string.format("|A:questlog-questtypeicon-dungeon:14:14:0:0|a |cffffd100%s|r", locBoss))
    end

    if NS.IsItemOwned and NS.IsItemOwned(itemID) then
        tooltip:AddLine(string.format("|A:common-icon-checkmark:14:14:0:0|a |cff00ff00%s|r", L["Already collected"] or "Already collected"))
    end

    if isInternal then
        tooltip:AddLine(string.format("|cff808080%s|r", L["Right-Click: Set tier"] or "Right-Click: Set tier"))
    end
end
NS.AddTooltipLines = TooltipService.AddTooltipLines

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
        TooltipService.AddTooltipLines(tooltip, itemID, nil, nil, false)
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

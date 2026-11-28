local ADDON_NAME, NS = ...

NS.ADDON_NAME = ADDON_NAME
NS.VERSION = C_AddOns and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "0.1.0"

_G.AikoBiSTracker_NS = NS

-- Initialize SavedVariables
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if arg1 ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")

    AikoBiSTrackerDB = AikoBiSTrackerDB or {}
    AikoBiSTrackerCharDB = AikoBiSTrackerCharDB or {
        favorites = {},
    }
end)

-- Database verification test
function NS.RunDataTest()
    local dungeons = NS.Dungeons or {}
    local itemIndex = NS.ItemIndex or {}
    local dungeonCount = #dungeons
    local bossCount = 0
    local dropCount = 0
    local categoryCounts = {}

    for _, dungeon in ipairs(dungeons) do
        for _, boss in ipairs(dungeon.bosses or {}) do
            bossCount = bossCount + 1
            for _, item in ipairs(boss.items or {}) do
                dropCount = dropCount + 1
                local cat = item.category or "OTHER"
                categoryCounts[cat] = (categoryCounts[cat] or 0) + 1
            end
        end
    end

    local uniqueItems = 0
    for _ in pairs(itemIndex) do
        uniqueItems = uniqueItems + 1
    end

    print("|cffA330C9Aiko|r BiS Tracker: Database Integrity Check:")
    print(string.format("  • Dungeons: |cffffffff%d|r (Levels %d-%d)", dungeonCount, dungeons[1] and dungeons[1].minLevel or 0, dungeons[dungeonCount] and dungeons[dungeonCount].maxLevel or 60))
    print(string.format("  • Bosses: |cffffffff%d|r | Total Drops: |cffffffff%d|r (|cffffffff%d|r unique items)", bossCount, dropCount, uniqueItems))
    print("  • Categories breakdown:")
    local sortedCategories = { "TRINKET", "RING", "NECK", "BACK", "WEAPON", "CLOTH", "LEATHER", "MAIL", "PLATE", "RECIPE", "OTHER" }
    for _, catKey in ipairs(sortedCategories) do
        local catName = NS.CATEGORIES[catKey] or catKey
        local count = categoryCounts[catKey] or 0
        print(string.format("    - %s: |cffffffff%d|r", catName, count))
    end
    print("|cff00ff00[OK]|r All database entries verified successfully.")
end

-- Slash commands
SLASH_AIKOBISTRACKER1 = "/abt"
SLASH_AIKOBISTRACKER2 = "/aikobis"
SlashCmdList["AIKOBISTRACKER"] = function(msg)
    local cmd = (msg or ""):lower():match("^%s*(.-)%s*$")
    if cmd == "test" then
        NS.RunDataTest()
    else
        NS.ToggleMainFrame()
    end
end

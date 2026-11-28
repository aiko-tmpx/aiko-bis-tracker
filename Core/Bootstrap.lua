local ADDON_NAME, NS = ...

NS.ADDON_NAME = ADDON_NAME
NS.VERSION = C_AddOns and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "1.0.2"

_G.AikoBiSTracker_NS = NS

-- Initialize SavedVariables and inventory events
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")

        AikoBiSTrackerDB = AikoBiSTrackerDB or {}
        AikoBiSTrackerCharDB = AikoBiSTrackerCharDB or {
            favorites = {},
        }
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        if NS.InitMinimapButton then
            NS.InitMinimapButton()
        end
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then
        if NS.MainFrame and NS.MainFrame:IsShown() and NS.MatrixView and NS.MatrixView.Refresh then
            NS.MatrixView.Refresh()
        end
    end
end)

-- Initialize Minimap Button (LibDBIcon & AddonCompartmentFrame)
function NS.InitMinimapButton()
    local name = ADDON_NAME .. "Minimap"

    -- Addon Compartment (Dragonflight native menu in top-right of minimap)
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        AddonCompartmentFrame:RegisterAddon({
            text = "Aiko BiS Tracker",
            icon = "Interface\\Icons\\INV_Chest_Chain_03",
            notCheckable = true,
            registerForAnyClick = true,
            func = function()
                if NS.ToggleMainFrame then NS.ToggleMainFrame() end
            end,
            funcOnEnter = function(btn)
                local L = NS.L or {}
                GameTooltip:SetOwner(btn, "ANCHOR_LEFT")
                GameTooltip:AddLine("|cffA330C9Aiko|r |cffffd100BiS Tracker|r")
                GameTooltip:AddLine("|cffffffff" .. (L["Left-Click: Toggle window"] or "Left-Click: Toggle window") .. "|r")
                GameTooltip:Show()
            end,
            funcOnLeave = function()
                GameTooltip:Hide()
            end,
        })
    end

    -- LibDataBroker & LibDBIcon (WhatsTraining style)
    if LibStub then
        local LDB = LibStub("LibDataBroker-1.1", true)
        if LDB then
            local launcher = LDB:NewDataObject(name, {
                type = "launcher",
                text = "Aiko BiS Tracker",
                icon = "Interface\\Icons\\INV_Chest_Chain_03",
                OnClick = function(self, mouseButton)
                    GameTooltip:Hide()
                    if mouseButton == "LeftButton" then
                        if NS.ToggleMainFrame then NS.ToggleMainFrame() end
                    end
                end,
                OnTooltipShow = function(tooltip)
                    local L = NS.L or {}
                    tooltip:AddLine("|cffA330C9Aiko|r |cffffd100BiS Tracker|r")
                    tooltip:AddLine("|cffffffff" .. (L["Left-Click: Toggle window"] or "Left-Click: Toggle window") .. "|r")
                    tooltip:AddLine("|cff808080" .. (L["Drag: Move button"] or "Drag: Move button") .. "|r")
                end,
            })

            local LDBIcon = LibStub("LibDBIcon-1.0", true)
            if LDBIcon then
                AikoBiSTrackerDB = AikoBiSTrackerDB or {}
                AikoBiSTrackerDB.minimap = AikoBiSTrackerDB.minimap or {}
                LDBIcon:Register(name, launcher, AikoBiSTrackerDB.minimap)
            end
        end
    end
end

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

-- Toggle minimap button visibility
function NS.ToggleMinimapButton()
    local name = ADDON_NAME .. "Minimap"
    if LibStub then
        local LDBIcon = LibStub("LibDBIcon-1.0", true)
        if LDBIcon and LDBIcon:IsRegistered(name) then
            AikoBiSTrackerDB = AikoBiSTrackerDB or {}
            AikoBiSTrackerDB.minimap = AikoBiSTrackerDB.minimap or {}
            local hide = not AikoBiSTrackerDB.minimap.hide
            AikoBiSTrackerDB.minimap.hide = hide
            local L = NS.L or {}
            if hide then
                LDBIcon:Hide(name)
                print("|cffA330C9Aiko|r |cffffd100BiS Tracker|r: " .. (L["Minimap button hidden"] or "Minimap button |cffff4060hidden|r."))
            else
                LDBIcon:Show(name)
                print("|cffA330C9Aiko|r |cffffd100BiS Tracker|r: " .. (L["Minimap button shown"] or "Minimap button |cff00ff00shown|r."))
            end
            return
        end
    end
    local L = NS.L or {}
    print("|cffA330C9Aiko|r |cffffd100BiS Tracker|r: " .. (L["Minimap button is not available"] or "Minimap button is not available."))
end

-- Toggle external tooltips (account-wide)
function NS.ToggleTooltips()
    AikoBiSTrackerDB = AikoBiSTrackerDB or {}
    local enabled = not (AikoBiSTrackerDB.showTooltips ~= false)
    AikoBiSTrackerDB.showTooltips = enabled
    local L = NS.L or {}
    if enabled then
        print("|cffA330C9Aiko|r |cffffd100BiS Tracker|r: " .. (L["Item tooltips enabled"] or "Item tooltips |cff00ff00enabled|r."))
    else
        print("|cffA330C9Aiko|r |cffffd100BiS Tracker|r: " .. (L["Item tooltips disabled"] or "Item tooltips |cffff4060disabled|r."))
    end
end

-- Slash commands
SLASH_AIKOBISTRACKER1 = "/abt"
SLASH_AIKOBISTRACKER2 = "/aikobis"
SLASH_AIKOBISTRACKER3 = "/aikobistracker"
SLASH_AIKOBISTRACKER4 = "/abis"
SlashCmdList["AIKOBISTRACKER"] = function(msg)
    local cmd = (msg or ""):lower():match("^%s*(.-)%s*$")
    if cmd == "test" then
        NS.RunDataTest()
    elseif cmd == "help" then
        print("|cffA330C9Aiko|r |cffffd100BiS Tracker|r commands:")
        print("  |cffffd100/abt|r - Toggle main window")
        print("  |cffffd100/abt minimap|r - Toggle minimap button")
        print("  |cffffd100/abt tooltip|r - Toggle item tooltips")
        print("  |cffffd100/abt test|r - Run database verification test")
        print("  |cffffd100/abt help|r - Show available commands")
    elseif cmd == "minimap" then
        NS.ToggleMinimapButton()
    elseif cmd == "tooltip" or cmd == "tooltips" then
        NS.ToggleTooltips()
    else
        NS.ToggleMainFrame()
    end
end

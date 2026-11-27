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

-- Slash command
SLASH_AIKOBISTRACKER1 = "/abt"
SLASH_AIKOBISTRACKER2 = "/aikobis"
SlashCmdList["AIKOBISTRACKER"] = function(msg)
    print("|cff00ccffAikoBiSTracker|r: Type /abt or click the minimap icon to open.")
end

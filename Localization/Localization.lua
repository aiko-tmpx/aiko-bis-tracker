local ADDON_NAME, NS = ...

-- Translation metatable with English baseline fallback
local L = setmetatable({}, {
    __index = function(t, key)
        return key
    end
})

NS.L = L
NS.DungeonLocales = {}
NS.BossLocales = {}

-- Localize dungeon name with graceful fallbacks
function NS.LocDungeon(name)
    if not name then return "" end
    if NS.DungeonLocales[name] then
        return NS.DungeonLocales[name]
    end
    -- Fallback to ForeverDungeonJournal if present
    if _G.ForeverDungeonJournal_NS then
        local FDJ = _G.ForeverDungeonJournal_NS
        local loc = GetLocale()
        if FDJ.ContentLocales and FDJ.ContentLocales[loc] and FDJ.ContentLocales[loc].dungeons then
            local d = FDJ.ContentLocales[loc].dungeons[name]
            if d and d.name then return d.name end
        end
    end
    return name
end

-- Localize boss name with graceful fallbacks
function NS.LocBoss(name)
    if not name then return "" end
    if NS.BossLocales[name] then
        return NS.BossLocales[name]
    end
    -- Fallback to ForeverDungeonJournal if present
    if _G.ForeverDungeonJournal_NS then
        local FDJ = _G.ForeverDungeonJournal_NS
        local loc = GetLocale()
        if FDJ.ContentLocales and FDJ.ContentLocales[loc] and FDJ.ContentLocales[loc].bosses then
            local b = FDJ.ContentLocales[loc].bosses[name]
            if b then return b end
        end
    end
    return name
end

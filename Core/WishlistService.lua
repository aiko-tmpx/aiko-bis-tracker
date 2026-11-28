local ADDON_NAME, NS = ...

local WishlistService = {}
NS.WishlistService = WishlistService

-- Tier configurations and KeystoneLoot textures
-- Note: in KeystoneLoot assets, tier_must is the Gold Star, tier_bis is the Red Heart, tier_nice is the Flame
NS.TIER_TEXTURES = {
    [1] = "Interface\\AddOns\\AikoBiSTracker\\Assets\\tier_must", -- Gold Star (Best in Slot)
    [2] = "Interface\\AddOns\\AikoBiSTracker\\Assets\\tier_bis",  -- Red Heart (Must have)
    [3] = "Interface\\AddOns\\AikoBiSTracker\\Assets\\tier_nice", -- Flame (Nice to have)
}

NS.TIER_NAMES = {
    [1] = "Best in Slot",
    [2] = "Must have",
    [3] = "Nice to have",
}

function WishlistService.GetFavoriteTier(itemID)
    if not (AikoBiSTrackerCharDB and AikoBiSTrackerCharDB.favorites) then return nil end
    local tier = AikoBiSTrackerCharDB.favorites[itemID]
    if tier == true then return 1 end
    return tier
end
NS.GetFavoriteTier = WishlistService.GetFavoriteTier

function WishlistService.SetFavoriteTier(itemID, tier)
    if not AikoBiSTrackerCharDB then return end
    AikoBiSTrackerCharDB.favorites = AikoBiSTrackerCharDB.favorites or {}
    AikoBiSTrackerCharDB.favorites[itemID] = tier
    if NS.MatrixView and NS.MatrixView.Refresh then
        NS.MatrixView.Refresh()
    end
end
NS.SetFavoriteTier = WishlistService.SetFavoriteTier

function WishlistService.ToggleFavorite(itemID)
    if not AikoBiSTrackerCharDB then return end
    local current = WishlistService.GetFavoriteTier(itemID)
    if current then
        WishlistService.SetFavoriteTier(itemID, nil)
    else
        WishlistService.SetFavoriteTier(itemID, 1)
    end
end
NS.ToggleFavorite = WishlistService.ToggleFavorite

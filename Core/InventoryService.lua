local ADDON_NAME, NS = ...

local InventoryService = {}
NS.InventoryService = InventoryService

-- Check if item is owned (equipped, in bags, or in bank)
function InventoryService.IsItemOwned(itemID)
    if not itemID then return false end
    if C_Item and C_Item.IsEquippedItem and C_Item.IsEquippedItem(itemID) then
        return true
    end
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(itemID, true) > 0
    end
    if GetItemCount then
        return GetItemCount(itemID, true) > 0
    end
    return false
end
NS.IsItemOwned = InventoryService.IsItemOwned

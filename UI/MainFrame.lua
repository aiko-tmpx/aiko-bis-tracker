local ADDON_NAME, NS = ...

local UI_CONFIG = {
    FRAME_WIDTH = 600,
    FRAME_HEIGHT = 560,
    HEADER_HEIGHT = 52,
    BOSS_ROW_HEIGHT = 44,
    ITEM_BUTTON_SIZE = 36,
    TOOLBAR_HEIGHT = 26,
    DROPDOWN_CLASS_WIDTH = 105,
    DROPDOWN_SLOT_WIDTH = 110,
    DROPDOWN_SORT_WIDTH = 165,
    TOGGLE_BTN_WIDTH = 100,
    TOGGLE_BTN_HEIGHT = 22,
}
NS.MainConfig = UI_CONFIG

local MAIN_FRAME_WIDTH = UI_CONFIG.FRAME_WIDTH
local MAIN_FRAME_HEIGHT = UI_CONFIG.FRAME_HEIGHT

local playerClassKey = select(2, UnitClass("player")) or "ROGUE"
NS.CurrentFilterOptions = {
    classKey = playerClassKey,
    slotKey = "ALL",
    search = "",
    sortBy = "LVL_DESC",
    tab = "dungeons",
}

function NS.CreateMainFrame()
    if NS.MainFrame then return NS.MainFrame end

    -- Authentic Blizzard Dragonflight ButtonFrameTemplate
    local frame = CreateFrame("Frame", "AikoBiSTrackerFrame", UIParent, "ButtonFrameTemplate")
    frame:SetSize(MAIN_FRAME_WIDTH, MAIN_FRAME_HEIGHT)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)

    ButtonFrameTemplate_HidePortrait(frame)
    NineSliceUtil.ApplyLayoutByName(frame, "ButtonFrameTemplateNoPortrait")
    frame:SetTitle("|cffA330C9Aiko|r |cffffd100BiS Tracker|r")
    if frame.TitleContainer and frame.TitleContainer.TitleText then
        local point, relTo, relPoint, x, y = frame.TitleContainer.TitleText:GetPoint()
        if point then
            frame.TitleContainer.TitleText:ClearAllPoints()
            frame.TitleContainer.TitleText:SetPoint(point, relTo, relPoint, x or 0, (y or 0) + 1)
        end
    end

    -- Smooth, jump-free dragging support via OnMouseDown / OnMouseUp
    local function StartMoving(self, button)
        if button == "LeftButton" and not frame.isMoving then
            frame:StartMoving()
            frame.isMoving = true
        end
    end

    local function StopMoving(self, button)
        if button == "LeftButton" and frame.isMoving then
            frame:StopMovingOrSizing()
            frame.isMoving = false
            local point, _, relPoint, x, y = frame:GetPoint()
            if AikoBiSTrackerCharDB then
                AikoBiSTrackerCharDB.windowPos = { point = point, relPoint = relPoint, x = x, y = y }
            end
        end
    end

    frame:SetScript("OnMouseDown", StartMoving)
    frame:SetScript("OnMouseUp", StopMoving)
    frame:HookScript("OnHide", function()
        if frame.isMoving then
            frame:StopMovingOrSizing()
            frame.isMoving = false
        end
    end)

    -- TitleContainer transparent to mouse (clicks pass directly to frame for drag)
    if frame.TitleContainer then
        frame.TitleContainer:EnableMouse(false)
    end

    -- Close Button guaranteed on top of NineSlice
    if not frame.CloseButton then
        frame.CloseButton = CreateFrame("Button", nil, frame, "UIPanelCloseButtonDefaultAnchors")
    end
    if frame.CloseButton then
        frame.CloseButton:SetParent(frame)
        frame.CloseButton:ClearAllPoints()
        frame.CloseButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, 2)
        frame.CloseButton:SetFrameLevel(1000)
        frame.CloseButton:EnableMouse(true)
        frame.CloseButton:Show()
        frame.CloseButton:SetScript("OnClick", function() frame:Hide() end)
    end

    table.insert(UISpecialFrames, "AikoBiSTrackerFrame")

    if frame.Inset then
        frame.Inset:ClearAllPoints()
        frame.Inset:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -58)
        frame.Inset:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 28)
    end

    frame:SetScript("OnShow", function(self)
        if AikoBiSTrackerCharDB and AikoBiSTrackerCharDB.windowPos then
            local p = AikoBiSTrackerCharDB.windowPos
            self:ClearAllPoints()
            self:SetPoint(p.point or "CENTER", UIParent, p.relPoint or "CENTER", p.x or 0, p.y or 0)
        end
        if NS.MatrixView and NS.MatrixView.Refresh then
            NS.MatrixView.Refresh()
        end
    end)

    -------------------------------------------------------------------------
    -- TOP TOOLBAR (Flat Modern Filters)
    -------------------------------------------------------------------------
    local toolbar = CreateFrame("Frame", nil, frame)
    toolbar:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -29)
    toolbar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -29)
    toolbar:SetHeight(UI_CONFIG.TOOLBAR_HEIGHT)

    -- Class display and color helpers
    local L = NS.L or {}

    local function GetClassDisplayName(classKey)
        if classKey == "ALL" then
            return L["All Classes"] or "All Classes"
        end
        local rawName = classKey:sub(1,1):upper() .. classKey:sub(2):lower()
        local name = L[rawName] or rawName
        local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classKey]
        if color and color.colorStr then
            return "|c" .. color.colorStr .. name .. "|r"
        elseif color and color.r then
            return string.format("|cff%02x%02x%02x%s|r", color.r * 255, color.g * 255, color.b * 255, name)
        end
        return name
    end

    local function GetClassButtonLabel(classKey)
        if classKey == "ALL" then
            return L["All Classes"] or "All Classes"
        else
            return GetClassDisplayName(classKey)
        end
    end

    local allClassesList = {
        "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR"
    }

    local filteredClasses = {}
    -- Player class first
    table.insert(filteredClasses, { key = playerClassKey, label = GetClassDisplayName(playerClassKey) })
    for _, cKey in ipairs(allClassesList) do
        if cKey ~= playerClassKey then
            table.insert(filteredClasses, { key = cKey, label = GetClassDisplayName(cKey) })
        end
    end

    local sorts = {
        { key = "LVL_DESC", label = L["Level (High-Low)"] or "Level (High-Low)" },
        { key = "LVL_ASC", label = L["Level (Low-High)"] or "Level (Low-High)" },
    }

    local function GetSlotLabel(slotKey)
        for _, opt in ipairs(NS.FilterService.SLOT_OPTIONS) do
            if opt.key == slotKey then
                return (slotKey == "ALL" and (L["All Slots"] or "All Slots") or (L[opt.label] or opt.label))
            end
        end
        return L["All Slots"] or "All Slots"
    end

    local function SetupDropdownStyle(dd)
        if not dd then return end
        if dd.SetPushedTextOffset then
            dd:SetPushedTextOffset(0, 0)
        end
        if dd.Button and dd.Button.SetPushedTextOffset then
            dd.Button:SetPushedTextOffset(0, 0)
        end
    end

    -- 1. Class Dropdown (Native WowStyle1DropdownTemplate)
    local classDropdown = CreateFrame("DropdownButton", nil, toolbar, "WowStyle1DropdownTemplate")
    classDropdown:SetSize(UI_CONFIG.DROPDOWN_CLASS_WIDTH, UI_CONFIG.TOOLBAR_HEIGHT)
    classDropdown:SetPoint("LEFT", toolbar, "LEFT", 2, 0)
    classDropdown.disableSelectionText = true
    classDropdown:SetText(GetClassButtonLabel(playerClassKey))
    SetupDropdownStyle(classDropdown)

    classDropdown:SetupMenu(function(dropdown, rootDescription)
        rootDescription:CreateRadio(
            L["All Classes"] or "All Classes",
            function() return NS.CurrentFilterOptions.classKey == "ALL" end,
            function()
                NS.CurrentFilterOptions.classKey = "ALL"
                classDropdown:SetText(L["All Classes"] or "All Classes")
                NS.MatrixView.Refresh()
            end
        )
        rootDescription:CreateDivider()
        for _, c in ipairs(filteredClasses) do
            rootDescription:CreateRadio(
                c.label,
                function() return NS.CurrentFilterOptions.classKey == c.key end,
                function()
                    NS.CurrentFilterOptions.classKey = c.key
                    classDropdown:SetText(GetClassButtonLabel(c.key))
                    NS.MatrixView.Refresh()
                end
            )
        end
    end)

    -- 2. Slot Dropdown (Native WowStyle1DropdownTemplate)
    local slotDropdown = CreateFrame("DropdownButton", nil, toolbar, "WowStyle1DropdownTemplate")
    slotDropdown:SetSize(UI_CONFIG.DROPDOWN_SLOT_WIDTH, UI_CONFIG.TOOLBAR_HEIGHT)
    slotDropdown:SetPoint("LEFT", classDropdown, "RIGHT", 6, 0)
    slotDropdown.disableSelectionText = true
    slotDropdown:SetText(L["All Slots"] or "All Slots")
    SetupDropdownStyle(slotDropdown)

    slotDropdown:SetupMenu(function(dropdown, rootDescription)
        for _, opt in ipairs(NS.FilterService.SLOT_OPTIONS) do
            local label = (opt.key == "ALL" and (L["All Slots"] or "All Slots") or (L[opt.label] or opt.label))
            rootDescription:CreateRadio(
                label,
                function() return NS.CurrentFilterOptions.slotKey == opt.key end,
                function()
                    NS.CurrentFilterOptions.slotKey = opt.key
                    slotDropdown:SetText(GetSlotLabel(opt.key))
                    NS.MatrixView.Refresh()
                end
            )
        end
    end)

    -- 3. Sort Dropdown (Native WowStyle1DropdownTemplate)
    local sortDropdown = CreateFrame("DropdownButton", nil, toolbar, "WowStyle1DropdownTemplate")
    sortDropdown:SetSize(UI_CONFIG.DROPDOWN_SORT_WIDTH, UI_CONFIG.TOOLBAR_HEIGHT)
    sortDropdown:SetPoint("LEFT", slotDropdown, "RIGHT", 6, 0)
    sortDropdown.disableSelectionText = true
    if NS.CurrentFilterOptions.sortBy ~= "LVL_DESC" and NS.CurrentFilterOptions.sortBy ~= "LVL_ASC" then
        NS.CurrentFilterOptions.sortBy = "LVL_DESC"
    end
    local currentSortLabel = (NS.CurrentFilterOptions.sortBy == "LVL_ASC") and sorts[2].label or sorts[1].label
    sortDropdown:SetText(currentSortLabel)
    SetupDropdownStyle(sortDropdown)

    sortDropdown:SetupMenu(function(dropdown, rootDescription)
        for _, s in ipairs(sorts) do
            rootDescription:CreateRadio(
                s.label,
                function() return NS.CurrentFilterOptions.sortBy == s.key end,
                function()
                    NS.CurrentFilterOptions.sortBy = s.key
                    sortDropdown:SetText(s.label)
                    NS.MatrixView.Refresh()
                end
            )
        end
    end)

    -- 4. Search Box (SearchBoxTemplate, relative fill, 24px)
    local searchBox = CreateFrame("EditBox", "AikoBiSTrackerSearchBox", toolbar, "SearchBoxTemplate")
    searchBox:SetHeight(24)
    searchBox:SetPoint("LEFT", sortDropdown, "RIGHT", 10, 0)
    searchBox:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
    searchBox:SetAutoFocus(false)
    if searchBox.Instructions then
        searchBox.Instructions:SetText(L["Filter..."] or "Filter...")
    end

    searchBox:SetScript("OnTextChanged", function(self)
        SearchBoxTemplate_OnTextChanged(self)
        NS.CurrentFilterOptions.search = self:GetText():trim()
        NS.MatrixView.Refresh()
    end)

    searchBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)

    -------------------------------------------------------------------------
    -- MATRIX SCROLL AREA
    -------------------------------------------------------------------------
    NS.MatrixView.Init(frame)

    -------------------------------------------------------------------------
    -- BOTTOM TABS (Native PanelTabButtonTemplate with White inactive font)
    -------------------------------------------------------------------------
    local tab1, tab2, tab3

    local function UpdateTabColors()
        local activeID = PanelTemplates_GetSelectedTab(frame) or 1
        local function ApplyTabFont(tab, isSelected, isDisabled)
            if not tab then return end
            local fs = tab.Text or (tab.GetFontString and tab:GetFontString())
            if fs then
                if isDisabled then
                    fs:SetFontObject("GameFontDisableSmall")
                    fs:SetTextColor(0.5, 0.5, 0.5)
                elseif isSelected then
                    fs:SetFontObject("GameFontNormalSmall")
                    fs:SetTextColor(1.0, 0.82, 0.0) -- Gold for active
                else
                    fs:SetFontObject("GameFontHighlightSmall")
                    fs:SetTextColor(1.0, 1.0, 1.0) -- Pure white for inactive
                end
            end
        end
        ApplyTabFont(tab1, activeID == 1, false)
        ApplyTabFont(tab2, activeID == 2, false)
        ApplyTabFont(tab3, false, true)
    end

    local function CreateTab(id, tabID, text)
        local tab = CreateFrame("Button", "$parentTab" .. id, frame, "PanelTabButtonTemplate")
        tab:SetID(id)
        tab:SetText(text)
        tab.tabID = tabID
        tab:SetScript("OnClick", function(self)
            PanelTemplates_SetTab(frame, self:GetID())
            UpdateTabColors()
            NS.CurrentFilterOptions.tab = self.tabID
            NS.MatrixView.Refresh()
        end)
        return tab
    end

    tab1 = CreateTab(1, "dungeons", L["Dungeons"] or "Dungeons")
    tab1:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, 2)

    tab2 = CreateTab(2, "wishlist", L["Wishlist"] or "Wishlist")
    tab2:SetPoint("LEFT", tab1, "RIGHT", 4, 0)

    -- Tab 3: Raids (Coming Soon - disabled)
    tab3 = CreateFrame("Button", "$parentTab3", frame, "PanelTabButtonTemplate")
    tab3:SetID(3)
    tab3:SetText(L["Raids"] or "Raids")
    tab3.tabID = "raids"
    tab3:SetPoint("LEFT", tab2, "RIGHT", 4, 0)
    tab3:Disable()
    tab3:SetMotionScriptsWhileDisabled(true)
    tab3:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Raids"] or "Raids", 1, 1, 1)
        GameTooltip:AddLine(L["Coming Soon"] or "Coming Soon", 1, 0.82, 0)
        GameTooltip:Show()
    end)
    tab3:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    -- Addon version above Dungeons tab in muted gray
    local versionText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    versionText:SetPoint("BOTTOMLEFT", tab1, "TOPLEFT", 6, 9)
    versionText:SetText("v" .. (NS.VERSION or "1.0.2"))
    frame.versionText = versionText

    PanelTemplates_SetNumTabs(frame, 3)
    PanelTemplates_SetTab(frame, 1)
    UpdateTabColors()

    -- Quick Toggle All button (Native UIPanelButtonTemplate in bottom right)
    local toggleAllBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    toggleAllBtn:SetSize(UI_CONFIG.TOGGLE_BTN_WIDTH, UI_CONFIG.TOGGLE_BTN_HEIGHT)
    toggleAllBtn:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 6)

    local function UpdateToggleAllText()
        local hasExpanded = NS.HasExpandedDungeons and NS.HasExpandedDungeons()
        toggleAllBtn:SetText(hasExpanded and (L["Collapse All"] or "Collapse All") or (L["Expand All"] or "Expand All"))
    end
    NS.UpdateToggleAllButton = UpdateToggleAllText

    toggleAllBtn:SetScript("OnClick", function()
        local hasExpanded = NS.HasExpandedDungeons and NS.HasExpandedDungeons()
        NS.ToggleCollapseAll(hasExpanded)
    end)
    UpdateToggleAllText()

    NS.UpdateStatusText = function(itemCount, instanceCount)
        -- Counter removed per UX guidelines
    end

    frame:Hide()
    NS.MainFrame = frame
    return frame
end

function NS.ToggleMainFrame()
    local frame = NS.MainFrame or NS.CreateMainFrame()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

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

    if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then
        pcall(NineSliceUtil.ApplyLayoutByName, frame, "ButtonFrameTemplateNoPortrait")
    end

    if frame.SetTitle then
        frame:SetTitle("|cffA330C9Aiko|r |cffffd100BiS Tracker|r  |cff808080v" .. (NS.VERSION or "0.1.0") .. "|r")
    elseif frame.TitleContainer and frame.TitleContainer.TitleText then
        frame.TitleContainer.TitleText:SetText("|cffA330C9Aiko|r |cffffd100BiS Tracker|r  |cff808080v" .. (NS.VERSION or "0.1.0") .. "|r")
    end

    -- Dragging support
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        if AikoBiSTrackerCharDB then
            AikoBiSTrackerCharDB.windowPos = { point = point, relPoint = relPoint, x = x, y = y }
        end
    end)

    if frame.TitleContainer then
        frame.TitleContainer:EnableMouse(true)
        frame.TitleContainer:RegisterForDrag("LeftButton")
        frame.TitleContainer:SetScript("OnDragStart", function() frame:StartMoving() end)
        frame.TitleContainer:SetScript("OnDragStop", function()
            frame:StopMovingOrSizing()
            local point, _, relPoint, x, y = frame:GetPoint()
            if AikoBiSTrackerCharDB then
                AikoBiSTrackerCharDB.windowPos = { point = point, relPoint = relPoint, x = x, y = y }
            end
        end)
    end

    if frame.CloseButton then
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
    local function GetClassDisplayName(classKey)
        if classKey == "ALL" then
            return "All Classes"
        end
        local name = classKey:sub(1,1):upper() .. classKey:sub(2):lower()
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
            return "All Classes"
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
        { key = "LVL_DESC", label = "Level (High-Low)" },
        { key = "LVL_ASC", label = "Level (Low-High)" },
        { key = "ALPHA", label = "Name (A-Z)" },
    }

    local function GetSlotLabel(slotKey)
        for _, opt in ipairs(NS.FilterService.SLOT_OPTIONS) do
            if opt.key == slotKey then
                return (slotKey == "ALL" and "All Slots" or opt.label)
            end
        end
        return "All Slots"
    end

    local function SetupDropdownStyle(dd)
        if not dd then return end
        if dd.SetPushedTextOffset then
            dd:SetPushedTextOffset(0, 0)
        end
        if dd.Button and dd.Button.SetPushedTextOffset then
            dd.Button:SetPushedTextOffset(0, 0)
        end
        if dd.HookScript then
            dd:HookScript("OnMouseDown", function(self)
                if self.SetPushedTextOffset then self:SetPushedTextOffset(0, 0) end
                if self.Arrow then
                    self.Arrow:ClearAllPoints()
                    self.Arrow:SetPoint("RIGHT", self, "RIGHT", -6, 0)
                end
            end)
            dd:HookScript("OnMouseUp", function(self)
                if self.Arrow then
                    self.Arrow:ClearAllPoints()
                    self.Arrow:SetPoint("RIGHT", self, "RIGHT", -6, 0)
                end
            end)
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
            "All Classes",
            function() return NS.CurrentFilterOptions.classKey == "ALL" end,
            function()
                NS.CurrentFilterOptions.classKey = "ALL"
                classDropdown:SetText("All Classes")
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
    slotDropdown:SetText("All Slots")
    SetupDropdownStyle(slotDropdown)

    slotDropdown:SetupMenu(function(dropdown, rootDescription)
        for _, opt in ipairs(NS.FilterService.SLOT_OPTIONS) do
            rootDescription:CreateRadio(
                opt.label,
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
    sortDropdown:SetText("Sort: Level (High-Low)")
    SetupDropdownStyle(sortDropdown)

    sortDropdown:SetupMenu(function(dropdown, rootDescription)
        for _, s in ipairs(sorts) do
            rootDescription:CreateRadio(
                s.label,
                function() return NS.CurrentFilterOptions.sortBy == s.key end,
                function()
                    NS.CurrentFilterOptions.sortBy = s.key
                    sortDropdown:SetText("Sort: " .. s.label)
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
        searchBox.Instructions:SetText("Filter...")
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
    local tab1, tab2

    local function UpdateTabColors()
        local activeID = PanelTemplates_GetSelectedTab(frame) or 1
        local function ApplyTabFont(tab, isSelected)
            if not tab then return end
            local fs = tab.Text or (tab.GetFontString and tab:GetFontString())
            if fs then
                if isSelected then
                    fs:SetFontObject("GameFontNormalSmall")
                    fs:SetTextColor(1.0, 0.82, 0.0) -- Gold for active
                else
                    fs:SetFontObject("GameFontHighlightSmall")
                    fs:SetTextColor(1.0, 1.0, 1.0) -- Pure white for inactive
                end
            end
        end
        ApplyTabFont(tab1, activeID == 1)
        ApplyTabFont(tab2, activeID == 2)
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

    tab1 = CreateTab(1, "dungeons", "Dungeons")
    tab1:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, 2)

    tab2 = CreateTab(2, "wishlist", "Wishlist")
    tab2:SetPoint("LEFT", tab1, "RIGHT", 4, 0)

    PanelTemplates_SetNumTabs(frame, 2)
    PanelTemplates_SetTab(frame, 1)
    UpdateTabColors()

    -- Quick Toggle All button (Native UIPanelButtonTemplate in bottom right)
    local toggleAllBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    toggleAllBtn:SetSize(UI_CONFIG.TOGGLE_BTN_WIDTH, UI_CONFIG.TOGGLE_BTN_HEIGHT)
    toggleAllBtn:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 6)

    local function UpdateToggleAllText()
        local isAllExpanded = NS.AreAllDungeonsExpanded and NS.AreAllDungeonsExpanded()
        toggleAllBtn:SetText(isAllExpanded and "Collapse All" or "Expand All")
    end
    NS.UpdateToggleAllButton = UpdateToggleAllText

    toggleAllBtn:SetScript("OnClick", function()
        local isAllExpanded = NS.AreAllDungeonsExpanded and NS.AreAllDungeonsExpanded()
        NS.ToggleCollapseAll(isAllExpanded)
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

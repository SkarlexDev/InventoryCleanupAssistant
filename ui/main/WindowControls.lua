local _, addon = ...
local UI = addon.UI
local SKLib = assert(_G.SKLib, "Inventory Cleanup Assistant requires SKLib")

StaticPopupDialogs["INVENTORY_CLEANUP_ASSISTANT_RESET_RULES"] = {
    text = "Reset every saved Sell, Destroy, and Ignore rule? Poor-quality items keep their default Sell status.",
    button1 = "Reset rules",
    button2 = CANCEL,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
    OnAccept = function()
        addon:ResetRules()
    end,
}

StaticPopupDialogs["INVENTORY_CLEANUP_ASSISTANT_CLEAR_DESTROY"] = {
    text = "Remove every item from your Destroy list? Items in your bags will not be deleted.",
    button1 = "Clear list",
    button2 = CANCEL,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
    OnAccept = function()
        wipe(addon.db.destroyItemIDs)
        addon.statusText = "Destroy list cleared."
        addon:RefreshUI()
    end,
}

function UI:CreateFilters(window, tabBar)
    self.zeroValueFilter = self:CreateActionButton(window, 102)
    self.zeroValueFilter:SetPoint("TOPRIGHT", tabBar, "BOTTOMRIGHT", 0, -8)
    self.zeroValueFilter:SetScript("OnClick", function()
        addon.db.showZeroValue = not addon.db.showZeroValue
        UI.scrollFrame:SetVerticalScroll(0)
        UI:Refresh()
    end)

    self.searchFrame = self:CreateBackdropFrame({
        parent = window,
        height = 26,
        points = {
            { "TOPLEFT", tabBar, "BOTTOMLEFT", 0, -8 },
            { "RIGHT", self.zeroValueFilter, "LEFT", -6, 0 },
        },
        backgroundColor = self.COLORS.background,
        borderColor = self.COLORS.border,
        backdrop = { insets = { left = 1, right = 1, top = 1, bottom = 1 } },
    })
    self.searchBox = CreateFrame("EditBox", nil, self.searchFrame)
    self.searchBox:SetPoint("TOPLEFT", self.searchFrame, "TOPLEFT", 10, -2)
    self.searchBox:SetPoint("BOTTOMRIGHT", self.searchFrame, "BOTTOMRIGHT", -28, 2)
    self.searchBox:SetAutoFocus(false)
    self.searchBox:SetMaxLetters(40)
    self.searchBox:SetFont(SKLib.Theme.fonts.interface, SKLib.Theme.typography.body, "")
    self.searchBox:SetTextInsets(0, 0, 0, 0)
    self.searchPlaceholder = self:CreateFont(self.searchFrame, "Search items (or Shift-click from bags)...", "GameFontDisableSmall",
        "LEFT", self.searchFrame, "LEFT", 10, 0)

    -- X clear button (shown only while searching)
    self.searchClear = CreateFrame("Button", nil, self.searchFrame, "BackdropTemplate")
    self.searchClear:SetSize(20, 20)
    self.searchClear:SetPoint("RIGHT", self.searchFrame, "RIGHT", -4, 0)
    self.searchClear:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    self.searchClear:SetBackdropColor(unpack(self.COLORS.panel))
    self.searchClear:SetBackdropBorderColor(unpack(self.COLORS.border))
    self.searchClear.label = self:CreateFont(self.searchClear, "×", "GameFontNormalLarge",
        "CENTER", self.searchClear, "CENTER", 0, 0)
    self.searchClear.label:SetTextColor(unpack(self.COLORS.muted))
    self.searchClear:SetScript("OnEnter", function(button)
        button:SetBackdropColor(unpack(self.COLORS.panelHover))
        button:SetBackdropBorderColor(unpack(self.COLORS.accent))
        button.label:SetTextColor(unpack(self.COLORS.accent))
    end)
    self.searchClear:SetScript("OnLeave", function(button)
        button:SetBackdropColor(unpack(self.COLORS.panel))
        button:SetBackdropBorderColor(unpack(self.COLORS.border))
        button.label:SetTextColor(unpack(self.COLORS.muted))
    end)
    self.searchClear:Hide()
    self.searchClear:SetScript("OnClick", function()
        self.searchBox:SetText("")
        self.searchBox:ClearFocus()
        self.searchPlaceholder:Show()
        UI.search = ""
        UI.scrollFrame:SetVerticalScroll(0)
        UI:Refresh()
    end)

    self.searchBox:SetScript("OnTextChanged", function(editBox)
        local rawText = editBox:GetText()
        local extracted = addon:ExtractItemName(rawText)
        local text = extracted or rawText
        if text ~= rawText then
            editBox:SetText(text)
        end
        UI.search = text:lower()
        UI.scrollFrame:SetVerticalScroll(0)
        UI.searchPlaceholder:SetShown(text == "")
        UI:Refresh()
    end)
    self.searchBox:SetScript("OnEditFocusGained", function()
        UI.searchFrame:SetBackdropBorderColor(unpack(self.COLORS.accent))
        UI.searchPlaceholder:Hide()
    end)
    self.searchBox:SetScript("OnEditFocusLost", function(editBox)
        UI.searchFrame:SetBackdropBorderColor(unpack(self.COLORS.border))
        UI.searchPlaceholder:SetShown(editBox:GetText() == "")
    end)
    self.searchBox:SetScript("OnEscapePressed", function(editBox)
        editBox:SetText("")
        editBox:ClearFocus()
    end)
    self.searchFrame:EnableMouse(true)
    self.searchFrame:SetScript("OnEnter", function()
        UI.searchFrame:SetBackdropBorderColor(unpack(self.COLORS.accent))
    end)
    self.searchFrame:SetScript("OnLeave", function()
        UI.searchFrame:SetBackdropBorderColor(unpack(
            UI.searchBox:HasFocus() and self.COLORS.accent or self.COLORS.border))
    end)
    self.searchFrame:SetScript("OnMouseDown", function()
        self.searchBox:SetFocus()
    end)
end

function UI:UpdateOpenBagsButton()
    local bagFrame = _G.ContainerFrameCombinedBags
    if not bagFrame or not bagFrame:IsShown() then
        bagFrame = nil
        for index = 1, (NUM_CONTAINER_FRAMES or 13) do
            local frame = _G["ContainerFrame" .. index]
            if not bagFrame and frame and frame:IsShown() then
                bagFrame = frame
            end
        end
    end

    if self.openBagsButton then
        self.openBagsButton.label:SetText(bagFrame and "Close bags" or "Open bags")
    end
end

function UI:CreateItemList(window, tabBar)
    local scroll = CreateFrame("ScrollFrame", "InventoryCleanupAssistantScrollFrame", window)
    scroll:SetPoint("TOPLEFT", tabBar, "BOTTOMLEFT", 0, -38)
    scroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -20, 44)
    self.scrollFrame = scroll
    self.content = CreateFrame("Frame", nil, scroll)
    self.content:SetSize(math.max(scroll:GetWidth(), 1), 1)
    scroll:SetScrollChild(self.content)
    self.scrollbar = SKLib.UI:ScrollbarBuilder({
        scrollFrame = scroll,
        parent = window,
    })
    scroll:HookScript("OnVerticalScroll", function()
        UI:RenderRows()
    end)

    scroll:HookScript("OnSizeChanged", function()
        UI:Refresh()
    end)
    self.emptyState = self:CreateFont(self.content, "", "GameFontNormal",
        "TOP", self.content, "TOP", 0, -72)
    self.emptyState:SetWidth(480)
    self.emptyState:SetJustifyH("CENTER")
    self.emptyState:SetTextColor(unpack(self.COLORS.muted))
end

function UI:CreateFooter(window)
    local destroyNextButton = self:CreateActionButton(window, 132)
    destroyNextButton:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -12, 10)
    destroyNextButton.label:SetText("Destroy next (0)")
    destroyNextButton:SetScript("OnClick", function()
        addon:DestroyNextItem()
    end)
    destroyNextButton:Hide()
    self.destroyNextButton = destroyNextButton

    local clearDestroyButton = self:CreateActionButton(window, 76)
    clearDestroyButton:SetPoint("RIGHT", destroyNextButton, "LEFT", -6, 0)
    clearDestroyButton.label:SetText("Clear list")
    clearDestroyButton:SetScript("OnClick", function()
        StaticPopup_Show("INVENTORY_CLEANUP_ASSISTANT_CLEAR_DESTROY")
    end)
    clearDestroyButton:Hide()
    self.clearDestroyButton = clearDestroyButton

    self.status = self:CreateFont(window, "", "GameFontHighlightSmall",
        "BOTTOMLEFT", window, "BOTTOMLEFT", 14, 15)
    self.status:SetPoint("RIGHT", window, "BOTTOMRIGHT", -14, 15)
    self.status:SetJustifyH("LEFT")
    self.status:SetWordWrap(false)
    self.status:SetTextColor(unpack(self.COLORS.muted))
end

local function SyncItemScrollbarVisibility(ui, isSettings)
    local bar = ui.scrollbar
    if not bar then return end

    if isSettings then
        bar:Hide()
    else
        bar:Show()
        if bar.Update then
            bar:Update()
        end
    end
end

function UI:CreateSettingsPanel(window)
    local panel = CreateFrame("Frame", nil, window, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", self.header, "BOTTOMLEFT", 0, -8)
    panel:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -12, 12)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    panel:SetBackdropColor(unpack(self.COLORS.panel))
    panel:SetBackdropBorderColor(unpack(self.COLORS.border))
    if _G.SKLib and _G.SKLib.TrackFrameTheme then
        _G.SKLib:TrackFrameTheme(panel, self.COLORS.panel, self.COLORS.border)
    end
    panel:Hide()
    self.settingsPanel = panel

    -- Scrollable settings body (no item list scrollbar in Settings mode)
    local scrollFrame = CreateFrame("ScrollFrame", "InventoryCleanupAssistantSettingsScrollFrame", panel)
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -16, 16)
    scrollFrame:SetClipsChildren(true)
    self.settingsScrollFrame = scrollFrame

    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(math.max(scrollFrame:GetWidth(), 520), 1)
    scrollFrame:SetScrollChild(scrollChild)
    self.settingsScrollChild = scrollChild

    local heading = self:CreateFont(scrollChild, "Settings", "GameFontNormalLarge",
        "TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
    heading:SetTextColor(unpack(self.COLORS.accent))
    local description = self:CreateFont(scrollChild, "Configure automation, list filters, and saved rules.",
        "GameFontHighlightSmall", "TOPLEFT", heading, "BOTTOMLEFT", 0, -6)
    description:SetTextColor(unpack(self.COLORS.muted))

    local rowWidth = 504
    local autoSellRow, refreshAutoSell = SKLib.UI:ToggleBuilder({
        parent = scrollChild,
        width = rowWidth,
        label = "Auto-sell at vendors",
        description = "Automatically sell all items in the Sell list whenever a merchant opens.",
        point = { "TOPLEFT", description, "BOTTOMLEFT", 0, -16 },
        getValue = function()
            return addon.db and addon.db.autoSell ~= false
        end,
        onValueChanged = function(enabled)
            addon.db.autoSell = enabled
            if enabled then
                addon.statusText = "Auto-sell is on. Selected items will sell at vendors."
            else
                addon.statusText = "Auto-sell is off. Items will stay in your bags."
            end
            if addon.merchantOpen then
                if enabled then
                    addon:StartSelling()
                else
                    addon:StopSelling()
                end
            end
            addon:RefreshUI()
        end,
    })
    self.refreshAutoSellToggle = refreshAutoSell

    local zeroValueRow, refreshZeroValue = SKLib.UI:ToggleBuilder({
        parent = scrollChild,
        width = rowWidth,
        label = "Show 0-value items",
        description = "Display items with no vendor sell price across Review, Sell, Destroy, and Ignore lists.",
        point = { "TOPLEFT", autoSellRow, "BOTTOMLEFT", 0, -8 },
        getValue = function()
            return addon.db and addon.db.showZeroValue == true
        end,
        onValueChanged = function(enabled)
            addon.db.showZeroValue = enabled
            if UI.scrollFrame then
                UI.scrollFrame:SetVerticalScroll(0)
            end
            addon:RefreshUI()
        end,
    })
    self.refreshZeroValueToggle = refreshZeroValue

    local dangerHeading = self:CreateFont(scrollChild, "Data & rules",
        "GameFontNormal", "TOPLEFT", zeroValueRow, "BOTTOMLEFT", 0, -18)
    dangerHeading:SetTextColor(unpack(self.COLORS.accent))

    local resetButton = self:CreateActionButton(scrollChild, 160)
    resetButton:SetSize(160, 30)
    resetButton:SetPoint("TOPLEFT", dangerHeading, "BOTTOMLEFT", 0, -10)
    resetButton.label:SetText("Reset all rules")
    resetButton.normalBorderColor = self.COLORS.danger
    resetButton.hoverBorderColor = self.COLORS.danger
    resetButton.normalTextColor = self.COLORS.danger
    resetButton.hoverTextColor = self.COLORS.text
    resetButton.hoverBackgroundColor = self.COLORS.dangerSoft
    resetButton:SetBackdropBorderColor(unpack(self.COLORS.danger))
    resetButton.label:SetTextColor(unpack(self.COLORS.danger))
    resetButton:SetScript("OnClick", function()
        StaticPopup_Show("INVENTORY_CLEANUP_ASSISTANT_RESET_RULES")
    end)

    local clearDestroySettingsButton = self:CreateActionButton(scrollChild, 160)
    clearDestroySettingsButton:SetSize(160, 30)
    clearDestroySettingsButton:SetPoint("LEFT", resetButton, "RIGHT", 8, 0)
    clearDestroySettingsButton.label:SetText("Clear Destroy list")
    clearDestroySettingsButton:SetScript("OnClick", function()
        StaticPopup_Show("INVENTORY_CLEANUP_ASSISTANT_CLEAR_DESTROY")
    end)

    self.settingsBulkHeading = resetButton
    self:CreateDiscordSupport(scrollChild, self.settingsBulkHeading)

    -- Theme section placed higher, right below the bulk action row / Discord block
    local themeHeading = self:CreateFont(scrollChild, "Theme",
        "GameFontNormal", "TOPLEFT", resetButton, "BOTTOMLEFT", 0, -100)
    themeHeading:SetTextColor(unpack(self.COLORS.accent))

    local themeDesc = self:CreateFont(scrollChild, "Open Theme Studio to customize colors and live UI styling.",
        "GameFontHighlightSmall", "TOPLEFT", themeHeading, "BOTTOMLEFT", 0, -4)
    themeDesc:SetTextColor(unpack(self.COLORS.muted))

    local themeStudioButton = SKLib.UI:ButtonBuilder({
        parent = scrollChild,
        width = 140,
        height = 28,
        point = { "TOPLEFT", themeDesc, "BOTTOMLEFT", 0, -8 },
        text = "Theme Studio",
        fontTemplate = "GameFontNormalSmall",
        background = self.COLORS.background,
        hoverBackground = self.COLORS.panelHover,
        border = self.COLORS.border,
        hoverBorder = self.COLORS.accent,
        onClickScript = function()
            if _G.SKLib and _G.SKLib.ThemeStudio then
                _G.SKLib.ThemeStudio:Toggle()
            end
        end,
    })
    self.themeStudioButton = themeStudioButton

    local function UpdateSettingsScrollBounds()
        local width = math.max(scrollFrame:GetWidth(), 1)
        scrollChild:SetWidth(width)

        local topY = scrollChild:GetTop()
        local bottomRegion = themeStudioButton:GetBottom()
        local contentHeight = (topY and bottomRegion) and (topY - bottomRegion + 20) or 540
        scrollChild:SetHeight(math.max(contentHeight, scrollFrame:GetHeight() + 1))

        if scrollFrame.UpdateScrollChildRect then
            scrollFrame:UpdateScrollChildRect()
        end
    end

    scrollFrame:HookScript("OnSizeChanged", UpdateSettingsScrollBounds)
    panel:HookScript("OnShow", function()
        SyncItemScrollbarVisibility(self, true)
        scrollFrame:SetVerticalScroll(0)
        UpdateSettingsScrollBounds()
        self:RefreshSettings()
    end)
    panel:HookScript("OnHide", function()
        SyncItemScrollbarVisibility(self, false)
    end)

    self:RefreshSettings()
end

function UI:RefreshSettings()
    if self.refreshAutoSellToggle then
        self.refreshAutoSellToggle()
    end
    if self.refreshZeroValueToggle then
        self.refreshZeroValueToggle()
    end
    if self.settingsScrollFrame and self.settingsScrollFrame.UpdateScrollChildRect then
        self.settingsScrollFrame:UpdateScrollChildRect()
    end
    SyncItemScrollbarVisibility(self, self.settingsPanel and self.settingsPanel:IsShown())
end
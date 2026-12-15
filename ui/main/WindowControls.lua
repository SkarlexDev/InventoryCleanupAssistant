local _, addon = ...
local UI = addon.UI
local SKLib = assert(_G.SKLib, "Inventory Cleanup Assistant requires SKLib")

StaticPopupDialogs["INVENTORY_CLEANUP_ASSISTANT_RESET_RULES"] = {
    text = "Reset every saved Sell and Ignore rule? Poor-quality items keep their default Sell status.",
    button1 = "Reset rules",
    button2 = CANCEL,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
    OnAccept = function()
        wipe(addon.db.saleRules)
        wipe(addon.db.keptItemIDs)
        addon.statusText = "All saved Sell and Ignore rules were reset."
        addon:RefreshUI()
        if addon.merchantOpen then
            addon:StartSelling()
        end
    end,
}

function UI:CreateFilters(window, tabBar)
    self.searchFrame = self:CreateBackdropFrame({
        parent = window,
        height = 26,
        points = {
            { "TOPLEFT", tabBar, "BOTTOMLEFT", 236, -8 },
            { "TOPRIGHT", tabBar, "BOTTOMRIGHT", -2, -8 },
        },
        backgroundColor = self.COLORS.background,
        borderColor = self.COLORS.border,
        backdrop = { insets = { left = 1, right = 1, top = 1, bottom = 1 } },
    })
    self.searchBox = CreateFrame("EditBox", nil, self.searchFrame)
    self.searchBox:SetPoint("TOPLEFT", self.searchFrame, "TOPLEFT", 9, -2)
    self.searchBox:SetPoint("BOTTOMRIGHT", self.searchFrame, "BOTTOMRIGHT", -28, 2)
    self.searchBox:SetAutoFocus(false)
    self.searchBox:SetMaxLetters(40)
    self.searchBox:SetFont(SKLib.Theme.fonts.interface, SKLib.Theme.typography.body, "")
    self.searchBox:SetTextInsets(0, 0, 0, 0)
    self.searchPlaceholder = self:CreateFont(self.searchFrame, "Search items...", "GameFontDisableSmall",
        "LEFT", self.searchFrame, "LEFT", 10, 0)

    -- X clear button
    self.searchClear = CreateFrame("Button", nil, self.searchFrame, "BackdropTemplate")
    self.searchClear:SetSize(20, 20)
    self.searchClear:SetPoint("TOPRIGHT", self.searchFrame, "TOPRIGHT", -6, -4)
    self.searchClear:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    self.searchClear:SetBackdropColor(unpack(self.COLORS.panel))
    self.searchClear:SetBackdropBorderColor(unpack(self.COLORS.border))
    self.searchClear.label = self:CreateFont(self.searchClear, "X", "GameFontNormalLarge",
        "CENTER", self.searchClear, "CENTER", 0, 0)
    self.searchClear.label:SetTextColor(unpack(self.COLORS.muted))
    self.searchClear:SetScript("OnEnter", function(button)
        button:SetBackdropColor(unpack(self.COLORS.panelHover))
        button:SetBackdropBorderColor(unpack(self.COLORS.accent))
        button.label:SetTextColor(unpack(self.COLORS.accent))
        GameTooltip:SetOwner(button, "ANCHOR_TOP")
        GameTooltip:SetText("Clear search")
        GameTooltip:Show()
    end)
    self.searchClear:SetScript("OnLeave", function(button)
        button:SetBackdropColor(unpack(self.COLORS.panel))
        button:SetBackdropBorderColor(unpack(self.COLORS.border))
        button.label:SetTextColor(unpack(self.COLORS.muted))
        GameTooltip:Hide()
    end)
    self.searchClear:SetScript("OnClick", function()
        self.searchBox:SetText("")
        self.searchBox:ClearFocus()
        self.searchPlaceholder:Show()
        UI.search = ""
        UI.scrollFrame:SetVerticalScroll(0)
        UI:Refresh()
    end)
    local function StripItemLink(text)
        if not text or text == "" then return text end
        -- Full item link: |c...|Hitem:...|h[Item Name]|h|r  -> extract "Item Name"
        local name = text:match("|h%[([^%]]+)%]|h")
        if name then
            return name
        end
        -- Simple [Item Name] -> strip brackets
        if text:sub(1, 1) == "[" and text:sub(-1) == "]" then
            return text:sub(2, -2)
        end
        return text
    end

    self.searchBox:SetScript("OnTextChanged", function(editBox)
        local text = StripItemLink(editBox:GetText())
        if text ~= editBox:GetText() then
            editBox:SetText(text)
        end
        UI.search = text:lower()
        UI.scrollFrame:SetVerticalScroll(0)
        UI.searchPlaceholder:SetShown(editBox:GetText() == "")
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

    self.zeroValueFilter = self:CreateActionButton(window, 128)
    self.zeroValueFilter:SetSize(128, 26)
    self.zeroValueFilter:SetPoint("TOPLEFT", tabBar, "BOTTOMLEFT", 0, -8)
    self.zeroValueFilter:SetScript("OnClick", function()
        addon.db.showZeroValue = not addon.db.showZeroValue
        UI.scrollFrame:SetVerticalScroll(0)
        UI:Refresh()
    end)

    self.openBagsButton = self:CreateActionButton(window, 96)
    self.openBagsButton:SetPoint("LEFT", self.zeroValueFilter, "RIGHT", 6, 0)
    self.openBagsButton.label:SetText("Open bags")
    self.openBagsButton:SetScript("OnClick", ToggleAllBags)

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
    self.emptyState:SetWidth(430)
    self.emptyState:SetJustifyH("CENTER")
    self.emptyState:SetTextColor(unpack(self.COLORS.muted))

end

function UI:CreateFooter(window)
    self.status = self:CreateFont(window, "", "GameFontHighlightSmall",
        "BOTTOMLEFT", window, "BOTTOMLEFT", 14, 15)
    self.status:SetWidth(350)
    self.status:SetTextColor(unpack(self.COLORS.muted))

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
    panel:Hide()
    self.settingsPanel = panel

    local heading = self:CreateFont(panel, "Settings", "GameFontNormalLarge",
        "TOPLEFT", panel, "TOPLEFT", 16, -16)
    heading:SetTextColor(unpack(self.COLORS.accent))
    local description = self:CreateFont(panel, "Inventory options.",
        "GameFontHighlightSmall", "TOPLEFT", heading, "BOTTOMLEFT", 0, -8)
    description:SetTextColor(unpack(self.COLORS.muted))

    local autoSellButton = self:CreateActionButton(panel, 160)
    autoSellButton:SetSize(160, 32)
    autoSellButton:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -18)
    autoSellButton:SetScript("OnEnter", function(button)
        button:SetBackdropColor(unpack(self.COLORS.panelHover))
        button:SetBackdropBorderColor(unpack(self.COLORS.accent))
        button.label:SetTextColor(unpack(self.COLORS.text))
        GameTooltip:SetOwner(button, "ANCHOR_TOP")
        GameTooltip:SetText("Auto-sell")
        GameTooltip:AddLine("Sell all items in the Sell list whenever a vendor opens.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    autoSellButton:SetScript("OnLeave", function(button)
        button:SetBackdropColor(unpack(self.COLORS.panel))
        button:SetBackdropBorderColor(unpack(
            addon.db.autoSell ~= false and self.COLORS.toggleOn or self.COLORS.toggleOff))
        button.label:SetTextColor(unpack(self.COLORS.muted))
        GameTooltip:Hide()
    end)
    autoSellButton:SetScript("OnClick", function()
        addon.db.autoSell = not addon.db.autoSell
        self:RefreshSettings()
        if addon.db.autoSell then
            addon.statusText = "Auto-sell is on. Selected items will sell at vendors."
        else
            addon.statusText = "Auto-sell is off. Items will stay in your bags."
        end
        if addon.merchantOpen then
            if addon.db.autoSell then
                addon:StartSelling()
            else
                addon:StopSelling()
                addon:RefreshUI()
            end
        end
        addon:RefreshUI()
    end)
    self.autoSellButton = autoSellButton

    local resetButton = self:CreateActionButton(panel, 160)
    resetButton:SetSize(160, 32)
    resetButton:SetPoint("TOPLEFT", autoSellButton, "BOTTOMLEFT", 0, -8)
    resetButton.label:SetText("Reset all rules")
    resetButton:SetBackdropBorderColor(unpack(self.COLORS.toggleOff))
    resetButton.label:SetTextColor(unpack(self.COLORS.toggleOff))
    resetButton:SetScript("OnEnter", function(button)
        button:SetBackdropColor(unpack(self.COLORS.panelHover))
        button:SetBackdropBorderColor(unpack(self.COLORS.toggleOff))
        button.label:SetTextColor(unpack(self.COLORS.toggleOff))
    end)
    resetButton:SetScript("OnLeave", function(button)
        button:SetBackdropColor(unpack(self.COLORS.panel))
        button:SetBackdropBorderColor(unpack(self.COLORS.toggleOff))
        button.label:SetTextColor(unpack(self.COLORS.toggleOff))
    end)
    resetButton:SetScript("OnClick", function()
        StaticPopup_Show("INVENTORY_CLEANUP_ASSISTANT_RESET_RULES")
    end)

    self.settingsBulkHeading = self:CreateFont(panel, "Quick actions",
        "GameFontNormal", "TOPLEFT", resetButton, "BOTTOMLEFT", 0, -18)
    self.settingsBulkHeading:SetTextColor(unpack(self.COLORS.accent))
    self:CreateDiscordSupport(panel, self.settingsBulkHeading)
    self:RefreshSettings()
end

function UI:RefreshSettings()
    if not self.autoSellButton or not addon.db then
        return
    end
    local enabled = addon.db.autoSell ~= false
    self.autoSellButton.label:SetText(enabled and "AUTO-SELL  |cff42a882ON|r" or "AUTO-SELL  |cffe05a61OFF|r")
    self.autoSellButton:SetBackdropBorderColor(unpack(
        enabled and self.COLORS.toggleOn or self.COLORS.toggleOff))
end

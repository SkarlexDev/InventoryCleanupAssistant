local _, addon = ...
local UI = addon.UI

local ROW_ACTIONS = {
    review = {
        { label = "Sell", status = "sell" },
        { label = "Destroy", status = "destroy", danger = true },
        { label = "Ignore", status = "kept" },
    },
    sell = {
        { label = "Review", status = "review" },
        { label = "Destroy", status = "destroy", danger = true },
        { label = "Ignore", status = "kept" },
    },
    destroy = {
        { label = "Review", status = "review" },
        { label = "Sell", status = "sell" },
        { label = "Ignore", status = "kept" },
    },
    kept = {
        { label = "Review", status = "review" },
        { label = "Sell", status = "sell" },
        { label = "Destroy", status = "destroy", danger = true },
    },
}

local MODE_META = {}
for _, mode in ipairs(UI.MODES) do
    MODE_META[mode.id] = mode
end

local function FormatCountBadge(count)
    if count > 999 then
        return ("%.1fK"):format(count / 1000)
    end
    return tostring(count)
end

local function SortItems(list)
    table.sort(list, function(a, b)
        local aInBag = a.bag ~= nil
        local bInBag = b.bag ~= nil
        if aInBag ~= bInBag then
            return aInBag
        end
        local av = a.stackValue or 0
        local bv = b.stackValue or 0
        if av ~= bv then
            return av > bv
        end
        return a.name < b.name
    end)
end

local function BuildSavedRuleItem(itemID)
    local name, link, quality, icon, sellPrice = addon:GetCachedItemInfo(itemID)
    if not name then
        addon:RequestItemInfo(itemID)
    end
    if not icon and C_Item and C_Item.GetItemIconByID then
        icon = C_Item.GetItemIconByID(itemID)
    end
    local itemName = name or ("Item " .. itemID)
    local item = {
        itemID = itemID,
        name = itemName,
        nameLower = itemName:lower(),
        link = link,
        icon = icon,
        quality = quality or 1,
        count = 0,
        sellPrice = type(sellPrice) == "number" and sellPrice or 0,
        stackValue = 0,
    }
    if addon:IsExcluded(item) then
        return nil
    end
    return item
end

function UI:BuildModeData()
    local counts = { review = 0, sell = 0, destroy = 0, kept = 0 }
    local activeItems = {}
    local listedIDs = {}
    local sellValue = 0
    local destroyableCount = 0
    local showZeroValue = addon.db.showZeroValue
    local search = self.search
    local hasSearch = search ~= ""
    local activeMode = self.mode

    for _, item in ipairs(addon.items) do
        local status = addon:GetItemStatus(item)
        listedIDs[item.itemID] = true
        local hiddenZeroValue = not showZeroValue and item.sellPrice == 0
        if not hiddenZeroValue then
            counts[status] = counts[status] + 1
            if status == "sell" then
                sellValue = sellValue + (item.stackValue or (item.sellPrice * item.count))
            elseif status == "destroy" and item.slots then
                for _, slotEntry in ipairs(item.slots) do
                    if not slotEntry.isLocked then
                        destroyableCount = destroyableCount + 1
                    end
                end
            elseif status == "destroy" and item.bag ~= nil and item.slot ~= nil and not item.isLocked then
                destroyableCount = destroyableCount + 1
            end
            if status == activeMode then
                if not hasSearch or (item.nameLower or item.name:lower()):find(search, 1, true) ~= nil then
                    activeItems[#activeItems + 1] = item
                end
            end
        end
    end

    local function processSavedRules(ruleTable, ruleMode, skipFn)
        local ids
        if activeMode == ruleMode then
            ids = {}
        end
        for itemID, enabled in pairs(ruleTable) do
            if enabled and not listedIDs[itemID] and not addon.bagItemIDs[itemID]
                and (not skipFn or not skipFn(itemID)) then
                local item = BuildSavedRuleItem(itemID)
                if item
                    and (ruleMode ~= "sell" or item.sellPrice > 0)
                    and (ruleMode ~= "destroy" or item.sellPrice == 0)
                    and (showZeroValue or item.sellPrice ~= 0) then
                    counts[ruleMode] = counts[ruleMode] + 1
                    if ids then
                        ids[#ids + 1] = item
                    end
                end
            end
        end
        if ids and #ids > 0 then
            table.sort(ids, function(a, b)
                return a.itemID < b.itemID
            end)
            for _, item in ipairs(ids) do
                if not hasSearch or item.nameLower:find(search, 1, true) ~= nil then
                    activeItems[#activeItems + 1] = item
                end
            end
        end
    end

    local keptIDs = addon.db.keptItemIDs
    local destroyIDs = addon.db.destroyItemIDs
    processSavedRules(addon.db.saleRules, "sell", function(itemID)
        return keptIDs[itemID] or destroyIDs[itemID]
    end)
    processSavedRules(destroyIDs, "destroy", function(itemID)
        return keptIDs[itemID]
    end)
    processSavedRules(keptIDs, "kept", nil)

    SortItems(activeItems)

    return counts, activeItems, sellValue, destroyableCount
end

function UI:RenderRows()
    if not self.scrollFrame then return end
    local items = self.currentItems or {}
    local rowHeight = self.ROW_HEIGHT
    local range = math.max(#items * rowHeight - self.scrollFrame:GetHeight(), 0)
    local offset = math.max(0, math.min(self.scrollFrame:GetVerticalScroll(), range))
    if self.scrollFrame:GetVerticalScroll() ~= offset then
        self.scrollFrame:SetVerticalScroll(offset)
    end

    local actions = ROW_ACTIONS[self.mode] or ROW_ACTIONS.review
    local firstIndex = math.floor(offset / rowHeight) + 1
    for slot, row in ipairs(self.rows) do
        local itemIndex = firstIndex + slot - 1
        local item = items[itemIndex]
        row.item = item
        if item then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -(itemIndex - 1) * rowHeight)
            row:SetPoint("TOPRIGHT", self.content, "TOPRIGHT", 0, -(itemIndex - 1) * rowHeight)
            row.icon:SetTexture(item.icon)
            local qColor = self.QUALITY_COLORS[item.quality] or self.QUALITY_COLORS[1]
            local stackTag = ""
            if item.stackCountNum and item.stackCountNum > 1 then
                stackTag = ("  |cff%s(%d stacks)|r"):format(self.HEX.subtle, item.stackCountNum)
            end
            row.name:SetText(item.name .. stackTag)
            row.name:SetTextColor(qColor[1], qColor[2], qColor[3], 1)
            if row.qualityBar then
                row.qualityBar:SetColorTexture(qColor[1], qColor[2], qColor[3], 0.85)
            end
            if row.iconFrame then
                row.iconFrame:SetBackdropBorderColor(qColor[1], qColor[2], qColor[3], 0.55)
            end
            if row.stackCount then
                row.stackCount:SetText(item.count > 1 and FormatCountBadge(item.count) or "")
            end
            local isZeroValue = (item.sellPrice or 0) == 0 or item.hasNoValue
            local itemValue
            if item.bag == nil then
                itemValue = ("|cff%sNot in bags|r"):format(self.HEX.subtle)
            elseif isZeroValue then
                itemValue = ("|cff%sCan be ignored or destroyed|r"):format(self.HEX.muted)
            else
                local stackValue = item.stackValue or (item.sellPrice * item.count)
                if item.count > 1 then
                    itemValue = ("%s  |cff%s(%s ea)|r"):format(
                        self:FormatMoney(stackValue),
                        self.HEX.subtle,
                        self:FormatMoney(item.sellPrice))
                else
                    itemValue = self:FormatMoney(item.sellPrice)
                end
            end
            row.value:SetText(itemValue)

            local visibleActions = {}
            local blockedStatus = isZeroValue and "sell" or "destroy"
            for _, cfg in ipairs(actions) do
                if cfg.status ~= blockedStatus then
                    visibleActions[#visibleActions + 1] = cfg
                end
            end

            local btnCount = #row.actionButtons
            local offsetIdx = btnCount - #visibleActions
            for i, btn in ipairs(row.actionButtons) do
                local cfg = visibleActions[i - offsetIdx]
                if cfg then
                    btn.label:SetText(cfg.label)
                    btn.actionStatus = cfg.status
                    local normalBorder = cfg.danger and self.COLORS.danger or self.COLORS.border
                    local hoverBorder = cfg.danger and self.COLORS.danger or self.COLORS.accent
                    local normalText = cfg.danger and self.COLORS.danger or self.COLORS.muted
                    local hoverText = cfg.danger and self.COLORS.danger or self.COLORS.text
                    local hoverBg = cfg.danger and self.COLORS.dangerSoft or self.COLORS.panelHover
                    btn.normalBorderColor = normalBorder
                    btn.hoverBorderColor = hoverBorder
                    btn.normalTextColor = normalText
                    btn.hoverTextColor = hoverText
                    btn.hoverBackgroundColor = hoverBg
                    btn:SetBackdropColor(unpack(self.COLORS.panel))
                    btn:SetBackdropBorderColor(unpack(normalBorder))
                    btn.label:SetTextColor(unpack(normalText))
                    btn:Show()
                else
                    btn.actionStatus = nil
                    btn:Hide()
                end
            end
            row:Show()
        else
            row.item = nil
            row:Hide()
        end
    end
end

function UI:Refresh()
    if not self.window then return end

    self.zeroValueFilter.label:SetText(addon.db.showZeroValue
        and ("0-VAL  |cff%sON|r"):format(self.HEX.green)
        or ("0-VAL  |cff%sOFF|r"):format(self.HEX.danger))

    if self.page == "settings" then
        return
    end

    local modeMeta = MODE_META[self.mode]
    if self.subtitle and modeMeta and modeMeta.subtitle then
        self.subtitle:SetText(modeMeta.subtitle)
    end

    local counts, items, sellValue, destroyableCount = self:BuildModeData()
    self.currentItems = items

    self.summary:SetText(("|cff%s%d|r review   |cff%s%d|r sell   |cff%s%d|r destroy   |cff%s%d|r ignored"):format(
        self.HEX.text, counts.review,
        self.HEX.accent, counts.sell,
        self.HEX.danger, counts.destroy,
        self.HEX.muted, counts.kept))
    self.value:SetText(self:FormatMoney(sellValue))
    self.status:SetText(addon.statusText)
    if self.destroyNextButton then
        self.status:ClearAllPoints()
        self.status:SetPoint("BOTTOMLEFT", self.window, "BOTTOMLEFT", 14, 15)
        if self.mode == "destroy" and self.clearDestroyButton then
            self.status:SetPoint("RIGHT", self.clearDestroyButton, "LEFT", -10, 0)
        else
            self.status:SetPoint("RIGHT", self.window, "BOTTOMRIGHT", -14, 15)
        end
    end
    local hasSearchText = self.searchBox:GetText() ~= ""
    self.searchFrame:SetBackdropBorderColor(unpack(
        self.searchBox:HasFocus() and self.COLORS.accent or self.COLORS.border))
    self.searchPlaceholder:SetShown(not hasSearchText)
    if self.searchClear then
        self.searchClear:SetShown(hasSearchText)
    end

    if self.destroyNextButton then
        local showDestroy = self.mode == "destroy"
        self.destroyNextButton:SetShown(showDestroy)
        if self.clearDestroyButton then
            self.clearDestroyButton:SetShown(showDestroy)
            if counts.destroy > 0 then
                self.clearDestroyButton:Enable()
                self.clearDestroyButton.normalBorderColor = self.COLORS.border
                self.clearDestroyButton.normalTextColor = self.COLORS.muted
                self.clearDestroyButton:SetBackdropBorderColor(unpack(self.COLORS.border))
                self.clearDestroyButton.label:SetTextColor(unpack(self.COLORS.muted))
            else
                self.clearDestroyButton:Disable()
                self.clearDestroyButton.normalBorderColor = self.COLORS.border
                self.clearDestroyButton.normalTextColor = self.COLORS.border
                self.clearDestroyButton:SetBackdropBorderColor(unpack(self.COLORS.border))
                self.clearDestroyButton.label:SetTextColor(unpack(self.COLORS.border))
            end
        end
        if showDestroy then
            self.destroyNextButton.label:SetText(("Destroy next (%d)"):format(destroyableCount))
            if destroyableCount > 0 then
                self.destroyNextButton:Enable()
                self.destroyNextButton.normalBorderColor = self.COLORS.danger
                self.destroyNextButton.hoverBorderColor = self.COLORS.danger
                self.destroyNextButton.normalTextColor = self.COLORS.danger
                self.destroyNextButton.hoverTextColor = self.COLORS.text
                self.destroyNextButton.hoverBackgroundColor = self.COLORS.dangerSoft
                self.destroyNextButton:SetBackdropBorderColor(unpack(self.COLORS.danger))
                self.destroyNextButton.label:SetTextColor(unpack(self.COLORS.danger))
            else
                self.destroyNextButton:Disable()
                self.destroyNextButton.normalBorderColor = self.COLORS.border
                self.destroyNextButton.normalTextColor = self.COLORS.muted
                self.destroyNextButton:SetBackdropBorderColor(unpack(self.COLORS.border))
                self.destroyNextButton.label:SetTextColor(unpack(self.COLORS.muted))
            end
        end
    end

    self.content:SetWidth(math.max(self.scrollFrame:GetWidth(), 1))
    self.content:SetHeight(math.max(#items * self.ROW_HEIGHT, 1))
    self.scrollFrame:UpdateScrollChildRect()
    self.scrollbar:Update()
    local visibleRows = math.ceil(math.max(self.scrollFrame:GetHeight(), 1) / self.ROW_HEIGHT) + 2
    local rowCapacity = math.min(#items, visibleRows)
    while #self.rows < rowCapacity do
        self.rows[#self.rows + 1] = self:CreateRow(#self.rows + 1)
    end

    self:RenderRows()
    if #items == 0 and addon.pendingItemInfo then
        self.emptyState:SetText("Loading item details...")
        self.emptyState:Show()
    elseif #items == 0 then
        local message
        if self.search ~= "" then
            message = "No items match your search."
        elseif modeMeta and modeMeta.emptyText then
            message = modeMeta.emptyText
        else
            message = "No items in this list."
        end
        self.emptyState:SetText(message)
        self.emptyState:Show()
    else
        self.emptyState:Hide()
    end

    for mode, button in pairs(self.modeButtons) do
        local selected = self.mode == mode
        local accentColor = mode == "destroy" and self.COLORS.danger or self.COLORS.accent
        button:SetBackdropColor(unpack(selected and self.COLORS.panel or self.COLORS.background))
        button:SetBackdropBorderColor(unpack(selected and accentColor or self.COLORS.border))
        button.label:SetTextColor(unpack(selected and accentColor or self.COLORS.muted))
        button.label:SetText(("%s  (%d)"):format(button.modeLabel, counts[mode]))
        if button.activeBar then
            button.activeBar:SetShown(selected)
        end
    end
end

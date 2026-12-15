local _, addon = ...
local eventFrame = CreateFrame("Frame")

function addon:RefreshUI()
    if self.UI and self.UI.Refresh then
        self.UI:Refresh()
    end
end

-------------------------------------------------------------------------------
-- Shift-click bag item -> autofill search with plain item name (no [] brackets)
-------------------------------------------------------------------------------
local function ExtractItemName(link)
    if not link or link == "" or link == "[]" then return nil end
    -- Try extracting from full item link: |c...|Hitem:...|h[Item Name]|h|r
    local name = link:match("|h%[([^%]]+)%]|h")
    if name and name ~= "" then
        return name
    end
    -- Fallback to GetItemInfo only if link looks like a real item link
    if link:sub(1, 2) == "|c" then
        local infoName = GetItemInfo(link)
        if infoName and infoName ~= "" then
            return infoName
        end
    end
    return nil
end

function addon:AutofillSearchFromLink(itemLink)
    if not self.UI or not self.UI.searchBox then
        return
    end
    if not itemLink then
        return
    end
    local itemName = ExtractItemName(itemLink)
    if not itemName or itemName == "" then
        return
    end
    local searchBox = self.UI.searchBox
    searchBox:SetText(itemName)
    searchBox:ClearFocus()
    self.UI.searchPlaceholder:Hide()
    self.UI.search = itemName:lower()
    self.UI.scrollFrame:SetVerticalScroll(0)
    self.UI:Refresh()
end

-- Modern (10.0+) approach: hook HandleModifiedItemClick globally instead of
-- individual bag buttons. This works with ContainerFrameCombinedBags and the
-- ContainerFrameItemButtonMixin system.
hooksecurefunc("HandleModifiedItemClick", function(link, itemLocation)
    if not IsShiftKeyDown() then
        return
    end
    -- Only handle clicks originating from bags
    if not itemLocation or not itemLocation:IsBagAndSlot() then
        return
    end
    addon:AutofillSearchFromLink(link)
end)

function InventoryCleanupAssistant_Toggle()
    if addon.UI then
        addon.UI:Toggle()
    end
end

function InventoryCleanupAssistant_Command()
    InventoryCleanupAssistant_Toggle()
end

eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("BAG_OPEN")
eventFrame:RegisterEvent("BAG_CLOSED")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
eventFrame:RegisterEvent("ITEM_DATA_LOAD_RESULT")
eventFrame:RegisterEvent("MERCHANT_SHOW")
eventFrame:RegisterEvent("MERCHANT_CLOSED")
eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        addon:InitializeDatabase()
        addon:ScanBags()
        addon.UI:Create()
        addon.UI.window:Show()
    elseif event == "BAG_OPEN" or event == "BAG_CLOSED" then
        C_Timer.After(0, function()
            if addon.UI then
                addon.UI:UpdateOpenBagsButton()
            end
        end)
    elseif event == "BAG_UPDATE_DELAYED" then
        addon:ScanBags()
    elseif event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
        local itemID, success = ...
        if addon.requestedItems[itemID] then
            addon.requestedItems[itemID] = nil
            if success then
                addon.itemInfoCache[itemID] = nil
                addon.failedItemInfo[itemID] = nil
            elseif (addon.itemInfoAttempts[itemID] or 0) >= addon.constants.maxItemInfoRequests then
                addon.failedItemInfo[itemID] = true
            end
            addon:ScheduleScan()
        end
    elseif event == "MERCHANT_SHOW" then
        addon.merchantOpen = true
        addon:ScanBags()
        addon:StartSelling()
    elseif event == "MERCHANT_CLOSED" then
        addon.merchantOpen = false
        addon:StopSelling()
    end
end)

SLASH_INVENTORYCLEANUPASSISTANT1 = "/ica"
SlashCmdList.INVENTORYCLEANUPASSISTANT = InventoryCleanupAssistant_Command

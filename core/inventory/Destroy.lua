local _, addon = ...

local function IsZeroValueItem(item)
    return (item.sellPrice or 0) == 0 or item.hasNoValue
end

function addon:GetNextDestroyItem()
    local showZeroValue = not self.db or self.db.showZeroValue
    for _, item in ipairs(self.bagSlots or self.items) do
        if self:GetItemStatus(item) == "destroy"
            and IsZeroValueItem(item)
            and item.bag ~= nil
            and item.slot ~= nil
            and not item.isLocked
            and (showZeroValue or item.sellPrice ~= 0)
            and not self:IsExcluded(item) then
            return item
        end
    end
    return nil
end

function addon:DestroyItem(item)
    if InCombatLockdown() then
        self.statusText = "Cannot destroy items while in combat."
        self:RefreshUI()
        return false
    end
    if not item or item.bag == nil or item.slot == nil then
        self.statusText = "No eligible item in your bags to destroy."
        self:RefreshUI()
        return false
    end
    if not IsZeroValueItem(item) then
        self.statusText = "Items with vendor value cannot be destroyed."
        self:RefreshUI()
        return false
    end
    if self:IsExcluded(item) or self:GetItemStatus(item) ~= "destroy" then
        return false
    end

    local current = C_Container.GetContainerItemInfo(item.bag, item.slot)
    if not current or current.itemID ~= item.itemID or current.isLocked then
        self.statusText = "Item moved or is locked. Rescanning bags..."
        self:ScheduleScan()
        return false
    end

    if CursorHasItem() then
        self.statusText = "Put down your cursor item before destroying."
        self:RefreshUI()
        return false
    end

    ClearCursor()
    C_Container.PickupContainerItem(item.bag, item.slot)
    if not CursorHasItem() then
        self.statusText = "Could not pick up item to destroy."
        self:RefreshUI()
        return false
    end

    DeleteCursorItem()
    self.statusText = ("Destroyed: %s"):format(item.name)
    self:ScheduleScan()
    return true
end

function addon:DestroyNextItem()
    local item = self:GetNextDestroyItem()
    if not item then
        self.statusText = "No items in the Destroy list are currently in your bags."
        self:RefreshUI()
        return false
    end
    return self:DestroyItem(item)
end

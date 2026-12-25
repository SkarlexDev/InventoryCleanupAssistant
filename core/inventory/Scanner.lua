local _, addon = ...

function addon:ScanBags()
    if not self.db then
        self:InitializeDatabase()
    end
    wipe(self.items)
    wipe(self.bagSlots)
    wipe(self.bagItemIDs)
    self.pendingItemInfo = false
    local itemsToRequest = {}
    local grouped = {}
    local maxQuality = self.constants.maxQuality
    local questItemClass = self.constants.questItemClass
    local maxRequests = self.constants.maxItemInfoRequests

    for bag = 0, self.constants.bagCount do
        local slots = C_Container.GetContainerNumSlots(bag)
        for slot = 1, slots do
            local bagItem = C_Container.GetContainerItemInfo(bag, slot)
            if bagItem and bagItem.itemID then
                local itemID = bagItem.itemID
                self.bagItemIDs[itemID] = true
                local name, _, quality, _, price, classID =
                    self:GetCachedItemInfo(itemID, bagItem.hyperlink)

                if not name
                    and not self.failedItemInfo[itemID]
                    and (self.itemInfoAttempts[itemID] or 0) < maxRequests then
                    self.pendingItemInfo = true
                    itemsToRequest[itemID] = true
                end

                quality = bagItem.quality or quality
                if type(quality) == "number"
                    and quality >= 0
                    and quality <= maxQuality
                    and classID ~= questItemClass then
                    local linkName = bagItem.hyperlink and self:ExtractItemName(bagItem.hyperlink)
                    local itemName = name or linkName or ("Item " .. itemID)
                    local sellPrice = type(price) == "number" and price or 0
                    local count = bagItem.stackCount or 1
                    local slotEntry = {
                        bag = bag,
                        slot = slot,
                        itemID = itemID,
                        name = itemName,
                        nameLower = itemName:lower(),
                        link = bagItem.hyperlink,
                        icon = bagItem.iconFileID,
                        count = count,
                        sellPrice = sellPrice,
                        stackValue = sellPrice * count,
                        quality = quality,
                        isLocked = bagItem.isLocked,
                        hasNoValue = bagItem.hasNoValue,
                        hasLoot = bagItem.hasLoot,
                    }

                    if not self:IsExcluded(slotEntry) then
                        self.bagSlots[#self.bagSlots + 1] = slotEntry

                        local group = grouped[itemID]
                        if group then
                            group.count = group.count + count
                            group.stackCountNum = group.stackCountNum + 1
                            group.stackValue = group.sellPrice * group.count
                            if not slotEntry.isLocked and group.isLocked then
                                group.bag = bag
                                group.slot = slot
                                group.isLocked = false
                            end
                            if not slotEntry.hasNoValue then
                                group.hasNoValue = false
                            end
                            if slotEntry.hasLoot then
                                group.hasLoot = true
                            end
                            group.slots[#group.slots + 1] = slotEntry
                        else
                            group = {
                                bag = bag,
                                slot = slot,
                                itemID = itemID,
                                name = itemName,
                                nameLower = slotEntry.nameLower,
                                link = bagItem.hyperlink,
                                icon = bagItem.iconFileID,
                                count = count,
                                stackCountNum = 1,
                                sellPrice = sellPrice,
                                stackValue = sellPrice * count,
                                quality = quality,
                                isLocked = bagItem.isLocked,
                                hasNoValue = bagItem.hasNoValue,
                                hasLoot = bagItem.hasLoot,
                                slots = { slotEntry },
                            }
                            grouped[itemID] = group
                            self.items[#self.items + 1] = group
                        end
                    end
                end
            end
        end
    end

    for itemID in pairs(itemsToRequest) do
        self:RequestItemInfo(itemID)
    end

    self:RefreshUI()
end

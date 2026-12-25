local _, addon = ...

local itemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo

function addon:ExtractItemName(text)
    if not text or text == "" or text == "[]" then
        return nil
    end
    local name = text:match("|h%[([^%]]+)%]|h")
    if name and name ~= "" then
        return name
    end
    if text:sub(1, 1) == "[" and text:sub(-1) == "]" then
        local stripped = text:sub(2, -2)
        return stripped ~= "" and stripped or nil
    end
    if text:sub(1, 2) == "|c" then
        local infoName = itemInfo(text)
        if infoName and infoName ~= "" then
            return infoName
        end
    end
    return nil
end

function addon:GetCachedItemInfo(itemID, link)
    local cached = self.itemInfoCache[itemID]
    if cached then
        return cached.name, cached.link, cached.quality, cached.icon, cached.sellPrice, cached.classID
    end

    local name, itemLink, quality, _, _, _, _, _, _, icon, sellPrice, classID = itemInfo(link or itemID)
    if name then
        cached = {
            name = name,
            link = itemLink,
            quality = quality,
            icon = icon,
            sellPrice = sellPrice,
            classID = classID,
        }
        self.itemInfoCache[itemID] = cached
        return cached.name, cached.link, cached.quality, cached.icon, cached.sellPrice, cached.classID
    end
end

function addon:RequestItemInfo(itemID)
    if self.requestedItems[itemID]
        or self.failedItemInfo[itemID]
        or (self.itemInfoAttempts[itemID] or 0) >= self.constants.maxItemInfoRequests then
        return
    end

    self.requestedItems[itemID] = true
    self.itemInfoAttempts[itemID] = (self.itemInfoAttempts[itemID] or 0) + 1
    C_Timer.After(0, function()
        C_Item.RequestLoadItemDataByID(itemID)
    end)
end

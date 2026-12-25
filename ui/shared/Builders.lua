local _, addon = ...
local UI = addon.UI
local SKLib = assert(_G.SKLib, "Inventory Cleanup Assistant requires SKLib")

local DEFAULT_INSETS = SKLib.UI.DEFAULT_INSETS

function UI:ConfigureFrame(frame, params)
    SKLib.UI:ConfigureFrame(frame, params, false)
end

function UI:CreateBackdropFrame(params)
    return SKLib.UI:CreateBackdropFrame(params, self.COLORS)
end

function UI:CreateFont(parent, text, template, point, relativeTo, relativePoint, x, y)
    return SKLib.UI:CreateFont(parent, text, template, point, relativeTo, relativePoint, x, y)
end

function UI:CreateActionButton(parent, width, name)
    return SKLib.UI:ButtonBuilder({
        buttonName = name,
        parent = parent,
        width = width,
        height = 26,
        defaultCenter = false,
        insets = DEFAULT_INSETS,
        background = self.COLORS.panel,
        hoverBackground = self.COLORS.panelHover,
        border = self.COLORS.border,
        hoverBorder = self.COLORS.accent,
        text = "",
        fontTemplate = "GameFontNormalSmall",
        textColor = self.COLORS.muted,
        hoverTextColor = self.COLORS.text,
    })
end

function UI:CreateItemRow(parent, options)
    local row = self:CreateBackdropFrame({
        parent = parent,
        height = options.height,
        backgroundColor = self.COLORS.row,
        borderColor = self.COLORS.border,
        backdrop = { insets = DEFAULT_INSETS },
    })
    row:EnableMouse(true)

    local accentBar = row:CreateTexture(nil, "ARTWORK")
    accentBar:SetWidth(2)
    accentBar:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -6)
    accentBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 6)
    accentBar:SetColorTexture(unpack(self.COLORS.border))
    row.qualityBar = accentBar

    local iconFrame = self:CreateBackdropFrame({
        parent = row,
        width = options.iconSize + 2,
        height = options.iconSize + 2,
        point = { "LEFT", row, "LEFT", options.iconInset, 0 },
        backgroundColor = self.COLORS.background,
        borderColor = self.COLORS.border,
        backdrop = { insets = false },
    })
    row.iconFrame = iconFrame

    row.icon = iconFrame:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 1, -1)
    row.icon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -1, 1)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row.stackCount = self:CreateFont(iconFrame, "", "GameFontHighlightSmall",
        "BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -1, 0, nil, nil, 10, "OUTLINE", "OVERLAY")
    row.stackCount:SetJustifyH("RIGHT")

    row.name = self:CreateFont(row, "", options.nameTemplate,
        "TOPLEFT", iconFrame, "TOPRIGHT", options.nameGap, options.nameTop)
    row.name:SetWidth(options.nameWidth)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    if options.nameVerticalJustify then
        row.name:SetJustifyV(options.nameVerticalJustify)
    end

    row.value = self:CreateFont(row, "", options.valueTemplate,
        "RIGHT", row, "RIGHT", -options.valueRightInset, 0)
    row.value:SetJustifyH(options.valueJustify or "RIGHT")
    row.value:SetWordWrap(false)
    row.value:SetTextColor(unpack(self.COLORS.gold))

    row:SetScript("OnEnter", function(widget)
        if not widget.item then return end
        widget:SetBackdropColor(unpack(UI.COLORS.panelHover))
        widget:SetBackdropBorderColor(unpack(UI.COLORS.accent))
        GameTooltip:SetOwner(widget, options.tooltipAnchor or "ANCHOR_LEFT")
        if widget.item.bag and widget.item.slot then
            GameTooltip:SetBagItem(widget.item.bag, widget.item.slot)
        else
            GameTooltip:SetHyperlink(
                widget.item.link or ("item:" .. widget.item.itemID))
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(widget)
        widget:SetBackdropColor(unpack(UI.COLORS.row))
        widget:SetBackdropBorderColor(unpack(UI.COLORS.border))
        GameTooltip:Hide()
    end)
    return row
end

local _, addon = ...
local UI = addon.UI

local BUTTON_WIDTH = 54
local BUTTON_GAP = 4
local RIGHT_INSET = 7

local function CreateRowActionButton(ui, row, anchor)
    local button = ui:CreateActionButton(row, BUTTON_WIDTH)
    if anchor then
        button:SetPoint("RIGHT", anchor, "LEFT", -BUTTON_GAP, 0)
    else
        button:SetPoint("RIGHT", row, "RIGHT", -RIGHT_INSET, 0)
    end
    button:SetScript("OnClick", function(self)
        if row.item and self.actionStatus then
            addon:SetItemStatus(row.item, self.actionStatus)
        end
    end)
    return button
end

function UI:CreateRow(index)
    local buttonsTotalWidth = (BUTTON_WIDTH * 2) + BUTTON_GAP + RIGHT_INSET
    local textRightInset = buttonsTotalWidth + 10

    local row = self:CreateItemRow(self.content, {
        height = self.ROW_HEIGHT,
        iconSize = 30,
        iconInset = 8,
        nameTemplate = "GameFontNormal",
        nameGap = 10,
        nameTop = 1,
        nameWidth = 300,
        nameVerticalJustify = "BOTTOM",
        valueTemplate = "GameFontHighlightSmall",
        valueJustify = "LEFT",
        valueRightInset = textRightInset,
        tooltipAnchor = "ANCHOR_LEFT",
    })
    row.name:ClearAllPoints()
    row.name:SetPoint("TOPLEFT", row.iconFrame, "TOPRIGHT", 10, -1)
    row.name:SetPoint("RIGHT", row, "RIGHT", -textRightInset, 0)
    row.name:SetWordWrap(false)

    row.value:ClearAllPoints()
    row.value:SetPoint("BOTTOMLEFT", row.iconFrame, "BOTTOMRIGHT", 10, 1)
    row.value:SetPoint("RIGHT", row, "RIGHT", -textRightInset, 0)
    row.value:SetWordWrap(false)

    row.ignoreAction = CreateRowActionButton(self, row, nil)
    row.action = CreateRowActionButton(self, row, row.ignoreAction)

    row.actionButtons = { row.action, row.ignoreAction }
    row.index = index
    return row
end

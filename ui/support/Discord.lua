local _, addon = ...
local UI = addon.UI

local SKLib = assert(_G.SKLib, "Inventory Cleanup Assistant requires SKLib")
local POPUP_ID = "INVENTORY_CLEANUP_ASSISTANT_DISCORD_INVITE"

SKLib.Support:RegisterDiscordPopup(POPUP_ID, "Inventory Cleanup Assistant")

function UI:CreateDiscordSupport(parent, anchor)
    return SKLib.Support:CreateSection({
        parent = parent,
        anchor = anchor,
        addonTitle = "Inventory Cleanup Assistant",
        dialogID = POPUP_ID,
        heading = "Support",
        description = "Need help, found an issue, or want to share feedback? Join the community on Discord.",
        headingColor = self.COLORS.accent,
        descriptionColor = self.COLORS.muted,
        buttonWidth = 160,
        buttonHeight = 30,
        gap = 18,
    })
end

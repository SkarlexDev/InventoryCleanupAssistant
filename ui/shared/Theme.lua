local _, addon = ...
local SKLib = assert(_G.SKLib, "Inventory Cleanup Assistant requires SKLib")

local MODES = {
    {
        id = "review",
        label = "Review",
        subtitle = "Sort bag items into Sell, Destroy, or Ignore",
        emptyText = "All caught up! No items waiting for review.",
    },
    {
        id = "sell",
        label = "Sell",
        subtitle = "Automatically sold whenever you visit a vendor",
        emptyText = "No items marked for sale yet.",
    },
    {
        id = "destroy",
        label = "Destroy",
        subtitle = "0-value items  ·  Destroy one stack per click",
        emptyText = "No 0-value items in the Destroy list.",
    },
    {
        id = "kept",
        label = "Ignore",
        subtitle = "Protected items  ·  Never sold or destroyed",
        emptyText = "No ignored items yet.",
    },
}
local QUALITY_COLORS = {
    [0] = { 0.62, 0.62, 0.62 },
    [1] = { 1, 1, 1 },
    [2] = { 0.12, 1, 0 },
    [3] = { 0, 0.44, 0.87 },
    [4] = { 0.64, 0.21, 0.93 },
}
local ROW_HEIGHT = 44
local THEME = SKLib.Theme.colors
local COLORS = {
    background = THEME.background,
    panel = { THEME.panel[1], THEME.panel[2], THEME.panel[3], THEME.panel[4] or 1 },
    panelRaised = THEME.panelRaised,
    row = THEME.panelRaised,
    hover = THEME.panelHover,
    accent = THEME.accent,
    accentSoft = THEME.accentSoft,
    text = THEME.text,
    muted = THEME.muted,
    subtle = THEME.subtle or THEME.muted,
    panelHover = THEME.panelHover,
    border = THEME.border,
    borderStrong = THEME.borderStrong or THEME.border,
    gold = THEME.gold or { 0.973, 0.816, 0.365, 1 },
    toggleOn = THEME.green,
    toggleOff = THEME.danger or { 0.937, 0.396, 0.424, 1 },
    danger = THEME.danger or { 0.937, 0.396, 0.424, 1 },
    dangerSoft = THEME.dangerSoft or { 0.286, 0.114, 0.129, 0.92 },
    warning = THEME.warning or { 0.961, 0.757, 0.314, 1 },
}

local HEX = SKLib.Theme.hex or {
    text = "eff3f8",
    muted = "9eabbe",
    subtle = "738093",
    accent = "50cebd",
    green = "4cc991",
    danger = "ef656c",
    warning = "f5c150",
    info = "66b0fa",
    gold = "f8d05d",
}

local UI = { mode = "review", search = "", rows = {}, currentItems = {} }
addon.UI = UI
UI.MODES = MODES
UI.QUALITY_COLORS = QUALITY_COLORS
UI.ROW_HEIGHT = ROW_HEIGHT
UI.COLORS = COLORS
UI.HEX = HEX

function UI:FormatMoney(value)
    return SKLib.Util.FormatMoney(value)
end

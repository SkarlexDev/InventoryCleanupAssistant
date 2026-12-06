local _, addon = ...
local SKLib = assert(_G.SKLib, "Inventory Cleanup Assistant requires SKLib")

local MODES = {
    { id = "review", label = "Review" },
    { id = "sell", label = "Sell" },
    { id = "kept", label = "Ignore" },
}
local QUALITY_COLORS = {
    [0] = { 0.62, 0.62, 0.62 },
    [1] = { 1, 1, 1 },
    [2] = { 0.12, 1, 0 },
    [3] = { 0, 0.44, 0.87 },
    [4] = { 0.64, 0.21, 0.93 },
}
local ROW_HEIGHT = 40
local THEME = SKLib.Theme.colors
local COLORS = {
    background = THEME.background,
    panel = { THEME.panel[1], THEME.panel[2], THEME.panel[3], 1 },
    row = THEME.panelRaised,
    hover = { 0.12, 0.16, 0.21, 1 },
    accent = THEME.accent,
    text = THEME.text,
    muted = THEME.muted,
    panelHover = THEME.panelHover,
    border = THEME.border,
    gold = { 1, 0.82, 0.2, 1 },
    toggleOn = THEME.green,
    toggleOff = { 0.88, 0.35, 0.38, 1 },
}

local UI = { mode = "review", search = "", rows = {} }
addon.UI = UI
UI.MODES = MODES
UI.QUALITY_COLORS = QUALITY_COLORS
UI.ROW_HEIGHT = ROW_HEIGHT
UI.COLORS = COLORS

function UI:FormatMoney(value)
    return SKLib.Util.FormatMoney(value)
end

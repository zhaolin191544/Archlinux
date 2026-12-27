-- NvChad's look, set up for a glass window: nothing paints a background, so
-- the glass shows through, and the greys are light enough to read on it.
-- Every option: https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
---@type ChadrcConfig
local M = {}

-- One quiet pill per item on the status line: only its icon has a colour.
local function quiet(groups)
  local modes = {
    Normal = "blue", Visual = "cyan", Insert = "dark_purple", Terminal = "green", NTerminal = "yellow",
    Replace = "orange", Confirm = "teal", Command = "green", Select = "blue",
  }
  for name, colour in pairs(modes) do
    groups["St_" .. name .. "Mode"] = { fg = colour, bg = "one_bg" }
    groups["St_" .. name .. "ModeSep"] = { fg = "one_bg", bg = "NONE" }
    groups["St_" .. name .. "modeText"] = { fg = "white", bg = "one_bg" }
  end
  for name, colour in pairs { file = "blue", Pos = "yellow", cwd = "orange", lsp = "green" } do
    groups["St_" .. name .. "_bg"] = { fg = colour, bg = "one_bg" }
    groups["St_" .. name .. "_sep"] = { fg = "one_bg", bg = "NONE" }
    groups["St_" .. name .. "_txt"] = { fg = "white", bg = "one_bg" }
  end
  return groups
end

local raised = "#1b1a28"

M.base46 = {
  theme = "catppuccin",
  theme_toggle = { "catppuccin", "tokyonight" },
  transparency = true,
  hl_override = quiet {
    Comment = { fg = "#a9b1d0", italic = true },
    ["@comment"] = { fg = "#a9b1d0", italic = true },
    LineNr = { fg = "#8d93b0" },
    CursorLineNr = { fg = "sun", bold = true },
    ["@keyword"] = { bold = true },
    Visual = { bg = "#46457a" },
    IblChar = { fg = "#55557a" },
    IblScopeChar = { fg = "#a5a8d8" },
    WinSeparator = { fg = "#55557a" },
    NormalFloat = { bg = raised },
    FloatBorder = { fg = "#7f84a8", bg = raised },
    Pmenu = { bg = raised },
    WhichKeyNormal = { bg = raised },
    NvDashAscii = { fg = "blue", bg = "NONE" },
    NvDashButtons = { fg = "white", bg = "NONE" },
    NvDashFooter = { fg = "#a9b1d0", bg = "NONE" },
    StatusLine = { bg = "NONE" },
    St_EmptySpace = { bg = "NONE" },
    St_sep_r = { fg = "one_bg", bg = "NONE" },
    Tabline = { bg = "NONE" },
    TbFill = { bg = "NONE" },
    TbBufOn = { fg = "white", bg = "#3b3a56", bold = true },
    TbBufOnClose = { bg = "#3b3a56" },
    TbBufOnModified = { bg = "#3b3a56" },
    TbBufOff = { fg = "#a9b1d0", bg = "NONE" },
    TbBufOffClose = { bg = "NONE" },
    TbBufOffModified = { bg = "NONE" },
  },
  hl_add = {
    TelescopeBorder = { fg = "#7f84a8", bg = "NONE" },
    TelescopePromptBorder = { fg = "#7f84a8", bg = "NONE" },
    TabLine = { bg = "NONE" },
    TabLineFill = { bg = "NONE" },
    BlinkCmpMenu = { bg = raised },
    BlinkCmpMenuBorder = { fg = "#7f84a8", bg = raised },
    BlinkCmpDoc = { bg = raised },
    BlinkCmpDocBorder = { fg = "#7f84a8", bg = raised },
  },
}

M.ui = {
  cmp = { style = "atom_colored" },
  telescope = { style = "bordered" },
  statusline = { theme = "minimal", separator_style = "round" },
  tabufline = { lazyload = false, order = { "treeOffset", "buffers", "tabs" } },
}

M.nvdash = {
  load_on_startup = true,
  buttons = {
    { txt = "\u{f002}  打开文件", keys = "ff", cmd = "Telescope find_files" },
    { txt = "\u{f017}  最近的文件", keys = "fo", cmd = "Telescope oldfiles" },
    { txt = "\u{f0f6}  搜索内容", keys = "fw", cmd = "Telescope live_grep" },
    { txt = "\u{f1fc}  换主题", keys = "th", cmd = ":lua require('nvchad.themes').open()" },
    { txt = "\u{f11c}  全部按键", keys = "ch", cmd = "NvCheatsheet" },
  },
}

M.term = { float = { row = 0.15, col = 0.15, width = 0.7, height = 0.65, border = "rounded" } }

return M

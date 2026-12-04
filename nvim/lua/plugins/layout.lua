--------------------------------------------------------------------------------
--# Layout #--------------------------------------------------------------------

vim.pack.add({
    'https://github.com/karnull/tokyoburn.nvim',     -- color theme
    'https://github.com/MunifTanjim/nui.nvim',       -- message UI framework
    'https://github.com/folke/noice.nvim',           -- message UI
    'https://github.com/airblade/vim-gitgutter',     -- git column
    'https://github.com/sindrets/diffview.nvim',     -- git diffview
    'https://github.com/nvim-tree/nvim-web-devicons',-- nerdfonts (req diffview)
    'https://github.com/nvim-lualine/lualine.nvim',  -- statusbar
    'https://github.com/christoomey/vim-tmux-navigator', -- tmux pane keys, wanted even in quick edits
})


--# Color Theme #---------------------------------------------------------------

require("tokyoburn").setup({
    transparent = true,
    styles = {
        comments = { italic = false },
        sidebars = "transparent",
        floats = "transparent",
    },
    terminal_colors = true,
    lualine_bold = true,
})
vim.cmd[[colorscheme tokyoburn-night]]


--# Statusline #----------------------------------------------------------------

local colors = require("tokyoburn.colors").setup({ transform = true })
local inactive_green = require("tokyoburn.util").darken(colors.green2, 0.6, colors.black)
local statusline_theme = require("lualine.themes.tokyoburn")
statusline_theme.inactive = {
    a = { bg = inactive_green, fg = colors.fg },
    b = { bg = colors.black, fg = inactive_green },
    c = { bg = colors.bg_statusline, fg = inactive_green },
}

-- gitgutter already tracks these, so lualine needn't start its own git diff on every buffer switch
local function gitgutterDiff()
    if vim.fn.exists('*GitGutterGetHunkSummary') == 0 then return nil end
    local added, modified, removed = unpack(vim.fn.GitGutterGetHunkSummary())
    return { added = added, modified = modified, removed = removed }
end
local diff = { 'diff', source = gitgutterDiff }

require('lualine').setup({
    options = { theme = statusline_theme },
    sections = {
        lualine_b = { 'branch', diff, 'diagnostics' },
        lualine_x = { {
            require("noice").api.statusline.mode.get,
            cond = require("noice").api.statusline.mode.has,
        } },
    },
    -- Filename leads where the mode and branch were; noice's mode is global so it stays on the focused split
    inactive_sections = {
        lualine_a = { 'filename' },
        lualine_b = { diff, 'diagnostics' },
        lualine_c = {},
        lualine_x = {},
        lualine_y = {},
        lualine_z = { 'location' },
    },
})


--# Git Gutter #----------------------------------------------------------------

vim.g.gitgutter_enabled = 1       -- Enable GitGutter always
vim.o.signcolumn = 'yes'          -- Always show the sign column (gutter)


--# Git Diffview #--------------------------------------------------------------

vim.opt.fillchars:append { diff = " " }


--# noice #---------------------------------------------------------------------

require("noice").setup({
    -- Keep messages on screen for longer
    views = { mini = { timeout = 10000, }, },

    lsp = {
        progress = {
            enabled = false,          -- Disable LSP progress messages
        },
        override = {
            ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
            ["vim.lsp.util.stylize_markdown"] = true,
            ["cmp.entry.get_documentation"] = true,
        },
    },

    presets = {
        command_palette = true,       -- position the cmdline and popupmenu together
        long_message_to_split = true, -- long messages will be sent to a split
        inc_rename = false,           -- enables an input dialog for inc-rename. nvim
        lsp_doc_border = true,        -- add a border to hover docs and signature help
    },

    routes = {{
        filter = {
            event = "lsp",
            kind = "progress",
            cond = function(message)
                local client = vim.tbl_get(message.opts, "progress", "client")
                return client == "jdtls"
            end,
        },
        opts = { skip = true },
    },},

    cmdline = { format = {
        regex_down = {
            kind = "search", lang = "regex", title = " Regex Search ",
            pattern = "^/\\v", icon = " "
        },

        regex_up = {
            kind = "search", lang = "regex" , title = " Regex Search ",
            pattern = "^%?\\v", icon = " "
        },

        replace_all = {
            lang = "regex", title = " Replace All ",
            pattern = "^:%%s/", icon = "󰬲 "
        },

        replace_sel = {
            lang = "regex", title = " Replace Selected ",
            pattern = "^:'<,'>s/", icon = "󰬲 ",
        },
    } },
})


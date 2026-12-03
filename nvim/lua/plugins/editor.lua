--------------------------------------------------------------------------------
--# Editor #--------------------------------------------------------------------

vim.pack.add({
    'https://github.com/numToStr/Comment.nvim',          -- easier commenting
    'https://github.com/kylechui/nvim-surround',         -- more surround actions
    'https://github.com/karnull/ifdef.nvim',             -- surrounding #defines
    'https://github.com/Djancyp/better-comments.nvim',   -- colour coded comments
    'https://github.com/lukas-reineke/indent-blankline.nvim',-- indent guides
	'https://github.com/YousefHadder/markdown-plus.nvim',    -- markdown preview
})

--# Enable Plugins #------------------------------------------------------------

require('Comment').setup()
require("nvim-surround").setup()
require('ifdef').setup()


--# Debugger #------------------------------------------------------------------

-- vimspector probes the python3 provider as it loads, about 80ms, so it waits for first use
vim.pack.add({ 'https://github.com/puremourning/vimspector' }, { load = false })
vim.g.vimspector_enable_mappings = 'HUMAN'

local vimspector_keys = {
    '<F3>', '<F4>', '<F5>', '<F6>', '<F8>', '<F9>', '<F10>', '<F11>', '<F12>',
    '<leader><F5>', '<leader><F8>', '<leader><F9>',
}

local function loadVimspector()
    for _, key in ipairs(vimspector_keys) do
        pcall(vim.keymap.del, 'n', key)
    end
    vim.cmd.packadd('vimspector')
end

for _, key in ipairs(vimspector_keys) do
    vim.keymap.set('n', key, function()
        loadVimspector()
        vim.api.nvim_feedkeys(vim.keycode(key), 'm', false)
    end)
end

vim.api.nvim_create_autocmd('CmdUndefined', {
    pattern = 'Vimspector*',
    once = true,
    callback = loadVimspector,
})


--# Keybinds #------------------------------------------------------------------

Map('ni', '<leader>h',  ':Ifdef current<CR>') -- surrounding defines
Map('n', '<leader>u',  ':UndotreeToggle<CR>') -- undo tree


--# Better Comments #-----------------------------------------------------------

require('better-comment').Setup({
    tags = {{
        name = "TODO",
        fg = "white",
        bg = "#0a7aca",
        bold = true,
        virtual_text = "",
    },{
        name = "FIX",
        fg = "white",
        bg = "#f44747",
        bold = true,
        virtual_text = "",
    },{
        name = "WARNING",
        fg = "#FFA500",
        bg = "",
        bold = false,
        virtual_text = "",
    },{
        name = "!",
        fg = "#f44747",
        bg = "",
        bold = true,
        virtual_text = "",
    }}
})


--# Indent Blankline #----------------------------------------------------------

local hooks = require("ibl.hooks")

-- Define your highlight groups
hooks.register(hooks.type.HIGHLIGHT_SETUP, function()
    vim.api.nvim_set_hl(0, "IndentDark", { fg = "#2f4f4f" })
    vim.api.nvim_set_hl(0, "IndentStrong", { fg = "#ff5f87" })
end)

-- Setup indent-blankline
require("ibl").setup {
    indent = {
        highlight = {
            "IndentDark",
            "IndentDark",
            "IndentDark",
            "IndentDark",
            "IndentDark",
            "IndentDark",
            "IndentStrong",
        },
    },
    scope = {
        enabled = true,
        highlight = "IndentStrong",
    },
}

--# Markdown Preview #----------------------------------------------------------

-- setup loads every module up front, so it waits for the first markdown buffer
local function setupMarkdown()
    require("markdown-plus").setup()
end

local markdown_open = vim.iter(vim.api.nvim_list_bufs()):any(function(buf)
    return vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == 'markdown'
end)

if markdown_open then
    setupMarkdown()
else
    vim.api.nvim_create_autocmd('FileType', {
        pattern = 'markdown',
        once = true,
        callback = setupMarkdown,
    })
end

-- usage

-- <leader>lt +
--   u    unordered (-)
--   t    task (- [ ])
--   n    numbered (1.)
--   N    numbered paren (1))
--   l    lowercase letter (a.)
--   L    uppercase letter (A.)
--   p    lowercase letter paren (a))
--   P    uppercase letter paren (A))
--   c    clear (strip all list markers)

-- clear all highlight: <leader>mF

-- select codeblock: <leader>mc

-- Headings:
--    Use ]] and [[ to jump between headers quickly
--    <leader>h+ Higher heading
--    <leader>h- Lower heading
--    <leader>h<num> Make that heading

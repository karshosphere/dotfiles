-------------------------------------------------------------------------------
--# Navigate #-----------------------------------------------------------------

vim.pack.add({
    'https://github.com/nvim-telescope/telescope.nvim', -- fuzzy finder
    'https://github.com/nvim-lua/plenary.nvim',         -- telescope dependency
}, { load = false })

--# Telescope #----------------------------------------------------------------

-- setup alone costs about 6ms, so telescope loads and configures on first use
local configured = false
local function telescope()
    if not configured then
        configured = true
        vim.cmd.packadd('plenary.nvim')
        vim.cmd.packadd('telescope.nvim')
        require('telescope').setup{
            defaults = {
                layout_config = {
                    horizontal = {
                        preview_width = 0.55,
                        results_width = 0.45,
                    },
                    vertical = {
                        preview_height = 0.6,
                    },
                    width = 0.8,
                    height = 0.8,
                },
                layout_strategy = 'horizontal',
                selection_caret = "▶ ",
                prompt_prefix = " ",
            },
        }
        require('telescope').load_extension('noice')
    end
    return require('telescope.builtin')
end

vim.api.nvim_create_autocmd('CmdUndefined', {
    pattern = 'Telescope',
    once = true,
    callback = function() telescope() end,
})

Map('n', '<space>z', function() telescope().git_files() end)
Map('n', '<space>x', function() telescope().buffers() end)
Map('n', '<space>c', function() telescope().find_files() end)
Map('n', '<space>m', function() telescope().marks() end)

Map('n', '<space>n', ':Telescope noice<CR>')
Map('n', '<sapce>g', function() telescope().live_grep() end) -- misspelt on purpose, leaving it unbound
Map('n', '<space>v', function() telescope().registers() end)
Map('n', '<space>?', function() telescope().keymaps() end)

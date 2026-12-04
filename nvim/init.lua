--             _             _
--  _ ____   _(_)_ __ ___   | |_   _  __ _
-- | '_ \ \ / / | '_ ` _ \  | | | | |/ _` |
-- | | | \ V /| | | | | | |_| | |_| | (_| |
-- |_| |_|\_/ |_|_| |_| |_(_)_|\__,_|\__,_|
--

-- caches compiled Lua so every require after the first start skips parsing
vim.loader.enable()

vim.g.mapleader = "\\"

-- bindings
require("binds.keybinds")
require("binds.vimbinds")

-- git's message and rebase files and Claude Code's ctrl+g prompt are quick edits that skip most deferred plugins
local function quickEdit()
    local name = vim.fs.basename(vim.fn.argv(0))
    if vim.list_contains({
        'COMMIT_EDITMSG', 'MERGE_MSG', 'SQUASH_MSG', 'TAG_EDITMSG', 'NOTES_EDITMSG',
        'EDIT_DESCRIPTION', 'git-rebase-todo', 'addp-hunk-edit.diff',
    }, name) then
        return 'git'
    elseif name:match('^claude%-prompt%-.+%.md$') then
        return 'claude'
    end
end

local function loadAfterStartup(modules)
    vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
            vim.schedule(function()
                for _, module in ipairs(modules) do
                    require(module)
                end
            end)
        end,
    })
end

if not vim.g.vscode then
    require("plugins.layout")

    local quick = quickEdit()
    if quick == 'claude' then
        loadAfterStartup({ "plugins.markdown" })
    elseif not quick then
        loadAfterStartup({
            "plugins.editor",
            "plugins.markdown",
            "plugins.lsp",
            "plugins.navigate",
            "plugins.tmux",
            "plugins.agentic",
        })
    end
end


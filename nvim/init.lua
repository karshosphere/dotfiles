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

-- git's message and rebase files and Claude Code's ctrl+g prompt are quick edits that need none of the deferred plugins
local function isQuickEdit()
    local name = vim.fs.basename(vim.fn.argv(0))
    return vim.list_contains({
        'COMMIT_EDITMSG', 'MERGE_MSG', 'SQUASH_MSG', 'TAG_EDITMSG', 'NOTES_EDITMSG',
        'EDIT_DESCRIPTION', 'git-rebase-todo', 'addp-hunk-edit.diff',
    }, name) or name:match('^claude%-prompt%-.+%.md$') ~= nil
end

if not vim.g.vscode then
    require("plugins.layout")

    if not isQuickEdit() then
        vim.api.nvim_create_autocmd("VimEnter", {
            callback = function()
                vim.schedule(function()
                    require("plugins.editor")
                    require("plugins.lsp")
                    require("plugins.navigate")
                    require("plugins.tmux")
                    require("plugins.agentic")
                end)
            end,
        })
    end
end


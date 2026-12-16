--------------------------------------------------------------------------------
--# LSP Servers (devcontainer) #------------------------------------------------

vim.pack.add({
    'https://github.com/jedrzejboczar/devcontainers.nvim',
})

-- Loaded by the shared lsp.lua. Servers run inside the project's devcontainer
-- (https://containers.dev), which needs a `.devcontainer/` in the project and
-- the `devcontainer` CLI on PATH. devcontainers.nvim starts the container on
-- demand and maps paths between host and container.
local devcontainers = require('devcontainers')
devcontainers.setup({})

vim.lsp.config('clangd', {
    cmd = devcontainers.lsp_cmd({ 'clangd', '--background-index' }),
    -- a Makefile marks a sub-project's root, which lspconfig's defaults do not
    filetypes = { 'c', 'cpp' },
    root_markers = { 'Makefile', '.git' },
})
vim.lsp.config('gopls', {
    cmd = devcontainers.lsp_cmd({ 'gopls' }),
})
vim.lsp.config('pylsp', {
    cmd = devcontainers.lsp_cmd({ 'pylsp' }),
})

vim.lsp.enable({ 'clangd', 'gopls', 'pylsp' })

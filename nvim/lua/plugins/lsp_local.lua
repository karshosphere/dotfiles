--------------------------------------------------------------------------------
--# LSP Servers (macOS) #-------------------------------------------------------

-- Loaded by the shared lsp.lua. Servers run from PATH, and only those installed are enabled.
vim.lsp.config('clangd', {
    cmd = { 'clangd', '--background-index' },
    root_markers = {
        { 'compile_commands.json', '.clangd' },
        'Makefile',
        '.git',
    },
})

vim.lsp.enable(vim.tbl_filter(function(server)
    return vim.fn.executable(server) == 1
end, { 'clangd', 'gopls', 'pylsp' }))

--------------------------------------------------------------------------------
--# LSP #----------------------------------------------------------------------

--# Completion #---------------------------------------------------------------

vim.opt.completeopt = { 'menuone', 'noselect', 'popup' }

-- Enable LSP-driven autocompletion on attach
vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('my.completion', {}),

    callback = function(ev)
        local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))

        if client:supports_method('textDocument/completion') then
            vim.lsp.completion.enable(true, client.id, ev.buf, {
                autotrigger = true,
            })
        end
    end,
})

-- Use CTRL-space to manually trigger LSP completion
Map('i', '<C-Space>', function()
    vim.lsp.completion.get()
end)


--# Global LSP Config #--------------------------------------------------------

-- Resolve an LSP binary through `mise` (https://mise.jdx.dev), scoped to the
-- server's root. A server only starts where the tool is activated in-project,
-- e.g. `mise use gopls`, so stray files elsewhere stay quiet.
local function mise_which(tool, dir)
    local result = vim.system(
        { 'mise', 'which', tool, '-C', dir },
        { text = true }
    ):wait()

    return result.code == 0 and vim.trim(result.stdout) or nil
end

local function mise_server(tool, filetypes, markers, extra_args)
    return {
        filetypes = filetypes,

        root_dir = function(bufnr, on_dir)
            local root = vim.fs.root(bufnr, markers)
                or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))

            if mise_which(tool, root) then
                on_dir(root)
            end
        end,

        cmd = function(dispatchers, config)
            local cmd = { mise_which(tool, config.root_dir) }
            vim.list_extend(cmd, extra_args or {})

            return vim.lsp.rpc.start(cmd, dispatchers, { cwd = config.root_dir })
        end,
    }
end

vim.lsp.config('clangd', mise_server('clangd', { 'c', 'cpp' }, { 'Makefile', '.git' }, { '--background-index' }))
vim.lsp.config('gopls', mise_server('gopls', { 'go' }, { 'go.mod', '.git' }))
vim.lsp.config('pylsp', mise_server('pylsp', { 'python' }, { 'pyproject.toml', '.git' }))

vim.lsp.enable({ 'clangd', 'gopls', 'pylsp' })


--# Multiline Errors #---------------------------------------------------------

-- `virtual_lines` is built in as of 0.11 and replaces lsp_lines.nvim.
vim.diagnostic.config({
    virtual_lines = true,
    virtual_text = false,
})

-- toggle errors
Map('nvo', '<space><space>', function()
    vim.diagnostic.config({
        virtual_lines = not vim.diagnostic.config().virtual_lines,
    })
end)

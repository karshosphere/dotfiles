--------------------------------------------------------------------------------
--# Markdown #------------------------------------------------------------------

vim.pack.add({
    'https://github.com/YousefHadder/markdown-plus.nvim', -- markdown preview
})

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

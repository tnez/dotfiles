local opt = vim.opt_local
opt.spell = true
opt.wrap = true
opt.linebreak = true
opt.breakindent = true
opt.textwidth = 0
opt.smoothscroll = true

-- Use Neovim's Markdown rendering, including on the Normal-mode cursor line.
opt.conceallevel = 0
opt.concealcursor = 'n'
vim.keymap.set('n', '<leader>r', function()
  local reading = vim.wo.conceallevel == 0
  opt.conceallevel = reading and 2 or 0
  vim.notify(reading and 'Markdown: READING' or 'Markdown: EDITING')
end, { buffer = true, desc = 'Toggle Markdown reading view' })

-- Only delegate real links to gx; its fallback opens ordinary words as paths.
vim.keymap.set('n', '<CR>', function()
  if vim.wo.conceallevel > 0 then
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    for _, cap in ipairs(vim.treesitter.get_captures(0, { row - 1, col })) do
      if vim.tbl_get(cap.metadata, cap.id, 'url') then
        return 'gx'
      end
    end
  end
  return '<CR>'
end, { buffer = true, expr = true, remap = true, desc = 'Follow link' })

-- Keep Neovim's Markdown outline parser and heading navigation.
local outline = vim.fn.maparg('gO', 'n', false, true).callback
if outline then
  local function toggle_outline()
    require('page').outline(outline)
  end
  for _, key in ipairs({ 'gO', '<leader>o' }) do
    vim.keymap.set('n', key, toggle_outline, {
      buffer = true,
      desc = 'Toggle document outline',
    })
  end
end
opt.formatoptions:remove({ 't', 'a' })

-- Traverse display lines in prose, but keep counts like 3j line-based.
for _, key in ipairs({ 'j', 'k' }) do
  vim.keymap.set({ 'n', 'x' }, key, function()
    return vim.v.count == 0 and 'g' .. key or key
  end, { buffer = true, expr = true, silent = true })
end

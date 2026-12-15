local opt = vim.opt_local
opt.spell = true
opt.wrap = true
opt.linebreak = true
opt.breakindent = true
opt.conceallevel = 0
opt.textwidth = 0
opt.smoothscroll = true

-- Keep Neovim's Markdown outline parser and heading navigation.
local outline = vim.fn.maparg('gO', 'n', false, true).callback
if outline and not vim.t.tour then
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

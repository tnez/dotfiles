if vim.fn.has('nvim-0.13') == 0 then
  vim.notify('This config requires Neovim 0.13 or newer.', vim.log.levels.ERROR)
  return
end

vim.opt.modeline = false
vim.opt.scrolloff = 5
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.confirm = true
vim.keymap.set('i', 'kj', '<Esc>', { desc = 'Return to Normal mode' })
vim.opt.laststatus = 3
vim.opt.fillchars:append({ eob = ' ', vert = ' ' })

vim.pack.add({
  'https://github.com/folke/tokyonight.nvim',
  { src = 'https://github.com/rose-pine/neovim', name = 'rose-pine' },
  'https://github.com/folke/which-key.nvim',
  'https://github.com/folke/flash.nvim',
})

-- Follow the terminal background instead of polling macOS.
local function theme()
  local light = vim.o.background == 'light'
  vim.cmd.colorscheme(light and 'rose-pine-dawn' or 'tokyonight-storm')
end
vim.api.nvim_create_autocmd('OptionSet', {
  pattern = 'background',
  callback = theme,
})
vim.api.nvim_create_autocmd('VimEnter', { callback = theme })
require('page')
require('keys')

local function check()
  assert(vim.version().major == 0 and vim.version().minor == 13)
  assert(vim.env.NVIM_APPNAME == 'nvim-next')
  assert(vim.fn.stdpath('config'):match('/config/nvim%-next$'))
  assert(vim.fn.stdpath('data'):match('/%.local/data/nvim%-next$'))
  assert(vim.env.HOME:match('/%.local/home$'))
  assert(vim.bo.filetype == 'markdown' and not vim.o.modeline)
  assert(vim.o.autoread and not vim.o.autowriteall)
  vim.o.background = 'light'
  assert(vim.g.colors_name == 'rose-pine')
  vim.o.background = 'dark'
  assert(vim.g.colors_name == 'tokyonight-storm')
  assert(vim.v.errmsg == '', vim.v.errmsg)
end

vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = function()
    vim.schedule(function()
      local ok, err = xpcall(check, debug.traceback)
      if not ok then
        print(err)
        vim.cmd('cquit 1')
      end
      print('ok - Neovim Next')
      vim.cmd('qa!')
    end)
  end,
})

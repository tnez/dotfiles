local function check()
  local fn = vim.fn
  assert(fn.has('nvim-0.13') == 1 and fn.argc() == 1)
  assert(fn.bufname() == 'real file.md' and fn.getcwd():match('/work$'))
  assert(fn.exists(':Lazy') == 0 and fn.exists(':Tour') == 0)
  assert(#vim.pack.get() == 3 and require('which-key').did_setup)
  assert(vim.bo.filetype == 'markdown' and vim.wo.spell and vim.wo.wrap)
  assert(not vim.o.modeline and vim.bo.textwidth == 0)
  vim.o.background = 'light'
  assert(vim.g.colors_name == 'rose-pine')
  vim.o.background = 'dark'
  assert(vim.g.colors_name == 'tokyonight-storm')
  assert(fn.winwidth(0) == 80)
  vim.cmd.Page()
  assert(fn.winwidth(0) == 145)
  vim.cmd.Page()
  vim.api.nvim_feedkeys(vim.keycode('gg]] o'), 'xt', false)
  assert(
    vim.wait(1500, function()
      return vim.bo.filetype == 'qf' and fn.winwidth(0) == 32
    end, 10),
    'outline sidebar'
  )
  vim.api.nvim_feedkeys(vim.keycode('<C-h>'), 'xt', false)
  assert(fn.getline('.') == '## Next')
  vim.api.nvim_feedkeys('GoUnsavedkj', 'xt', false)
  assert(fn.getline('.') == 'Unsaved' and vim.bo.modified)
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
      vim.cmd('qa!')
    end)
  end,
})

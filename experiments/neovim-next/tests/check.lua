local function wait_for(predicate, description)
  assert(vim.wait(1500, predicate, 10), description)
end

local function keys(input)
  vim.api.nvim_feedkeys(vim.keycode(input), 'xt', false)
end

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

  local fn = vim.fn
  assert(vim.wo.spell and vim.wo.wrap and vim.wo.linebreak)
  assert(vim.bo.textwidth == 0 and not vim.bo.formatoptions:find('[ta]'))
  assert(fn.winwidth(0) == 80)
  vim.cmd.Page()
  assert(fn.winwidth(0) == 145)
  vim.cmd.Page()
  keys('gg]]')
  assert(fn.getline('.') == '## My working theory')
  assert(require('which-key').did_setup)
  assert(fn.maparg(' p', 'n', false, true).desc:find(':Page'))
  keys(' o')
  wait_for(function()
    return vim.bo.filetype == 'qf' and fn.winwidth(0) == 32
  end, 'outline sidebar')
  keys('<C-h>')
  assert(vim.bo.filetype == 'markdown')
  keys('<C-l>')
  assert(vim.bo.filetype == 'qf')
  vim.o.columns = 72
  vim.cmd('doautocmd VimResized')
  wait_for(function()
    return fn.winwidth(0) == 72
  end, 'narrow outline')
  keys('q')
  vim.o.columns = 145
  vim.cmd('doautocmd VimResized')
  wait_for(function()
    return fn.winwidth(0) == 80
  end, 'recenter after closing outline')

  local doc = vim.api.nvim_get_current_win()
  keys('<C-h><C-l>')
  assert(vim.api.nvim_get_current_win() == doc, 'skip blank margins')
  local before = fn.readfile('draft.md')
  keys('GoUnfinished sentencekj')
  assert(fn.getline('.') == 'Unfinished sentence' and vim.bo.modified)
  assert(vim.deep_equal(before, fn.readfile('draft.md')))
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

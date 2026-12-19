local function check()
  local fn = vim.fn
  assert(fn.has('nvim-0.13') == 1 and fn.argc() == 1)
  assert(fn.bufname() == 'real file.md' and fn.getcwd():match('/work$'))
  assert(fn.exists(':Lazy') == 0 and fn.exists(':Tour') == 0)
  assert(#vim.pack.get() == 4 and require('which-key').did_setup)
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
  assert(fn.maparg('g ', 'n') ~= '')
  assert(fn.maparg('g ', 'x') == '' and fn.maparg('g ', 'o') == '')
  assert(fn.maparg(' j', 'n') == '', 'old Flash mapping')
  local unmapped =
    { 'gj', 'gi', 'gl', 'f', 'F', 't', 'T', ';', ',', '/', '?', 's', 'S' }
  for _, key in ipairs(unmapped) do
    assert(fn.maparg(key, 'n') == '', 'unexpected remap: ' .. key)
  end
  assert(not require('flash.config').search.multi_window)
  local start = fn.getpos('.')
  local search = fn.getreg('/')
  vim.api.nvim_feedkeys(vim.keycode('g<Space>ne<Esc>'), 'xt', false)
  assert(vim.deep_equal(fn.getpos('.'), start), 'cancel jump')
  vim.api.nvim_feedkeys(vim.keycode('g<Space>nex<CR>'), 'xt', false)
  assert(fn.line('.') == 3 and fn.col('.') == 4, 'jump to Next')
  assert(fn.getreg('/') == search, 'preserve native search')
  vim.api.nvim_feedkeys(vim.keycode('<C-o>'), 'xt', false)
  assert(vim.deep_equal(fn.getpos('.'), start), 'jump back')

  -- Check the rendered cursor line, not just the conceal options.
  fn.cursor(5, 8)
  local source = fn.getline('.')
  local function displayed()
    vim.cmd('redraw!')
    local pos = fn.screenpos(0, fn.line('.'), 1)
    local cells = {}
    for col = pos.col, pos.col + #source - 1 do
      table.insert(cells, fn.screenstring(pos.row, col))
    end
    return vim.trim(table.concat(cells))
  end
  assert(displayed() == source, 'literal Markdown by default')
  vim.api.nvim_feedkeys(' r', 'xt', false)
  assert(displayed() == 'Read the guide.', 'read link label on cursor line')

  local open, opened = vim.ui.open, nil
  vim.ui.open = function(url)
    opened = url
  end
  local function enter(col)
    fn.cursor(5, col)
    opened = nil
    vim.api.nvim_feedkeys(vim.keycode('<CR>'), 'xt', false)
    return fn.line('.')
  end
  assert(enter(8) == 5 and opened == 'https://example.org', 'follow label')
  assert(enter(1) == 6 and not opened, 'native Enter on prose')
  fn.cursor(5, 8)
  vim.api.nvim_feedkeys(' r', 'xt', false)
  assert(displayed() == source and not vim.bo.modified, 'restore literal link')
  assert(enter(8) == 6 and not opened, 'native Enter when editing')
  vim.ui.open = open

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

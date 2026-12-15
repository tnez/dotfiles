-- Writing / Reading: use real window width, never reflow the file.
local api, fn = vim.api, vim.fn
local page = {}

local function unpad()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if vim.w[win].margin == api.nvim_win_get_buf(win) then
      api.nvim_win_close(win, false)
    end
  end
end

local function layout()
  if vim.t.tour then
    return
  end
  unpad()
  -- Only center a single document. Leave user-created splits alone.
  local doc, outline
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if vim.w[win].qf_toc then
      outline = win
    elseif api.nvim_win_get_config(win).relative == '' then
      if doc then
        return
      end
      doc = win
    end
  end
  if not doc or vim.bo[api.nvim_win_get_buf(doc)].filetype ~= 'markdown' then
    return
  end

  if outline then
    local side = vim.o.columns >= 100 and 'right' or 'below'
    if api.nvim_win_get_config(outline).split ~= side then
      local size = side == 'right' and { width = 32 } or { height = 6 }
      api.nvim_win_set_config(
        outline,
        vim.tbl_extend('force', size, { win = doc, split = side })
      )
    end
    vim.wo[outline].winfixwidth = side == 'right'
  end
  if vim.t.fullwidth then
    return
  end
  local excess = api.nvim_win_get_width(doc) - 80
  if excess < 4 then
    return
  end
  local blank = api.nvim_create_buf(false, true)
  vim.bo[blank].bufhidden = 'wipe'
  vim.bo[blank].modifiable = false
  local left = math.floor(excess / 2)
  for _, side in ipairs({ 'left', 'right' }) do
    local win = api.nvim_open_win(blank, false, {
      split = side,
      win = doc,
      width = (side == 'left' and left or excess - left) - 1,
      style = 'minimal',
      focusable = false,
      noautocmd = true,
    })
    vim.w[win].margin = blank
    vim.wo[win].winhighlight = 'NormalNC:Normal,EndOfBuffer:Normal'
  end
end

function page.outline(open)
  local id = fn.getloclist(0, { winid = 0 }).winid
  if id ~= 0 and vim.w[id].qf_toc then
    vim.cmd.lclose()
    return
  end
  unpad()
  open()
  if vim.w.qf_toc then
    for _, key in ipairs({ 'q', 'gO' }) do
      vim.keymap.set('n', key, '<Cmd>lclose<CR>', { buffer = true })
    end
  end
  layout()
end

api.nvim_create_user_command('Page', function()
  vim.t.fullwidth = not vim.t.fullwidth
  layout()
end, { desc = 'Toggle the Writing / Reading column' })

api.nvim_create_autocmd('QuitPre', { callback = unpad })
api.nvim_create_autocmd(
  { 'VimEnter', 'VimResized', 'TabEnter', 'BufWinEnter', 'WinClosed' },
  {
    callback = function(ev)
      if ev.event == 'WinClosed' and vim.w[tonumber(ev.match)].margin then
        return
      end
      vim.schedule(layout)
    end,
  }
)
return page

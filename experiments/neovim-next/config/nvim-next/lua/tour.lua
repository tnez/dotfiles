local workspace = vim.fn.getcwd()
local stops = {
  {
    filename = 'nvim/README.md',
    anchor = 'The explicit three-dot range compares',
    text = 'Which edits are visible?  [Space h: note]',
    user_data = {
      '**Saved is not committed.** The review ends at `HEAD`.',
      'A paragraph can be on disk and still be absent here.',
      '',
      '**Where to look:** plain `:DiffviewOpen` in the daily',
      'editor shows local changes. This demo uses copies.',
    },
  },
  {
    filename = 'nvim/dot-config/nvim/lua/plugins/git.lua',
    anchor = '<cmd>DiffviewOpen origin/main...HEAD<CR>',
    text = 'Which revisions does the shortcut compare?',
    user_data = {
      '**Why three dots?** Start where the branches diverged.',
      '',
      '```text',
      'A---B---C   origin/main',
      '     \\',
      '      D---E HEAD',
      '```',
      '',
      'The review compares **B to E**. Starting at C would',
      'make changes unique to main look like branch edits.',
    },
  },
  {
    filename = 'tests/nvim-diffview.py',
    anchor = 'Left side is not the merge base',
    text = 'What prevents the wrong base from passing the test?',
    user_data = {
      '**The trap:** main advances after the branch splits.',
      'The left-side assertion checks the actual merge base.',
      '',
      '**Look just below:** the test also checks the right',
      'commit and file list. Why is `base-only.txt` absent?',
    },
  },
}

vim.api.nvim_create_user_command('Tour', function()
  local items = vim.deepcopy(stops)
  for _, item in ipairs(items) do
    item.filename = vim.fs.joinpath(workspace, item.filename)
    if vim.fn.filereadable(item.filename) == 0 then
      return vim.notify(
        'Missing tour copy: ' .. item.filename,
        vim.log.levels.ERROR
      )
    end
    for line, text in ipairs(vim.fn.readfile(item.filename)) do
      if text:find(item.anchor, 1, true) then
        item.lnum = line
        break
      end
    end
    if not item.lnum then
      return vim.notify(
        'Tour stop moved: ' .. item.filename,
        vim.log.levels.ERROR
      )
    end
  end

  -- A new window owns the list. Leave the writer's outline and search alone.
  vim.cmd.tabnew()
  vim.fn.setloclist(0, {}, ' ', { title = 'The missing edits', items = items })
  vim.t.tour = vim.fn.getloclist(0, { id = 0 }).id
  vim.cmd.lfirst()
  vim.cmd('lopen 3')
  vim.cmd('wincmd p')
end, { desc = 'Follow the demo review in a separate tab' })

vim.api.nvim_create_user_command('TourNote', function()
  local list = vim.fn.getloclist(0, { id = 0, idx = 0, items = 0, qfbufnr = 0 })
  local buf = vim.api.nvim_get_current_buf()
  local in_list = buf == list.qfbufnr
  local index = in_list and vim.fn.line('.') or list.idx
  local item = list.items[index]
  if
    not item
    or list.id ~= vim.t.tour
    or (not in_list and item.bufnr ~= buf)
  then
    return vim.notify('Select a stop in :Tour to see its note.')
  end

  local previous = vim.w.tour_note
  if previous and vim.api.nvim_win_is_valid(previous) then
    vim.api.nvim_win_close(previous, true)
    return
  end

  -- The three-line location list can't fit a cursor-relative preview.
  local opts = {
    title = (' Tour %d/%d '):format(index, #list.items),
    border = 'rounded',
    relative = vim.fn.winheight(0) < 26 and 'editor' or 'cursor',
    max_width = math.min(56, vim.o.columns - 2),
    focusable = false,
    close_events = { 'CursorMoved', 'InsertEnter', 'WinLeave', 'BufLeave' },
  }
  local _, win =
    vim.lsp.util.open_floating_preview(item.user_data, 'markdown', opts)
  vim.w.tour_note = win
end, { desc = 'Toggle the current tour note' })

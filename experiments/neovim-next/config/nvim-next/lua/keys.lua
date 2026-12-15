vim.g.mapleader = ' '
local map = vim.keymap.set

-- Use Neovim's window geometry, including non-focusable page margins.
for key, direction in pairs({ h = 'left', j = 'down', k = 'up', l = 'right' }) do
  map('n', '<C-' .. key .. '>', function()
    -- A blank page margin may sit between the document and the outline.
    -- Resolve before moving so a margin never gets the cursor.
    for count = 1, 2 do
      local target = vim.fn.win_getid(vim.fn.winnr(count .. key))
      if target ~= 0 and target ~= vim.api.nvim_get_current_win() then
        vim.api.nvim_set_current_win(target)
        return
      end
    end

    local rex = vim.env.NVIM_NEXT_REX
    if rex and rex ~= '' then
      vim.system({
        rex,
        '--autostart=false',
        'focus',
        '-s',
        vim.env.REX_BLOCK,
        direction,
      })
    end
  end, { desc = 'Focus ' .. direction .. ' (split or Rex)' })
end

map('n', '<leader>p', '<Cmd>Page<CR>', { desc = 'Toggle page width (:Page)' })
map('n', '<leader>t', '<Cmd>Tour<CR>', { desc = 'Start guided tour (:Tour)' })
map('n', '<leader>h', '<Cmd>TourNote<CR>', {
  desc = 'Hover over tour stop (:TourNote)',
})
map('n', '<leader>?', function()
  require('which-key').show()
end, { desc = 'Show key bindings' })

require('which-key').setup({
  delay = 350,
  icons = {
    mappings = false,
    keys = { C = 'Ctrl-', Space = 'Space', Esc = 'Esc', BS = 'Backspace' },
  },
  triggers = { { '<auto>', mode = 'n' } },
})

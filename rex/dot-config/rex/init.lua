-- A false return delivers the original key to the terminal. Let nested
-- editors, multiplexers, and SSH sessions route their own navigation.
local function navigate(direction)
  return function()
    local process = rex.block.call('com.superlogical.terminal', 'process', {})
    local name = process and process.foreground and process.foreground.name
    if not name or name == 'nvim' or name == 'tmux' or name == 'ssh' then
      return false
    end
    return rex.session.focus_direction({ direction = direction }) ~= nil
  end
end

rex.bind('ctrl+h', navigate('left'))
rex.bind('ctrl+j', navigate('down'))
rex.bind('ctrl+k', navigate('up'))
rex.bind('ctrl+l', navigate('right'))

-- Prefix + arrow always navigates Rex, regardless of the foreground program.
rex.bind('ctrl+space>-', 'pane.split.down')
rex.bind('ctrl+space>/', 'pane.split.right')
rex.bind('ctrl+space>z', 'pane.zoom')
rex.bind('ctrl+space>v', 'pane.copy_mode.enter')
rex.bind('ctrl+space>left', 'pane.focus.left')
rex.bind('ctrl+space>down', 'pane.focus.down')
rex.bind('ctrl+space>up', 'pane.focus.up')
rex.bind('ctrl+space>right', 'pane.focus.right')

-- Keep resize keystrokes out of the foreground terminal until Escape.
rex.mode('resize', { exclusive = true })
rex.bind('ctrl+space>e', 'client.mode.enter', { name = 'resize' })
rex.bind('resize/h', 'pane.resize', { direction = 'left' })
rex.bind('resize/j', 'pane.resize', { direction = 'down' })
rex.bind('resize/k', 'pane.resize', { direction = 'up' })
rex.bind('resize/l', 'pane.resize', { direction = 'right' })
rex.bind('resize/escape', 'client.mode.exit')

-- A tmux window corresponds to a Rex tab, not a macOS window.
rex.bind('ctrl+space>c', 'client.tab.new')
rex.bind('ctrl+space>n', 'client.tab.next')
rex.bind('ctrl+space>r', 'client.tab.rename')
rex.bind('ctrl+space>s', 'session.switch')
rex.bind('ctrl+space>q', 'client.config.reload')
rex.bind('ctrl+space>space', 'client.palette.toggle')
rex.bind('ctrl+space>ctrl+space', 'pane.send_key', { key = 'ctrl+space' })

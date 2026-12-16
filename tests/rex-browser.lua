-- Exercise the real callbacks without starting Chromium or using a keychain.
local bindings, sent = {}, nil
local ctx = { block_id = 'first', session_id = 'test' }
local fg = { name = 'kb', pid = 10 }
local fail = false
local response, expression
local local_kb = os.getenv('HOME') .. '/.local/bin/kb'
rex = {
  bind = function(key, handler)
    bindings[key] = handler
  end,
  mode = function() end,
  block = {
    call = function(_, method)
      assert(method == 'process')
      return { foreground = fg }
    end,
  },
  exec = function(args, opts)
    local command = fg.path == local_kb and local_kb or 'kb'
    assert(args[1] == command and opts.timeout == 1, 'wrong kb command')
    if args[2] == 'list' then
      return {
        ok = true,
        stdout = '1\turl\tother\t1-abc\n2\turl\tfirst\t2-def\n',
      }
    end
    assert(args[2] == 'ctl' and args[3] == '-i' and args[4] == '2-def')
    assert(args[5] == 'eval' and response)
    expression = args[6]
    return { ok = true, stdout = response .. '\n' }
  end,
  call = function(method, args)
    assert(method == 'block.event' and args.event.type == 'key')
    assert(args.block_id == ctx.block_id and args.session_id == ctx.session_id)
    if fail then
      return nil, 'unavailable'
    end
    sent = args.event.payload
    return {}
  end,
}
dofile('rex/dot-config/rex/init.lua')

local function press(key, target, mods, action)
  sent = nil
  local handled = bindings[key](ctx, { action = action or 'press' })
  assert(handled == (target ~= nil), key)
  if type(target) == 'string' then
    assert(sent.key == target and sent.mods == (mods or ''), key)
    assert(sent.action == (action or 'press'), key)
  else
    assert(not sent, key)
  end
end

press('j', 'arrow_down')
press('k', 'arrow_up', '', 'repeat')
press('ctrl+d', 'page_down')
press('ctrl+u', 'page_up')
press('g', 'home')
press('shift+g', 'end')
press('i', true)
for _, key in ipairs({ 'j', 'k', '/', 'enter', 'i' }) do
  press(key)
end
ctx.block_id = 'other'
press('j', 'arrow_down')
ctx.block_id = 'first'
press('j')
press('escape')
press('/', 'key_f', 'ctrl')
press('j')
press('enter')
press('k')
press('escape')
press('n', 'key_g', 'ctrl')
press('shift+n', 'key_g', 'shift+ctrl')
press('o', 'key_l', 'ctrl')
press('j')
press('enter')
press('j', 'arrow_down')
press('ctrl+f')
press('k')
fg.pid = 11
press('k', 'arrow_up')
fail = true
press('/')
fail = false
press('j', 'arrow_down')
local function page(key, expected, result)
  response, expression = result or 'done', nil
  press(key, true)
  assert(expression:find(expected, 1, true), key)
  response = nil
end
fg.path = '/tmp/untrusted/kb'
page('shift+j', 'top: innerHeight / 2')
fg.path = local_kb
page('shift+k', 'top: -innerHeight / 2')
page('f', 'querySelectorAll', 'pending')
ctx.block_id = 'other'
press('j', 'arrow_down')
ctx.block_id = 'first'
page('j', '("j")', 'pending')
page('k', '("k")')
press('k', 'arrow_up')
page('f', 'querySelectorAll', 'pending')
page('escape', '("escape")', 'cancel')
press('j', 'arrow_down')
page('f', 'querySelectorAll', 'pending')
response = 'gone'
press('j', 'arrow_down')
response = nil
ctx.block_id = 'missing'
press('f', true)
press('j', 'arrow_down')
ctx.block_id = 'first'
press('i', true)
press('f')
press('shift+j')
press('shift+k')
press('escape')
local keys = { 'i', 'j', 'k', 'g', '/', 'n', 'o', 'f', 'shift+j', 'shift+k' }
for _, key in ipairs({ 'ctrl+d', 'enter', 'escape' }) do
  table.insert(keys, key)
end
for _, name in ipairs({ 'zsh', 'nvim', 'ssh', 'tmux' }) do
  fg.name = name
  for _, key in ipairs(keys) do
    press(key)
  end
end
print('ok - browser navigation, typing, search and isolation (mock Rex)')

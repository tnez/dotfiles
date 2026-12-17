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

-- Kitty Browser starts in navigation. Track typing per browser, not per
-- client: changing panes must not turn the next browser into an editor.
local modes = {}
local function send_key(ctx, action, target, mods)
  -- A block event goes to the original terminal without re-running bindings.
  local result = rex.call('block.event', {
    session_id = ctx.session_id,
    block_id = ctx.block_id,
    event = {
      type = 'key',
      payload = {
        key = target,
        mods = mods or '',
        consumed_mods = '',
        text = '',
        unshifted_codepoint = target:match('^key_') and target:byte(5) or 0,
        composing = false,
        action = action,
      },
    },
  })
  return result ~= nil
end

-- Keep the overlay in the single Stow-owned config. No page text or URLs
-- become commands; only fixed keys from the bindings below go to the page.
local show_hints = [=[
(() => {
  const slot = Symbol.for("rex.kb.hints");
  window[slot]?.("escape");
  const alphabet = "asdfghjkl";
  function visiblePosition(link) {
    if (
      link.checkVisibility &&
      !link.checkVisibility({ opacityProperty: true, visibilityProperty: true })
    )
      return;
    for (const r of link.getClientRects()) {
      const x = Math.max(0, r.left),
        y = Math.max(0, r.top);
      const w = Math.min(innerWidth, r.right) - x;
      const h = Math.min(innerHeight, r.bottom) - y;
      if (
        w > 0 &&
        h > 0 &&
        link.contains(document.elementFromPoint(x + w / 2, y + h / 2))
      ) {
        return { x, y };
      }
    }
  }
  const hints = [];
  for (const link of document.querySelectorAll("a[href]")) {
    if (!/^https?:$/.test(link.protocol) || link.hasAttribute("download"))
      continue;
    const point = visiblePosition(link);
    if (point) hints.push({ link, href: link.href, ...point });
  }
  if (!hints.length) return "empty";

  const host = document.createElement("div");
  host.style.cssText =
    "all:initial;position:fixed;inset:0;pointer-events:none;z-index:2147483647";
  host.setAttribute("aria-hidden", "true");
  const root = host.attachShadow({ mode: "closed" });
  const width = (hints.length - 1).toString(alphabet.length).length;
  for (const [index, hint] of hints.entries()) {
    const code = index.toString(alphabet.length).padStart(width, "0");
    hint.label = code.replace(/\d/g, (d) => alphabet[d]);
    const tag = document.createElement("span");
    tag.style.cssText =
      "position:absolute;background:#ffdf60;color:#151515;" +
      "border:1px solid #151515;border-radius:4px;padding:1px 3px;" +
      "font:bold 13px/16px monospace";
    tag.style.left =
      Math.max(0, Math.min(hint.x, innerWidth - 10 * width - 8)) + "px";
    tag.style.top = Math.max(0, Math.min(hint.y, innerHeight - 20)) + "px";
    tag.textContent = hint.label;
    hint.tag = tag;
    root.append(tag);
  }
  document.documentElement.append(host);
  const events = new AbortController();
  const timeout = setTimeout(close, 15000);
  function close() {
    events.abort();
    clearTimeout(timeout);
    host.remove();
    delete window[slot];
  }
  for (const name of [
    "scroll",
    "resize",
    "pagehide",
    "pointerdown",
    "keydown",
  ]) {
    window.addEventListener(name, close, {
      capture: true,
      signal: events.signal,
    });
  }
  let prefix = "";
  window[slot] = (key) => {
    prefix += key;
    const matches = hints.filter((h) => h.label.startsWith(prefix));
    if (!matches.length || !host.isConnected) {
      close();
      return "cancel";
    }
    if (prefix.length < width) {
      for (const { tag, label } of hints) {
        tag.hidden = !label.startsWith(prefix);
        tag.textContent = label.slice(prefix.length);
      }
      return "pending";
    }
    const { link, href, x, y } = matches[0];
    close();
    const point = visiblePosition(link);
    if (
      link.isConnected &&
      link.href === href &&
      !link.hasAttribute("download") &&
      point?.x === x &&
      point.y === y
    )
      link.click();
    return "done";
  };
  return "pending";
})()
]=]

-- A GUI-launched server may not inherit the shell's PATH. Never execute
-- an arbitrary pane's reported path: only accept the known user install.
local local_kb = os.getenv('HOME') .. '/.local/bin/kb'

local function browser_instance(command, id)
  local list = rex.exec({ command, 'list' }, { timeout = 1 })
  if not list or not list.ok then
    return
  end
  for line in list.stdout:gmatch('[^\r\n]+') do
    local pane, instance = line:match('\t([^\t]+)\t([^\t]+)$')
    if pane == id then
      return instance
    end
  end
end

local function evaluate(command, instance, expression)
  local result = rex.exec(
    { command, 'ctl', '-i', instance, 'eval', expression },
    { timeout = 1 }
  )
  if result and result.ok then
    return result.stdout:match('^%s*(%w+)%s*$')
  end
end

local page_keys = {
  f = show_hints,
  ['shift+j'] = 'window.scrollBy({top: innerHeight / 2, behavior: "instant"})',
  ['shift+k'] = 'window.scrollBy({top: -innerHeight / 2, behavior: "instant"})',
}

local function browser_key(key, target, mods)
  rex.bind(key, function(ctx, ev)
    local id = ctx.block_id
    if not id or ev.composing then
      return false
    end
    local process = rex.block.call('com.superlogical.terminal', 'process', {})
    local fg = process and process.foreground
    if not fg or fg.name ~= 'kb' or not fg.pid then
      modes[id] = nil
      return false
    end

    local command = fg.path == local_kb and local_kb or 'kb'
    local mode = modes[id]
    if mode and mode.pid ~= fg.pid then
      modes[id], mode = nil, nil
    end
    if mode and mode.hints then
      if ev.action == 'repeat' then
        return true
      end
      local letter = key:match('^[asdfghjkl]$')
      local expression = 'window[Symbol.for("rex.kb.hints")]?.("'
        .. (letter or 'escape')
        .. '") ?? "gone"'
      local status = evaluate(command, mode.hints, expression)
      if status ~= 'pending' then
        modes[id] = nil
      end
      if status ~= 'gone' and (letter or key == 'escape') then
        return true
      end
    elseif mode then
      -- Enter accepts an address, but keeps Find and form editing active.
      if key == 'escape' or (mode.address and key == 'enter') then
        modes[id] = nil
      end
      return false
    end
    if page_keys[key] then
      if key == 'f' and ev.action == 'repeat' then
        return true
      end
      local instance = browser_instance(command, id)
      if instance then
        local status = evaluate(command, instance, page_keys[key])
        if key == 'f' and status == 'pending' then
          modes[id] = { pid = fg.pid, hints = instance }
        end
      end
      return true
    end
    if target and not send_key(ctx, ev.action, target, mods) then
      return false
    end
    if key == 'o' or key == 'cmd+l' then
      modes[id] = { pid = fg.pid, address = true }
    elseif key == 'i' or key == '/' or key == 'ctrl+f' or key == 'cmd+f' then
      modes[id] = { pid = fg.pid }
    end
    -- Only consume i and keys we remapped. Pass native shortcuts through.
    return key == 'i' or target ~= nil
  end)
end

browser_key('j', 'arrow_down')
browser_key('k', 'arrow_up')
browser_key('ctrl+d', 'page_down')
browser_key('ctrl+u', 'page_up')
browser_key('g', 'home')
browser_key('shift+g', 'end')
browser_key('/', 'key_f', 'ctrl')
browser_key('n', 'key_g', 'ctrl')
browser_key('shift+n', 'key_g', 'shift+ctrl')
browser_key('o', 'key_l', 'ctrl')
for _, key in ipairs({ 'a', 's', 'd', 'f', 'h', 'l', 'shift+j', 'shift+k' }) do
  browser_key(key)
end
for _, key in ipairs({ 'i', 'escape', 'enter', 'ctrl+f', 'cmd+f', 'cmd+l' }) do
  browser_key(key)
end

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
rex.bind('ctrl+space>,', 'client.palette.toggle')
rex.bind('ctrl+space>space', 'session.switch')
rex.bind('ctrl+space>ctrl+space', 'pane.send_key', { key = 'ctrl+space' })

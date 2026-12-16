import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";

// Run the exact embedded code against a tiny, browser-free DOM fixture.
const lua = readFileSync("rex/dot-config/rex/init.lua", "utf8");
const source = lua.match(/local show_hints = \[=\[([\s\S]*?)\]=\]/)[1];
const slot = Symbol.for("rex.kb.hints");
const window = new EventTarget();
let clicked, host, links;
const document = {
  documentElement: {
    append(el) {
      host = el;
      el.isConnected = true;
    },
  },
  createElement() {
    return {
      style: {},
      setAttribute() {},
      attachShadow() {
        return { append: (tag) => this.tags.push(tag) };
      },
      tags: [],
      remove() {
        this.isConnected = false;
      },
    };
  },
  querySelectorAll() {
    return links;
  },
  elementFromPoint(x, y) {
    return links.find((l) => l.top === y - 5 && !l.covered);
  },
};
const context = {
  window,
  document,
  innerWidth: 900,
  innerHeight: 600,
  AbortController,
  setTimeout,
  clearTimeout,
};
function show(n, change = () => {}) {
  clicked = undefined;
  links = Array.from({ length: n }, (_, i) => ({
    href: "https://example.test/" + i,
    protocol: "https:",
    top: 16 * i,
    isConnected: true,
    getClientRects() {
      return [{ left: 12, right: 80, top: this.top, bottom: this.top + 10 }];
    },
    contains(el) {
      return el === this;
    },
    hasAttribute() {
      return !!this.download;
    },
    checkVisibility() {
      return !this.hidden;
    },
    click() {
      clicked = i;
    },
  }));
  change(links);
  return runInNewContext(source, context);
}
function labels() {
  return host.tags.filter((t) => !t.hidden).map((t) => t.textContent);
}
assert.equal(show(0), "empty");
assert.equal(
  show(7, ([a, b, c, d, e]) => {
    a.top = -100;
    b.covered = true;
    c.hidden = true;
    d.download = true;
    e.protocol = "javascript:";
  }),
  "pending",
);
assert.deepEqual(labels(), ["a", "s"]);
window[slot]("s");
assert.equal(clicked, 6);
assert.equal(host.isConnected, false);
assert.equal(window[slot], undefined);

show(10);
assert.deepEqual(labels().slice(-2), ["al", "sa"]);
assert.equal(window[slot]("s"), "pending");
assert.deepEqual(labels(), ["a"]);
window[slot]("a");
assert.equal(clicked, 9);
for (const how of [
  "escape",
  "scroll",
  "resize",
  "pointerdown",
  "keydown",
  "pagehide",
  "moved",
  "changed",
  "disconnected",
]) {
  show(1);
  if (how === "escape") window[slot]("escape");
  else if (["moved", "changed", "disconnected"].includes(how)) {
    if (how === "moved") links[0].top += 20;
    if (how === "changed") links[0].href += "/changed";
    if (how === "disconnected") links[0].isConnected = false;
    window[slot]("a");
  } else window.dispatchEvent(new Event(how));
  assert.equal(clicked, undefined, how);
  assert.equal(host.isConnected, false, how);
  assert.equal(window[slot], undefined, how);
}
for (const [letter, sign] of [
  ["j", 1],
  ["k", -1],
]) {
  const expr = lua.match(
    new RegExp("shift[+]" + letter + "'.*?= '([^']+)'"),
  )[1];
  for (const height of [400, 1025]) {
    let scrolled;
    window.scrollBy = ({ top }) => (scrolled = top);
    runInNewContext(expr, { window, innerHeight: height });
    assert.equal(scrolled, (sign * height) / 2);
  }
}
console.log(
  "ok - link labels, selection, cancellation and half-page scrolling (fixture DOM)",
);

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { BROWSER_SPACE_TOOLS, connectDisplay } from "./mobile-cli/browser-session.mjs";

const read = path => readFileSync(new URL(path, import.meta.url), "utf8");

test("mobile browser spaces expose all three SuperCage platforms", () => {
  assert.deepEqual(Object.keys(BROWSER_SPACE_TOOLS), ["claude", "antigravity", "codex"]);
  assert.equal(BROWSER_SPACE_TOOLS.claude.url, "https://claude.ai/");
  assert.equal(BROWSER_SPACE_TOOLS.antigravity.url, "https://antigravity.google/");
  assert.equal(BROWSER_SPACE_TOOLS.codex.url, "https://chatgpt.com/");
  for (const [id, entry] of Object.entries(BROWSER_SPACE_TOOLS)) {
    assert.equal(entry.space, id);
    assert.ok(entry.host && entry.url.includes(entry.host));
  }
});

test("mobile Russian catalog translates SuperCage backend errors without bare Cage leaks", () => {
  const catalog = JSON.parse(read("./mobile-cli/ru.json"));
  const requiredBackendErrors = [
    "请在电脑启动 SuperCage，并确保网络检查已放行。",
    "电脑上的 SuperCage 网络检查已暂停",
    "客机浏览器暂时无法启动，请稍后重新打开；若仍失败，请在电脑 SuperCage 中检查并更新客机组件。",
    "请通过电脑 SuperCage 的二维码或配对码连接这台主机，再查看浏览历史。",
    "请在电脑启动 SuperCage 后查看浏览历史。",
    "SuperCage 已锁定，请重新解锁后操作",
    "请先解锁 SuperCage",
    "请通过电脑 SuperCage 的二维码或配对码连接这台主机，再添加图片。",
    "桌面应用",
  ];
  for (const key of requiredBackendErrors) {
    assert.ok(catalog[key], `missing ru translation for: ${key}`);
  }
  for (const [key, value] of Object.entries(catalog)) {
    assert.doesNotMatch(value, /(?<!Super)Cage/, `bare Cage leaked in ru.json value for ${key}: ${value}`);
  }
});

test("connectDisplay retries browser space open without space when older desktop host rejects unknown field", async () => {
  const prevWindow = globalThis.window;
  const prevDocument = globalThis.document;
  const prevFetch = globalThis.fetch;
  const prevRO = globalThis.ResizeObserver;
  const prevImage = globalThis.Image;
  const calls = [];
  const stage = { clientWidth: 390, clientHeight: 672 };

  globalThis.ResizeObserver = class { observe() {} disconnect() {} };
  globalThis.Image = class {
    decode() { return Promise.resolve(); }
    set src(value) { this._src = value; queueMicrotask(() => this.onload?.()); }
    get src() { return this._src; }
  };
  globalThis.window = {
    devicePixelRatio: 2,
    addEventListener() {},
    removeEventListener() {},
  };
  globalThis.document = {
    hidden: false,
    addEventListener() {},
    removeEventListener() {},
  };
  globalThis.fetch = async (url, init = {}) => {
    const body = init.body ? JSON.parse(init.body) : null;
    calls.push({ url, body });
    if (url === "/api/mobile/browser/open" && body?.space) {
      return new Response('请求格式无效：不支持字段 "space"\n', {
        status: 400,
        headers: { "Content-Type": "text/plain; charset=utf-8" },
      });
    }
    if (url === "/api/mobile/browser/open") {
      return new Response(JSON.stringify({ id: body.id }), {
        status: 200,
        headers: { "Content-Type": "application/json" },
      });
    }
    if (url.endsWith("/frame")) {
      return new Response(JSON.stringify({
        id: "11111111-1111-4111-8111-111111111111",
        width: 390,
        height: 672,
        url: "https://antigravity.google/",
        document: "doc-1",
        image: "AAAA",
      }), {
        status: 200,
        headers: { "Content-Type": "application/json" },
      });
    }
    return new Response(null, { status: 204 });
  };

  let ctl;
  let lastState = null;
  try {
    await new Promise((resolve, reject) => {
      const timeout = setTimeout(() => reject(new Error("timed out waiting for fallback frame")), 2000);
      ctl = connectDisplay(stage, state => {
        lastState = state;
        if (state.frame) {
          clearTimeout(timeout);
          resolve();
        } else if (state.error) {
          clearTimeout(timeout);
          reject(new Error(`unexpected error: ${state.error}`));
        }
      }, "11111111-1111-4111-8111-111111111111", true, "antigravity", "");
    });
  } finally {
    ctl?.close();
    globalThis.window = prevWindow;
    globalThis.document = prevDocument;
    globalThis.fetch = prevFetch;
    globalThis.ResizeObserver = prevRO;
    globalThis.Image = prevImage;
  }

  const opens = calls.filter(c => c.url === "/api/mobile/browser/open");
  assert.equal(opens.length, 2);
  assert.equal(opens[0].body.space, "antigravity");
  assert.equal(opens[0].body.url, "https://antigravity.google/");
  assert.equal("space" in opens[1].body, false);
  assert.equal(opens[1].body.url, "https://antigravity.google/");
  assert.equal(lastState?.frame?.url, "https://antigravity.google/");
});

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { BROWSER_SPACE_TOOLS } from "./mobile-cli/browser-session.mjs";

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

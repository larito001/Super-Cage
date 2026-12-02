export const desktopTitle = (a) =>
  a.number ? `#${String(a.number).padStart(2, "0")} ${a.label}` : a.label;

export function hasDefaultDesktop(catalog) {
  if (!catalog) return true;
  return !catalog.default_removed && !catalog.redirects?.default;
}

function claudeInstances(catalog) {
  const list = catalog?.providers?.claude?.instances ?? catalog?.instances ?? catalog?.accounts ?? [];
  return Array.isArray(list) ? list.filter((item) => !item.provider || item.provider === "claude") : [];
}

export function visibleDesktopCount(catalog) {
  const others = claudeInstances(catalog).filter((item) => item.id !== "default");
  return (hasDefaultDesktop(catalog) ? 1 : 0) + others.length;
}

export function canDeleteDesktop(catalog) {
  return Boolean(catalog?.supported) && visibleDesktopCount(catalog) > 0;
}

export function isMultiDesktopMode(catalog) {
  return Boolean(catalog?.supported) && visibleDesktopCount(catalog) > 1;
}

export function soleDesktopInstance(catalog) {
  if (isMultiDesktopMode(catalog)) return null;
  const instances = catalog?.instances ?? catalog?.accounts ?? [];
  if (hasDefaultDesktop(catalog)) {
    return instances.find((item) => item.id === "default") || { id: "default", number: 0, label: "" };
  }
  return instances.find((item) => item.id !== "default") || null;
}

export function flatDesktopTooltip(instance, defaultLabel = "默认 Desktop") {
  if (!instance) return "Claude Desktop";
  const label = (instance.label || "").trim();
  const hasDetail = Boolean(instance.number > 0 || (label && label !== defaultLabel && label !== "默认 Desktop"));
  return hasDetail ? `Claude Desktop · ${desktopTitle(instance)}` : "Claude Desktop";
}

export function mergedDefaultInstance(catalog) {
  const target = catalog?.redirects?.default;
  if (!target) return null;
  return claudeInstances(catalog).find((item) => item.id === target) || null;
}

export function fallbackDesktopInstance(catalog) {
  const merged = mergedDefaultInstance(catalog);
  if (merged) return merged;
  if (!catalog?.default_removed) return null;
  const others = claudeInstances(catalog).filter((item) => item.id !== "default");
  return others.find((item) => item.running) || others[0] || null;
}

export function reconcileAccountDesktopPanes(oldPanes, catalog, viewingDefault = false) {
  if (!catalog?.instances) return oldPanes;
  if (!oldPanes.length) {
    if (!viewingDefault) return oldPanes;
    const merged = mergedDefaultInstance(catalog);
    return merged && merged.id !== "default" ? [merged] : oldPanes;
  }
  const seen = new Set();
  const updated = [];
  for (const pane of oldPanes) {
    const id = catalog.redirects?.[pane.id] || pane.id;
    if (seen.has(id)) continue;
    if (id === "default") {
      if (!hasDefaultDesktop(catalog)) continue;
      const item = catalog.instances.find((a) => a.id === "default") || { ...pane, id: "default", provider: "claude" };
      seen.add("default");
      updated.push(item);
      continue;
    }
    const item = catalog.instances.find((a) => a.id === id);
    if (!item) continue;
    seen.add(id);
    updated.push(item);
  }
  return updated;
}

export function desktopClipboardState({ ready, focused, visible, windowVisible, native }) {
  const connected = Boolean(ready && focused && native);
  return {
    connected,
    pollingVisible: Boolean(connected && visible && windowVisible),
  };
}

// Guest PulseAudio mixes playback and captures microphone input across the
// whole environment (default Desktop, numbered account Desktops, account
// browsers, and plugin desktop apps), so viewing an isolated Desktop pane
// keeps the workbench speaker and microphone bridges active (#1290).
export function workbenchAudioEnabled({
  running,
  storageRecovery,
  environmentUpdateRequired,
  connectionError,
}) {
  return Boolean(
    running && !storageRecovery && !environmentUpdateRequired && !connectionError,
  );
}

// The workbench's own clipboard connection gives way to the desktop in front,
// which opens its own: both share one backend slot, and each connecting
// would take it from the other again and again.
export function workbenchYieldsClipboard({ accountDesktopShown, managementPage, page, pluginDesktopRunning }) {
  if (accountDesktopShown) return true;
  return managementPage === "plugin-view" && page?.kind === "desktop-app" && Boolean(pluginDesktopRunning?.[page.key]);
}

export function desktopMergeNoticeTarget(previousRedirect, catalog) {
  const nextRedirect = catalog?.redirects?.default || "";
  if (!nextRedirect || nextRedirect === previousRedirect) return null;
  return mergedDefaultInstance(catalog);
}

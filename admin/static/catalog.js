"use strict";
/* Developer catalog: event CG / character art / dialogue list with
   drag-and-drop replacement of the actual asset files. */

const state = {
  catalog: null,
  assetById: new Map(),
  tab: "events",
  openEventId: new URLSearchParams(location.search).get("open") || "",
};

const $ = (id) => document.getElementById(id);
const statusBar = $("statusBar");

function setStatus(message, isError = false) {
  statusBar.textContent = message;
  statusBar.classList.toggle("error", isError);
}

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}

/* ---------- image frames with drag & drop replacement ---------- */

const filePicker = $("filePicker");
let pickerTarget = null;
filePicker.addEventListener("change", () => {
  const file = filePicker.files && filePicker.files[0];
  if (file && pickerTarget) replaceImage(pickerTarget.ref, file, pickerTarget.frame);
  filePicker.value = "";
  pickerTarget = null;
});

function attachDrop(frame, ref) {
  frame.title = `${ref.id}\n${ref.path}\nクリックまたはドロップで差し替え`;
  frame.addEventListener("click", () => {
    pickerTarget = { ref, frame };
    filePicker.click();
  });
  frame.addEventListener("dragover", (event) => {
    event.preventDefault();
    frame.classList.add("dragover");
  });
  frame.addEventListener("dragleave", () => frame.classList.remove("dragover"));
  frame.addEventListener("drop", (event) => {
    event.preventDefault();
    frame.classList.remove("dragover");
    const file = event.dataTransfer.files && event.dataTransfer.files[0];
    if (file) replaceImage(ref, file, frame);
  });
}

function imageFrame(ref, sizeClass) {
  const frame = el("div", `drop-frame ${sizeClass || ""}`);
  const img = document.createElement("img");
  img.loading = "lazy";
  img.src = `/asset/${ref.path}`;
  img.alt = ref.displayName || ref.id;
  img.dataset.assetPath = ref.path;
  frame.append(img);
  const meta = el("div", "frame-meta");
  meta.append(el("span", "frame-id", ref.id));
  if (ref.width && ref.height) meta.append(el("span", "frame-size", `${ref.width}×${ref.height}`));
  frame.append(meta);
  if (ref.sharedWith && ref.sharedWith.length) {
    frame.append(el("div", "frame-shared", `同ファイル: ${ref.sharedWith.join(", ")}`));
  }
  attachDrop(frame, ref);
  return frame;
}

async function replaceImage(ref, file, frame) {
  if (!file.type.startsWith("image/")) {
    setStatus("画像ファイルではありません。", true);
    return;
  }
  frame.classList.add("busy");
  setStatus(`差し替え中: ${ref.id} ← ${file.name}`);
  try {
    const body = await file.arrayBuffer();
    const response = await fetch("/api/assets/replace", {
      method: "POST",
      headers: {
        "Content-Type": "application/octet-stream",
        "X-Asset-Id": ref.id,
        "X-Filename": encodeURIComponent(file.name),
      },
      body,
    });
    const payload = await response.json();
    if (!response.ok || !payload.ok) throw new Error(payload.error || `HTTP ${response.status}`);
    const asset = payload.asset;
    document.querySelectorAll(`img[data-asset-path="${CSS.escape(asset.path)}"]`).forEach((img) => {
      img.src = `/asset/${asset.path}?v=${Date.now()}`;
    });
    const shared = asset.sharedAssetIds.length > 1
      ? `（同じファイルを共有する ${asset.sharedAssetIds.join(", ")} も差し替わります）`
      : "";
    setStatus(`差し替え完了: ${asset.id} → ${asset.path} (${asset.width}×${asset.height}) / 元画像バックアップ: ${asset.backup}${shared}`);
    const item = state.assetById.get(ref.id);
    if (item) { item.width = asset.width; item.height = asset.height; }
  } catch (error) {
    setStatus(`差し替え失敗: ${error.message}`, true);
  } finally {
    frame.classList.remove("busy");
  }
}

/* ---------- events view ---------- */

function eventMatches(event) {
  const query = $("searchInput").value.trim().toLowerCase();
  const character = $("characterFilter").value;
  const kind = $("kindFilter").value;
  if (character && event.characterId !== character) return false;
  if (kind && event.kind !== kind) return false;
  if (!query) return true;
  const haystack = [
    event.id, event.displayName, event.characterName, event.kindLabel,
    ...event.nodes.map((node) => `${node.speaker} ${node.text}`),
  ].join("\n").toLowerCase();
  return haystack.includes(query);
}

function buildEventDetail(event, container) {
  container.textContent = "";
  const textareas = [];
  event.nodes.forEach((node, index) => {
    const nodeBox = el("div", "node-box");
    const head = el("div", "node-head");
    head.append(el("span", "node-speaker", node.speaker || "（話者なし）"));
    head.append(el("span", "node-id", node.id || `node ${index + 1}`));
    if (node.eventCgId && state.assetById.has(node.eventCgId)) {
      head.append(el("span", "node-cg-label", `CG: ${node.eventCgId}`));
    }
    nodeBox.append(head);
    if (node.eventCgId && state.assetById.has(node.eventCgId)) {
      nodeBox.append(imageFrame(state.assetById.get(node.eventCgId), "frame-wide"));
    }
    const area = document.createElement("textarea");
    area.className = "node-text";
    area.rows = Math.min(8, Math.max(2, Math.ceil((node.text || "").length / 42)));
    area.value = node.text || "";
    textareas.push(area);
    nodeBox.append(area);
    container.append(nodeBox);
  });
  const footer = el("div", "detail-footer");
  const save = el("button", "button primary", "このイベントのセリフを保存");
  save.type = "button";
  save.addEventListener("click", () => saveEventText(event, textareas, save));
  footer.append(save);
  if (event.bodySlot) footer.append(el("span", "body-slot", `長文スロット: ${event.bodySlot}（data_user 側ファイルが優先表示されます）`));
  container.append(footer);
}

async function saveEventText(event, textareas, button) {
  button.disabled = true;
  setStatus(`セリフ保存中: ${event.id}`);
  try {
    const loadResponse = await fetch("/api/data");
    const loaded = await loadResponse.json();
    if (!loaded.ok) throw new Error(loaded.error || "データ読み込みに失敗しました");
    const target = loaded.data.events.find((item) => item.id === event.id);
    if (!target) throw new Error("イベントが見つかりません");
    target.nodes.forEach((node, index) => {
      if (textareas[index]) node.text = textareas[index].value;
    });
    event.nodes.forEach((node, index) => {
      if (textareas[index]) node.text = textareas[index].value;
    });
    const response = await fetch("/api/data", {
      method: "PUT",
      headers: { "Content-Type": "application/json", "If-Match": loaded.revision },
      body: JSON.stringify(loaded.data),
    });
    const payload = await response.json();
    if (!response.ok || !payload.ok) {
      const messages = (payload.errors || []).map((e) => `${e.path}: ${e.message}`).join(" / ");
      throw new Error(messages || `HTTP ${response.status}`);
    }
    setStatus(`セリフを保存しました: ${event.id}（バックアップ: ${payload.backup || "content/backups/"}）`);
  } catch (error) {
    setStatus(`セリフ保存失敗: ${error.message}`, true);
  } finally {
    button.disabled = false;
  }
}

function renderEvents() {
  const view = $("eventsView");
  view.textContent = "";
  const events = state.catalog.events.filter(eventMatches);
  $("visibleCount").textContent = `${events.length} / ${state.catalog.events.length} 件`;
  for (const event of events) {
    const row = el("article", "event-row");
    if (event.cg) row.append(imageFrame(event.cg, "frame-thumb"));
    else row.append(el("div", "drop-frame frame-thumb no-cg", "CGなし"));
    const main = el("div", "event-main");
    const titleLine = el("div", "event-title-line");
    titleLine.append(el("span", `kind-chip kind-${event.kind}`, event.kindLabel + (event.kindDetail ? `（${event.kindDetail}）` : "")));
    titleLine.append(el("strong", "event-name", event.displayName));
    if (event.characterName) titleLine.append(el("span", "event-character", event.characterName));
    titleLine.append(el("span", "event-nodes", `${event.nodes.length} ノード`));
    main.append(titleLine);
    main.append(el("div", "event-id", event.id));
    const firstText = event.nodes.length ? event.nodes[0].text : "";
    if (firstText) main.append(el("p", "event-preview", firstText.slice(0, 120)));
    const toggle = el("button", "button small", "セリフ全文・CGを開く");
    toggle.type = "button";
    const detail = el("div", "event-detail hidden");
    let built = false;
    const open = () => {
      if (!built) { buildEventDetail(event, detail); built = true; }
      detail.classList.remove("hidden");
      toggle.textContent = "閉じる";
    };
    const close = () => {
      detail.classList.add("hidden");
      toggle.textContent = "セリフ全文・CGを開く";
    };
    toggle.addEventListener("click", () => (detail.classList.contains("hidden") ? open() : close()));
    main.append(toggle);
    main.append(detail);
    row.append(main);
    view.append(row);
    if (state.openEventId === event.id) open();
  }
  if (state.openEventId) {
    const target = view.querySelector(".event-row .event-detail:not(.hidden)");
    if (target) target.scrollIntoView({ block: "center" });
    state.openEventId = "";
  }
}

/* ---------- characters view ---------- */

function renderCharacters() {
  const view = $("charactersView");
  view.textContent = "";
  const query = $("searchInput").value.trim().toLowerCase();
  for (const character of state.catalog.characters) {
    if (query && !`${character.id} ${character.displayName}`.toLowerCase().includes(query)
        && !character.slots.some((slot) => slot.id.toLowerCase().includes(query))) continue;
    const section = el("section", "character-section");
    const head = el("div", "character-head");
    head.append(el("h2", "", character.displayName));
    head.append(el("span", "character-id", character.id));
    section.append(head);
    const grid = el("div", "slot-grid");
    for (const slot of character.slots) {
      const card = el("div", "slot-card");
      card.append(el("div", "slot-label", slot.label));
      card.append(imageFrame(slot, "frame-slot"));
      card.append(el("div", "slot-path", slot.path));
      grid.append(card);
    }
    section.append(grid);
    view.append(section);
  }
}

/* ---------- assets view ---------- */

function renderAssets() {
  const view = $("assetsView");
  view.textContent = "";
  const query = $("searchInput").value.trim().toLowerCase();
  const grid = el("div", "asset-grid");
  let shown = 0;
  for (const asset of state.catalog.assets) {
    if (query && !`${asset.id} ${asset.displayName} ${asset.path}`.toLowerCase().includes(query)) continue;
    shown += 1;
    const card = el("div", "slot-card");
    card.append(el("div", "slot-label", `${asset.displayName || asset.id}（${asset.type || "asset"}）`));
    card.append(imageFrame(asset, "frame-slot"));
    card.append(el("div", "slot-path", asset.path));
    grid.append(card);
  }
  $("visibleCount").textContent = `${shown} / ${state.catalog.assets.length} 件`;
  view.append(grid);
}

/* ---------- tabs / wiring ---------- */

function render() {
  if (!state.catalog) return;
  $("eventsView").classList.toggle("hidden", state.tab !== "events");
  $("charactersView").classList.toggle("hidden", state.tab !== "characters");
  $("assetsView").classList.toggle("hidden", state.tab !== "assets");
  $("tabEvents").classList.toggle("active", state.tab === "events");
  $("tabCharacters").classList.toggle("active", state.tab === "characters");
  $("tabAssets").classList.toggle("active", state.tab === "assets");
  $("characterFilterWrap").classList.toggle("hidden", state.tab !== "events");
  $("kindFilterWrap").classList.toggle("hidden", state.tab !== "events");
  if (state.tab === "events") renderEvents();
  if (state.tab === "characters") renderCharacters();
  if (state.tab === "assets") renderAssets();
}

function selectTab(tab) {
  state.tab = tab;
  if (location.hash !== `#${tab}`) history.replaceState(null, "", `#${tab}`);
  render();
}

async function loadCatalog() {
  setStatus("読み込み中…");
  try {
    const response = await fetch("/api/catalog");
    const payload = await response.json();
    if (!payload.ok) throw new Error(payload.error || "カタログ取得に失敗しました");
    state.catalog = payload.catalog;
    state.assetById = new Map(state.catalog.assets.map((asset) => [asset.id, asset]));
    $("countEvents").textContent = `(${state.catalog.counts.events})`;
    $("countCharacters").textContent = `(${state.catalog.counts.characters})`;
    $("countAssets").textContent = `(${state.catalog.counts.assets})`;
    const filter = $("characterFilter");
    filter.textContent = "";
    filter.append(new Option("全員", ""));
    for (const character of state.catalog.characters) {
      filter.append(new Option(character.displayName, character.id));
    }
    setStatus(`読み込み完了: イベント ${state.catalog.counts.events} 件 / キャラ ${state.catalog.counts.characters} 人 / アセット ${state.catalog.counts.assets} 件`);
    render();
  } catch (error) {
    setStatus(`読み込み失敗: ${error.message}`, true);
  }
}

$("tabEvents").addEventListener("click", () => selectTab("events"));
$("tabCharacters").addEventListener("click", () => selectTab("characters"));
$("tabAssets").addEventListener("click", () => selectTab("assets"));
$("searchInput").addEventListener("input", render);
$("characterFilter").addEventListener("change", renderEvents);
$("kindFilter").addEventListener("change", renderEvents);
$("reloadButton").addEventListener("click", loadCatalog);

const initialTab = location.hash.replace("#", "");
if (["events", "characters", "assets"].includes(initialTab)) state.tab = initialTab;
loadCatalog();

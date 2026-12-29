// Human-authored content workspace. All edits use the same draft and validation pipeline.
export function createStudio(ctx) {
  const { state, byId, deepClone, escapeHtml: h, assetUrl, assetById, definitions, selected, snapshot, markDirty, renderAll, renderEditor, renderPreview, renderField, bindFormEvents, switchCategory, uniqueId } = ctx;
  const ui = { tab: "story", scene: 0, line: 0, draftTimer: null, pickerTarget: null, pickerKey: "", pickerType: "", replay: null, typingControl: null };
  const draftKey = `goblin-content-draft:${location.origin}`;
  const types = { character: "キャラクター", event_cg: "イベントCG", map: "背景・マップ", cutin: "カットイン", ui_mockup: "UI素材" };
  const currentScene = character => character?.eventScenes?.[Math.min(ui.scene, Math.max(0, (character?.eventScenes?.length || 1) - 1))];
  const sceneLines = item => state.category === "events" ? item?.nodes || [] : currentScene(item)?.lines || [];
  const changed = message => { markDirty(message); renderPreview(); ctx.renderValidation(); };
  const thumb = (id, label = "", css = "") => id && assetById(id) ? `<img class="${css}" src="${assetUrl(id)}" alt="${h(label)}" loading="lazy">` : `<span class="image-empty ${css}">画像未設定</span>`;

  function queueDraft() {
    clearTimeout(ui.draftTimer);
    ui.draftTimer = setTimeout(() => {
      if (!state.data || !state.dirty) return;
      try { localStorage.setItem(draftKey, JSON.stringify({ data: state.data, revision: state.revision, at: new Date().toISOString() })); }
      catch { byId("saveMessage").textContent = "ブラウザーの下書き保存容量が不足しています。検証して保存してください。"; }
    }, 500);
  }
  function clearDraft() { clearTimeout(ui.draftTimer); localStorage.removeItem(draftKey); }
  function offerDraft() {
    let draft;
    try { draft = JSON.parse(localStorage.getItem(draftKey) || "null"); } catch { return; }
    if (!draft?.data || JSON.stringify(draft.data) === JSON.stringify(state.data)) return;
    const panel = document.createElement("div"); panel.className = "draft-recovery";
    const stale = draft.revision !== state.revision;
    panel.innerHTML = `<div><strong>前回の未保存下書きが見つかりました</strong><p>${h(new Date(draft.at).toLocaleString("ja-JP"))}${stale ? " · 保存済みデータが更新されています。復元後はJSONを書き出して比較できます。" : " · 復元するまで保存済みデータは変わりません。"}</p></div><button class="primary" data-recover>下書きを復元</button><button data-discard>下書きを破棄</button>`;
    byId("app").prepend(panel);
    panel.querySelector("[data-recover]").onclick = () => { snapshot(); state.data = deepClone(draft.data); state.revision = draft.revision; panel.remove(); markDirty("下書きを復元しました。検証して保存してください"); renderAll(); };
    panel.querySelector("[data-discard]").onclick = () => { clearDraft(); panel.remove(); };
  }
  function resetSelection() { ui.scene = 0; ui.line = 0; }
  function selectEntity(category, index, sceneIndex) {
    switchCategory(category); state.selectedIndex = index;
    if (sceneIndex != null) { ui.tab = "story"; ui.scene = sceneIndex; }
    renderAll();
  }

  function bindText(control, target, key, options = {}) {
    control.addEventListener("focus", () => { ui.typingControl = null; });
    control.addEventListener(control.tagName === "SELECT" ? "change" : "input", () => {
      if (ui.typingControl !== control) { snapshot(); ui.typingControl = control; }
      target[key] = options.number ? Number(control.value) : control.value;
      changed("編集中 · 下書きをブラウザーに自動保存します");
      options.onEdit?.();
    });
  }

  function renderDashboard() {
    const characters = state.data.characters || [];
    const scenes = characters.flatMap(character => character.eventScenes || []);
    const missing = scenes.filter(scene => !scene.eventImageId || !(scene.lines || []).some(line => line.text?.trim()));
    byId("dashboard").innerHTML = `<div class="studio-welcome"><div><p class="eyebrow">GOBLIN / CONTENT STUDIO</p><h2>物語を、ここで仕上げる。</h2><p>キャラクターを選んで、CGと台詞を編集。ゲームに近い表示で確認してから保存できます。</p></div><span class="edition-label">制作ワークスペース<br><b>${h(state.data.meta.contentVersion)}</b></span></div>
      <div class="workflow-grid">${[["characters","01","キャラクターとシナリオ","立ち絵、イベントCG、台詞、行動の分岐を一か所で編集"],["assets","02","画像ライブラリ","画像をまとめて登録。用途を絞り、見た目から選択"],["settings","03","ゲームとメニュー","タイトル、メニュー文言、資源と戦闘バランスを調整"]].map(([key,n,title,copy]) => `<button class="workflow-card" data-workflow="${key}"><span class="workflow-number">${n}</span><strong>${title}</strong><p>${copy}</p><span class="workflow-link">編集する →</span></button>`).join("")}</div>
      <div class="studio-overview"><div><h3>キャラクターから制作を続ける</h3><p class="subtle">画像を選択すると、そのキャラクターのシナリオを開きます。</p></div><button data-workflow="characters">すべてを見る →</button></div>
      <div class="cast-grid">${characters.map((character,index) => `<button class="cast-card" data-cast="${index}"><div class="cast-art">${thumb(character.presentation?.standingImageId || character.imageId,character.displayName)}</div><strong>${h(character.displayName)}</strong><span>${character.eventScenes?.length || 0} シーン</span></button>`).join("")}</div>
      <div class="dashboard-bottom"><section class="dashboard-card"><h3>制作データ</h3><div class="studio-counts"><span><b>${characters.length}</b>キャラクター</span><span><b>${state.data.events.length}</b>イベント</span><span><b>${state.data.assets.length}</b>画像</span><span><b>${state.data.stages.length}</b>ステージ</span></div></section><section class="dashboard-card"><h3>公開前の確認</h3><p class="subtle">${missing.length ? `${missing.length}シーンに未設定のCGまたは本文があります。` : "キャラクターシーンのCGと本文が設定されています。"}</p><p class="subtle">${state.validated ? (state.errors.length ? `${state.errors.length}件の検証エラーがあります。` : "全体検証済み。保存できます。") : "保存時に参照・条件・データ形式を全体検証します。"}</p><div class="dashboard-actions"><button id="studioValidate">全体検証</button><button id="studioSave" class="primary">検証して保存</button><button id="studioExport">JSON書き出し</button></div></section></div>`;
    byId("dashboard").querySelectorAll("[data-workflow]").forEach(button => button.onclick = () => switchCategory(button.dataset.workflow));
    byId("dashboard").querySelectorAll("[data-cast]").forEach(button => button.onclick = () => selectEntity("characters",Number(button.dataset.cast)));
    byId("studioValidate").onclick = ctx.validateData; byId("studioSave").onclick = ctx.saveData; byId("studioExport").onclick = ctx.exportJson;
  }

  function renderCharacterEditor(character) {
    const form = byId("editorForm");
    const tabs = [["story","シナリオ"],["visual","基本・立ち絵"],["actions","行動・分岐"],["rules","能力・進行"]];
    const active = ui.tab;
    let content = "";
    if (active === "story") content = renderScenes(character);
    else {
      const groups = definitions.characters.fields.filter(([title]) => active === "visual" ? title === "基本情報" : active === "actions" ? title.startsWith("Room行動") : !["基本情報","イベント・台詞・イベント画像（キャラクター所有）","Room行動A/B/C（キャラクター個別）"].includes(title));
      content = groups.map(([title,fields]) => `<section class="form-section"><h3>${h(title)}</h3><div class="field-grid">${fields.map(field=>renderField(field,character)).join("")}</div></section>`).join("");
    }
    form.innerHTML = `<div class="editor-tabs" role="tablist" aria-label="キャラクター編集">${tabs.map(([key,label])=>`<button type="button" role="tab" aria-selected="${key===active}" class="${key===active?"active":""}" data-studio-tab="${key}">${label}</button>`).join("")}</div><div class="studio-tab-content">${content}</div>`;
    form.querySelectorAll("[data-studio-tab]").forEach(button => button.onclick = () => { ui.tab = button.dataset.studioTab; renderEditor(); renderPreview(); });
    if (active === "story") bindScenes(character); else { bindFormEvents(); decorateFields(); }
    byId("assetUploadPanel").classList.add("hidden");
  }

  function renderScenes(character) {
    const scenes = character.eventScenes || [];
    ui.scene = Math.min(ui.scene,Math.max(0,scenes.length-1));
    const scene = currentScene(character);
    return `<div class="scene-selector"><label for="studioSceneSelect">編集中のシーン <span>${scenes.length}件</span></label><select id="studioSceneSelect">${scenes.map((s,index)=>`<option value="${index}" ${index===ui.scene?"selected":""}>${String(index+1).padStart(2,"0")} · ${h(s.displayName || s.eventId)}</option>`).join("")}</select><div class="inline-actions"><button type="button" id="studioAddScene" class="secondary">＋ シーン</button>${scene?`<button type="button" id="studioCopyScene">複製</button><button type="button" id="studioRemoveScene" class="quiet danger">削除</button>`:""}</div></div>${!scene ? `<div class="empty-state">シーンを追加して、CGと台詞を設定してください。</div>` : `
      <section class="scene-details"><label>シーン名<input id="studioSceneName" value="${h(scene.displayName)}"></label><div class="scene-art-row"><button type="button" id="studioSceneImage" class="image-assignment">${thumb(scene.eventImageId,"シーンの標準CG")}<span>CGを選ぶ・アップロード</span></button><div><strong>シーンの標準CG</strong><p class="subtle">台詞ごとの画像が未設定のときに表示されます。画像は右側で大きく確認できます。</p><button type="button" id="studioReplay">シーンを試し読み</button></div></div><details class="advanced-details"><summary>連携情報を確認</summary><p class="subtle">管理ID: ${h(scene.id)}<br>イベントID: ${h(scene.eventId)}<br>既存のIDを保ち、ゲーム内の参照を維持します。</p><button type="button" id="studioEventSettings">イベントの発生条件へ →</button></details></section>
      <div class="script-heading"><h3>台詞を編集 <span>${scene.lines?.length||0}行</span></h3><p>行を選ぶと右側のプレビューも切り替わります。</p></div><div class="script-lines">${(scene.lines||[]).map((line,index)=>renderScriptLine(line,index,scene)).join("")}</div><button type="button" id="studioAddLine" class="add-line-button">＋ 台詞を追加</button>`}`;
  }

  function renderScriptLine(line,index,scene) {
    return `<article class="script-line ${index===ui.line?"active":""}" data-script-line="${index}"><div class="script-line-heading"><button type="button" class="line-number" data-preview-line="${index}" aria-label="${index+1}行目をプレビュー">${String(index+1).padStart(2,"0")}</button><input data-script-key="speaker" value="${h(line.speaker)}" placeholder="話者名" aria-label="${index+1}行目の話者"><div class="line-actions">${[["up","↑","前へ移動"],["down","↓","後ろへ移動"],["copy","複製","台詞を複製"],["delete","×","台詞を削除"]].map(([key,label,title])=>`<button type="button" data-script-action="${key}" title="${title}" aria-label="${index+1}行目：${title}" ${(key==="up"&&index===0)||(key==="down"&&index===scene.lines.length-1)?"disabled":""}>${label}</button>`).join("")}</div></div><textarea data-script-key="text" aria-label="${index+1}行目の本文" placeholder="台詞・本文を入力">${h(line.text)}</textarea><div class="line-image-actions"><button type="button" data-line-image="speakerImageId">${thumb(line.speakerImageId,"話者画像")}<span>話者画像</span></button><button type="button" data-line-image="eventCgId">${thumb(line.eventCgId ?? scene.eventImageId,"この台詞のCG")}<span>${line.eventCgId != null ? "個別CG" : "標準CGを使用"}</span></button>${line.eventCgId!=null?`<button type="button" data-inherit-image>標準CGに戻す</button>`:""}<small>${(line.text||"").length}文字</small></div>${line.nextNodeId || line.actions?.length || line.choices?.length || line.end ? `<p class="branch-note">${line.nextNodeId?`次の行: ${h(line.nextNodeId)} · `:""}この行には進行設定があります。並べ替え時も設定は保持されます。</p>`:""}</article>`;
  }

  function newLine(character, lines) { return { id:uniqueId("node_01",lines),speaker:character.displayName || "システム",speakerImageId:character.presentation?.standingImageId || "",text:"" }; }
  function bindScenes(character) {
    const scene = currentScene(character);
    byId("studioSceneSelect").onchange = event => { ui.scene=Number(event.target.value);ui.line=0;renderEditor();renderPreview(); };
    byId("studioAddScene").onclick = () => {
      snapshot(); character.eventScenes ||= [];
      const id=uniqueId(`event_${character.id}`,state.data.events.concat(character.eventScenes.map(s=>({id:s.eventId}))));
      character.eventScenes.push({id:`scene_${id}`,eventId:id,displayName:`${character.displayName}の新しいシーン`,eventImageId:"",lines:[newLine(character,[])]});
      ui.scene=character.eventScenes.length-1;ui.line=0;changed("新しいシーンを追加しました。発生条件はイベント設定で編集できます");renderAll();
    };
    if (!scene) return;
    bindText(byId("studioSceneName"),scene,"displayName");
    byId("studioSceneImage").onclick = ()=>openPicker(scene,"eventImageId","event_cg");
    byId("studioReplay").onclick = ()=>openReplay(scene.lines,scene.eventImageId,scene.displayName);
    byId("studioEventSettings").onclick = ()=>{ ctx.syncCharacterOwnedData(state.data); selectEntity("events",state.data.events.findIndex(event=>event.id===scene.eventId)); };
    byId("studioCopyScene").onclick = ()=>{
      snapshot(); const copy=deepClone(scene);copy.eventId=uniqueId(`${scene.eventId}_copy`,state.data.events.concat(character.eventScenes.map(s=>({id:s.eventId}))));copy.id=`scene_${copy.eventId}`;copy.displayName=`${scene.displayName} コピー`;character.eventScenes.splice(ui.scene+1,0,copy);ui.scene++;ui.line=0;changed("シーンを複製しました。台詞・CGを編集してください");renderAll();
    };
    byId("studioRemoveScene").onclick = ()=>{
      const linked=(character.characterActions||[]).some(action=>["default","zeMax","kaiMax"].some(key=>action[key]?.eventId===scene.eventId)) || character.haraGeneration?.maxEventId===scene.eventId;
      if (linked) { byId("saveMessage").textContent="行動・生成で使用中のシーンです。先に該当するイベントの参照を変更してください。";return; }
      const refs=findExternalReferences(scene.eventId,character);
      if(refs.length){state.errors=refs.map(path=>({path,message:`${scene.eventId} が使用されています。先に参照元を変更してください`}));ctx.renderValidation();return;}
      if(!confirm(`「${scene.displayName}」を削除しますか？ 元に戻す操作で復元できます。`))return;
      snapshot();character.eventScenes.splice(ui.scene,1);character.eventIds=(character.eventIds||[]).filter(id=>id!==scene.eventId);state.data.events=state.data.events.filter(event=>event.id!==scene.eventId);ui.line=0;changed("シーンを削除しました");renderAll();
    };
    byId("studioAddLine").onclick=()=>{snapshot();scene.lines||=[];scene.lines.push(newLine(character,scene.lines));ui.line=scene.lines.length-1;changed("台詞を追加しました");renderEditor();byId("editorForm").querySelector(`[data-script-line="${ui.line}"] textarea`)?.focus();};
    byId("editorForm").querySelectorAll("[data-script-line]").forEach(card=>{
      const index=Number(card.dataset.scriptLine);const line=scene.lines[index];
      card.addEventListener("focusin",()=>{ui.line=index;byId("editorForm").querySelectorAll(".script-line").forEach(row=>row.classList.toggle("active",row===card));renderPreview();});
      card.querySelectorAll("[data-script-key]").forEach(control=>bindText(control,line,control.dataset.scriptKey));
      card.querySelector("[data-preview-line]").onclick=()=>{ui.line=index;renderEditor();renderPreview();};
      card.querySelectorAll("[data-line-image]").forEach(button=>button.onclick=()=>openPicker(line,button.dataset.lineImage,button.dataset.lineImage==="speakerImageId"?"character":"event_cg"));
      card.querySelector("[data-inherit-image]")?.addEventListener("click",()=>{snapshot();delete line.eventCgId;changed("シーンの標準CGに戻しました");renderEditor();});
      card.querySelectorAll("[data-script-action]").forEach(button=>button.onclick=()=>{
        const action=button.dataset.scriptAction;
        if(action==="delete") {
          if(scene.lines.length<=1){byId("saveMessage").textContent="シーンには最低1行の台詞が必要です。";return;}
          if(line.id && scene.lines.some(other=>other!==line && (other.nextNodeId===line.id || (other.choices||[]).some(choice=>choice.nextNodeId===line.id)))){byId("saveMessage").textContent="この台詞は分岐先です。先に次ノードの参照を変更してください。";return;}
        }
        snapshot();
        if(action==="delete"){scene.lines.splice(index,1);ui.line=Math.max(0,index-1);}
        if(action==="copy"){const copy=deepClone(line);copy.id=uniqueId(`${line.id||"node"}_copy`,scene.lines);delete copy.nextNodeId;delete copy.end;delete copy.actions;delete copy.choices;scene.lines.splice(index+1,0,copy);ui.line=index+1;}
        const next=action==="up"?index-1:action==="down"?index+1:null;
        if(next!=null&&next>=0&&next<scene.lines.length){[scene.lines[index],scene.lines[next]]=[scene.lines[next],scene.lines[index]];ui.line=next;}
        changed(action==="copy"?"台詞と画像を複製しました。進行アクションは重複実行を防ぐため複製しません。":"台詞を更新しました");renderEditor();
      });
    });
  }

  function findExternalReferences(id, owner) {
    const result=[];
    function visit(value,path){if(Array.isArray(value))value.forEach((v,i)=>visit(v,`${path}[${i}]`));else if(value&&typeof value==="object")Object.entries(value).forEach(([k,v])=>visit(v,`${path}.${k}`));else if(value===id)result.push(path);}
    for(const [key,values]of Object.entries(state.data)){
      if(key==="events")values.forEach((event,i)=>{if(event.id!==id)visit(event,`$.events[${i}]`);});
      else if(key==="characters")values.forEach((character,i)=>{if(character!==owner)visit(character,`$.characters[${i}]`);else for(const[k,v]of Object.entries(character))if(!["eventScenes","eventIds"].includes(k))visit(v,`$.characters[${i}].${k}`);});
      else visit(values,`$.${key}`);
    }
    return result;
  }

  function renderOwnedEventRedirect(event) {
    const characterIndex=(state.data.characters||[]).findIndex(character=>(character.eventScenes||[]).some(scene=>scene.eventId===event.id));
    if(characterIndex<0)return false;
    const character=state.data.characters[characterIndex];const sceneIndex=character.eventScenes.findIndex(scene=>scene.eventId===event.id);
    byId("editorForm").innerHTML=`<div class="owned-event-notice"><p class="eyebrow">CHARACTER SCENARIO</p><h3>${h(character.displayName)}のシーン</h3><p>CG・台詞はキャラクターのシナリオ画面で一元管理しています。</p><button type="button" id="openOwnedScene" class="primary">シナリオを編集 →</button></div>${definitions.events.fields.map(([title,fields])=>`<section class="form-section"><h3>発生条件・進行設定</h3><div class="field-grid">${fields.filter(field=>!["id","displayName","nodes","characterId"].includes(field.path)).map(field=>renderField(field,event)).join("")}</div></section>`).join("")}`;
    byId("duplicateButton").disabled=true;byId("deleteButton").disabled=true;
    byId("openOwnedScene").onclick=()=>selectEntity("characters",characterIndex,sceneIndex);bindFormEvents();decorateFields();return true;
  }

  function renderStoryPreview(item) {
    const character=state.category==="characters";
    if(character&&ui.tab==="visual"){
      const p=item.presentation||{};
      byId("previewPanel").innerHTML=`<div class="portrait-preview">${thumb(p.standingImageId,item.displayName)}<strong>${h(item.displayName)}</strong></div><div class="portrait-variants">${[["battleImageId","対戦"],["halfHpImageId","HP半分"],["cutinImageId","カットイン"]].map(([key,label])=>`<button type="button" data-portrait-variant="${key}">${thumb(p[key],label)}<span>${label}</span></button>`).join("")}</div>`;
      byId("previewPanel").querySelectorAll("[data-portrait-variant]").forEach(button=>button.onclick=()=>openPicker(p,button.dataset.portraitVariant,button.dataset.portraitVariant==="cutinImageId"?"cutin":"character"));return;
    }
    const scene=character?currentScene(item):null;const lines=sceneLines(item);
    ui.line=Math.min(ui.line,Math.max(0,lines.length-1));const line=lines[ui.line]||{};
    const imageId=line.eventCgId??scene?.eventImageId;const title=scene?.displayName||item.displayName;
    byId("previewPanel").innerHTML=`<div class="story-preview"><div class="story-preview-art">${thumb(imageId,title)}<button type="button" id="previewExpand" ${imageId?"":"disabled"} aria-label="CGを拡大">拡大 ↗</button></div><div class="story-preview-dialogue">${line.speakerImageId?thumb(line.speakerImageId,"話者","speaker-portrait"):""}<div><strong>${h(line.speaker||"システム")}</strong><p>${h(line.text||"ここに台詞が表示されます。")}</p></div></div></div><div class="preview-transport"><button type="button" id="previewPrev" ${ui.line===0?"disabled":""} aria-label="前の台詞">←</button><span>${lines.length?ui.line+1:0} / ${lines.length} 行</span><button type="button" id="previewNext" ${ui.line>=lines.length-1?"disabled":""} aria-label="次の台詞">→</button></div><button type="button" id="previewReplay" class="preview-replay" ${!lines.length?"disabled":""}>▶ 大きな画面で試し読み</button><p class="preview-note">${h(title)}<br>画像の比率を保って表示します。試し読みではゲームの進行を変更しません。</p>`;
    byId("previewPrev").onclick=()=>{ui.line--;renderPreview();};byId("previewNext").onclick=()=>{ui.line++;renderPreview();};
    byId("previewReplay").onclick=()=>openReplay(lines,scene?.eventImageId,title);
    byId("previewExpand").onclick=()=>{byId("eventImageDialogImage").src=assetUrl(imageId);byId("eventImageDialogCaption").textContent=title;byId("eventImageDialog").showModal();};
  }

  function ensureDialogs() {
    if(byId("assetPickerDialog"))return;
    const markup=`<dialog id="assetPickerDialog" class="asset-picker-dialog"><div class="modal-heading"><div><p class="eyebrow">ASSET LIBRARY</p><h2>画像を選ぶ</h2></div><button type="button" data-close-picker aria-label="画像ライブラリを閉じる">×</button></div><div class="picker-tools"><input id="pickerSearch" type="search" placeholder="名前・ID・ファイル名で検索" aria-label="画像を検索"><select id="pickerType" aria-label="画像の用途"><option value="">すべての用途</option>${Object.entries(types).map(([key,label])=>`<option value="${key}">${label}</option>`).join("")}</select><button type="button" id="pickerUpload" class="primary">画像を追加して使用</button><input type="file" id="pickerFile" accept="image/png,image/jpeg,image/webp,image/gif" hidden></div><p id="pickerStatus" class="picker-status" aria-live="polite">登録済み画像を選択するか、新しい画像を追加できます。</p><div id="pickerGrid" class="picker-grid"></div></dialog><dialog id="storyReplayDialog" class="story-replay-dialog"><div class="modal-heading"><div><p class="eyebrow">SCENARIO PREVIEW</p><h2 id="replayTitle"></h2></div><button type="button" id="replayClose" aria-label="試し読みを閉じる">×</button></div><div id="replayFrame"></div><div class="replay-controls"><button id="replayPrevious" type="button">← 戻る</button><span id="replayProgress"></span><button id="replayNext" type="button" class="primary">次へ →</button></div></dialog>`;
    document.body.insertAdjacentHTML("beforeend",markup);
    byId("assetPickerDialog").querySelector("[data-close-picker]").onclick=()=>byId("assetPickerDialog").close();
    byId("pickerSearch").oninput=renderPicker;byId("pickerType").onchange=renderPicker;
    byId("pickerUpload").onclick=()=>byId("pickerFile").click();
    byId("pickerFile").onchange=async event=>{const file=event.target.files[0];event.target.value="";if(file)await uploadAndAssign(file);};
    byId("assetPickerDialog").addEventListener("dragover",event=>event.preventDefault());
    byId("assetPickerDialog").addEventListener("drop",event=>{event.preventDefault();const file=[...event.dataTransfer.files].find(file=>file.type.startsWith("image/"));if(file)uploadAndAssign(file);});
    byId("replayClose").onclick=()=>byId("storyReplayDialog").close();
    byId("replayPrevious").onclick=()=>{if(ui.replay.history.length){ui.replay.index=ui.replay.history.pop();renderReplay();}};
    byId("replayNext").onclick=advanceReplay;
    byId("storyReplayDialog").addEventListener("keydown",event=>{if(["ArrowRight"," ","Enter"].includes(event.key)&&event.target===byId("storyReplayDialog")){event.preventDefault();advanceReplay();}});
  }

  function openPicker(target,key,type="") { ensureDialogs();ui.pickerTarget=target;ui.pickerKey=key;ui.pickerType=type;byId("pickerSearch").value="";byId("pickerType").value=type;byId("pickerStatus").textContent="画像を選ぶと編集中の項目に設定します。新しい画像のドロップもできます。";renderPicker();byId("assetPickerDialog").showModal(); }
  function renderPicker() {
    const query=byId("pickerSearch").value.trim().toLowerCase();const type=byId("pickerType").value;
    const matches=state.data.assets.filter(asset=>(!type||asset.type===type)&&`${asset.displayName} ${asset.id} ${asset.path}`.toLowerCase().includes(query));
    byId("pickerGrid").innerHTML=matches.map(asset=>`<button type="button" class="picker-asset ${ui.pickerTarget?.[ui.pickerKey]===asset.id?"selected":""}" data-pick-asset="${h(asset.id)}">${thumb(asset.id,asset.displayName)}<strong>${h(asset.displayName)}</strong><small>${asset.width} × ${asset.height} · ${h(types[asset.type]||asset.type)}</small></button>`).join("")||`<div class="empty-state">一致する画像がありません。用途や検索語を変更するか、画像を追加してください。</div>`;
    byId("pickerGrid").querySelectorAll("[data-pick-asset]").forEach(button=>button.onclick=()=>assignImage(button.dataset.pickAsset));
  }
  function assignImage(id) { snapshot();ui.pickerTarget[ui.pickerKey]=id;changed("画像を設定しました。保存するとゲームへ反映されます");byId("assetPickerDialog").close();renderEditor(); }
  async function uploadAndAssign(file) {
    if(state.busy||byId("pickerUpload").disabled)return;
    if(file.size>15*1024*1024){byId("pickerStatus").textContent="画像は15MB以下にしてください。";return;}
    byId("pickerUpload").disabled=true;byId("pickerStatus").textContent=`${file.name} をアップロードしています…`;
    const target=ui.pickerTarget;const key=ui.pickerKey;
    try{
      const response=await fetch("/api/assets/upload",{method:"POST",headers:{"Content-Type":file.type,"X-Filename":encodeURIComponent(file.name),"X-Display-Name":encodeURIComponent(file.name.replace(/\.[^.]+$/,"")),"X-Asset-Type":ui.pickerType||byId("pickerType").value||"event_cg"},body:file});
      const result=await response.json();if(!response.ok||!result.ok)throw new Error(result.error||"画像を追加できませんでした");
      snapshot();state.data.assets.push(result.asset);target[key]=result.asset.id;changed(`画像「${result.asset.displayName}」を登録して設定しました`);byId("assetPickerDialog").close();renderEditor();
    }catch(error){byId("pickerStatus").textContent=String(error.message||error);}finally{byId("pickerUpload").disabled=false;}
  }

  function decorateFields() {
    byId("editorForm").querySelectorAll("[data-condition-add]").forEach(button=>button.onclick=()=>{snapshot();const condition=ctx.getPath(selected(),button.dataset.conditionAdd);condition[button.dataset.conditionGroup].push({type:"flag",id:"",value:true});changed("条件を追加しました");renderEditor();});
    byId("editorForm").querySelectorAll("[data-condition-remove]").forEach(button=>button.onclick=()=>{snapshot();const path=button.dataset.conditionRemove;const parts=path.split(".");const index=Number(parts.pop());ctx.getPath(selected(),parts.join(".")).splice(index,1);changed("条件を削除しました");renderEditor();});
    byId("editorForm").querySelectorAll("[data-condition-mode]").forEach(control=>control.onchange=()=>{snapshot();const path=control.dataset.conditionMode;const before=ctx.getPath(selected(),path)||{};const mode=control.value;const leaf=before.type?before:{type:"flag",id:"",value:true};ctx.setPath(selected(),path,mode==="none"?{}:mode==="leaf"?leaf:mode==="not"?{not:leaf}:{[mode]:[leaf]});changed("条件の組み合わせを更新しました");renderEditor();});
    byId("editorForm").querySelectorAll("select").forEach(control=>{
      const path=control.dataset.path||control.dataset.nodePath||control.dataset.roomScene||control.dataset.roomLine||"";
      if(!/imageid|eventcgid/i.test(path)||control.multiple)return;
      const button=document.createElement("button");button.type="button";button.className="field-image-button";button.innerHTML=`${thumb(control.value,"選択中の画像")}<span>画像を見て選ぶ・追加</span>`;
      control.after(button);
      button.onclick=()=>{
        let target=selected();let key=path;
        if(control.dataset.path){const parts=path.split(".");key=parts.pop();for(const part of parts)target=target[part]||=( {} );}
        else if(control.dataset.nodePath)target=target.nodes[Number(control.closest("[data-node-index]").dataset.nodeIndex)];
        else if(control.dataset.roomScene||control.dataset.roomLine){const action=target.characterActions[Number(control.closest("[data-room-action-index]").dataset.roomActionIndex)];const variant=control.closest("[data-room-variant]").dataset.roomVariant;target=target.eventScenes.find(scene=>scene.eventId===action[variant].eventId);if(control.dataset.roomLine)target=target.lines[0];}
        const type=/cutin/i.test(path)?"cutin":/cg|eventimage/i.test(path)?"event_cg":/map|background/i.test(path)?"map":"character";
        if(target)openPicker(target,key,type);
      };
    });
    byId("editorForm").querySelectorAll('input[data-path="id"]').forEach(control=>{if(state.savedData?.[state.category]?.some(item=>item.id===selected()?.id)){control.readOnly=true;control.title="既存IDはセーブデータと参照の互換性を保つため変更できません。表示名は自由に変更できます。";}});
  }

  function renderConditionTree(condition,path,depth=0){
    const mode=condition.all?"all":condition.any?"any":condition.not?"not":condition.type?"leaf":"none";
    const modes=[["none","条件なし"],["leaf","単一条件"],["all","すべて満たす（AND）"],["any","いずれかを満たす（OR）"],["not","条件を満たさない（NOT）"]];
    const selector=`<select data-condition-mode="${h(path)}" aria-label="条件の組み合わせ">${modes.map(([key,label])=>`<option value="${key}" ${key===mode?"selected":""}>${label}</option>`).join("")}</select>`;
    let body="";
    if(mode==="leaf")body=ctx.renderLeafCondition(condition,path);
    if(mode==="all"||mode==="any")body=`<div class="condition-children">${condition[mode].map((child,index)=>`<div class="condition-child">${renderConditionTree(child,`${path}.${mode}.${index}`,depth+1)}<button type="button" class="quiet danger" data-condition-remove="${h(`${path}.${mode}.${index}`)}">この条件を削除</button></div>`).join("")}</div><button type="button" class="quiet" data-condition-add="${h(path)}" data-condition-group="${mode}">＋ 条件を追加</button>`;
    if(mode==="not")body=renderConditionTree(condition.not,`${path}.not`,depth+1);
    return `<div class="condition-tree ${depth?"nested":""}">${selector}${body}</div>`;
  }

  function openReplay(lines,image,title){ensureDialogs();ui.replay={lines:deepClone(lines||[]),image,title,index:0,history:[]};renderReplay();byId("storyReplayDialog").showModal();byId("storyReplayDialog").focus();}
  function renderReplay(){
    const replay=ui.replay;const line=replay.lines[replay.index]||{};
    byId("replayTitle").textContent=replay.title||"シーン";
    byId("replayFrame").innerHTML=`<div class="replay-art">${thumb(line.eventCgId??replay.image,replay.title)}</div><div class="replay-dialogue">${line.speakerImageId?thumb(line.speakerImageId,"話者","speaker-portrait"):""}<div><strong>${h(line.speaker||"システム")}</strong><p>${h(line.text||"（本文未入力）")}</p></div></div>${line.choices?.length?`<div class="replay-choices">${line.choices.map((choice,index)=>`<button type="button" data-replay-choice="${index}">${h(choice.text||choice.label||choice.displayName||`選択肢 ${index+1}`)}</button>`).join("")}</div>`:""}`;
    byId("replayProgress").textContent=`${replay.index+1} / ${replay.lines.length} · 表示のみ`;byId("replayPrevious").disabled=!replay.history.length;
    byId("replayNext").textContent=line.end||(!line.nextNodeId&&replay.index===replay.lines.length-1)?"試し読みを終了":"次へ →";
    byId("replayFrame").querySelectorAll("[data-replay-choice]").forEach(button=>button.onclick=()=>advanceReplay(line.choices[Number(button.dataset.replayChoice)].nextNodeId));
  }
  function advanceReplay(nextId){
    const replay=ui.replay;if(!replay)return;
    const line=replay.lines[replay.index];const target=typeof nextId==="string"?nextId:line?.nextNodeId;
    if(!target&&(line?.end||replay.index>=replay.lines.length-1)){byId("storyReplayDialog").close();return;}
    const next=target?replay.lines.findIndex(node=>node.id===target):replay.index+1;
    if(next<0){byId("replayProgress").textContent=`遷移先 ${target} がありません。全体検証で確認してください。`;return;}
    replay.history.push(replay.index);replay.index=next;renderReplay();
  }

  function openError(error){
    const match=String(error.path).match(/^\$\.([A-Za-z]+)(?:\[(\d+)\])?/);if(!match||!definitions[match[1]])return;
    const category=match[1];let index=Number(match[2]||0);
    if(category!=="settings"&&!state.data[category]?.[index])return;
    selectEntity(category,index);
    const path=String(error.path).slice(match[0].length+1);const controls=[...byId("editorForm").querySelectorAll("[data-path]")];
    const control=controls.find(input=>path===input.dataset.path||path.startsWith(`${input.dataset.path}.`));control?.scrollIntoView({block:"center"});control?.focus();
  }
  return {queueDraft,clearDraft,offerDraft,resetSelection,renderDashboard,renderCharacterEditor,renderOwnedEventRedirect,renderStoryPreview,decorateFields,renderConditionTree,openError};
}

import { createStudio } from "./studio.js";

const deepClone = value => structuredClone(value);
const byId = id => document.getElementById(id);

const state = {
  savedData: null,
  data: null,
  category: "dashboard",
  selectedIndex: 0,
  dirty: false,
  undo: [],
  redo: [],
  errors: [],
  revision: "",
  validating: false,
  validated: false,
  busy: false,
  mutation: 0,
};
let eventViewerUploadEntry = null;

const option = (value, label) => ({ value, label });
const refs = (key) => () => (state.data?.[key] || []).map(item => option(item.id, `${item.displayName} — ${item.id}`));
const assetRefs = (type) => () => (state.data?.assets || []).filter(item => !type || item.type === type).map(item => option(item.id, `${item.displayName} — ${item.id}`));
const defaultCharacterActions = () => [
  { id: "action_a", displayName: "行動A", default: { eventId: "event_action_a_default", conditionDeltas: { ze: 30, kai: 10, hara: 10 } }, zeMax: { eventId: "event_action_a_ze_max", conditionDeltas: { ze: 0, kai: 20, hara: 10 } }, kaiMax: { eventId: "event_action_a_kai_max", conditionDeltas: { ze: 20, kai: 0, hara: 10 } } },
  { id: "action_b", displayName: "行動B", default: { eventId: "event_action_b_default", conditionDeltas: { ze: 10, kai: 30, hara: 10 } }, zeMax: { eventId: "event_action_b_ze_max", conditionDeltas: { ze: 0, kai: 25, hara: 12 } }, kaiMax: { eventId: "event_action_b_kai_max", conditionDeltas: { ze: 25, kai: 0, hara: 12 } } },
  { id: "action_c", displayName: "行動C", default: { eventId: "event_action_c_default", conditionDeltas: { ze: 10, kai: 10, hara: 35 } }, zeMax: { eventId: "event_action_c_ze_max", conditionDeltas: { ze: 0, kai: 15, hara: 40 } }, kaiMax: { eventId: "event_action_c_kai_max", conditionDeltas: { ze: 15, kai: 0, hara: 40 } } },
];
const roomVariants = [["default", "通常"], ["zeMax", "ZE最大"], ["kaiMax", "KAI最大"]];

function linesFromEvent(event) {
  const lines = deepClone(event?.nodes || []);
  const commonImage = lines.find(node => node.eventCgId)?.eventCgId || "";
  lines.forEach(line => { if (line.eventCgId === commonImage) delete line.eventCgId; });
  return lines;
}

function normalizeCharacterRoomActions(character, data, events) {
  if (character.characterType !== "recruitable_character") return;
  if (!Array.isArray(character.characterActions) || character.characterActions.length !== 3) character.characterActions = defaultCharacterActions();
  character.eventScenes ||= [];
  character.characterActions.forEach((action, actionIndex) => {
    action.id = ["action_a", "action_b", "action_c"][actionIndex];
    action.displayName ||= `行動${["A", "B", "C"][actionIndex]}`;
    roomVariants.forEach(([variant, variantLabel]) => {
      const variantData = action[variant] ||= { eventId: "", conditionDeltas: { ze: 0, kai: 0, hara: 0 } };
      variantData.conditionDeltas ||= { ze: 0, kai: 0, hara: 0 };
      const previousId = variantData.eventId || "";
      const ownedId = `room_${character.id}_${action.id}_${variant.replace(/[A-Z]/g, letter => `_${letter.toLowerCase()}`)}`;
      let scene = character.eventScenes.find(item => item.eventId === ownedId);
      const sourceScene = character.eventScenes.find(item => item.eventId === previousId);
      const sourceEvent = events.get(previousId);
      if (!scene) {
        scene = sourceScene ? deepClone(sourceScene) : {
          displayName: sourceEvent?.displayName || `${character.displayName} / ${action.displayName} / ${variantLabel}`,
          eventImageId: sourceEvent?.nodes?.[0]?.eventCgId || "event_cg_01",
          lines: linesFromEvent(sourceEvent),
        };
        scene.id = `scene_${ownedId}`;
        scene.eventId = ownedId;
        if (!scene.lines?.length) scene.lines = [{ speaker: character.displayName, speakerImageId: character.presentation?.standingImageId || character.imageId || "", text: `${action.displayName}のイベント` }];
        character.eventScenes.push(scene);
      }
      variantData.eventId = ownedId;
    });
  });
}

function normalizeCharacterSchema(data) {
  const events = new Map((data.events || []).map(event => [event.id, event]));
  const encounters = new Map((data.explorationEvents || []).filter(event => event.characterId).map(event => [event.characterId, event]));
  (data.characters || []).forEach(character => {
    character.presentation ||= {
      standingImageId: character.imageId || "character_01",
      battleImageId: character.battleImageId || character.imageId || "character_01",
      halfHpImageId: character.damagedBattleImageId || "",
      cutinImageId: character.cutinImageId || "cutin_01",
    };
    if (!Array.isArray(character.eventScenes) || !character.eventScenes.length) {
      const ownedIds = new Set([...(character.eventIds || []), ...(data.events || []).filter(event => event.characterId === character.id).map(event => event.id)]);
      character.eventScenes = [...ownedIds].map(eventId => events.get(eventId)).filter(Boolean).map(event => ({
        id: `scene_${event.id}`,
        eventId: event.id,
        displayName: event.displayName,
        eventImageId: event.nodes?.[0]?.eventCgId || "",
        lines: linesFromEvent(event),
      }));
    }
    const haraMaxEventId = character.haraGeneration?.maxEventId || "";
    const haraMaxEvent = events.get(haraMaxEventId);
    if (haraMaxEventId && haraMaxEvent && !character.eventScenes.some(scene => scene.eventId === haraMaxEventId)) {
      character.eventScenes.push({
        id: `scene_${haraMaxEventId}`,
        eventId: haraMaxEventId,
        displayName: haraMaxEvent.displayName || `${character.displayName} HARA MAXイベント`,
        eventImageId: haraMaxEvent.nodes?.[0]?.eventCgId || character.presentation?.standingImageId || "event_cg_01",
        lines: linesFromEvent(haraMaxEvent),
      });
    }
    (character.eventScenes || []).forEach(scene => (scene.lines || []).forEach(line => {
      line.speakerImageId ||= character.presentation?.standingImageId || character.imageId || "";
    }));
    if (!character.encounter || (encounters.has(character.id) && !character.encounter.enabled && !character.encounter.stageId)) {
      const source = encounters.get(character.id);
      character.encounter = source ? {
        enabled: true, stageId: source.stageId || "", condition: deepClone(source.condition || {}),
        eventId: source.eventId || "", battleId: source.battleId || "",
      } : { enabled: false, stageId: "", condition: {}, eventId: "", battleId: "" };
    }
    normalizeCharacterRoomActions(character, data, events);
  });
  syncCharacterOwnedData(data);
  return data;
}

function syncCharacterOwnedData(data) {
  const eventIndex = new Map((data.events || []).map(event => [event.id, event]));
  (data.characters || []).forEach(character => {
    const p = character.presentation || {};
    character.imageId = p.standingImageId || character.imageId || "character_01";
    character.battleImageId = p.battleImageId || character.battleImageId || character.imageId;
    character.damagedBattleImageId = p.halfHpImageId || "";
    character.cutinImageId = p.cutinImageId || character.cutinImageId || "cutin_01";
    const ownedEventIds = [];
    (character.eventScenes || []).forEach((scene, sceneIndex) => {
      scene.id ||= `scene_${character.id}_${sceneIndex + 1}`;
      scene.eventId ||= `event_${character.id}_${sceneIndex + 1}`;
      ownedEventIds.push(scene.eventId);
      const current = eventIndex.get(scene.eventId) || { id: scene.eventId, type: "character_event", priority: 10, condition: { type: "flag", id: "tutorial_completed", value: true }, effects: { conditionDeltas: { ze: 0, kai: 0, hara: 0 } } };
      current.displayName = scene.displayName || current.displayName || scene.eventId;
      current.characterId = character.id;
      const previousNodes = current.nodes || [];
      scene.lines = (scene.lines || []).map((sourceLine, index) => {
        const legacy = !sourceLine.id;
        const line = { ...(legacy ? deepClone(previousNodes[index] || {}) : {}), ...sourceLine };
        if (legacy && sourceLine.eventCgId == null && line.eventCgId === scene.eventImageId) delete line.eventCgId;
        line.id ||= uniqueId(`node_${String(index + 1).padStart(2, "0")}`, scene.lines);
        Object.keys(sourceLine).forEach(key => { if (!(key in line)) delete sourceLine[key]; });
        Object.assign(sourceLine, line);
        return sourceLine;
      });
      current.nodes = scene.lines.map(line => ({ ...deepClone(line), speaker: line.speaker ?? character.displayName, text: line.text ?? "", eventCgId: line.eventCgId ?? scene.eventImageId ?? "" }));
      if (!current.nodes.length) current.nodes = [{ id: "node_01", speaker: character.displayName, speakerImageId: character.presentation?.standingImageId || character.imageId || "", text: "", eventCgId: scene.eventImageId || "" }];
      if (!eventIndex.has(scene.eventId)) { data.events.push(current); eventIndex.set(scene.eventId, current); }
    });
    (character.characterActions || []).forEach(action => roomVariants.forEach(([variant]) => {
      const variantData = action[variant] || {}; const ownedEvent = eventIndex.get(variantData.eventId);
      if (ownedEvent) {
        ownedEvent.type = "character_event";
        ownedEvent.characterId = character.id;
        if (!ownedEvent.condition || !Object.keys(ownedEvent.condition).length) ownedEvent.condition = { type: "flag", id: "tutorial_completed", value: true };
        ownedEvent.effects ||= {};
        ownedEvent.effects.conditionDeltas = deepClone(variantData.conditionDeltas || { ze: 0, kai: 0, hara: 0 });
      }
    }));
    character.eventIds = [...new Set([...(character.eventIds || []), ...ownedEventIds])];
    const encounter = character.encounter || {};
    const existing = (data.explorationEvents || []).find(item => item.characterId === character.id);
    if (encounter.enabled) {
      const target = existing || { id: `encounter_${character.id}`, displayName: `${character.displayName}との遭遇`, eventType: "character_encounter", priority: 20, once: true, characterId: character.id };
      Object.assign(target, { stageId: encounter.stageId || "", condition: deepClone(encounter.condition || {}), eventId: encounter.eventId || "", battleId: encounter.battleId || "" });
      if (!existing) data.explorationEvents.push(target);
    } else if (existing) {
      data.explorationEvents.splice(data.explorationEvents.indexOf(existing), 1);
    }
  });
}

const definitions = {
  settings: {
    label: "全体・バランス", eyebrow: "BALANCE", singleton: true,
    defaults: {},
    fields: [
      ["基本設定", [
        { path: "gameTitle", label: "ゲーム名", full: true },
        { path: "initialFood", label: "初期食料", type: "number", min: 0 },
        { path: "maxFood", label: "食料上限", type: "number", min: 1 },
        { path: "initialGoblins", label: "初期ゴブリン数", type: "number", min: 1 },
        { path: "starvationLoss", label: "食料不足時の減少数", type: "number", min: 1 },
        { path: "debugToolsEnabled", label: "ゲーム内デバッグボタン", type: "boolean", full: true, hint: "Character RoomでZE・KAI・HARAの最大化と初期値リセットを表示" },
        { path: "worldMapImageId", label: "全体マップ画像", type: "select", options: assetRefs("map") },
        { path: "hideoutBackgroundImageId", label: "巣穴UI背景", type: "select", options: assetRefs("map"), full: true },
      ]],
      ["キャンペーンクリア", [
        { path: "clearCharacterId", label: "加入時にクリアするキャラクター", type: "select", options: refs("characters"), full: true },
        { path: "endingEventId", label: "通常エンディング", type: "select", options: refs("events") },
        { path: "allHaraMaxEndingEventId", label: "全員HARA MAXエンディング", type: "select", options: refs("events") },
      ]],
      ["タイトル・メニューの表示文言", [
        { path: "presentation.title", label: "タイトルの表示名", full: true },
        { path: "presentation.subtitle", label: "サブタイトル", full: true },
        ...[["characterEvent", "個別イベント"], ["explore", "主人公探索"], ["dispatch", "部下探索"], ["endTurn", "ターン終了"], ["rooms", "キャラクタールーム"], ["map", "マップ"], ["gallery", "CG回想"]].map(([key, label]) => ({ path: `presentation.menuLabels.${key}`, label, hint: "空欄ではゲームの標準表記を使います" })),
      ]],
      ["BGM", [
        { path: "audio.hideoutPath", label: "巣穴・タイトルBGM（assets/内のWAV）", full: true },
        { path: "audio.explorationPath", label: "探索BGM（assets/内のWAV）", full: true },
        { path: "audio.eventPath", label: "イベント・回想BGM（assets/内のWAV）", full: true },
        { path: "audio.endingPath", label: "エンディングBGM（assets/内のWAV）", full: true },
        { path: "audio.seVolume", label: "SE初期音量", type: "number", min: 0, max: 1, step: .05 },
        { path: "audio.battlePath", label: "戦闘BGM（assets/内のWAV）", full: true },
        { path: "audio.volume", label: "BGM初期音量", type: "number", min: 0, max: 1, step: .05 },
      ]],
      ["行動コスト", [
        { path: "foodCosts.special_interaction", label: "Special Interaction", type: "number", min: 0 },
        { path: "foodCosts.explore", label: "主人公探索", type: "number", min: 0 },
        { path: "foodCosts.dispatch", label: "部下探索", type: "number", min: 0 },
        { path: "foodCosts.sleep", label: "睡眠", type: "number", min: 0 },
      ]],
      ["戦闘設定", [
        { path: "battle.deployedGoblinLimit", label: "参加上限", type: "number", min: 0, hint: "0は現在勢力すべて" },
        { path: "battle.rounding", label: "有効数の丸め", type: "select", options: [option("ceil", "切り上げ")] },
        { path: "battle.casualtyPolicy", label: "戦闘終了時反映", type: "select", full: true, options: [option("configured_penalty", "設定済み敗北ペナルティ")]} ,
        { path: "battle.guardDamageMultiplier", label: "守備攻撃の与ダメージ倍率", type: "number", min: 0, step: .05 },
        { path: "battle.enemyPressureMultiplier", label: "敵の強攻撃倍率（3手中の2手目）", type: "number", min: 1, max: 3, step: .1 },
        { path: "battle.goblinImageId", label: "戦闘ゴブリン画像", type: "select", options: refs("assets") },
        { path: "battle.defeatLossCount", label: "通常戦の敗北時に失うゴブリン数", type: "number", min: 1 },
        { path: "battle.enemyRecoveryMultiplier", label: "敵の立て直し時の攻撃倍率（3手目）", type: "number", min: 0, max: 1, step: .1 },
        { path: "battle.guardCounterMultiplier", label: "防御時の反撃倍率", type: "number", min: 0, step: .05 },
        { path: "battle.focusCounterMultiplier", label: "集中時の敵反撃倍率", type: "number", min: 0, step: .05 },
        { path: "battle.focusAttackMultiplier", label: "集中後の攻撃倍率", type: "number", min: 1, step: .1 },
      ]],
    ],
  },
  assets: {
    label: "画像・アセット", eyebrow: "ASSETS", defaults: { id: "asset_new", displayName: "新しい画像", type: "character", path: "assets/placeholders/generated/character_01.png", width: 512, height: 512, alt: "PLACEHOLDER" },
    fields: [["基本情報", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "type", label: "用途", type: "select", options: [option("character", "キャラクター"), option("map", "マップ・バトル背景"), option("event_cg", "Event CG"), option("cutin", "カットイン"), option("ui_mockup", "UIモック") ] },
      { path: "path", label: "相対パス", full: true, hint: "プロジェクトルート内のみ" },
      { path: "width", label: "幅 px", type: "number", min: 1 }, { path: "height", label: "高さ px", type: "number", min: 1 },
      { path: "alt", label: "代替テキスト", full: true },
    ]]],
  },
  characters: {
    label: "キャラクター", eyebrow: "CHARACTERS", defaults: { id: "character_new", displayName: "新しいキャラクター", characterType: "recruitable_character", presentation: { standingImageId: "character_01", battleImageId: "character_01", halfHpImageId: "character_01", cutinImageId: "cutin_01" }, eventScenes: [], encounter: { enabled: false, stageId: "", condition: {}, eventId: "", battleId: "" }, level: 1, stats: { hp: 20, attack: 3, defense: 1, speed: 3 }, conditionStats: { ze: { initial: 0, max: 100, baseState: "normal", maxState: "ze_max" }, kai: { initial: 0, max: 100, baseState: "normal", maxState: "kai_max" }, hara: { initial: 0, max: 100, baseState: "normal", maxState: "hara_max" } }, characterActions: defaultCharacterActions(), haraGeneration: { delayTurns: 1, maxEventId: "", unitId: "goblin_normal", count: 1, grantedAbilityIds: [], resetValue: 0 }, traits: [], hasSpecialAbility: false, abilityIds: [], eventIds: [], progression: { interactionThreshold: 2, growthThreshold: 2, growthAdvanceTrigger: "turn_end", generatedUnitId: "goblin_normal", generatedCount: 1, repeatPolicy: "none" } },
    fields: [
      ["基本情報", [
        { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
        { path: "characterType", label: "種別", type: "select", options: [option("recruitable_character", "Recruitable Character"), option("opponent_character", "対戦キャラクター")] },
        { path: "level", label: "レベル", type: "number", min: 1 },
        { path: "presentation.standingImageId", label: "立ち絵", type: "select", options: assetRefs("character") },
        { path: "presentation.battleImageId", label: "バトル画像", type: "select", options: assetRefs("character") },
        { path: "presentation.halfHpImageId", label: "HP半分画像", type: "select", options: assetRefs("character") },
        { path: "presentation.cutinImageId", label: "カットイン画像", type: "select", options: assetRefs("cutin"), full: true },
      ]],
      ["イベント・台詞・イベント画像（キャラクター所有）", [{ path: "eventScenes", label: "キャラクターイベント", type: "characterScenes", full: true }]],
      ["探索遭遇条件（キャラクター所有）", [
        { path: "encounter.enabled", label: "探索で遭遇する", type: "boolean" },
        { path: "encounter.stageId", label: "遭遇ステージ", type: "select", options: refs("stages") },
        { path: "encounter.eventId", label: "遭遇イベント", type: "select", options: refs("events") },
        { path: "encounter.battleId", label: "遭遇バトル", type: "select", options: refs("battles") },
        { path: "encounter.condition", label: "遭遇条件", type: "condition", full: true },
      ]],
      ["強さ", [
        { path: "stats.hp", label: "HP", type: "number", min: 0 }, { path: "stats.attack", label: "攻撃力", type: "number", min: 0 },
        { path: "stats.defense", label: "防御力", type: "number", min: 0 }, { path: "stats.speed", label: "素早さ", type: "number", min: 0 },
      ]],
      ["巣穴状態値", [
        { path: "conditionStats.ze.initial", label: "ZE初期値", type: "number", min: 0 }, { path: "conditionStats.ze.max", label: "ZE最大値", type: "number", min: 1 },
        { path: "conditionStats.ze.baseState", label: "ZE通常状態" }, { path: "conditionStats.ze.maxState", label: "ZE最大時状態" },
        { path: "conditionStats.kai.initial", label: "KAI初期値", type: "number", min: 0 }, { path: "conditionStats.kai.max", label: "KAI最大値", type: "number", min: 1 },
        { path: "conditionStats.kai.baseState", label: "KAI通常状態" }, { path: "conditionStats.kai.maxState", label: "KAI最大時状態" },
        { path: "conditionStats.hara.initial", label: "HARA初期値", type: "number", min: 0 }, { path: "conditionStats.hara.max", label: "HARA最大値", type: "number", min: 1 },
        { path: "conditionStats.hara.baseState", label: "HARA通常状態" }, { path: "conditionStats.hara.maxState", label: "HARA最大時状態" },
      ]],
      ["特性・参照", [
        { path: "traits", label: "特性タグ", type: "tags", full: true, hint: "カンマ区切り。特殊キャラクターは special_trait を指定" },
        { path: "hasSpecialAbility", label: "特殊能力あり", type: "boolean" },
        { path: "abilityIds", label: "特殊能力", type: "multiselect", options: refs("abilities"), full: true },
        { path: "eventIds", label: "関連イベント", type: "multiselect", options: refs("events"), full: true },
      ]],
      ["進行", [
        { path: "progression.interactionThreshold", label: "Interaction閾値", type: "number", min: 1 },
        { path: "progression.growthThreshold", label: "Growth閾値", type: "number", min: 1 },
        { path: "progression.generatedUnitId", label: "生成ユニット", type: "select", options: refs("goblinUnits") },
        { path: "progression.generatedCount", label: "生成数", type: "number", min: 1 },
      ]],
      ["HARA最大後の生成", [
        { path: "haraGeneration.delayTurns", label: "生成までのターン", type: "number", min: 1 },
        { path: "haraGeneration.maxEventId", label: "HARA MAXイベント", type: "select", options: refs("events"), full: true, hint: "ターンResultでMAX表示後に再生し、完了時にHARAリセットとUnit Generationを実行" },
        { path: "haraGeneration.unitId", label: "生成ユニット", type: "select", options: refs("goblinUnits") },
        { path: "haraGeneration.count", label: "生成数", type: "number", min: 1 },
        { path: "haraGeneration.resetValue", label: "生成後HARA値", type: "number", min: 0 },
        { path: "haraGeneration.grantedAbilityIds", label: "付与する特殊能力", type: "multiselect", options: refs("abilities"), full: true },
      ]],
      ["Room行動A/B/C（キャラクター個別）", [{ path: "characterActions", label: "Room行動・イベント", type: "roomActions", full: true }]],
    ],
  },
  events: {
    label: "イベント・台詞", eyebrow: "EVENTS", defaults: { id: "event_new", displayName: "新しいイベント", type: "scenario", characterId: "", priority: 0, condition: {}, effects: { conditionDeltas: { ze: 0, kai: 0, hara: 0 } }, nodes: [{ id: "node_01", speaker: "システム", speakerImageId: "", text: "新しい台詞", eventCgId: "event_cg_01" }] },
    fields: [["イベント情報", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "type", label: "イベント種別", type: "select", full: true, options: [option("scenario", "シナリオ"), option("character_event", "Character Event"), option("external_event", "External Event"), option("battle", "バトル"), option("unit_generation", "Unit Generation"), option("system", "システム")] },
      { path: "characterId", label: "対象キャラクター", type: "select", options: refs("characters") },
      { path: "priority", label: "分岐優先度", type: "number", min: 0 },
      { path: "trigger", label: "発生条件", type: "condition", full: true },
      { path: "condition", label: "Character Event分岐条件", type: "condition", full: true },
      { path: "effects.conditionDeltas.ze", label: "完了時ZE増減", type: "number" },
      { path: "effects.conditionDeltas.kai", label: "完了時KAI増減", type: "number" },
      { path: "effects.conditionDeltas.hara", label: "完了時HARA増減", type: "number", full: true },
      { path: "nodes", label: "イベントノード", type: "eventNodes", full: true },
    ]]],
  },
  stages: {
    label: "マップ・ステージ", eyebrow: "MAP / STAGES", defaults: { id: "stage_new", displayName: "新しいステージ", mapImageId: "map_01", progressImageIds: [], position: { x: 640, y: 360 }, difficulty: 1, unlockCondition: { type: "flag", id: "tutorial_completed", value: true }, exploreReward: { food: 3 }, clearProgress: 2, advanceLocks: [], endingEventId: "", allHaraMaxEndingEventId: "" },
    fields: [
      ["ステージ情報", [
        { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
        { path: "mapImageId", label: "マップ画像", type: "select", options: assetRefs("map") }, { path: "difficulty", label: "難度", type: "number", min: 1 },
        { path: "progressImageIds", label: "進度別背景（順番）", type: "multiselect", options: assetRefs("map"), full: true },
        { path: "position.x", label: "マップX", type: "number", min: 0 }, { path: "position.y", label: "マップY", type: "number", min: 0 },
        { path: "clearProgress", label: "攻略必要進行度", type: "number", min: 1 },
        { path: "battleId", label: "一般兵バトル", type: "select", options: refs("battles") },
      ]],
      ["開放条件ビルダー", [{ path: "unlockCondition", label: "開放条件", type: "condition", full: true }]],
      ["進行ロック", [{ path: "advanceLocks", label: "進行ロック定義（fromProgress / condition / message）", type: "json", full: true, hint: "例: [{\"fromProgress\":1,\"condition\":{\"type\":\"character_captured\",\"id\":\"mage\"},\"message\":\"魔法使いに勝利する必要がある\"}]" }]],
      ["探索報酬", [
        { path: "exploreReward.food", label: "食料", type: "number", min: 0 },
        { path: "exploreReward.itemId", label: "アイテム", type: "select", options: refs("items") },
        { path: "exploreReward.eventId", label: "報酬イベント", type: "select", options: refs("events") },
        { path: "endingEventId", label: "通常エンディング", type: "select", options: refs("events"), full: true },
        { path: "allHaraMaxEndingEventId", label: "全員HARA MAXエンディング", type: "select", options: refs("events"), full: true },
      ]],
    ],
  },
  explorationEvents: {
    label: "探索イベント", eyebrow: "EXPLORATION EVENTS", defaults: { id: "explore_event_new", displayName: "新しい探索イベント", stageId: "stage_village", eventType: "npc_conversation", priority: 10, once: true, condition: { type: "flag", id: "tutorial_completed", value: true }, eventId: "event_info_apprentice", informationId: "" },
    fields: [["探索イベント設定", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "stageId", label: "発生ステージ", type: "select", options: refs("stages") },
      { path: "eventType", label: "種別", type: "select", options: [option("npc_conversation", "NPC会話・情報取得"), option("character_encounter", "キャラクターエンカウント")] },
      { path: "priority", label: "優先度", type: "number", min: 0 }, { path: "once", label: "一度だけ発生", type: "boolean" },
      { path: "condition", label: "発生条件", type: "condition", full: true },
      { path: "eventId", label: "表示イベント", type: "select", options: refs("events") },
      { path: "informationId", label: "取得する情報ID", hint: "NPC会話の場合に設定。取得情報条件から参照します。" },
      { path: "battleId", label: "遭遇バトル", type: "select", options: refs("battles") },
      { path: "recruitWithoutBattle", label: "戦闘なしで巣穴に加入", type: "boolean" },
      { path: "characterId", label: "遭遇キャラクター", type: "select", options: refs("characters"), full: true },
    ]]],
  },
  dispatchCharacters: {
    label: "部下探索マイルストーン", eyebrow: "DISPATCH MILESTONES", defaults: { id: "dispatch_milestone_new", displayName: "新しい派遣マイルストーン", dispatchCount: 1, characterId: "", flagId: "", eventId: "", reportText: "" },
    fields: [["回数確定イベント", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "dispatchCount", label: "発生する派遣回数", type: "number", min: 1 },
      { path: "condition", label: "加入の前提条件（回数達成後も条件待ち可能）", type: "condition", full: true },
      { path: "characterId", label: "獲得キャラクター（任意）", type: "select", options: refs("characters") },
      { path: "eventId", label: "報告イベント（任意）", type: "select", options: refs("events") },
      { path: "flagId", label: "解放フラグID（任意）" },
      { path: "reportText", label: "Result・巣穴表示用の報告文", type: "textarea", full: true },
    ]]],
  },
  items: {
    label: "アイテム", eyebrow: "ITEMS", defaults: { id: "item_new", displayName: "新しいアイテム", imageId: "event_cg_01", description: "説明", maxStack: 99, effect: { type: "resource_marker" } },
    fields: [["アイテム情報", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "imageId", label: "画像", type: "select", options: assetRefs() }, { path: "maxStack", label: "所持上限", type: "number", min: 1 },
      { path: "description", label: "説明", type: "textarea", full: true }, { path: "effect.type", label: "効果種別", full: true },
    ]]],
  },
  abilities: {
    label: "特殊能力", eyebrow: "ABILITIES", defaults: { id: "ability_new", displayName: "新しい特殊能力", imageId: "character_01", description: "説明", effect: { type: "stage_unlock", stageId: "stage_town" } },
    fields: [["能力情報", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "imageId", label: "画像", type: "select", options: assetRefs() }, { path: "description", label: "説明", type: "textarea", full: true },
      { path: "effect.type", label: "効果種別", type: "select", options: [option("stage_unlock", "ステージ開放")] },
      { path: "effect.stageId", label: "対象ステージ", type: "select", options: refs("stages") },
    ]]],
  },
  goblinUnits: {
    label: "ゴブリン・ユニット", eyebrow: "GOBLIN UNITS", defaults: { id: "goblin_new", displayName: "新しいゴブリン", unitType: "normal", imageId: "character_01", hpPerGoblin: 5, attackPerGoblin: 2, abilityIds: [] },
    fields: [
      ["ユニット情報", [
        { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
        { path: "unitType", label: "種別", type: "select", options: [option("normal", "通常"), option("special", "特殊")] }, { path: "imageId", label: "画像", type: "select", options: assetRefs() },
      ]],
      ["1体当たりの強さ", [
        { path: "hpPerGoblin", label: "1体当たりHP", type: "number", min: 1 },
        { path: "attackPerGoblin", label: "1体当たり攻撃力", type: "number", min: 1 },
        { path: "abilityIds", label: "特殊能力", type: "multiselect", options: refs("abilities"), full: true },
      ]],
    ],
  },
  battles: {
    label: "バトル", eyebrow: "BATTLES", defaults: { id: "battle_new", displayName: "新しいバトル", enemyCharacterId: "village_character", fixedLoss: false, recruitable: false, enemyHp: 30, enemyAttack: 4, playerDamageMultiplier: 1, fixedLossAfterEnemyAttacks: 2, foodReward: 4, cutinThreshold: .5, backgroundImageId: "village_outskirts", effectId: "battle_effect_basic_hit" },
    fields: [["バトル情報", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "enemyCharacterId", label: "敵キャラクター", type: "select", options: refs("characters") },
      { path: "fixedLoss", label: "固定敗北", type: "boolean" }, { path: "recruitable", label: "獲得対象", type: "boolean" },
      { path: "enemyHp", label: "敵HP", type: "number", min: 1 }, { path: "enemyAttack", label: "敵攻撃力", type: "number", min: 0 },
      { path: "recommendedGoblins", label: "推奨ゴブリン数（育成案内）", type: "number", min: 1 },
      { path: "playerDamageMultiplier", label: "主人公与ダメージ倍率", type: "number", min: 0, step: .1 },
      { path: "fixedLossAfterEnemyAttacks", label: "固定敗北までの被攻撃回数", type: "number", min: 1 },
      { path: "foodReward", label: "勝利食料", type: "number", min: 0 }, { path: "cutinThreshold", label: "カットイン閾値", type: "number", min: 0, step: .1 },
      { path: "backgroundImageId", label: "バトル背景", type: "select", options: assetRefs("map") },
      { path: "effectId", label: "エフェクトID", full: true },
    ]]],
  },
  rooms: {
    label: "Character Room", eyebrow: "ROOMS", defaults: { id: "room_new", displayName: "新しいCharacter Room", roomType: "holding_room", initialState: "empty" },
    fields: [["部屋情報", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "roomType", label: "部屋種別", type: "select", options: [option("holding_room", "Holding Room")] },
      { path: "initialState", label: "初期状態", type: "select", options: [option("empty", "空室"), option("locked", "ロック")] },
    ]]],
  },
  unitGenerationEvents: {
    label: "Unit Generation", eyebrow: "UNIT GENERATION", defaults: { id: "unit_generation_new", displayName: "新しい生成イベント", sourceCharacterId: "village_character", generationType: "special_unit_generation", unitId: "goblin_scout", count: 1, grantedAbilityIds: [] },
    fields: [["生成設定", [
      { path: "id", label: "内部ID" }, { path: "displayName", label: "表示名" },
      { path: "sourceCharacterId", label: "対象キャラクター", type: "select", options: refs("characters") },
      { path: "generationType", label: "生成種別", type: "select", options: [option("unit_generation", "通常"), option("special_unit_generation", "特殊")] },
      { path: "unitId", label: "生成ユニット", type: "select", options: refs("goblinUnits") }, { path: "count", label: "生成数", type: "number", min: 1 },
      { path: "grantedAbilityIds", label: "付与能力", type: "multiselect", options: refs("abilities"), full: true },
    ]]],
  },
};

const navItems = [
  ["dashboard", "ダッシュボード"], ["assets", "画像・アセット"], ["characters", "キャラクター"],
  ["events", "イベント・台詞"], ["explorationEvents", "探索イベント"], ["dispatchCharacters", "部下探索キャラクター"], ["stages", "マップ・ステージ"], ["items", "アイテム"],
  ["abilities", "特殊能力"], ["goblinUnits", "ゴブリン・ユニット"], ["battles", "バトル"],
  ["settings", "全体・バランス"], ["rooms", "Character Room"], ["unitGenerationEvents", "Unit Generation"],
];

function getPath(object, path) {
  return path.split(".").reduce((value, key) => value == null ? undefined : value[key], object);
}

function setPath(object, path, value) {
  const parts = path.split(".");
  let target = object;
  for (const key of parts.slice(0, -1)) {
    if (!target[key] || typeof target[key] !== "object") target[key] = {};
    target = target[key];
  }
  target[parts.at(-1)] = value;
}

function entities() {
  if (state.category === "settings") return state.data ? [state.data.settings] : [];
  return state.data?.[state.category] || [];
}

function selected() {
  return entities()[state.selectedIndex] || null;
}

function markDirty(message = "未保存の変更があります") {
  state.dirty = true;
  state.mutation += 1;
  state.validated = false;
  byId("dirtyBadge").textContent = "未保存";
  byId("dirtyBadge").className = "status-badge dirty";
  byId("saveMessage").textContent = message;
  studio.queueDraft();
}

function markClean(message = "保存済み") {
  state.dirty = false;
  byId("dirtyBadge").textContent = "保存済み";
  byId("dirtyBadge").className = "status-badge clean";
  byId("saveMessage").textContent = message;
}

function snapshot() {
  state.undo.push(deepClone(state.data));
  if (state.undo.length > 50) state.undo.shift();
  state.redo = [];
  updateHistoryButtons();
}

function restore(stackFrom, stackTo) {
  if (!stackFrom.length) return;
  stackTo.push(deepClone(state.data));
  state.data = stackFrom.pop();
  state.selectedIndex = Math.min(state.selectedIndex, Math.max(0, entities().length - 1));
  markDirty("履歴を復元しました");
  renderAll();
}

function updateHistoryButtons() {
  byId("undoButton").disabled = state.busy || !state.undo.length;
  byId("redoButton").disabled = state.busy || !state.redo.length;
  byId("saveButton").disabled = state.busy;
}

function uniqueId(base, values) {
  const used = new Set(values.map(item => item.id));
  if (!used.has(base)) return base;
  let index = 2;
  while (used.has(`${base}_${index}`)) index += 1;
  return `${base}_${index}`;
}

function renderNavigation() {
  byId("navigation").innerHTML = navItems.map(([key, label]) => {
    const count = key === "dashboard" ? "" : key === "settings" ? "1" : String(state.data?.[key]?.length || 0);
    return `${["dashboard", "stages", "items", "settings"].includes(key) ? `<p class="nav-group">${({dashboard:"制作", stages:"進行",items:"ゲームデータ",settings:"設定"})[key]}</p>` : ""}<button class="nav-item ${state.category === key ? "active" : ""}" data-category="${key}" type="button" ${state.category === key ? 'aria-current="page"' : ""}>${label}<span class="nav-count">${count}</span></button>`;
  }).join("") + `<hr><button class="nav-item" id="importButton" type="button">JSONをインポート</button><button class="nav-item" id="exportButton" type="button">JSONを書き出す</button>`;
  document.querySelectorAll("[data-category]").forEach(button => button.addEventListener("click", () => switchCategory(button.dataset.category)));
  byId("importButton").addEventListener("click", () => byId("importInput").click());
  byId("exportButton").addEventListener("click", exportJson);
}

function switchCategory(category) {
  state.category = category;
  state.selectedIndex = 0;
  byId("searchInput").value = "";
  studio.resetSelection();
  renderAll();
}

function renderList() {
  if (state.category === "dashboard") return;
  const definition = definitions[state.category];
  byId("sectionEyebrow").textContent = definition.eyebrow;
  byId("sectionTitle").textContent = definition.label;
  byId("addButton").disabled = Boolean(definition.singleton);
  const query = byId("searchInput").value.trim().toLowerCase();
  byId("entityList").innerHTML = entities().map((item, index) => ({ item, index })).filter(({ item }) => {
    const haystack = `${item.id || ""} ${item.displayName || ""} ${item.gameTitle || ""} ${(item.nodes || []).map(node => node.text || "").join(" ")} ${(item.eventScenes || []).map(scene => scene.displayName || "").join(" ")}`.toLowerCase();
    return haystack.includes(query);
  }).map(({ item, index }) => { const imageId = state.category === "assets" ? item.id : item.presentation?.standingImageId || item.imageId || item.mapImageId || item.nodes?.[0]?.eventCgId; return `<button type="button" role="option" aria-selected="${index === state.selectedIndex}" class="entity-row ${index === state.selectedIndex ? "active" : ""}" data-index="${index}">${imageId ? `<img class="entity-thumb" loading="lazy" src="${assetUrl(imageId)}" alt="">` : `<span class="entity-initial">${escapeHtml((item.displayName || "設").slice(0,1))}</span>`}<span><strong>${escapeHtml(item.displayName || item.gameTitle || "全体設定")}</strong><small>${escapeHtml(item.id || "settings")}</small></span></button>`; }).join("") || `<div class="empty-state">該当データがありません。<br>検索条件を変えてください。</div>`;
  document.querySelectorAll(".entity-row").forEach(button => button.addEventListener("click", () => {
    state.selectedIndex = Number(button.dataset.index);
    studio.resetSelection();
    renderList(); renderEditor(); renderPreview();
  }));
}

function renderField(field, item) {
  const value = getPath(item, field.path);
  const full = field.full ? " full" : "";
  const hint = field.hint ? `<p class="hint">${escapeHtml(field.hint)}</p>` : "";
  let control = "";
  if (field.type === "textarea") {
    control = `<textarea data-path="${field.path}" data-kind="string">${escapeHtml(value ?? "")}</textarea>`;
  } else if (field.type === "json") {
    control = `<textarea data-path="${field.path}" data-kind="json">${escapeHtml(JSON.stringify(value ?? [], null, 2))}</textarea>`;
  } else if (field.type === "select") {
    const options = typeof field.options === "function" ? field.options() : field.options || [];
    control = `<select data-path="${field.path}" data-kind="string"><option value="">未選択</option>${options.map(item => `<option value="${escapeHtml(item.value)}" ${item.value === value ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select>`;
  } else if (field.type === "multiselect") {
    const values = Array.isArray(value) ? value : [];
    const options = typeof field.options === "function" ? field.options() : field.options || [];
    control = `<select multiple size="${Math.min(6, Math.max(3, options.length))}" data-path="${field.path}" data-kind="multiselect">${options.map(item => `<option value="${escapeHtml(item.value)}" ${values.includes(item.value) ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select>`;
  } else if (field.type === "boolean") {
    control = `<label class="check-field"><input type="checkbox" data-path="${field.path}" data-kind="boolean" ${value ? "checked" : ""}><span>有効</span></label>`;
  } else if (field.type === "tags") {
    control = `<input data-path="${field.path}" data-kind="tags" value="${escapeHtml((value || []).join(", "))}">`;
  } else if (field.type === "eventNodes") {
    return `<div class="field full"><label><span>${field.label}</span></label>${renderEventNodes(value || [])}<button type="button" class="secondary" id="addEventNode">ノードを追加</button></div>`;
  } else if (field.type === "characterScenes") {
    return `<div class="field full"><label><span>${field.label}</span></label>${renderCharacterScenes(value || [])}<button type="button" class="secondary" id="addCharacterScene">イベントを追加</button></div>`;
  } else if (field.type === "roomActions") {
    return `<div class="field full"><label><span>${field.label}</span></label><p class="hint">各キャラクター専用の行動A/B/Cです。分岐ごとの画像・台詞・状態値をここで直接編集できます。</p>${renderRoomActions(item)}</div>`;
  } else if (field.type === "condition") {
    return `<div class="field full"><label><span>${field.label}</span></label>${renderCondition(value || {}, field.path)}</div>`;
  } else {
    const type = field.type === "number" ? "number" : "text";
    const kind = field.type === "number" ? "number" : "string";
    control = `<input type="${type}" data-path="${field.path}" data-kind="${kind}" value="${escapeHtml(value ?? "")}" ${field.min != null ? `min="${field.min}"` : ""} ${field.step != null ? `step="${field.step}"` : ""}>`;
  }
  return `<div class="field${full}"><label><span>${field.label}</span><small>${field.path}</small></label>${control}${hint}</div>`;
}

function roomActionScene(character, action, variant) {
  return (character.eventScenes || []).find(scene => scene.eventId === action?.[variant]?.eventId);
}

function renderRoomActions(character) {
  if (character.characterType !== "recruitable_character") return `<div class="empty-state">Room対象キャラクターだけが行動A/B/Cを持ちます。</div>`;
  return (character.characterActions || []).map((action, actionIndex) => `<article class="repeat-card room-action-card" data-room-action-index="${actionIndex}">
    <div class="repeat-head"><strong>行動${["A", "B", "C"][actionIndex]}</strong><input class="room-action-name" data-room-action-name value="${escapeHtml(action.displayName || "")}" aria-label="行動${["A", "B", "C"][actionIndex]}名"></div>
    <div class="room-variant-tabs">${roomVariants.map(([variant, label]) => {
      const variantData = action[variant] || {}; const scene = roomActionScene(character, action, variant) || {}; const line = scene.lines?.[0] || {};
      return `<section class="room-variant" data-room-variant="${variant}"><h4>${label}</h4>
        <div class="field-grid">
          <div class="field full"><label>イベント画像</label><select data-room-scene="eventImageId"><option value="">未選択</option>${assetRefs("event_cg")().map(item => `<option value="${item.value}" ${item.value === scene.eventImageId ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select></div>
          <div class="field"><label>話者</label><input data-room-line="speaker" value="${escapeHtml(line.speaker || character.displayName)}"></div>
          <div class="field"><label>話者画像（台詞枠左）</label><select data-room-line="speakerImageId"><option value="">自動</option>${assetRefs("character")().map(item => `<option value="${item.value}" ${item.value === line.speakerImageId ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select></div>
          <div class="field full"><label>台詞</label><textarea data-room-line="text">${escapeHtml(line.text || "")}</textarea></div>
          ${["ze", "kai", "hara"].map(stat => `<div class="field"><label>${stat.toUpperCase()}増減</label><input type="number" data-room-delta="${stat}" value="${escapeHtml(variantData.conditionDeltas?.[stat] ?? 0)}"></div>`).join("")}
          <div class="field full"><small class="readonly-id">自動イベントID: ${escapeHtml(variantData.eventId || "")}</small></div>
        </div></section>`;
    }).join("")}</div>
  </article>`).join("");
}

function renderCharacterScenes(scenes) {
  return scenes.map((scene, sceneIndex) => `<article class="repeat-card scene-card" data-scene-index="${sceneIndex}">
    <div class="repeat-head"><strong>${escapeHtml(scene.displayName || `Event ${sceneIndex + 1}`)}</strong><button type="button" class="danger" data-scene-action="delete">イベント削除</button></div>
    <div class="field-grid">
      <div class="field"><label>管理ID</label><input data-scene-path="id" value="${escapeHtml(scene.id || "")}"></div>
      <div class="field"><label>連携イベントID</label><input data-scene-path="eventId" value="${escapeHtml(scene.eventId || "")}"></div>
      <div class="field"><label>表示名</label><input data-scene-path="displayName" value="${escapeHtml(scene.displayName || "")}"></div>
      <div class="field"><label>イベント画像</label><select data-scene-path="eventImageId"><option value="">未選択</option>${assetRefs("event_cg")().map(item => `<option value="${item.value}" ${item.value === scene.eventImageId ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select></div>
    </div>
    <div class="scene-lines">${(scene.lines || []).map((line, lineIndex) => `<div class="scene-line" data-line-index="${lineIndex}"><div class="scene-line-grid"><input data-line-path="speaker" value="${escapeHtml(line.speaker || "")}" placeholder="話者"><select data-line-path="speakerImageId"><option value="">話者画像：自動</option>${assetRefs("character")().map(item => `<option value="${item.value}" ${item.value === line.speakerImageId ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select><textarea data-line-path="text" placeholder="台詞">${escapeHtml(line.text || "")}</textarea><button type="button" class="danger" data-line-action="delete">削除</button></div></div>`).join("")}</div>
    <button type="button" class="quiet" data-scene-action="add-line">＋ 台詞を追加</button>
  </article>`).join("");
}

function renderEventNodes(nodes) {
  return nodes.map((node, index) => `<article class="repeat-card" data-node-index="${index}">
    <div class="repeat-head"><strong>Node ${index + 1}</strong><div class="repeat-actions"><button type="button" data-node-action="up">↑</button><button type="button" data-node-action="down">↓</button><button type="button" class="danger" data-node-action="delete">削除</button></div></div>
    <div class="field-grid">
      <div class="field"><label>ノードID</label><input data-node-path="id" value="${escapeHtml(node.id || "")}"></div>
      <div class="field"><label>話者</label><input data-node-path="speaker" value="${escapeHtml(node.speaker || "")}"></div>
      <div class="field full"><label>話者画像（台詞枠左）</label><select data-node-path="speakerImageId"><option value="">自動</option>${assetRefs("character")().map(item => `<option value="${item.value}" ${item.value === node.speakerImageId ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select></div>
      <div class="field full"><label>Event CG</label><select data-node-path="eventCgId">${assetRefs("event_cg")().map(item => `<option value="${item.value}" ${item.value === node.eventCgId ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select></div>
      <div class="field full"><label>台詞・本文</label><textarea data-node-path="text">${escapeHtml(node.text || "")}</textarea></div>
      <div class="field full"><label>次ノードID（任意）</label><input data-node-path="nextNodeId" value="${escapeHtml(node.nextNodeId || "")}"></div>
    </div>
  </article>`).join("");
}

function renderCondition(condition, conditionPath) {
  return studio.renderConditionTree(condition, conditionPath);
}

function renderLeafCondition(condition, conditionPath) {
  const type = condition.type || "flag";
  const types = [option("flag", "フラグ"), option("information", "取得情報"), option("item", "アイテム所持"), option("ability", "特殊能力所持"), option("stage_cleared", "ステージ攻略"), option("stage_progress", "ステージ進度"), option("character_captured", "キャラクター加入"), option("character_state", "キャラクター状態"), option("character_value", "キャラクター状態値"), option("dispatch_count", "部下探索回数"), option("turn", "ターン"), option("goblin_count", "ゴブリン数"), option("food", "食料")];
  let refOptions = [];
  if (type === "item") refOptions = refs("items")();
  if (type === "ability") refOptions = refs("abilities")();
  if (type === "stage_cleared" || type === "stage_progress") refOptions = refs("stages")();
  if (type === "character_state" || type === "character_value" || type === "character_captured") refOptions = refs("characters")();
  const idControl = refOptions.length
    ? `<select data-condition="id">${refOptions.map(item => `<option value="${item.value}" ${item.value === condition.id ? "selected" : ""}>${escapeHtml(item.label)}</option>`).join("")}</select>`
    : `<input data-condition="id" value="${escapeHtml(condition.id || "")}" placeholder="条件ID">`;
  return `<div class="repeat-card" data-condition-root="${conditionPath}"><div class="field-grid">
    <div class="field"><label>条件種別</label><select data-condition="type">${types.map(item => `<option value="${item.value}" ${item.value === type ? "selected" : ""}>${item.label}</option>`).join("")}</select></div>
    <div class="field"><label>参照ID</label>${idControl}</div>
    ${(type === "character_state" || type === "character_value") ? `<div class="field"><label>状態値</label><select data-condition="stat">${["ze","kai","hara"].map(key => `<option value="${key}" ${condition.stat === key ? "selected" : ""}>${key.toUpperCase()}</option>`).join("")}</select></div>` : ""}
    ${type === "character_value" ? `<div class="field"><label>比較</label><select data-condition="operator">${[["gte","以上"],["gt","より大きい"],["eq","等しい"],["lte","以下"],["lt","未満"]].map(([value,label]) => `<option value="${value}" ${condition.operator === value ? "selected" : ""}>${label}</option>`).join("")}</select></div>` : ""}
    <div class="field full"><label>比較値</label><input data-condition="value" value="${escapeHtml(condition.value ?? "")}" placeholder="true / 数値 / 状態"></div>
  </div></div>`;
}

function renderEditor() {
  if (state.category === "dashboard") return;
  const item = selected();
  const definition = definitions[state.category];
  byId("duplicateButton").disabled = !item || definition.singleton;
  byId("deleteButton").disabled = !item || definition.singleton;
  if (!item) {
    byId("editorTitle").textContent = "項目を選択";
    byId("editorForm").innerHTML = `<div class="empty-state">左の一覧から編集対象を選択してください。</div>`;
    return;
  }
  byId("editorTitle").textContent = item.displayName || item.gameTitle || definition.label;
  if (state.category === "characters") { studio.renderCharacterEditor(item); return; }
  if (state.category === "events" && studio.renderOwnedEventRedirect(item)) return;
  byId("assetUploadPanel").classList.toggle("hidden", state.category !== "assets");
  byId("editorForm").innerHTML = definition.fields.map(([title, fields]) => `<section class="form-section"><h3>${title}</h3><div class="field-grid">${fields.map(field => renderField(field, item)).join("")}</div></section>`).join("");
  bindFormEvents();
  studio.decorateFields();
}

function bindFormEvents() {
  document.querySelectorAll("#editorForm [data-path]").forEach(control => control.addEventListener("change", () => {
    snapshot();
    let value;
    if (control.dataset.kind === "number") value = Number(control.value);
    else if (control.dataset.kind === "boolean") value = control.checked;
    else if (control.dataset.kind === "tags") value = control.value.split(",").map(value => value.trim()).filter(Boolean);
    else if (control.dataset.kind === "multiselect") value = [...control.selectedOptions].map(option => option.value);
    else if (control.dataset.kind === "json") {
      try { value = JSON.parse(control.value); }
      catch (error) { alert(`JSON形式が不正です: ${error.message}`); return; }
    }
    else value = control.value;
    setPath(selected(), control.dataset.path, value);
    markDirty(); renderList(); renderPreview();
  }));
  document.querySelectorAll("[data-node-path]").forEach(control => control.addEventListener("change", () => {
    snapshot();
    const card = control.closest("[data-node-index]");
    selected().nodes[Number(card.dataset.nodeIndex)][control.dataset.nodePath] = control.value;
    markDirty(); renderPreview();
  }));
  document.querySelectorAll("[data-node-action]").forEach(button => button.addEventListener("click", () => {
    const index = Number(button.closest("[data-node-index]").dataset.nodeIndex);
    snapshot();
    if (button.dataset.nodeAction === "delete") selected().nodes.splice(index, 1);
    if (button.dataset.nodeAction === "up" && index > 0) [selected().nodes[index - 1], selected().nodes[index]] = [selected().nodes[index], selected().nodes[index - 1]];
    if (button.dataset.nodeAction === "down" && index < selected().nodes.length - 1) [selected().nodes[index + 1], selected().nodes[index]] = [selected().nodes[index], selected().nodes[index + 1]];
    markDirty(); renderEditor(); renderPreview();
  }));
  byId("addEventNode")?.addEventListener("click", () => {
    snapshot();
    const nodeId = uniqueId("node_01", selected().nodes);
    selected().nodes.push({ id: nodeId, speaker: "システム", speakerImageId: "", text: "新しい台詞", eventCgId: "event_cg_01" });
    markDirty(); renderEditor(); renderPreview();
  });
  document.querySelectorAll("[data-scene-path]").forEach(control => control.addEventListener("change", () => {
    snapshot(); const index = Number(control.closest("[data-scene-index]").dataset.sceneIndex);
    selected().eventScenes[index][control.dataset.scenePath] = control.value;
    markDirty(); renderPreview();
  }));
  document.querySelectorAll("[data-line-path]").forEach(control => control.addEventListener("change", () => {
    snapshot(); const sceneCard = control.closest("[data-scene-index]"); const line = control.closest("[data-line-index]");
    selected().eventScenes[Number(sceneCard.dataset.sceneIndex)].lines[Number(line.dataset.lineIndex)][control.dataset.linePath] = control.value;
    markDirty(); renderPreview();
  }));
  document.querySelectorAll("[data-scene-action]").forEach(button => button.addEventListener("click", () => {
    const sceneIndex = Number(button.closest("[data-scene-index]").dataset.sceneIndex); snapshot();
    if (button.dataset.sceneAction === "delete") selected().eventScenes.splice(sceneIndex, 1);
    if (button.dataset.sceneAction === "add-line") (selected().eventScenes[sceneIndex].lines ||= []).push({ speaker: selected().displayName, speakerImageId: selected().presentation?.standingImageId || selected().imageId || "", text: "新しい台詞" });
    markDirty(); renderEditor(); renderPreview();
  }));
  document.querySelectorAll("[data-line-action]").forEach(button => button.addEventListener("click", () => {
    const sceneCard = button.closest("[data-scene-index]"); const line = button.closest("[data-line-index]"); snapshot();
    selected().eventScenes[Number(sceneCard.dataset.sceneIndex)].lines.splice(Number(line.dataset.lineIndex), 1);
    markDirty(); renderEditor(); renderPreview();
  }));
  byId("addCharacterScene")?.addEventListener("click", () => {
    snapshot(); const index = selected().eventScenes.length + 1;
    selected().eventScenes.push({ id: `scene_${selected().id}_${index}`, eventId: `event_${selected().id}_${index}`, displayName: `${selected().displayName}イベント${index}`, eventImageId: "event_cg_01", lines: [{ speaker: selected().displayName, speakerImageId: selected().presentation?.standingImageId || selected().imageId || "", text: "新しい台詞" }] });
    markDirty(); renderEditor(); renderPreview();
  });
  document.querySelectorAll("[data-room-action-name]").forEach(control => control.addEventListener("change", () => {
    snapshot(); const actionIndex = Number(control.closest("[data-room-action-index]").dataset.roomActionIndex);
    selected().characterActions[actionIndex].displayName = control.value; markDirty(); renderEditor(); renderPreview();
  }));
  document.querySelectorAll("[data-room-scene], [data-room-line], [data-room-delta]").forEach(control => control.addEventListener("change", () => {
    snapshot(); const actionCard = control.closest("[data-room-action-index]"); const variantPanel = control.closest("[data-room-variant]");
    const action = selected().characterActions[Number(actionCard.dataset.roomActionIndex)]; const variant = variantPanel.dataset.roomVariant;
    const scene = roomActionScene(selected(), action, variant);
    if (control.dataset.roomDelta) action[variant].conditionDeltas[control.dataset.roomDelta] = Number(control.value);
    if (control.dataset.roomScene && scene) scene[control.dataset.roomScene] = control.value;
    if (control.dataset.roomLine && scene) {
      scene.lines ||= [{ speaker: selected().displayName, speakerImageId: selected().presentation?.standingImageId || selected().imageId || "", text: "" }];
      scene.lines[0][control.dataset.roomLine] = control.value;
    }
    markDirty(); renderPreview();
  }));
  document.querySelectorAll("[data-condition]").forEach(control => control.addEventListener("change", () => {
    snapshot();
    const conditionPath = control.closest("[data-condition-root]").dataset.conditionRoot;
    if (!getPath(selected(), conditionPath)) setPath(selected(), conditionPath, {});
    const condition = getPath(selected(), conditionPath);
    const key = control.dataset.condition;
    let value = control.value;
    if (key === "value") {
      if (value === "true") value = true;
      else if (value === "false") value = false;
      else if (value !== "" && Number.isFinite(Number(value))) value = Number(value);
    }
    condition[key] = value;
    if (key === "type") condition.id = "";
    markDirty(); renderEditor(); renderPreview();
  }));
}

function assetById(id) { return state.data?.assets?.find(asset => asset.id === id); }
function assetUrl(id) { const asset = assetById(id); return asset ? `/asset/${asset.path.split("/").map(encodeURIComponent).join("/")}` : ""; }

function characterEventViewerEntries(character) {
  const entries = [];
  const roomEventIds = new Set();
  (character.characterActions || []).forEach((action, actionIndex) => roomVariants.forEach(([variant, variantLabel]) => {
    const eventId = action?.[variant]?.eventId || ""; const scene = roomActionScene(character, action, variant);
    if (eventId) roomEventIds.add(eventId);
    if (scene) entries.push({ scene, eventId, label: `行動${["A", "B", "C"][actionIndex]} / ${variantLabel}`, actionIndex, variant });
  }));
  (character.eventScenes || []).forEach((scene, sceneIndex) => {
    if (!roomEventIds.has(scene.eventId)) entries.push({ scene, eventId: scene.eventId, label: scene.displayName || `イベント ${sceneIndex + 1}`, sceneIndex });
  });
  return entries;
}

function renderCharacterEventViewer(character) {
  const entries = characterEventViewerEntries(character);
  if (!entries.length) return `<div class="empty-state">画像を確認できるキャラクターイベントがありません。</div>`;
  return `<section class="event-viewer"><div class="event-viewer-head"><h3>イベント画像ビューワー</h3><p>画像をクリックすると拡大表示します。各枠へ画像をドロップすると、アップロード後このイベントへ自動設定します。</p></div><div class="event-image-grid">${entries.map((entry, index) => {
    const scene = entry.scene; const imageId = scene.eventImageId || ""; const firstLine = scene.lines?.[0]?.text || "台詞未設定";
    return `<article class="event-image-tile" data-event-viewer-index="${index}">
      <div class="event-image-drop" data-event-image-drop="${index}" tabindex="0" role="button" aria-label="${escapeHtml(entry.label)}の画像を追加">
        ${imageId ? `<img src="${assetUrl(imageId)}" alt="${escapeHtml(entry.label)}のイベント画像">` : `<span class="event-image-empty">画像未設定</span>`}
        <span class="drop-guide">画像をドロップして差し替え</span>
      </div>
      <div class="event-image-meta"><strong>${escapeHtml(entry.label)}</strong><small>${escapeHtml(entry.eventId || scene.id || "")}</small><p>${escapeHtml(firstLine)}</p><div class="event-viewer-actions"><button type="button" data-event-viewer-expand="${index}" ${imageId ? "" : "disabled"}>拡大表示</button><button type="button" data-event-viewer-select="${index}">ファイル選択</button></div></div>
    </article>`;
  }).join("")}</div></section>`;
}

function renderPreview() {
  const item = selected();
  const panel = byId("previewPanel");
  if (!item) { panel.innerHTML = `<div class="empty-state">プレビュー対象がありません。</div>`; return; }
  if (state.category === "characters" || state.category === "events") { studio.renderStoryPreview(item); return; }
  if (state.category === "assets") {
    panel.innerHTML = `<div class="preview-card"><img src="${assetUrl(item.id)}" alt="${escapeHtml(item.alt || item.displayName)}"><div class="preview-copy"><h3>${escapeHtml(item.displayName)}</h3><p>${escapeHtml(item.path)}</p></div></div>`;
  } else if (state.category === "characters") {
    const p = item.presentation || {};
    panel.innerHTML = `<div class="preview-card"><div><small>立ち絵</small><img src="${assetUrl(p.standingImageId)}" alt="${escapeHtml(item.displayName)}の立ち絵"></div><div class="preview-copy"><h3>${escapeHtml(item.displayName)}</h3><p>Lv.${item.level} / ${escapeHtml(item.characterType)}<br>イベント ${item.eventScenes?.length || 0}件 / 遭遇 ${item.encounter?.enabled ? "有効" : "なし"}</p><div class="metric-grid">${["hp", "attack", "defense", "speed"].map(key => `<div class="metric"><small>${key.toUpperCase()}</small><strong>${item.stats?.[key] ?? 0}</strong></div>`).join("")}</div></div></div>${renderCharacterEventViewer(item)}`;
    bindCharacterEventViewer();
  } else if (state.category === "events") {
    const node = item.nodes?.[0] || {};
    panel.innerHTML = `<div class="preview-card"><img src="${assetUrl(node.eventCgId)}" alt=""><div class="preview-copy">${node.speakerImageId ? `<img src="${assetUrl(node.speakerImageId)}" alt="話者画像" style="width:96px;height:96px;object-fit:contain;float:left;margin:0 12px 8px 0">` : ""}<h3>${escapeHtml(node.speaker || "システム")}</h3><p>${escapeHtml(node.text || "台詞がありません")}</p><small>${item.nodes?.length || 0} nodes</small></div></div>`;
  } else if (state.category === "stages") {
    panel.innerHTML = `<div class="map-preview" style="background-image:url('${assetUrl(item.mapImageId)}')"><span class="map-marker" style="left:${(item.position?.x || 0) / 1280 * 100}%;top:${(item.position?.y || 0) / 720 * 100}%" title="${escapeHtml(item.displayName)}"></span></div><div class="preview-copy"><h3>${escapeHtml(item.displayName)}</h3><p>難度 ${item.difficulty} / 座標 ${item.position?.x}, ${item.position?.y}</p></div>`;
  } else if (state.category === "goblinUnits" || state.category === "settings" || state.category === "battles") {
    const unit = state.category === "goblinUnits" ? item : state.data.goblinUnits?.[0];
    const count = Number(state.data.settings?.initialGoblins || 0);
    const hpPer = Number(unit?.hpPerGoblin || 0);
    const attackPer = Number(unit?.attackPerGoblin || 0);
    const maxHp = count * hpPer;
    panel.innerHTML = `<div class="preview-card"><div class="preview-copy"><p class="eyebrow">勢力連動計算</p><h3>${escapeHtml(unit?.displayName || "通常ゴブリン")}</h3><div class="metric-grid"><div class="metric"><small>参加数</small><strong>${count}</strong></div><div class="metric"><small>最大HP</small><strong>${maxHp}</strong></div><div class="metric"><small>満タン時攻撃</small><strong>${count * attackPer}</strong></div><div class="metric"><small>HP 21時攻撃</small><strong>${hpPer > 0 ? Math.min(count, Math.ceil(21 / hpPer)) * attackPer : "ERR"}</strong></div></div><p>最大HP = 数 × ${hpPer}<br>攻撃力 = 有効数 × ${attackPer}</p></div></div>`;
  } else {
    const imageId = item.imageId || item.mapImageId;
    panel.innerHTML = `<div class="preview-card">${imageId ? `<img src="${assetUrl(imageId)}" alt="">` : ""}<div class="preview-copy"><h3>${escapeHtml(item.displayName || item.gameTitle || "設定")}</h3><p>${escapeHtml(item.description || item.id || "")}</p></div></div>`;
  }
}

function bindCharacterEventViewer() {
  const character = selected(); if (!character || state.category !== "characters") return;
  const entries = characterEventViewerEntries(character);
  document.querySelectorAll("[data-event-viewer-expand]").forEach(button => button.addEventListener("click", () => {
    const entry = entries[Number(button.dataset.eventViewerExpand)]; const imageId = entry?.scene?.eventImageId;
    if (!imageId) return;
    byId("eventImageDialogImage").src = assetUrl(imageId);
    byId("eventImageDialogCaption").textContent = `${entry.label} / ${imageId}`;
    byId("eventImageDialog").showModal();
  }));
  document.querySelectorAll("[data-event-viewer-select]").forEach(button => button.addEventListener("click", async () => {
    eventViewerUploadEntry = entries[Number(button.dataset.eventViewerSelect)];
    byId("eventViewerFileInput").click();
  }));
  document.querySelectorAll("[data-event-image-drop]").forEach(zone => {
    for (const eventName of ["dragenter", "dragover"]) zone.addEventListener(eventName, event => { event.preventDefault(); zone.classList.add("dragover"); });
    for (const eventName of ["dragleave", "drop"]) zone.addEventListener(eventName, event => { event.preventDefault(); zone.classList.remove("dragover"); });
    zone.addEventListener("drop", event => { const file = [...event.dataTransfer.files].find(item => item.type.startsWith("image/")); if (file) uploadViewerImage(file, entries[Number(zone.dataset.eventImageDrop)]); });
    zone.addEventListener("keydown", event => { if (event.key === "Enter" || event.key === " ") document.querySelector(`[data-event-viewer-select='${zone.dataset.eventImageDrop}']`)?.click(); });
    zone.querySelector("img")?.addEventListener("click", () => document.querySelector(`[data-event-viewer-expand='${zone.dataset.eventImageDrop}']`)?.click());
  });
}

async function uploadViewerImage(file, entry) {
  if (!entry?.scene || !file?.type?.startsWith("image/")) return;
  snapshot(); byId("saveMessage").textContent = `${entry.label}の画像を追加中…`;
  try {
    const response = await fetch("/api/assets/upload", { method: "POST", headers: {
      "Content-Type": file.type || "application/octet-stream", "X-Filename": encodeURIComponent(file.name),
      "X-Display-Name": encodeURIComponent(file.name.replace(/\.[^.]+$/, "")), "X-Asset-Type": "event_cg",
    }, body: file });
    const result = await response.json();
    if (!response.ok || !result.ok) throw new Error(result.error || "画像を追加できません");
    state.data.assets.push(result.asset); entry.scene.eventImageId = result.asset.id;
    markDirty(`${entry.label}へ画像「${result.asset.displayName}」を設定しました`); renderEditor(); renderPreview(); validateData();
  } catch (error) {
    state.errors.unshift({ path: "$.assets", message: `${file.name}: ${error}`, id: "" }); renderValidation();
    byId("saveMessage").textContent = "イベント画像を追加できませんでした";
  }
}

function renderValidation() {
  const panel = byId("validationPanel");
  if (!state.errors.length) {
    panel.innerHTML = state.validated ? `<div class="validation-ok"><strong>検証エラーなし</strong><br>保存可能な状態です。</div>` : `<div class="validation-pending">${state.validating ? "検証しています…" : "変更後の検証はまだ実行していません。保存時に全データを確認します。"}</div>`;
    return;
  }
  panel.innerHTML = `<p class="eyebrow">${state.errors.length} ERRORS</p>` + state.errors.map(item => `<button type="button" class="validation-error"><strong>${escapeHtml(item.path)}</strong><span>${escapeHtml(item.message)}</span></button>`).join("");
  panel.querySelectorAll(".validation-error").forEach((button, index) => button.addEventListener("click", () => studio.openError(state.errors[index])));
}

function renderDashboard() {
  studio.renderDashboard(); return;
  const dashboard = byId("dashboard");
  const unit = state.data.goblinUnits?.[0] || {};
  const count = state.data.settings?.initialGoblins || 0;
  dashboard.innerHTML = `<p class="eyebrow">CONTENT OVERVIEW</p><h2>初回MVPデータ</h2><p style="color:var(--muted);margin-top:8px">主要データをフォームから編集し、検証済みJSONをGodotへ反映します。</p>
    <div class="dashboard-grid">${[
      ["キャラクター", state.data.characters.length], ["イベント", state.data.events.length], ["ステージ", state.data.stages.length], ["アイテム", state.data.items.length],
      ["特殊能力", state.data.abilities.length], ["ゴブリン種", state.data.goblinUnits.length], ["バトル", state.data.battles.length], ["検証エラー", state.errors.length],
    ].map(([label, value]) => `<div class="dashboard-card"><span>${label}</span><strong>${value}</strong></div>`).join("")}</div>
    <div class="dashboard-grid"><div class="dashboard-card"><span>初期ゴブリン数</span><strong>${count}</strong></div><div class="dashboard-card"><span>主人公側最大HP</span><strong>${count * (unit.hpPerGoblin || 0)}</strong></div><div class="dashboard-card"><span>主人公側攻撃力</span><strong>${count * (unit.attackPerGoblin || 0)}</strong></div><div class="dashboard-card"><span>Content Version</span><strong style="font-size:18px">${escapeHtml(state.data.meta.contentVersion)}</strong></div></div>
    <div class="dashboard-actions"><button id="dashboardValidate" class="secondary">全体を検証</button><button id="dashboardSave" class="primary">検証して保存</button><button id="dashboardExport">JSONを書き出す</button></div>`;
  byId("dashboardValidate").addEventListener("click", validateData);
  byId("dashboardSave").addEventListener("click", saveData);
  byId("dashboardExport").addEventListener("click", exportJson);
}

function renderAll() {
  const dashboardMode = state.category === "dashboard";
  byId("dashboard").classList.toggle("hidden", !dashboardMode);
  byId("editorWorkspace").classList.toggle("hidden", dashboardMode);
  byId("assetUploadPanel").classList.toggle("hidden", state.category !== "assets");
  byId("editorWorkspace").classList.toggle("story-workspace", ["characters", "events"].includes(state.category));
  renderNavigation();
  if (dashboardMode) renderDashboard(); else { renderList(); renderEditor(); renderPreview(); }
  renderValidation();
  updateHistoryButtons();
  byId("contentVersion").textContent = `Content ${state.data?.meta?.contentVersion || "—"}`;
}

async function uploadAssetFiles(files) {
  const images = [...files].filter(file => file.type.startsWith("image/"));
  if (!images.length) return;
  snapshot();
  const status = byId("uploadStatus");
  let added = 0;
  for (const [index, file] of images.entries()) {
    status.textContent = `${index + 1}/${images.length} ${file.name} を追加中…`;
    try {
      const response = await fetch("/api/assets/upload", {
        method: "POST",
        headers: {
          "Content-Type": file.type || "application/octet-stream",
          "X-Filename": encodeURIComponent(file.name),
          "X-Display-Name": encodeURIComponent(file.name.replace(/\.[^.]+$/, "")),
          "X-Asset-Type": byId("uploadAssetType").value,
        },
        body: file,
      });
      const result = await response.json();
      if (!response.ok || !result.ok) throw new Error(result.error || "画像を追加できません");
      state.data.assets.push(result.asset); added += 1;
      state.selectedIndex = state.data.assets.length - 1;
    } catch (error) {
      state.errors.unshift({ path: "$.assets", message: `${file.name}: ${error}`, id: "" });
    }
  }
  if (added) markDirty(`${added}件の画像を追加しました。保存するとConfigへ反映されます`);
  status.textContent = added === images.length ? `${added}件追加しました` : `${added}/${images.length}件追加しました（エラーあり）`;
  renderAll(); validateData();
}

function addEntity() {
  const definition = definitions[state.category];
  if (!definition || definition.singleton) return;
  snapshot();
  const values = entities();
  const item = deepClone(definition.defaults);
  item.id = uniqueId(item.id, values);
  values.push(item);
  state.selectedIndex = values.length - 1;
  markDirty(`${definition.label}を追加しました`);
  renderAll();
}

function duplicateEntity() {
  const item = selected();
  if (!item) return;
  snapshot();
  const copy = deepClone(item);
  copy.id = uniqueId(`${item.id}_copy`, entities());
  copy.displayName = `${item.displayName} コピー`;
  entities().splice(state.selectedIndex + 1, 0, copy);
  state.selectedIndex += 1;
  markDirty("データを複製しました");
  renderAll();
}

function findReferences(targetId) {
  const refs = [];
  const visit = (value, path) => {
    if (Array.isArray(value)) value.forEach((child, index) => visit(child, `${path}[${index}]`));
    else if (value && typeof value === "object") Object.entries(value).forEach(([key, child]) => visit(child, `${path}.${key}`));
    else if (value === targetId && !path.startsWith(`$.${state.category}[${state.selectedIndex}].id`)) refs.push(path);
  };
  visit(state.data, "$");
  return refs;
}

function deleteEntity() {
  const item = selected();
  if (!item) return;
  const references = findReferences(item.id);
  if (references.length) {
    state.errors = references.map(path => ({ path, message: `${item.id} を参照しているため削除できません`, id: item.id }));
    renderValidation();
    byId("saveMessage").textContent = `参照元 ${references.length}件を確認してください`;
    return;
  }
  if (!confirm(`「${item.displayName}」を削除しますか？`)) return;
  snapshot();
  entities().splice(state.selectedIndex, 1);
  state.selectedIndex = Math.max(0, state.selectedIndex - 1);
  markDirty("データを削除しました");
  renderAll();
}

async function validateData() {
  document.activeElement?.blur();
  if (!state.data) return false;
  syncCharacterOwnedData(state.data);
  const mutation = state.mutation;
  state.validating = true;
  byId("saveMessage").textContent = "検証中…";
  try {
    const response = await fetch("/api/validate", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(state.data) });
    const result = await response.json();
    if (mutation !== state.mutation) return false;
    state.errors = result.errors || [];
    state.validated = Boolean(response.ok && result.ok);
    byId("saveMessage").textContent = result.ok ? "検証に成功しました" : `${state.errors.length}件のエラーがあります`;
    renderValidation();
    if (state.category === "dashboard") renderDashboard();
    return response.ok && result.ok;
  } catch (error) {
    state.errors = [{ path: "$", message: String(error), id: "" }];
    renderValidation(); return false;
  } finally { state.validating = false; renderValidation(); }
}

async function saveData() {
  document.activeElement?.blur();
  if (state.busy || !state.data) return;
  state.busy = true; updateHistoryButtons();
  try {
    if (!await validateData()) return;
    const mutation = state.mutation;
    const submitted = deepClone(state.data);
    byId("saveMessage").textContent = "バックアップを作成して保存中…";
    const response = await fetch("/api/data", { method: "PUT", headers: { "Content-Type": "application/json", "If-Match": state.revision }, body: JSON.stringify(submitted) });
    const result = await response.json();
    if (!response.ok || !result.ok) {
      state.errors = result.errors || [{ path: "$", message: response.status === 409 ? "別の画面または外部ツールでデータが更新されました。現在の下書きをJSONで書き出して保管し、ページを再読み込みして変更を確認してください。" : result.error || "保存に失敗しました", id: "" }];
      renderValidation(); byId("saveMessage").textContent = "保存できませんでした。下書きは保持しています";
      return;
    }
    state.revision = result.revision || state.revision;
    state.savedData = deepClone(result.data);
    if (mutation !== state.mutation) { markDirty("保存完了。保存中に編集した変更は下書きに残っています"); return; }
    state.data = result.data; state.undo = []; state.redo = [];
    studio.clearDraft(); markClean("保存完了 · バックアップを作成しました"); renderAll();
  } catch (error) {
    state.errors = [{ path: "$", message: `保存に失敗しました。下書きは保持しています: ${error.message || error}`, id: "" }]; renderValidation();
    byId("saveMessage").textContent = "接続を確認して、もう一度保存してください";
  } finally { state.busy = false; updateHistoryButtons(); }
}

function exportJson() {
  document.activeElement?.blur();
  syncCharacterOwnedData(state.data);
  const blob = new Blob([JSON.stringify(state.data, null, 2)], { type: "application/json" });
  const link = document.createElement("a");
  link.href = URL.createObjectURL(blob);
  link.download = `game_data.${state.data.meta.contentVersion}.json`;
  link.click();
  URL.revokeObjectURL(link.href);
}

function importJson(file) {
  const reader = new FileReader();
  reader.onload = () => {
    try {
      const parsed = JSON.parse(reader.result);
      snapshot(); state.data = normalizeCharacterSchema(parsed); state.category = "dashboard"; state.selectedIndex = 0;
      markDirty("JSONを下書きへ読み込みました。検証して保存してください"); renderAll(); validateData();
    } catch (error) { state.errors = [{ path: "$", message: `JSONを読み込めません: ${error}`, id: "" }]; renderValidation(); }
  };
  reader.readAsText(file, "utf-8");
}

function escapeHtml(value) {
  return String(value ?? "").replace(/[&<>'"]/g, char => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "'": "&#39;", '"': "&quot;" })[char]);
}

async function boot() {
  const response = await fetch("/api/data");
  const result = await response.json();
  if (!result.ok) throw new Error(result.error || "Configを読み込めません");
  state.data = normalizeCharacterSchema(result.data);
  state.revision = result.revision || "";
  state.savedData = deepClone(state.data);
  markClean("Configを読み込みました");
  renderAll();
  await validateData();
  studio.offerDraft();
}

const studio = createStudio({ state, byId, deepClone, escapeHtml, assetUrl, assetById, definitions, selected, snapshot, markDirty, renderAll, renderEditor, renderPreview, renderField, renderLeafCondition, bindFormEvents, switchCategory, uniqueId, renderValidation, validateData, saveData, exportJson, syncCharacterOwnedData, getPath, setPath });

byId("addButton").addEventListener("click", addEntity);
byId("duplicateButton").addEventListener("click", duplicateEntity);
byId("deleteButton").addEventListener("click", deleteEntity);
byId("searchInput").addEventListener("input", renderList);
byId("validateButton").addEventListener("click", validateData);
byId("saveButton").addEventListener("click", saveData);
byId("undoButton").addEventListener("click", () => restore(state.undo, state.redo));
byId("redoButton").addEventListener("click", () => restore(state.redo, state.undo));
byId("importInput").addEventListener("change", event => { if (event.target.files[0]) importJson(event.target.files[0]); event.target.value = ""; });
const assetDropZone = byId("assetDropZone");
assetDropZone.addEventListener("click", () => byId("assetFileInput").click());
assetDropZone.addEventListener("keydown", event => { if (event.key === "Enter" || event.key === " ") { event.preventDefault(); byId("assetFileInput").click(); } });
for (const eventName of ["dragenter", "dragover"]) assetDropZone.addEventListener(eventName, event => { event.preventDefault(); assetDropZone.classList.add("dragover"); });
for (const eventName of ["dragleave", "drop"]) assetDropZone.addEventListener(eventName, event => { event.preventDefault(); assetDropZone.classList.remove("dragover"); });
assetDropZone.addEventListener("drop", event => uploadAssetFiles(event.dataTransfer.files));
byId("assetFileInput").addEventListener("change", event => { uploadAssetFiles(event.target.files); event.target.value = ""; });
byId("eventViewerFileInput").addEventListener("change", event => {
  if (event.target.files?.[0] && eventViewerUploadEntry) uploadViewerImage(event.target.files[0], eventViewerUploadEntry);
  event.target.value = ""; eventViewerUploadEntry = null;
});
byId("closeEventImageDialog").addEventListener("click", () => byId("eventImageDialog").close());
byId("eventImageDialog").addEventListener("click", event => { if (event.target === byId("eventImageDialog")) byId("eventImageDialog").close(); });
window.addEventListener("beforeunload", event => { if (state.dirty) { event.preventDefault(); event.returnValue = ""; } });
window.addEventListener("keydown", event => {
  if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === "s") { event.preventDefault(); saveData(); }
  const editingText = ["INPUT", "TEXTAREA"].includes(event.target.tagName);
  if (!editingText && (event.ctrlKey || event.metaKey) && event.key.toLowerCase() === "z") { event.preventDefault(); restore(event.shiftKey ? state.redo : state.undo, event.shiftKey ? state.undo : state.redo); }
  if (!editingText && (event.ctrlKey || event.metaKey) && event.key.toLowerCase() === "y") { event.preventDefault(); restore(state.redo, state.undo); }
});

boot().catch(error => {
  byId("saveMessage").textContent = String(error);
  state.errors = [{ path: "$", message: String(error), id: "" }];
  renderValidation();
});

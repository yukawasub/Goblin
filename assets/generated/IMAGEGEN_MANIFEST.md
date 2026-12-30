# ImageGen asset manifest

Generated with the built-in ImageGen tool on 2026-08-12. Character sources used a flat magenta chroma-key background and were converted locally to alpha PNG with `remove_chroma_key.py`.

All depicted people are adults. Assets are general-audience, non-sexual, and non-graphic.

| Final asset | Purpose | Prompt summary |
|---|---|---|
| `characters/adventurer_adult.png` | First tutorial opponent | Adult fantasy adventurer, blue-and-silver armor, polished delicate Japanese anime character art, full body |
| `characters/village_adult_frightened.png` | Village recruit standing/battle image | Frightened adult village woman, modest cream-and-brown clothes, polished delicate Japanese anime character art, full body |
| `characters/village_adult_cutin.png` | Village recruit danger cut-in | Same adult village woman, alarmed close-up, wide cinematic composition |
| `characters/village_adult_damaged.png` | Village recruit below-half-HP image | Same adult village woman, exhausted and dusty, non-bloody and non-graphic, full body |
| `backgrounds/village_outskirts.png` | Village map and battle background | Bright fantasy village meadow, open 16:9 battle space, Japanese anime environment art |
| `../mockups/battle_ui_concept.png` | UI direction mockup | Original diagonal turn-based fantasy battle UI with dark navy translucent panels and cyan/green accents |
| `characters/apprentice_adventurer_adult.png` | Recruitable apprentice adventurer | Adult apprentice adventurer, modest leather-and-cloth gear, auburn hair, full-body Japanese anime character art |
| `characters/sister_adult.png` | Recruitable sister | Adult fantasy sister, modest navy-and-ivory habit, gentle resolute expression, full-body Japanese anime character art |
| `characters/village_adult_02.png` | Recruitable village character 2 | Adult village woman with dark teal braid and russet apron dress, full-body Japanese anime character art |
| `characters/town_adult.png` | Recruitable town merchant | Adult town merchant in emerald-and-ivory dress with ledger, full-body Japanese anime character art |

The exact production prompts were issued through the built-in tool in this Codex task. No CLI/API fallback was used.

## 2026-12-30 adult-core rewrite batch (sekamajo_anime_style)

Style: clean digital cel anime per sekamajo_anime_style skill (thin dark-brown uniform lines, flat cel shading, big round eyes with near-flat iris and one large white highlight, pink cheek blush, white + theme color + gold outfits, ~6 heads, white background, 1024x1536). All depicted people are adults.

| Final asset | Purpose | Prompt summary |
|---|---|---|
| `../units/goblin_warrior.png` | New fierce goblin design (replaces cute/weak look) | Muscular dark-green goblin, sharp fangs, scars, glowing amber eyes, bone shoulder guard and fang ornaments, iron dagger |
| `characters/village_adult_frightened.png` | Mina standing/battle (sekamajo style) | Adult village woman, brown bob, cream blouse and brown apron dress, gold hair ornament |
| `characters/village_adult_02.png` | Rita standing/battle (sekamajo style) | Adult woman, long deep-green braid, russet dress with white apron |
| `characters/campaign/mage_apprentice.png` | Luluna standing/battle (sekamajo style) | Adult mage apprentice, brown short hair, white/blue/gold robe, blue gem staff |

Remaining 10 characters and Mina damaged/cutin variants: see `docs/ART_REWRITE_PLAN.md`. WebP sources kept in `new_art/`.

## 2026-12-30 art batch 2 (sekamajo_anime_style)

All depicted people are adults. Standing portraits 1024x1536 (white background), frightened variants 1024x1536, birth-scene CGs 2048x1152 (non-graphic: labor pain, sweat, gripping blanket/bed frame; no blood, gore, explicit depiction, or other characters except one attendant hand for Sylvie).

| Group | Assets |
|---|---|
| Standing (10) | town_adult, campaign/town_02, apprentice_adventurer_adult, adventurer_adult, sister_adult, campaign/mage, campaign/knight, campaign/maid, campaign/thief, campaign/princess (overwrote old-style files at the same paths) |
| Frightened (12 new) | village_adult_02_frightened, campaign/mage_apprentice_frightened, town_adult_frightened, campaign/town_02_frightened, apprentice_adventurer_adult_frightened, adventurer_adult_frightened, sister_adult_frightened, campaign/mage_frightened, campaign/knight_frightened, campaign/maid_frightened, campaign/thief_frightened, campaign/princess_frightened — wired to each character's damagedBattleImageId; Mina uses the existing village_adult_frightened |
| Birth CG (13) | assets/generated/cg/birth_<character_id>.png for all 13 characters — wired to hara_max_<character_id> event nodes' eventCgId |

WebP generation sources are kept in `new_art/` (media-generation-*.webp). Verification: docs/verification/art-batch2-2026-12-30.md.

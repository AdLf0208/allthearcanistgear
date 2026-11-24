# allthearcanistgear — slice 1: the armour's protective capabilities

| | |
|---|---|
| Pack row | All The Arcanist Gear, `content`, tier `logic`, core, P0 |
| Mod version | 1.21.1-21.3.2 (`allthearcanistgear-1.21.1-21.3.2.jar`, 375,904 B, kept in `../_shared/licence-cache/`) |
| Upstream | <https://github.com/Jarva/All-The-Arcanist-Gear>, default branch `main`, tree `0c15d90b18b54f6ea11fe9c92636145f9e090e96`; author **Jarva** |
| Licence | **LGPL-3.0-or-later** — the repo `LICENSE` says "either version 3 … or (at your option) any later version", the jar's `neoforge.mods.toml` says `license = "LGPLv3"`, and there is **no** ARR asset clause. Rank 1, publishable under the same licence with the complete source; `LICENSE` and `LICENSE-NOTICE.md` ship inside the package. |
| Pin | SDK `0a875da91dbb0fdcb7ba8c42c11341aa229af51a`, mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3 |
| Approach (`horizon/docs/modpacks.md`) | `content`/`logic` → carried content (12 item declarations, models, textures, lang, creative tab) + hooks for the armour's own behaviour. Not `data` (it is all behaviour) and not `client` (nothing here draws). |
| First publication | **0.1.0**, `name = "All The Arcanist Gear"`, id stays `allthearcanistgear` |

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Jar inventory (the artefact, not the mod's name or README)

`unzip -l` of the cached jar: 82 `data/`, 67 class files, 57 `assets/`, 9 `.cache/`, 6 `META-INF/`, `pack.mcmeta`, `allthearcanistgear.mixins.json`.

- **Items (20 ids):** twelve armour pieces (`{allthemodium,vibranium,unobtainium}_{hat,robes,leggings,boots}`), four spell books (`{tier}_spell_book` + `creative_spell_book`), four threads (`thread_{flight,spectral_sight,truesight,vitality}`).
- **Data:** 20 smithing recipes (armour/spell-book upgrades), 4 `ars_nouveau:enchanting_apparatus` recipes (threads), 1 shapeless creative-spell-book recipe, 21 item/entity tags, 21 advancements, 4 lang files, a GeckoLib armour geo model.
- **Mixins:** `BlockBreakMixin` (AllTheModium `BlockBreak`), `EffectBreakMixin`, `EntityMixin`, `LevelRendererMixin` (client).
- **Behaviour classes:** `ArmorEvents`, `PerkEvents`, `SpellBookEvents`, `AddonArmorItem`, `AddonSpellBook`, four perks, client renderers, a custom `perk_tier` ingredient and per-set config.
- `neoforge.mods.toml` declares **mandatory** `curios` and `ars_nouveau`, optional `patchouli`; the description calls the mod "Late Game ATM Armor for Ars Nouveau". The brief's `core` label is corrected: **this is an add-on**, and only the family that binds to the game's own surface is expressible.

## The first gate: parent surface

Per the add-on ruling, the surface this slice binds to was grepped **before** any code:

| Family | Parent surface | Present? |
|---|---|---|
| armour protections (`ArmorEvents`) | vanilla equipment slots 36–39; `living_fall` v2, `living_incoming_damage` v1, `living_drown` v3, `mob_effect_applicable` v1 | ✅ all stamped in `surface.json`; the API crate has `EquipmentSlot`, `EffectApplicable`, `Registrar::effect_key` |
| perks / threads (`PerkEvents`) | `ars_nouveau` `PerkUtil.countForPerk`, Curios "slot of at least level 4" | ❌ `curio`/`curios` 0 hits in `surface.json`; the `accessory` hits are font-rendering prose, not a slot API |
| apparatus recipes | `ars_nouveau:enchanting_apparatus` recipe type | ❌ 0 hits in the SDK; `ports/ars_nouveau/FINDINGS.md` lists the apparatus among the parent slice's explicit exclusions |
| spell books / `BlockBreakMixin` | Ars Nouveau spell-book component + AllTheModium `BlockBreak` | ❌ `spell_book` 0 hits; `allthemodium` is ARR/`not-needed` |
| brownian client renderers | GeckoLib animated model + a client read of the held stack's components | ❌ `ports/_shared` records `blocked(no-client-held-stack-components)` |

So the chosen family is the **cheapest expressible logic family with a parsed in-game oracle**: the armour's protective capabilities. Everything else is `blocked(...)` below, with the grep evidence above.

## The rules (from upstream source, not guessed)

`ArmorEvents.java` gates each protection on the piece in a `EquipmentSlot`, and `ServerConfig.java` gives each tier its own capabilities:

| Tier | drowning | kinetic | fire | dragon breath | wither | levitation | fall |
|---|---|---|---|---|---|---|---|
| allthemodium | ✅ | ✅ | ✅ | — | — | — | ✅ |
| vibranium | ✅ | ✅ | ✅ | — | ✅ | — | ✅ |
| unobtainium | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |

`VitalityPerk.applyAttributeModifiers` and `ArcanistArmorSet`'s mana/spell-power attributes bind to Ars Nouveau's `PerkAttributes` and are not part of this slice.

All numbers and decisions live in `src/runtime.rs` as plain data and functions; `src/lib.rs` only translates SDK items/events into them.

## Red-first evidence

The first `cargo test --offline` was run with only the tests written and watched fail: **108 compile errors** for every missing type and function (`Config`, `Tier`, `Loadout`, `cancels_fall`, `denies_effect`, …), ending `error: could not compile 'allthearcanistgear' (lib test) due to 108 previous errors; 1 warning emitted`. That run was forwarded to the second machine, whose port sync overwrote the local tee'd log; the verbatim error output survives in the session transcript, not in a file, so no `runtime-red.log` is claimed as evidence. Two later red corrections were also watched: a test used `*tier` on array-owned values (`E0614`), and another omitted the `allthearcanistgear:` namespace from the expected item id — both were **test** bugs, fixed in the tests, not in the implementation. `sdk-test.log` is the green run: **7 passed, 0 failed**.

## Hooks (all stamped at the pin)

| Hook | What the glue does |
|---|---|
| `register` | resolves the twelve item keys and the wither/levitation effect keys |
| `server_about_to_start` | reads `config/allthearcanistgear.conf`, writing upstream's defaults when absent |
| `player_tick_post` | reads the four armour slots, caches the loadout by entity id |
| `living_fall` (v2) | `Flow::Cancel` when the boots' tier enables `prevent_fall_damage` |
| `living_incoming_damage` (v1) | cancels drowning, fly-into-wall, fire, dragon-breath and wither hits |
| `living_drown` (v3) | cancels the drowning tick (no damage, no bubbles) when the hat prevents it |
| `mob_effect_applicable` (v1) | `EffectApplicable::Deny` for wither/levitation when the leggings prevent them |

## Coverage

| Jar family | State | Proof or reason |
|---|---|---|
| 12 armour items | tested | `give` → read back; unknown id refused; `e2e-default.log` |
| fall prevention (boots) | tested | bare fall → health 13, worn boots → 20, config-off control → 13; `SELFTEST` inverted → `EXIT:1` |
| fire prevention (robes) | tested | bare `in_fire` → 15, allthemodium robes → 20 |
| dragon breath (robes) | tested | allthemodium → 15, unobtainium → 20 |
| drowning (hat) | tested | bare `drown` → 15, allthemodium hat → 20 |
| wither damage (leggings) | tested | bare → 15, vibranium → 20 |
| wither / levitation effects (leggings) | tested | allthemodium/vibranium land, unobtainium denies (parsed `ctl effects` id) |
| per-tier config, seven flags | tested | config-off control leg fails the protection assertions |
| fly-into-wall (hat) | not ported in e2e | rule implemented and unit-tested; no parsed in-game oracle for `/damage minecraft:fly_into_wall` here |
| four threads + perks (flight, spectral sight, truesight, vitality) | blocked(no-curios-slot) | Ars Nouveau `PerkUtil` + a slot level, neither in the SDK |
| four spell books + `BlockBreakMixin` | blocked(no-spellbook-component) | Ars Nouveau caster data and AllTheModium `BlockBreak` are absent |
| 4 apparatus recipes | blocked(no-apparatus-recipe-type) | recipe type absent from the SDK and the parent port |
| 20 smithing recipes | not ported | ingredients are unported AllTheModium/Ars Nouveau items and the `perk_tier` ingredient is code |
| 1 shapeless book recipe, 21 tags, 21 advancements | not ported | their products are blocked ids; carrying dead data would be a lie |
| GeckoLib armour/book renderers | blocked(no-client-held-stack-components) | client render of the held stack's components is refused at this pin |
| armour defence / toughness / knockback / mana attributes | not ported | the tier's mana/spell-power attributes are Ars Nouveau's; vanilla defence could be carried, but this slice proves the protection family first |

## Deviations from upstream

1. **Drowning air:** upstream refills the air supply when it cancels drowning; the pin has no air-write helper, so the drowning tick is cancelled (no damage, no bubbles) without restoring air.
2. **Loadout cache:** upstream reads the worn stack at event time; the SDK's damage/fall/effect hooks cannot read an inventory, so the loadout is refreshed at each server player tick (one tick of latency after an equipment change).
3. **Equipment read:** `inventory_slots` indices 36–39 are the four armour slots; no Curios slot exists, so those perks are blocked rather than faked.

## Verification

| Step | Command | Result |
|---|---|---|
| runtime red | `cargo test --offline` (slot) | **108 errors**, all symbols missing — `runtime-red.log` |
| runtime + glue green | `cargo test --offline` (slot) | **7 passed, 0 failed** — `sdk-test.log` |
| fmt / clippy | `cargo fmt --check`, `cargo clippy --all-targets --offline -- -D warnings` (slot) | clean, **0 warnings** — `sdk-clippy.log` |
| package | `rm -f Cargo.lock && cargo horizon-mod build` (slot) | `allthearcanistgear 0.1.0`, **47,097 B**, SHA-256 `118443ef640e667818e45ec5bd56d0140a4270d91cade60ab5440fb3482f86c0`, **58 entries** — `sdk-build.log` |
| registry check | `cargo horizon-mod check allthearcanistgear.hmod` | `native-mod`, format `native-1/0a875da…/e59da909…`, exit 0 — `sdk-check.log` |
| fits pin | `cargo horizon-mod fits … --build 0a875da…` | `0a875da  made for` |
| fits other build | `cargo horizon-mod fits … --build 0b14f8ac…` | `0b14f8a  fits` — `sdk-fits.log` |
| game build | `ports/tools/launcher-game.sh build allthearcanistgear` | `native-0a875da-7bf7652b7eda`, `native-mods.json` names `allthearcanistgear 0.1.0` — `launcher-build.log` |
| in-game default | `BUILD_LOCAL=1 ports/tools/launcher-game.sh run allthearcanistgear` | **PASS + `EXIT:0`** — `e2e-default.log` |
| in-game control (all flags false) | `MODE=control …` | **FAIL + `EXIT:1`** at the boots assertion — `e2e-control.log` |
| in-game selftest | `SELFTEST=1 …` | **FAIL + `EXIT:1`** on the inverted fall assertion — `e2e-selftest.log` |
| log gate | `python3 ports/tools/check-e2e-logs.py allthearcanistgear --strict` | `logs=3 ok=3 missing-exit=0 bad-exit=0` |
| skills gate | `python3 ports/tools/check-skills.py --notes ports/allthearcanistgear` | PASS |

Delivered: `allthearcanistgear.hmod` at the port root (never in `target/`), byte-identical to `target/horizon-mod/` build output.

## Harness facts worth keeping

- The SDK config service resolves `config/` **under `--game-dir`** as well as `XDG_CONFIG_HOME`; the harness writes both, so the config-off control actually drives the mod (a control that left defaults in place looked like a false pass and was caught by the final guard).
- `ctl effects` reports effect ids **without** the `minecraft:` prefix (`wither`, `levitation`), and `ctl inventory` names armour parts `head/chest/legs/feet` with slots 500–503.
- A real fall must finish **before** asserting a 20-health baseline; otherwise the landing lands during the heal wait and the assertion is a lie.
- Two failures were harness defects, not port defects: the config path above and the effect-id prefix. Both were found by probes, then the probes were deleted; their logs stay in the port's `evidence/`.

## Next slice

The next slice is the **perk family**, but it is correctly `blocked(no-curios-slot)` at this pin: the cheapest line would be `VitalityPerk` (a `+2 × slotValue` `MAX_HEALTH` modifier) proven with `/attribute @s minecraft:max_health get`, and the missing symbol is Ars Nouveau's `PerkUtil.countForPerk` / a Curios slot level — neither is in `surface.json`. Do **not** re-dispatch it until a pin re-check shows a perk/slot surface; the honest in-queue work for this port is the carried vanilla defence/toughness attributes as a data slice (assert `/attribute @s minecraft:armor get` before and after wearing each tier), which binds only to vanilla attributes.

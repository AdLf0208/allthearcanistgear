# allthearcanistgear — slices 1–2: protection + data-only defence attributes

| | |
|---|---|
| Pack row | All The Arcanist Gear, `content`, tier `logic`, core, P0 |
| Mod version | 1.21.1-21.3.2 (`allthearcanistgear-1.21.1-21.3.2.jar`, 375,904 B, kept in `../_shared/licence-cache/`) |
| Upstream | <https://github.com/Jarva/All-The-Arcanist-Gear>, default branch `main`, tree `0c15d90b18b54f6ea11fe9c92636145f9e090e96`; author **Jarva** |
| Licence | **LGPL-3.0-or-later** — the repo `LICENSE` says "either version 3 … or (at your option) any later version", the jar's `neoforge.mods.toml` says `license = "LGPLv3"`, and there is **no** ARR asset clause. Rank 1, publishable under the same licence with the complete source; `LICENSE` and `LICENSE-NOTICE.md` ship inside the package. |
| Pin | SDK `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`, mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3 (0.1.2 re-cut; 0.1.3 air-refill wiring; 0.1.0/0.1.1 were built at the retired `0a875da…`) |
| Approach (`horizon/docs/modpacks.md`) | `content`/`logic` → carried content (12 item declarations, models, textures, lang, creative tab) + hooks for the armour's own behaviour. Not `data` (it is all behaviour) and not `client` (nothing here draws). |
| First publication | **0.1.0**, `name = "All The Arcanist Gear"`, id stays `allthearcanistgear` |

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review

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
| `player_tick_post` | reads the four armour slots, caches the loadout by entity id; refills air to the entity maximum when submerged under a drowning-denying hat (slice 4) |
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
| drowning (hat) | tested | bare `drown` → 15, allthemodium hat → 20; slice 3 `MODE=kineticoff` leg: kinetic off + drowning flag on → hat does **not** cancel (15) |
| air refill (hat, real submersion) | tested | slice 4 `LEG=air`: bare-headed submerged air drains to 210 (80 ticks), worn allthemodium hat restores to **300**, `MODE=kineticoff` stays drained, `SELFTEST=air` inverted → `EXIT:1`; air parsed from `/data get entity @s Air` |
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
| armour defence / toughness / knockback (12 pieces) | tested | slice 2: `minecraft:attribute_modifiers` components; `/attribute @s minecraft:armor get` exact per piece (worn alone), empty-slot control, full sets stack to the vanilla 30/20 cap, `SELFTEST=defence` inverted → `EXIT:1`; `e2e-defence.log` / `e2e-defence-selftest.log` |
| mana / mana-regen / spell-power attributes | not ported | Ars Nouveau's `PerkAttributes`, absent from the SDK (same gap as the perks) |

## Deviations from upstream

1. **Drowning air:** upstream refills the air supply when it cancels drowning. Slice 1 recorded "no air-write helper" as a deviation; slice 4 (0.1.3) withdrew it: `player_tick_post`'s `ServerHost` entity surface at `11cd443` reads `entity_is_under_water` / `entity_air_supply` / `entity_max_air_supply` and writes `entity_set_air_supply`, and the glue now restores air to the maximum under a denying hat (proven by `LEG=air`). The one semantic difference from upstream: upstream refills on the drowning tick itself; the port refills at every submerged player tick-post, which keeps the lung at the maximum continuously — the same observable (air reads 300, never drains).
2. **Loadout cache:** upstream reads the worn stack at event time; the SDK's damage/fall/effect hooks cannot read an inventory, so the loadout is refreshed at each server player tick (one tick of latency after an equipment change).
3. **Equipment read:** `inventory_slots` indices 36–39 are the four armour slots; no Curios slot exists, so those perks are blocked rather than faked.
4. **Air refill rule unwired (slice 3) — closed in slice 4:** the rule is now wired in glue only (`lib.rs::air_refill_target` + `player_tick_post`), fed by the `ServerHost` air readings instead of the `living_breathe` event (which carries no air values). `runtime.rs` is byte-identical to the 0.1.2 package (`verify-sdk-package`: runtime `88dd505796ec`); deviation 1 is withdrawn.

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

### Slice 2 (0.1.1) verification, after the final build

| Step | Command | Result |
|---|---|---|
| red | `cargo test --offline` (slot, only the new test present) | **3 × E0425, exit 101** — `runtime-defence-red.log` |
| green | `cargo test --offline` (slot) | **8 passed, 0 failed** — `runtime-defence-green.log`, `sdk-test.log` |
| fmt / clippy | `cargo fmt --check`; `cargo clippy --all-targets --offline -- -D warnings` (slot) | clean, **0 warnings** |
| package | `rm -f Cargo.lock && cargo horizon-mod build` (slot, forwarded to AdLf-PC) | `allthearcanistgear 0.1.1`, **49,797 B**, SHA-256 `d9a5235e41b714da859644eb6b2bf139c6f9ba63257e50c6ec1977c20a95f215`, 58 entries (final rebuild after the README cap note) |
| check | `cargo horizon-mod check allthearcanistgear.hmod` (slot) | `native-mod`, format `native-1/0a875da…/e59da909…`, exit 0 — `sdk-check.log` |
| fits pin | `cargo horizon-mod fits … --build 0a875da… --build 0b14f8ac…` | `0a875da  made for` / `0b14f8a  fits` — `sdk-fits.log` |
| package verifier | `python3 ports/tools/verify-sdk-package.py allthearcanistgear` | **1/1** — package matches tree, R9 clean, 8 tests, 0 warnings |
| game build | `ports/tools/launcher-game.sh build allthearcanistgear` | `Compiling allthearcanistgear (1 of 1)`, tag `native-0a875da-e3655f53df88` |
| in-game defence | `LEG=defence ports/tools/launcher-game.sh run …` | **PASS + `EXIT:0`**, 12 exact per-piece values + capped full sets — `e2e-defence.log` |
| in-game defence inverted | `LEG=defence SELFTEST=defence …` | **FAIL + `EXIT:1`** on the inverted hat — `e2e-defence-selftest.log` |
| original three legs | `MODE=default` / `MODE=control` / `SELFTEST=1` | PASS/EXIT:0 · FAIL/EXIT:1 · FAIL/EXIT:1 — all re-run green |
| log gate | `python3 ports/tools/check-e2e-logs.py allthearcanistgear --strict` | `logs=5 ok=5 missing-exit=0 bad-exit=0` |

Delivered: `allthearcanistgear.hmod` at the port root (never in `target/`), byte-identical to `target/horizon-mod/` build output.

## Harness facts worth keeping

- The SDK config service resolves `config/` **under `--game-dir`** as well as `XDG_CONFIG_HOME`; the harness writes both, so the config-off control actually drives the mod (a control that left defaults in place looked like a false pass and was caught by the final guard).
- `ctl effects` reports effect ids **without** the `minecraft:` prefix (`wither`, `levitation`), and `ctl inventory` names armour parts `head/chest/legs/feet` with slots 500–503.
- A real fall must finish **before** asserting a 20-health baseline; otherwise the landing lands during the heal wait and the assertion is a lie.
- Two failures were harness defects, not port defects: the config path above and the effect-id prefix. Both were found by probes, then the probes were deleted; their logs stay in the port's `evidence/`.

## Slice 2 — the data-only defence attributes (0.1.1)

The 0.1.0 `## Next slice` named this as the honest in-queue work. The perk family
is **not** re-dispatched: it stays `blocked(no-curios-slot)` (the Ars Nouveau
`PerkUtil.countForPerk` / Curios slot level are still absent from `surface.json`).
This slice binds only to vanilla attributes — no new hook, no renderer, no new
item id.

### The attribute table as read from the artefact

Read from the upstream tree recorded in 0.1.0,
`0c15d90b18b54f6ea11fe9c92636145f9e090e96`, `setup/config/ServerConfig.java:21–46`
and the record at `setup/config/ArmorSetConfig.java:146`:
`DefenseValues(int head, int chest, int legs, int boots, int toughness, double knockbackResistance)`.

| Tier | head | chest | legs | boots | toughness | knockbackResistance | full set |
|---|---:|---:|---:|---:|---:|---:|---:|
| allthemodium | 4 | 9 | 7 | 4 | 4 | 0 | 24 |
| vibranium | 6 | 11 | 9 | 6 | 5 | 0 | 32 |
| unobtainium | 8 | 13 | 11 | 8 | 6 | 0 | 40 |

`ArmorSetConfig.buildAttributeMap` (`:67–102`) maps the per-slot number to
`Attributes.ARMOR`, the tier toughness to `Attributes.ARMOR_TOUGHNESS` on every
piece, and **skips knockback resistance because all three tiers are 0**
(`if (knockback != 0)`); the base material carries 0 defence/toughness. The port
follows that exactly: two `minecraft:attribute_modifiers` entries per item
(`armor`, `armor_toughness`, `operation: add_value`, the piece's slot group).
No knockback component is emitted — a faithful zero is not dead data.

### Red first, then green

`cargo test --offline` with only the new test present (before `defense_values`
existed) failed verbatim with three `E0425` errors:

```
error[E0425]: cannot find function `defense_values` in this scope
   --> src/runtime.rs:364:17
364 |         let a = defense_values(Tier::Allthemodium);
    |                 ^^^^^^^^^^^^^^ not found in this scope
... (×3) ...
error: could not compile `allthearcanistgear` (lib test) due to 3 previous errors
```
exit **101** (`evidence/runtime-defence-red.log`). After the minimal table was
written: **8 passed, 0 failed** (`evidence/runtime-defence-green.log`), including
`defence_values_match_upstream_server_config`.

### In-game oracle (fail-capable)

`tools/e2e.sh` gained `LEG=defence` and `LEG=defence SELFTEST=defence` legs.
`/attribute @s minecraft:armor get` is parsed from `ctl command`'s `.chat`
reply (e.g. `The value of attribute Armor for entity Player… is 4.0`); an
empty-slot control reads base `0`, then **each piece is worn alone** and its
exact artefact value asserted (4/9/7/4 → 6/11/9/6 → 8/13/11/8), with the tier's
toughness (4/5/6). A final full-set leg asserts the stacked reads.

**Measured harness finding — vanilla attribute cap.** With all four pieces
equipped the raw modifier sums (32/40 armour, 24 toughness) read back **30**
and **20**: `minecraft:armor` and `minecraft:armor_toughness` are vanilla
`RangedAttribute`s capped at 30 / 20. This is why the exact per-piece values
are asserted one piece at a time (all ≤ 13, below the cap) instead of via a
full-set sum. Upstream NeoForge has the same maxima, so the cap is faithful —
not a port defect and not an upstream defect. The full-set leg asserts
24/30/30 armour and 16/20/20 toughness with the cap named in the assertion.

`SELFTEST=defence` inverts the first allthemodium hat value `4 → 5` and ends
`EXIT:1` because `FAIL:` fires (raw reply `is 4.0`). Evidence:
`e2e-defence.log` (`PASS` + `EXIT:0`) and `e2e-defence-selftest.log`
(`FAIL` + `EXIT:1`), both under `ports/_shared/evidence/allthearcanistgear/`.
The original three legs were re-run unchanged: `e2e-default.log` PASS/EXIT:0,
`e2e-control.log` FAIL/EXIT:1, `e2e-selftest.log` FAIL/EXIT:1.

## Slice 3 — 0.1.2: PR #1879 item-7 build proof, re-cut at `11cd443`, drowning-gate defect fix

PR #1879 item 7 asked for matching native build proof: the launcher log in
evidence was the `native-0a875da-519a24473668` run (no inputs identified),
the release notes pointed at `native-0a875da-7bf7652b7eda`, and neither
linked to staged archive `118443ef640e667818e45ec5bd56d0140a4270d91cade60ab5440fb3482f86c0`
(source `f68bdfa5fd8d5e5474d6b64e44c514ace38e6ea8`). The hunt (full table in
`evidence/RECEIPT-11cd443.md`) found **no surviving matching run**: the
7bf7 claim exists only as a `notes.md` sentence, the 519a run's
`native-mods.json` was overwritten by the later 0.1.1 export in the same
cache dir, the tagged tree has no `VALIDATION.md`/evidence/`native-mods.json`,
and the remote mirror holds nothing extra. So this slice re-cut at the
campaign pin instead of fabricating linkage.

### Re-cut

- `ports/tools/repin-port.sh allthearcanistgear --bump patch --apply`:
  version `0.1.1 → 0.1.2`, `[native] horizon 0a875da… → 11cd4438…`, mixins
  unchanged. (`0.1.1` was never published; 0.1.0 remains the published record,
  so 0.1.2 supersedes `118443ef…` for the next publish.) `Cargo.toml` version
  and the README heading moved to 0.1.2 before the build.
- The tree at slice start carried an unrecorded 2026-12-09 prep (timestamps
  on `src/runtime.rs`/`src/lib.rs`): a `breathe_decision` air-refill rule +
  three tests in `runtime.rs`, and a `living_breathe` glue fn in `lib.rs`
  reading `event.air`/`event.max_air`. That glue **never compiled** — neither
  pin's generated `LivingBreatheEvent` has air fields (only
  `entity/kind/can_breathe/consume/refill`), the type was never imported, and
  it never set `can_breathe`, which the hook doc requires for refill to apply.
  Resolution: the glue fn was removed, leaving `src/lib.rs` byte-identical to
  the 0.1.1 package glue; the runtime rule stays (unit-tested, unwired — see
  deviation 4). `runtime.rs` differs from the 0.1.1 package by that Dec-09
  rule/tests, `cargo fmt` whitespace, and the one-line gate fix below —
  recorded here rather than claimed byte-identical.

### Upstream defects fixed

1. **Drowning gated on the wrong flag.** Upstream `ArmorEvents.java:34`
   (`0c15d90b…`) gates the `IS_DROWNING` branch on `ArmorSetConfig::preventKinetic`;
   `preventDrowning` is defined (`ArmorSetConfig.java:125,139,148`) but never
   read as a gate anywhere in the upstream tree (checked every `.java` file).
   The published port cancelled drowning on `prevent_drowning || prevent_kinetic`,
   so a user clearing only `prevent_kinetic` kept drowning protection upstream
   would not grant. Fix: `cancels_damage(.., "minecraft:drown")` now requires
   `prevent_kinetic` alone (fly-into-wall already did). Proof: the Dec-09 unit
   tests (`the_hat_is_what_upstream_gates_drowning_on`,
   `the_air_refill_needs_the_hat_and_its_kinetic_flag`) went red→green, and a new
   in-game `MODE=kineticoff` leg (kinetic off, drowning flag on) asserts the worn
   hat does **not** cancel drown (health 15) while `MODE=default` asserts it does
   (health 20). Worth an upstream report? No — upstream's own code is the
   reference; its inert `prevent_drowning` config is upstream's wart, kept inert
   here for fidelity.

### Verification (0.1.2, evidence in `ports/_shared/evidence/allthearcanistgear/repin-11cd443/`)

| Step | Result |
|---|---|
| `repin-port.sh --print-diff` / `--apply` | exit 0 both; only version + horizon lines move |
| `cargo test --offline` | **12 passed, 0 failed** — `sdk-test.log` |
| `cargo fmt --check` (local slot) | exit 0 — `sdk-fmt.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings — `sdk-clippy.log` |
| build ×2 | byte-identical, **51,436 B**, sha256 `6a74c624dea064cc335928db1644a63e1f7b0f90361157e0b24919b6b0861516`, 58 entries — `build1.log`/`build2.log` |
| `cargo horizon-mod check` (+ `--json`) | `native-1/11cd443…/e59da909…`, exit 0 — `sdk-check.log` |
| `cargo horizon-mod fits --build 11cd443…` | `11cd443  made for`, exit 0 (local slot after launcher seed) — `sdk-fits.log` |
| `launcher-game.sh build allthearcanistgear` | `native-11cd443-049cf4c3ad36`, exit 0 — `launcher-build.log`; `native-mods.json` copied to `repin-11cd443/` + `evidence/native-mods-11cd443.json` |
| e2e default | **PASS + EXIT:0** — `e2e-default.log` |
| e2e `MODE=kineticoff` | **PASS + EXIT:0** (hat hurt at 15 with kinetic off) — `e2e-kineticoff.log` |
| e2e `SELFTEST=1` | **FAIL + EXIT:1** (inverted boots assertion, health 20) — `e2e-selftest.log` |
| e2e `LEG=defence` | **PASS + EXIT:0** — `e2e-defence.log` |
| e2e `LEG=defence SELFTEST=defence` | **FAIL + EXIT:1** (expected armour 5, got 4.0) — `e2e-defence-selftest.log` |
| package verifier | `verify-sdk-package.py allthearcanistgear` **1/1, exit 0** (its test-count line reads the historical root `sdk-test.log`; the re-cut log above shows 12) |

Delivered: `allthearcanistgear.hmod` (0.1.2) at the port root, plus
`evidence/RECEIPT-11cd443.md` linking the `049cf4c3ad36` run
(`native-mods.json` source digest `8a7cfb2a…`, Horizon `11cd4438…`, Mixins
`e59da909…`) to archive `6a74c624…`. No push, no registry edit, and no
repackage besides this re-cut were done here; the orchestrator attaches the
receipt + `native-mods.json` with the 0.1.2 publication (PR #1879 response /
Update record), which supersedes the 0.1.0 digest story.

## Slice 4 — 0.1.3: the air refill wired (deviation 1 and 4 closed)

Changelog 0.1.3: the submerged player under a hat whose tier enables
prevent_kinetic now has the air supply restored to the entity maximum at
every player tick while submerged, exactly upstream's setAirSupply to the
maximum on the drowning branch. Bare-headed and with prevent_kinetic off the
air drains normally. No other behaviour changes; the package is a glue-only
change over 0.1.2 and runtime.rs is byte-identical to the 0.1.2 package.

### Probe first (the gate)

- Write surface exists: pin `host/entities.rs` has `entity_is_in_water`
  (:520), `entity_is_under_water` (:526), `entity_air_supply` (:558),
  `entity_max_air_supply` (:563) and `entity_set_air_supply` (:1038), with
  generated `EntityRef` handles `is_under_water`, `air_supply`,
  `max_air_supply` (`&dyn Host`) and `set_air_supply`
  (`&mut dyn ServerHost`). `player_tick_post` holds
  `HostSide::Server(&mut dyn ServerHost)` and `event.player.entity()`, so the
  refill is expressible in glue only. Full citations in
  `evidence/airrefill/PROBE.md`.
- Readback oracle: ctl `state` carries no air field at this pin (player:
  position, velocity, on_ground, health, max_health, food) and there is no
  dedicated ctl air command. But `/data get entity @s Air` is implemented in
  the pin and parses through `ctl command` like slice 2's `/attribute` read.
  So the slice is **not** `blocked(no-air-read-oracle)`.
- In-game red on the unwired 0.1.2 launcher binary (`LEG=air`,
  `evidence/airrefill/e2e-air-red012.log`): bare-headed submerged air parsed
  **210** after 80 ticks, hat worn still parsed **148** —
  `FAIL: hat-worn air: expected 300, got 148`, `EXIT:1`. The oracle works;
  only the wiring was missing.

### Wiring (glue only, TDD red first)

One new glue helper, `air_refill_target` in `src/lib.rs`: submerged is the
negation of vanilla's `can_breathe`, so the readings feed the existing
`runtime::breathe_decision` unchanged; a positive refill writes
`air + refill` (the entity maximum) through `entity_set_air_supply`, and
every other case (missing reading, breathing, bare head, kinetic off, already
full) writes nothing. `player_tick_post` calls it after refreshing the
loadout cache. The one semantic difference from upstream is recorded in
deviation 1: refill happens every submerged tick-post rather than only on
the drowning tick, which is observably the same (air pinned at 300, never
drains) and matches upstream once its branch fires.

Unit red first: the new glue test alone failed with **8 × E0425**
(`air_refill_target` not found), exit 101 (`evidence/airrefill/runtime-air-red.log`).
Green after wiring: **13 passed** (12 runtime + 1 glue), 0 failed.

### Verification (0.1.3, evidence in `evidence/airrefill/` and `ports/_shared/evidence/allthearcanistgear/repin-11cd443/`)

Scoped steps (proof-slice routing): `test` / `lint` / `fmt` / `build` /
`check` steps via `build-slot.sh run` (fmt local with `BUILD_LOCAL=1`),
launcher build via `build-slot.sh run --step build` local, game legs via
`build-slot.sh e2e` with the launcher `GAME`/`CTL` env, headless.

| Step | Result |
|---|---|
| probe | write surface + `/data get entity @s Air` oracle both present — `evidence/airrefill/PROBE.md`; in-game red on 0.1.2: bare 210, hat 148, `FAIL`/`EXIT:1` |
| unit red | 8 × E0425, exit 101 — `runtime-air-red.log` |
| `cargo test --offline` | **13 passed, 0 failed** — `sdk-test-airrefill.log` |
| `cargo fmt` (local slot) | exit 0 — `sdk-fmt-airrefill.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings — `sdk-clippy-airrefill.log` |
| build ×2 | byte-identical, **52,772 B**, sha256 `bf8150a556908904c0291248fce189645d25b130e8c00d15839783a1f914fd49`, 58 entries — `build1-airrefill.log`/`build2-airrefill.log` |
| `cargo horizon-mod check` (+`--json`) | `native-1/11cd443…/e59da909…`, exit 0 — `sdk-check-airrefill.log` |
| `cargo horizon-mod fits --build 11cd443…` | `11cd443  made for`, exit 0 — `sdk-fits-airrefill.log` |
| package verifier | `verify-sdk-package.py` **1/1, exit 0**; runtime byte-identical `88dd505796ec` |
| launcher build | `native-11cd443-beb58f371e26`, allthearcanistgear 0.1.3 compiled, exit 0 — `launcher-build-airrefill.log`; `native-mods-airrefill.json` (sha256 `27d45389…`) |
| e2e `LEG=air` | **PASS + EXIT:0** — bare 210 → hat **300** — `e2e-air.log` |
| e2e `LEG=air MODE=kineticoff` | **PASS + EXIT:0** — bare 211 → hat 155 (stays drained) — `e2e-air-kineticoff.log` |
| e2e `LEG=air SELFTEST=air` | **FAIL + EXIT:1** — inverted expectation 299, got 300 — `e2e-air-selftest.log` |
| e2e default | **PASS + EXIT:0** — `e2e-default.log` |
| e2e `MODE=kineticoff` | **PASS + EXIT:0** — `e2e-kineticoff.log` |
| e2e `SELFTEST=1` | **FAIL + EXIT:1** — inverted boots assertion — `e2e-selftest.log` |
| e2e `LEG=defence` | **PASS + EXIT:0** — `e2e-defence.log` |
| e2e `LEG=defence SELFTEST=defence` | **FAIL + EXIT:1** — inverted hat armour — `e2e-defence-selftest.log` |

Vision: none — all legs headless, no screenshot taken; no visual claim made.
Every air assertion is a parsed `/data get entity @s Air` value through
`horizon-ctl`, with the bare-headed differential and the kinetic-off
differential in the same legs.

Delivered: `allthearcanistgear.hmod` (0.1.3) at the port root, 52,772 B,
sha256 `bf8150a556908904c0291248fce189645d25b130e8c00d15839783a1f914fd49`.
No push, no registry edit; the orchestrator appends 0.1.3 to PR #1879.

## Next slice

Probe the last unproven implemented rule: **fly-into-wall** (coverage row
"fly-into-wall (hat) | not ported in e2e"). The rule is wired
(`cancels_damage` on `minecraft:fly_into_wall`, hat + `prevent_kinetic`) and
unit-tested, but no parsed in-game oracle was found in slice 1. First probe
whether Horizon can produce the hit at all — `/damage @s 5
minecraft:fly_into_wall` through `ctl command`, and a real collision (flight
or sprint-jump into a stone wall) — reading parsed health from `ctl effects`
each time; stop `blocked(no-flyintowall-oracle)` if neither reproduces a
bare-headed hurt. If it reproduces, the proof is: bare-headed collision →
health below 20, worn allthemodium hat → health 20, `MODE=kineticoff`
differential back below 20, `SELFTEST=flyintowall` inverting the hat value
to `EXIT:1`. It fits the same `logic` tier and the same hat gate; no new
hook is needed either way.

The **perk family** stays `blocked(no-curios-slot)`: at `11cd443`,
`surface.json` mentions `curios:` only as example slot-group names
(`curios:ring`) in generic equipment docs, and `PerkUtil` not at all. When a
real Curios slot-level surface lands, the cheapest first assertion remains
`VitalityPerk`'s `+2 × slotValue` `MAX_HEALTH` modifier read with
`/attribute @s minecraft:max_health get` (empty-slot control = 20, worn piece
= the artefact value, `SELFTEST=perk` inverting one tier).

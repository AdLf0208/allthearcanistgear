# allthearcanistgear — slices 1–2: protection + data-only defence attributes

| | |
|---|---|
| Pack row | All The Arcanist Gear, `content`, tier `logic`, core, P0 |
| Mod version | 1.21.1-21.3.2 (`allthearcanistgear-1.21.1-21.3.2.jar`, 375,904 B, kept in `../_shared/licence-cache/`) |
| Upstream | <https://github.com/Jarva/All-The-Arcanist-Gear>, default branch `main`, tree `0c15d90b18b54f6ea11fe9c92636145f9e090e96`; author **Jarva** |
| Licence | **LGPL-3.0-or-later** — the repo `LICENSE` says "either version 3 … or (at your option) any later version", the jar's `neoforge.mods.toml` says `license = "LGPLv3"`, and there is **no** ARR asset clause. Rank 1, publishable under the same licence with the complete source; `LICENSE` and `LICENSE-NOTICE.md` ship inside the package. |
| Pin | SDK `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`, mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3 (0.1.2 re-cut; 0.1.3 air-refill wiring; slice 5 fly-into-wall evidence only, package unchanged; 0.1.0/0.1.1 were built at the retired `0a875da…`) |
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
| fly-into-wall (hat) | tested | slice 5: bare `/damage @s 5 minecraft:fly_into_wall` → health **15** (`ctl effects` and `ctl state` agree), worn allthemodium hat → **20**, `MODE=kineticoff` → **15**, `SELFTEST=flyintowall` inverted → `EXIT:1`; `e2e-flyintowall*.log`. Real routes also probed: ground sprint / sprint-jump into a stone wall stops at x=5.7 with health 20, and elytra `FallFlying` never engages through ctl (0b at every sample, including provably airborne; `/data merge` refused for players) — `evidence/flyintowall/probe*.log` |
| four threads + perks (flight, spectral sight, truesight, vitality) | blocked(no-curios-slot) | re-gated slice 6 at `11cd443`, again at `7ec3f5b` in slice 7: `PerkUtil`/`perk`/`slot_level` 0 hits (grep exit 1) in surface.json + api-source; near-misses exist but do not express the slot - `ItemPlace::Mod`/`PlaceProvider` is storage only, `SlotChangeEvent` is recorded `none`, and a named group (`curios:ring`) modifier does not apply today |
| four spell books + `BlockBreakMixin` | blocked(no-spellbook-component) | re-gated slice 6 and again at `7ec3f5b` (slice 7): `spell_book`/`spellbook`/`caster`/`ars_nouveau` 0 hits (grep exit 1) at `11cd443`; AllTheModium `BlockBreak` remains ARR/`not-needed` |
| 4 apparatus recipes | blocked(no-apparatus-recipe-type) | re-gated slice 6 and again at `7ec3f5b` (slice 7): `apparatus`/`enchanting_apparatus` 0 hits (grep exit 1) at `11cd443`; generic `register_recipe_type` exists but there is no apparatus type, block entity or menu, and the parent port excludes the apparatus |
| 19 smithing recipes | not ported | ingredients are unported AllTheModium/Ars Nouveau items and the `perk_tier` ingredient is code (recipe census re-derived in slice 11: 24 recipe files = 19 smithing + 4 apparatus + 1 creative spell book) |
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

## Slice 5 — fly-into-wall proven in game (evidence only, package unchanged)

Changelog: none. No behaviour or package source changed: the delivered
package is byte-identical to 0.1.3 (`allthearcanistgear.hmod`, 52,772 B,
sha256 `bf8150a556908904c0291248fce189645d25b130e8c00d15839783a1f914fd49`),
`src/runtime.rs` and `src/lib.rs` are untouched, and only `tools/e2e.sh`
gained a `LEG=flyintowall` scenario plus this record. Per the
evidence-only ruling this is not a version: no bump, nothing published by
this slice, and the orchestrator keeps the 0.1.3 record on PR #1879.

### Probe first (both routes, bare player, parsed health)

Evidence: `evidence/flyintowall/probe-flyintowall.log` and
`evidence/flyintowall/probe3-flyintowall.log` (probe 2's 25-tick fall
landed before activation and was discarded as flawed timing). Every
health below is parsed from **both** `ctl effects` (`.health`) and
`ctl state` (`.player.health`); they agree at every sample.

- **R1 `/damage` route — reproduces.** Bare-headed survival:
  `damage @s 5 minecraft:fly_into_wall` (reply: `Applied 5.0 damage to
  Player…`) reads health **20 → 15**; amount 10 reads **20 → 10**; heal
  restores 20 each time. So a deterministic oracle exists and this slice
  is **not** `blocked(no-flyintowall-oracle)`.
- **R2 ground collision — does not hurt (vanilla-correct).** Sprint and
  sprint-jump (`ctl move forward 3`) east into a stone wall at x=6: the
  player stops at x=5.7 (the wall face) with health **20** in both
  routes. Non-gliding locomotion produces no fly-into-wall hit.
- **R3 elytra glide — cannot be engaged through ctl.** Elytra equipped
  on the chest, head bare: key taps, held space, `move --jump`, and
  `move --jump --sprint` were all attempted while provably airborne
  (probe 3 sample: y=226.7, velocity y=-1.30, `on_ground=false`, health
  20), yet `/data get entity @s FallFlying` read **0b** at every sample
  before, during, and after each attempt, and `data merge entity @s
  {FallFlying:1b,…}` is refused for a player (`Unable to modify player
  data`). The hurts seen during the glide attempts are landing falls
  (positions on the y=201 floor, fractional health 12.58 once), not
  fly-into-wall. The engine producer itself exists for fall-flying
  bodies at the pin (`motion.rs` `travelFallFlying` →
  `fly_into_wall_damage((before-after)*10-3)` with damage id
  `minecraft:fly_into_wall`; the mob path is pinned by
  `h169_added_actual_wall_collision_uses_mob_damage_source`), but the
  headless ctl player cannot be put into `FallFlying` by any route
  tried, so the real-glide route is recorded as not reproduced via ctl
  rather than claimed.

### Proof leg (`LEG=flyintowall`, the R1 route)

Same rig shape as the other damage legs (flat stone floor, survival,
`damage @s 5 minecraft:fly_into_wall`, 22-tick wait, health parsed from
`ctl effects`):

| Leg | Result |
|---|---|
| bare head | health **15** (exact 5 damage, probe-measured) |
| worn allthemodium hat, default flags | health **20** — the hat cancels the hit, which also proves the hook receives the exact `minecraft:fly_into_wall` source (a fall relabel would be the boots' gate, not the hat's) |
| worn hat, `MODE=kineticoff` | health **15** — upstream gates this branch on `prevent_kinetic` alone |
| `SELFTEST=flyintowall` | `FAIL` + `EXIT:1` — inverted assertion expected a hurt at health 20 |

Logs: `evidence/flyintowall/e2e-flyintowall.log` (PASS/EXIT:0),
`e2e-flyintowall-kineticoff.log` (PASS/EXIT:0),
`e2e-flyintowall-selftest.log` (FAIL/EXIT:1).

### Verification (slice 5)

Scoped steps exactly as the airrefill slice: `test` / `lint` / `build` /
`check` via `build-slot.sh run` (forwarded to the remote runner), `fmt`
local with `BUILD_LOCAL=1`, launcher build via `build-slot.sh run
--step build` local, game legs via `build-slot.sh e2e` with
`BUILD_LOCAL=1` and the launcher `GAME`/`CTL` env, headless. Logs in
`evidence/flyintowall/` (`run-ladder.sh`, `run-flyintowall-legs.sh`,
`run-remaining-legs.sh`).

| Step | Result |
|---|---|
| `cargo test --offline` | exit 0 (forwarded; tree carries the unchanged **13 tests** — 12 runtime + 1 glue) — `sdk-test.log`, `ladder-summary.log` |
| `cargo fmt --check --manifest-path …` (local slot) | exit 0 — `sdk-fmt.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings — `sdk-clippy.log` |
| build ×2 | byte-identical, **52,772 B**, sha256 `bf8150a5…f914fd49` — `build1.log`/`build2.log` |
| `cargo horizon-mod check` (+`--json`) | `native-1/11cd443…/e59da909…`, exit 0 — `sdk-check.log` |
| `cargo horizon-mod fits --build 11cd443…` | `11cd443  made for`, exit 0 — `sdk-fits.log` |
| package verifier | `verify-sdk-package.py` **1/1, exit 0** — `verify-sdk-package.log` |
| launcher build | `native-11cd443-beb58f371e26`, allthearcanistgear 0.1.3 compiled, exit 0 — `launcher-build.log` |
| e2e `LEG=flyintowall` | **PASS + EXIT:0** — bare 15, hat 20 |
| e2e `LEG=flyintowall MODE=kineticoff` | **PASS + EXIT:0** — hat hurt at 15 |
| e2e `LEG=flyintowall SELFTEST=flyintowall` | **FAIL + EXIT:1** — inverted hat assertion at health 20 |

| e2e `LEG=air` | **PASS + EXIT:0** — bare drains, hat restores 300 |
| e2e `LEG=air MODE=kineticoff` | **PASS + EXIT:0** — air stays drained, kinetic off |
| e2e `LEG=air SELFTEST=air` | **FAIL + EXIT:1** — expected 299, got 300 |
| e2e default | **PASS + EXIT:0** — all protections as before |
| e2e `MODE=kineticoff` | **PASS + EXIT:0** — hat does not cancel drown, kinetic off |
| e2e `SELFTEST=1` | **FAIL + EXIT:1** — inverted boots assertion at health 20 |
| e2e `LEG=defence` | **PASS + EXIT:0** — 12 exact values + capped full sets |
| e2e `LEG=defence SELFTEST=defence` | **FAIL + EXIT:1** — expected armour 5, got 4.0 |

Vision: none — all legs headless, no screenshot taken; no visual claim
made. Every fly-into-wall assertion is a parsed health value through
`horizon-ctl`, with the bare-headed and kinetic-off differentials in the
same legs.

## Slice 6 — re-gate at `11cd443` (audit only, package unchanged)

Changelog: none. No source changed: `allthearcanistgear.hmod` stays 0.1.3,
52,772 B, sha256 `bf8150a556908904c0291248fce189645d25b130e8c00d15839783a1f914fd49`,
and runtime.rs stays byte-identical (`88dd505796ec`). This is an evidence
slice, not a version. Full report: `var/migration/slice-allthearcanistgear-regate.md`;
grep log: `evidence/regate/grep-surface.log` (script `evidence/regate/run-grep.sh`,
surface.json sha256 `6a64c076...bbe2e2`). The api-source is unpacked as
`ports/_shared/sdk/11cd443/crates/`; a first grep against the non-existent
`api-source/` path (exit 2, `grep-surface-wrongpath.log`) was superseded.

Fresh grep verdicts at `11cd443` (surface.json + crates/, exit codes in log):
`PerkUtil|perk`, `slot_level|SlotLevel`, `apparatus|enchanting_apparatus`,
`spell_book|spellbook`, `ars_nouveau|caster` all **exit 1 (zero hits)**;
positive controls (`max_health`, `recipe_type`) exit 0. Two near-misses are
present and were judged, not missed:

- `ItemPlace::Mod` / `ItemsRegistrar::place_provider` exists — a mod-owned
  storage backend. It is not a Curios slot: no slot registry or level
  (`slot_level` exit 1), both `SlotChangeEvent` entries are recorded
  `none (Curios' SlotChangeEvent)`, and a named equipment group such as
  `curios:ring` is storage only (`surface.json:156381`: evaluators match
  vanilla groups today, so the modifier does not apply). Wiring
  `VitalityPerk` would mean building a Curios clone (thread items, provider
  storage, equip menu, level gating, perk counting) — machines-tier scope,
  not the cheapest logic member. `blocked(no-curios-slot)` stands.
- Generic `register_recipe_type` exists, but no `enchanting_apparatus` type
  and no apparatus machine in SDK or parent port; inert alone.
  `blocked(no-apparatus-recipe-type)` and `blocked(no-spellbook-component)`
  stand. The slice-1 wording "curio 0 hits" is superseded by this section
  at `11cd443`.

### Verification (slice 6)

BUILD_LOCAL unset forwarded first per step (`evidence/regate/run-ladder.sh`).
Scoped-local was used for exactly two steps, each after its logged forwarded
failure: `fmt` (forwarded rc=1, local rc=0) and launcher `build` (forwarded
rc=127, local rc=0). Test, clippy, build ×2, check and fits all forwarded
exit 0; build ×2 byte-identical to 0.1.3; launcher tag
`native-11cd443-beb58f371e26` unchanged. All 11 game legs re-ran forwarded
first with no scoped-local retry — default/kineticoff/defence/air/
flyintowall PASS + `EXIT:0`, the four inverted legs FAIL + `EXIT:1` —
`evidence/regate/e2e-*.log`. Vision: none, all legs headless.

## Next slice

Re-gate the blocked families at the next pin before any new code, watching
for these exact symbols: a named equipment slot group whose modifier
applies, a stamped `SlotChangeEvent` equivalent, any `slot_level` term,
`PerkUtil`/`countForPerk`, an `enchanting_apparatus` recipe type with a
machine surface, or a spell-book component. If the slot-with-level surface
lands, the cheapest member is `VitalityPerk` (below); until then every
implemented rule is proven in game and a stopped report naming the gaps is
a complete result. If a surface has landed, wire the cheapest family
member behind it — `VitalityPerk`'s `+2 × slotValue`
`MAX_HEALTH` modifier read with `/attribute @s minecraft:max_health get`
(empty-slot control = 20, worn piece = the artefact value,
`SELFTEST=perk` inverting one tier) — in the same `logic` tier spirit;
if none has, record the fresh grep evidence and keep the perk family
`blocked(no-curios-slot)`, spell books
`blocked(no-spellbook-component)`, and apparatus recipes
`blocked(no-apparatus-recipe-type)`. A stopped report naming the
present-day gaps is a complete result for this slice.

## Slice 7 — re-gate at `7ec3f5b` and re-cut 0.1.4 (hosted pipeline)

The campaign pin moved to `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` on
2026-12-14, and the delivered 0.1.3 package named the retired `11cd443`. The
first hosted run of the old tree (run `50197777870`) proved the re-cut is
required, not optional: the ladder was green (13 tests, clippy clean) but the
package step ended `EXIT:1` with `game build 11cd4438f… has no signed SDK
(release sdk-11cd4438f…: … status code 404)`. So this slice re-gates the
blocked families at the new pin and re-cuts the package as **0.1.4**.

### Re-gate (fresh greps at `7ec3f5b`)

Evidence: `evidence/regate-7ec3f5b/grep-surface.log` (script
`evidence/regate-7ec3f5b/run-grep.sh`; the earlier 02:56 audit of the same pin
is kept as `grep-surface.prior.log` and the two agree on every verdict),
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`,
api-source unpacked at `ports/_shared/sdk/7ec3f5b/crates/`.

| Family | Term(s) | surface.json | api-source | Verdict |
|---|---|---|---|---|
| Curios slot-with-level | `curios\|curio` | exit 0, doc text only (`curios:ring` as a caller-supplied place name; `item_attribute_modifier` doc: "Equipment evaluators only match vanilla group names, so the modifier is stored but does not yet apply") | exit 0, same doc text | absent as behaviour |
| | `slot_level\|SlotLevel` | exit 1 (0 hits) | exit 1 (0 hits) | absent |
| | `accessory` | exit 0 (`ItemPlace::Mod` / `PlaceProvider`) | exit 0 | storage only |
| PerkUtil | `PerkUtil\|perk_util\|countForPerk` | exit 1 | exit 1 | absent |
| | `perk` | exit 1 | exit 1 | absent |
| Apparatus recipe type | `apparatus\|enchanting_apparatus` | exit 1 | exit 1 | absent |
| Spell-book component | `spell_book\|spellbook\|SpellBook` | exit 1 | exit 1 | absent |
| | `ars_nouveau\|ArsNouveau` | exit 1 | exit 1 | absent |
| | `caster` | exit 1 | exit 1 | absent |
| Near-miss: place provider | `place_provider\|PlaceProvider` | exit 0 | exit 0 | storage backend only |
| Near-miss: slot change | `SlotChangeEvent` | exit 0, both entries read `none (Curios' SlotChangeEvent)` / `.Pre` | exit 0, `mod_slot_changed`/`mod_slot_will_change` are Horizon's own, fed only by the mod that owns the slot | no parent hook |
| Near-miss: recipe types | `register_recipe_type` | exit 0 (generic registrar) | exit 0 | generic, no apparatus |
| Near-miss: named slot group | `EquipmentSlotGroup\|equipment_slot_group`, `AttributeModifierSlot\|slot_group` | exit 0 (`NamedSlotGroup` type: "Equipment evaluators only match vanilla group names today, so a named group does **not** yet make its modifier apply; this is storage, not custom-slot behaviour") | exit 0 | does not apply |
| Positive controls | `max_health\|MAX_HEALTH`, `recipe_type\|RecipeType` | exit 0 | exit 0 | grep works |

Verdict: no watched surface landed at `7ec3f5b`. The perk family stays
`blocked(no-curios-slot)`, spell books `blocked(no-spellbook-component)` and
apparatus recipes `blocked(no-apparatus-recipe-type)`; there is no new family
to wire, so no new unit test is invented. What this slice changes is the pin
identity and the package bytes (re-cut), proved by the hosted ladder and the
in-game legs below.

### Re-cut

- `horizon-mod.toml`: version `0.1.3` → `0.1.4`, `[native].horizon`
  `11cd4438…` → `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` (mixins
  `e59da909…` unchanged); `Cargo.toml` version `0.1.4`; README heading 0.1.4.
- `tools/e2e.sh`: the shared-bin defaults move to `ports/_shared/bin/horizon-7ec3f5b/`,
  and the two inverted labels now carry the hosted workflow's marker
  `(selftest, must fail)` so the in-workflow SELFTEST leg is recognised as the
  intended inversion (a marker-less non-zero exit is never accepted).
- No `src/` change: `runtime.rs` and `lib.rs` are untouched from 0.1.3.

### Verification (hosted, run `50204423607`)

`test/github-actions-allthearcanistgear` at `efd7b2c` carried the exact slice
bytes; the run is
<https://github.com/AdLf0208/allthearcanistgear/actions/runs/50204423607>
(jobs: ladder success, e2e success). Logs mirrored under
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`.
Run history behind it: an earlier run of the old 0.1.3 tree (`50197777870`)
was green through the ladder and failed at the package step on the retired pin
(`game build 11cd4438… has no signed SDK … 404`); the 0.1.4 re-cut run
`50198937017` concluded FAILURE; the first 0.1.4 run (`50202027429`) was fully
green but packed the stale 0.1.3 README (the branch was prepared a moment
before the README heading moved), which `verify-sdk-package.py` caught as
`package matches the tree differs: README.md`. The README was committed to the
test branch and the package workflow re-run (`50204423607`), which supersedes
it: the delivered package is the one below.

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` — `fmt.log` |
| `cargo test` | **13 passed, 0 failed**, `EXIT:0` — `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | `EXIT:0`, **0 warnings** — `clippy.log` |
| package build ×2 | byte-identical (`BUILD_CMP=identical`), **52,771 B**, sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250` — `package-manifest.txt` |
| `cargo horizon-mod check` | `CHECK_EXIT=0` — `package-check.log` |
| `cargo horizon-mod fits --build 7ec3f5b…` | `7ec3f5b  made for`, `FITS_EXIT=0` — `package-fits.log` |
| launcher native-build | `native-7ec3f5b-e10945974a3e`, `EXIT:0` — `native-build.log` |
| e2e default | **PASS + `EXIT:0`** — `e2e-human.log` |
| e2e inverted `SELFTEST=1` | **FAIL + `EXIT:1`** at `(selftest, must fail)` — `e2e-selftest.log` |

The delivered package was verified against the hosted manifest and deployed by
`gh-slice.sh mirror`: `ports/allthearcanistgear/allthearcanistgear.hmod`
(52,771 B, sha256 `0c9a6771…e0250`; `package-deployed.txt`).

Visual: headless (the harness launches the game with `--headless` and takes no screenshots; it has no `--offscreen` leg), no frames, no visual claim

CI: backend=github (push-triggered hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; no `gh-slice.sh dispatch` routing was involved, so this run has no `ROUTE_DECISION` line); single backend: no other backend tried

## Slice 8 — top-up re-dispatch re-gate at `7ec3f5b` (evidence only, package unchanged)

Changelog: none. This dispatch repeated slice 7's blocked-family re-gate at the same pin
(`7ec3f5b`; no pin move since). No watched surface landed, so no family was wired, no unit
test was invented, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.
`horizon-mod.toml`/`Cargo.toml` already read 0.1.4 at `7ec3f5b`; the registry `main` entry
already carries 0.1.4 (owners `["AdLf0208"]`) and there is no open PR for the id.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup/grep-surface.log` (sha256
`a2d8abc533ce61e4a600d1b6f5fad8789a05a8ebe1cc17eb3beb970e67d7b5a9`), script `run-grep.sh`,
verdicts `VERDICT.md`; surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (the same surface
slice 7 read), api-source `ports/_shared/sdk/7ec3f5b/crates/`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists but no reader outside `horizon-mod-vocab`: the doc says evaluators match vanilla group names today, so the modifier is stored and does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; `mod_slot_changed`/`mod_slot_will_change` are fed only by the mod that owns the slot, and `living_equipment_change` is a vanilla equipment event, not an accessory slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits (generic `register_recipe_type` exists, inert alone) |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived from the cached jar
(`allthearcanistgear-1.21.1-21.3.2.jar`, sha256 `4f047043…ddf3b`, 223 entries): 20 item
models (12 armour, 4 spell books, 4 threads) and 26 recipes, 4 of them
`enchanting_apparatus`. The coverage table above is unchanged: every family keeps its
recorded state.

No new hosted run was dispatched: the product bytes are unchanged and the delivered
package's hosted proof at this pin (run 50204423607: ladder+e2e green, 13 tests, package x2
identical, check/fits exit 0, e2e PASS/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`) still
applies. The route at re-gate time was groundbox at 4/4 capacity
(`ROUTE_EST_SECONDS=600`), so a byte-identical rerun would only queue on a saturated
backend.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only re-gate dispatched no new run because no product bytes changed and the route was groundbox at 4/4 capacity; that run predates dispatch routing, so it has no `ROUTE_DECISION` line); single backend: no other backend tried

## Slice 9 — top-up re-dispatch (2026-12-18, third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. No pin move since slice 8 (campaign pin still
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, no product byte
changed. `src/` untouched; the delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending ->
dispatchable`); `dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`);
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the
id (`gh pr list --search "allthearcanistgear in:title"` -> `[]`).

Pin watch: `check-pin-updates.py` exit 2 reports the upstream tip `7da7e25c7480` **1600
commits ahead** of the campaign pin. The campaign pin is an owner ruling (`AGENTS.md`), so
this slice re-gates at `7ec3f5b` only; adopting the tip needs a repin audit, not a top-up.
The pin checkout is unchanged: surface.json sha256 `1bb50067…d7b463`, the same file slices 7
and 8 read.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup2/grep-surface.log` (sha256
`59b243abeea1e21e1173d34df2fcf8510a5e885a94af6a86c703dd00fcc49f1e`), script `run-grep.sh`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists, storage only (evaluators match vanilla group names today) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item models (12 armour + 4 spell books + 4 threads) and
26 recipes, 4 of them `enchanting_apparatus`. The coverage table above is unchanged.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted
proof at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`),
mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`.
A byte-identical rerun would prove the same bytes again on a shared runner.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; that run predates dispatch routing, so it has no `ROUTE_DECISION` line); single backend: no other backend tried

## Next slice (after slice 9)

Re-gate again only at the next pin move, with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component). If the slot-with-level surface lands, wire the cheapest member,
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier, and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` -> the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 10 — top-up re-dispatch (2026-12-18, fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0; `dispatch-gate.py` exit 6 (`OURS on main …
publish an Update, never an Add`); registry `main` newest record **0.1.4** (sha256 `0c9a6771…e0250`,
owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id.
`precheck-mod.py` exits 3 with its generic registry warning, which is the owned-entry case here,
not a duplicate.

Pin watch: `check-pin-updates.py` exit 2, upstream tip `7da7e25c7480` **1600 commits ahead**; the
campaign pin is an owner ruling, so no repin in a top-up (`evidence/regate-7ec3f5b-topup3/pin-watch.log`).
surface.json sha256 `1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup3/grep-surface.log` (sha256
`f047ff6535ed9c9e596c4c8b0d87b9661e3f66a84abf49df2ce1beb61387854b`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (broad `slot.{0,30}level` hits are anvil/menu prose) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; doc says evaluators match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived from the cached jar (223 entries): 20 item models (12 armour + 4 spell
books + 4 threads) and 26 recipes, 4 of them `enchanting_apparatus`. The coverage table above is
unchanged.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was Sengi at 38/8 with Groundbox at 19/4 (48 active jobs ≥ the 20 limit), so a
byte-identical rerun would only queue on a saturated backend.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; that run predates dispatch routing, so it has no `ROUTE_DECISION` line); single backend: no other backend tried

## Next slice (after slice 10)

Re-gate at the next pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is already 1600 commits ahead, so a repin audit may
come first. If the slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue`
`MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 11 — top-up re-dispatch (2026-12-18, fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending ->
dispatchable`); `dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`);
`precheck-mod.py` exit 3 with its generic registry warning, which is the owned-entry case here,
not a duplicate; registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4**
(published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package;
**no open PR** for the id (`gh pr list -R horizon-rust/horizon-mods --state open --search
'allthearcanistgear in:title'` -> `[]`).

Pin watch: `check-pin-updates.py` exit 3 this pass (`HTTP Error 403: rate limit exceeded`;
`evidence/regate-7ec3f5b-topup4/pin-watch.log`). The last reachable reading (slice 10) had the
upstream tip `7da7e25c7480` 1600 commits ahead; the campaign pin is an owner ruling, so a top-up
re-gates at `7ec3f5b` only. surface.json sha256 `1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup4/grep-surface.log` (sha256
`315e8a9fee2866ea7a757f26c45476bf07109bc8b32878afa3b6fb6dacdc0bdf`), script `run-grep.sh`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (broad `slot.{0,30}level` hits are anvil/menu prose) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; the doc says evaluators match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item models (12 armour + 4 spell books + 4 threads) and
**24 recipe files** — 19 smithing, 4 `enchanting_apparatus`, 1 creative spell book (the earlier
"26 recipes" count included the two directory entries; the coverage row is corrected). The rest
of the coverage table is unchanged.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was saturated (`gh-slice.sh route`: GH_ACTIVE_JOBS=56, GH_HOSTED_ACTIVE_RUNS=40,
THIRD_PARTY_ACTIVE_RUNS=43, Sengi 35/8, Groundbox 17/4, GH_CONCURRENT_LIMIT=20), so a
byte-identical rerun would only queue.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; that run predates dispatch routing, so it has no `ROUTE_DECISION` line); single backend: no other backend tried

## Next slice (after slice 11)

Re-gate at the next pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is already 1600 commits ahead per the last reachable
reading, so a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 12 — top-up re-dispatch (2026-12-18, sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip `7da7e25c7480` **1600 commits ahead** (mixins
tip `4b21053b4915` against the pin's `e59da909`); the campaign pin is an owner ruling, so a top-up
re-gates at `7ec3f5b` only. surface.json sha256 `1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup5/grep-surface.log` (sha256
`2befecaf6a4eb360196a6738205e0be81109be05649dc545adedf511feaaf6d6`), script `run-grep.sh`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says `slot` is `Any` for such an entry and readers use `named_slot`, while equipment evaluators match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 smithing, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book. The coverage table above is unchanged.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was saturated (`gh-slice.sh route`: GH_ACTIVE_JOBS=47 ≥ limit 20, Sengi 33/8,
Groundbox 15/4, Cloudflare ineligible for slice kinds), so a byte-identical rerun would only queue.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; that run predates dispatch routing, so it has no `ROUTE_DECISION` line); single backend: no other backend tried

## Next slice (after slice 12)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1600 commits ahead, so a repin audit may come
first. If the slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue`
`MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 13 — top-up re-dispatch (2026-12-18, seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip `7da7e25c7480` **1600 commits ahead** (mixins
tip `4b21053b4915` against the pin's `e59da909`); the campaign pin is an owner ruling, so a top-up
re-gates at `7ec3f5b` only. surface.json sha256 `1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup6/grep-surface.log` (sha256
`71fd2b867cec3c988e4b6a0cf9f5f8c88a47ff76694056c8a59cbfa6b3fbcbd0`), script `run-grep.sh`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says `slot` is `Any` for such an entry and readers use `named_slot`, while equipment evaluators match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 smithing, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book. The coverage table above is unchanged.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was saturated (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
GH_ACTIVE_JOBS=41 >= limit 20, Sengi 35/8, Groundbox 15/4, Cloudflare ineligible for slice kinds;
`ROUTE_RATIONALE` picked groundbox fourth at its capacity, `ROUTE_EST_SECONDS=600`), so a
byte-identical rerun would only queue.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; a dispatch at re-gate time would have routed to groundbox at 15/4 capacity per ROUTE_RATIONALE, and the existing run predates dispatch routing so it has no ROUTE_DECISION line); single backend: no other backend tried

## Next slice (after slice 13)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1600 commits ahead, so the orchestrator may run a
repin audit first. If the slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue`
`MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 14 — top-up re-dispatch (2026-12-18, eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).

Pin watch: `check-pin-updates.py` exit 3 this pass (`HTTP Error 403: rate limit exceeded`). The last
reachable reading (slice 12) had the upstream tip `7da7e25c7480` 1600 commits ahead (mixins tip
`4b21053b4915`); the campaign pin is an owner ruling, so a top-up re-gates at `7ec3f5b` only.
surface.json sha256 `1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup7/grep-surface.log` (sha256
`7c693d50ed52f2fef8af3713ae0b2f86bf0c20643c3c6623035b763a5ce65188`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 smithing, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book (read with `unzip -p`). The coverage
table above is unchanged.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was saturated (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=groundbox`, GH_ACTIVE_JOBS=48 >= limit 20, Sengi 33/8, Groundbox 13/4, Cloudflare
ineligible for slice kinds, `ROUTE_EST_SECONDS=600`), so a byte-identical rerun would only queue.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; a dispatch at re-gate time would have routed to groundbox at 13/4 capacity per ROUTE_RATIONALE, and the existing run predates dispatch routing so it has no ROUTE_DECISION line); single backend: no other backend tried

## Next slice (after slice 14)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1600 commits ahead, so the orchestrator may run a
repin audit first. If the slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue`
`MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 15 — top-up re-dispatch (2026-12-18, ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).

Pin watch: `check-pin-updates.py` exit 3 this pass (`HTTP Error 403: rate limit exceeded`). The last
reachable reading (slice 12) had the upstream tip `7da7e25c7480` 1600 commits ahead (mixins tip
`4b21053b4915`); the campaign pin is an owner ruling, so a top-up re-gates at `7ec3f5b` only.
surface.json sha256 `1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup8/grep-surface.log` (sha256
`4ae17bdbef8d547b8c9fb446c62481f95d1834255fb509a5fca7903441c8bd14`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 smithing, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book. The coverage table above is unchanged.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was saturated (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_RATIONALE=sengi third`, GH_ACTIVE_JOBS=50 >= limit 20, Sengi 36/8, Groundbox 21/4, Cloudflare
ineligible for slice kinds, `ROUTE_EST_SECONDS=600`), so a byte-identical rerun would only queue.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; a dispatch at re-gate time would have routed to sengi third at 36/8 capacity per ROUTE_RATIONALE, and the existing run predates dispatch routing so it has no ROUTE_DECISION line); single backend: no other backend tried

## Next slice (after slice 15)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1600 commits ahead, so the orchestrator may run a
repin audit first. If the slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue`
`MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 16 — top-up re-dispatch (2026-12-18, tenth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup9/gate.log`.

Pin watch: `check-pin-updates.py` exit 3 this pass (`HTTP Error 403: rate limit exceeded`). The last
reachable reading (slice 12) had the upstream tip `7da7e25c7480` 1600 commits ahead (mixins tip
`4b21053b4915`); the campaign pin is an owner ruling, so a top-up re-gates at `7ec3f5b` only.
surface.json sha256 `1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup9/grep-surface.log` (sha256
`b2c316580931c1167916aa3f20fdc08de468d35727097dd4741f8de295cb3d81`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 smithing (`neoforge:mod_loaded` wrapper), 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book.
The coverage table above is unchanged: no family was wired, no unit test was invented, `src/` is
untouched.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was saturated (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=sengi`, GH_ACTIVE_JOBS=45 >= limit 20, Sengi 24/8, Groundbox 16/4, Cloudflare
ineligible for slice kinds, `ROUTE_EST_SECONDS=600`; `evidence/regate-7ec3f5b-topup9/route.log`),
so a byte-identical rerun would only queue.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; a dispatch at re-gate time would have routed to sengi third at 24/8 capacity per ROUTE_RATIONALE, and the existing run predates dispatch routing so it has no ROUTE_DECISION line); single backend: no other backend tried

## Slice 17 — top-up re-dispatch (2026-12-19, eleventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup10/gate.log` (+ `registry-main.toml`,
`registry-pr.log`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip `55f0a9075356` **1660 commits ahead** (mixins
tip `4b21053b4915` against the pin's `e59da909`); the campaign pin is an owner ruling, so a top-up
re-gates at `7ec3f5b` only (`evidence/regate-7ec3f5b-topup10/pin-watch.log`). surface.json sha256
`1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup10/grep-surface.log` (sha256
`c1cd40147e3a0c988bfe85c9e1fc944e93948bf4323667335e7609b7d85a5472`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 smithing (`neoforge:mod_loaded` wrapper), 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(types read with `unzip -p`). The coverage table above is unchanged: no family was wired, no unit
test was invented, `src/` is untouched.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was GitHub queued fallback (`gh-slice.sh route allthearcanistgear --kind full
--dry-run`: `ROUTE_BACKEND=github`, `ROUTE_RATIONALE=GH queued: active 21 >= limit 20; Cloudflare
ineligible (platform boundary); Sengi at capacity (active 6/8; queued 6); Groundbox at capacity
(active 5/4; queued 1); CircleCI token invalid/suspended`, `ROUTE_EST_SECONDS=600`;
`evidence/regate-7ec3f5b-topup10/route.log`), so a byte-identical rerun would only queue.

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose GitHub queued fallback with active 21 >= limit 20 per ROUTE_RATIONALE, and the existing run predates dispatch routing so it has no ROUTE_DECISION line); single backend: no other backend tried

## Next slice (after slice 17)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1660 commits ahead per this pass's reading, so the
orchestrator may run a repin audit first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 18 — top-up re-dispatch (2026-12-19, twelfth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup11/gate.log` (+ `registry-main.toml`,
`registry-pr.log`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip **1661 commits ahead** (mixins tip
`4b21053b4915` against the pin's `e59da909`) and the watcher adds "hook/worldgen files changed - run
the repin audit before dispatching"; the campaign pin is an owner ruling, so a top-up re-gates at
`7ec3f5b` only and a repin audit is the orchestrator's call
(`evidence/regate-7ec3f5b-topup11/pin-watch.log`). surface.json sha256 `1bb50067…d7b463` unchanged
since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup11/grep-surface.log` (sha256
`a6d1a781726df85b7b3ec78eee9e65fd01c06fd0eb30d1815b9114e60c45febe`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 smithing (`neoforge:mod_loaded` wrapper), 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book.
The coverage table above is unchanged: no family was wired, no unit test was invented, `src/` is
untouched.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was groundbox fourth (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=groundbox`, GH_ACTIVE_JOBS=20 >= limit 20, Sengi 6/8, Groundbox 0/4, Cloudflare
ineligible for slice kinds, `ROUTE_EST_SECONDS=600`;
`evidence/regate-7ec3f5b-topup11/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose groundbox fourth at 0/4 capacity per ROUTE_RATIONALE, and the existing run predates dispatch routing so it has no ROUTE_DECISION line); single backend: no other backend tried

## Next slice (after slice 18)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1661 commits ahead per this pass's reading and the pin
watcher flags hook/worldgen changes, so the orchestrator may run a repin audit first. If the
slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and
prove it in game: empty slots -> `/attribute @s minecraft:max_health get` parses **20**, the worn
`thread_vitality` reads the artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`.
Until then the blocked verdicts stand and no dead code is added.

## Slice 19 — top-up re-dispatch (2026-12-19, thirteenth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup12/gate.log` (+ `registry-main.toml`, `registry-pr.log`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip `66f5deab32b8` **1661 commits ahead** (mixins
tip `4b21053b4915` against the pin's `e59da909`) and the watcher flags hook/worldgen files changed -
run the repin audit before dispatching; the campaign pin is an owner ruling, so a top-up re-gates at
`7ec3f5b` only and a repin audit is the orchestrator's call
(`evidence/regate-7ec3f5b-topup12/pin-watch.log`). surface.json sha256 `1bb50067…d7b463` unchanged
since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup12/grep-surface.log` (sha256
`48098a4b3d2442d5449f982938712bdbd78d9df806ac1326754079e8e227bb3d`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 smithing (`neoforge:mod_loaded` wrapper), 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book.
The coverage table above is unchanged: no family was wired, no unit test was invented, `src/` is
untouched.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50204423607 (ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50204423607/`. The route at
re-gate time was GitHub primary (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, `ROUTE_RATIONALE=github primary (pipeline order: 1 GitHub Actions, 2
Cloudflare Builds, 3 Sengi, 4 Groundbox, 5 CircleCI; GH active 19/20, GH core 83%)`,
`ROUTE_EST_SECONDS=600`; `evidence/regate-7ec3f5b-topup12/route.log`), so a byte-identical rerun
would only queue a run that proves the same bytes again.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50204423607 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` primary at GH active 19/20 per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 19)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1661 commits ahead per this pass's reading and the pin
watcher flags hook/worldgen changes, so the orchestrator may run a repin audit first. If the
slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and
prove it in game: empty slots -> `/attribute @s minecraft:max_health get` parses **20**, the worn
`thread_vitality` reads the artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`.
Until then the blocked verdicts stand and no dead code is added.

## Slice 20 — top-up re-dispatch (2026-12-19, fourteenth pass): hosted re-gate at `7ec3f5b`, README-drift fix, package unchanged

Changelog: none. The campaign pin did not move (still
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`. This pass additionally re-proved
it hosted at the pin: the final run reproduced that exact sha256 after a README-drift fix on the
test branch.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup13/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-pr.log`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip `66f5deab32b8` **1661 commits ahead** (mixins
tip `4b21053b4915` against the pin's `e59da909`) and the watcher flags hook/worldgen files changed -
run the repin audit before dispatching; the campaign pin is an owner ruling, so a top-up re-gates at
`7ec3f5b` only and a repin audit is the orchestrator's call
(`evidence/regate-7ec3f5b-topup13/pin-watch.log`). surface.json sha256 `1bb50067…d7b463` unchanged
since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup13/grep-surface.log` (sha256
`6b4eb88ed6e3af3318dde18d4e349b2bcbf94d1e4c31489e355bdd8a8ee47517`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book.
The coverage table above is unchanged: no family was wired, no unit test was invented, `src/` is
untouched.

### Hosted evidence (this pass)

Route at dispatch: `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04` (GitHub
primary at GH_ACTIVE_JOBS=17/20, GH core 97%; no other backend tried).

- **Run `50406890911`** (branch `c94a77f`, the prepare commit): ladder success, e2e success, but the
  package came back 52,771 B sha256 `98af3765…c5079685` and `verify-sdk-package.py` flagged
  `package matches the tree differs: README.md` - the test branch carried the author repo's 0.1.3
  README while the port tree has 0.1.4. Per the README-drift rule the port's `README.md` was committed
  to the test branch (`e03d8de`) and the workflow re-run. That run is superseded, not delivered.
- **Run `50408590315`** (branch `e03d8de`, the delivered proof; `ROUTE_DECISION backend=github
  kind=full runner_label=ubuntu-24.04`, admission `github-ok (running 14/20 queued 0/20)`):
  `fmt` EXIT:0; unit **13 passed, 0 failed** EXIT:0; clippy EXIT:0, **0 warnings**; package ×2
  byte-identical (`BUILD_CMP=identical`), **52,771 B**, sha256
  `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250` - the published 0.1.4 bytes;
  `cargo horizon-mod check` EXIT:0; `fits --build 7ec3f5b…` EXIT:0 (`7ec3f5b  made for`); launcher
  native-build `native-7ec3f5b-8fdb4e28614b` EXIT:0; e2e default **PASS + EXIT:0**; inverted
  `SELFTEST` **FAIL + EXIT:1** at the boots assertion. Jobs: ladder=success e2e=success. `mirror`
  verified the package against `package-manifest.txt` and deployed it (`package-deployed.txt`).

Logs: `ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50408590315/` (the
superseded `run-50406890911/` is kept beside it). No `e2e-shots` artifact: the harness captured no
frames.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Next slice (after slice 20)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1661 commits ahead per this pass's reading and the pin
watcher flags hook/worldgen changes, so the orchestrator may run a repin audit first. If the
slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and
prove it in game: empty slots -> `/attribute @s minecraft:max_health get` parses **20**, the worn
`thread_vitality` reads the artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`.
Until then the blocked verdicts stand and no dead code is added.

## Slice 21 — top-up re-dispatch (2026-12-19, fifteenth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate
(it also repeats the ledger-vs-jar licence note; the ledger row is orchestrator-owned and the
licence-gate accepts `LGPL-3.0-only`); registry `main` `mods/allthearcanistgear.toml` newest record
**0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`)
= the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup14/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-pr.log`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip `66f5deab32b8` **1661 commits ahead** (mixins
tip `4b21053b4915` against the pin's `e59da909`) and the watcher flags hook/worldgen files changed -
run the repin audit before dispatching; the campaign pin is an owner ruling, so a top-up re-gates at
`7ec3f5b` only and a repin audit is the orchestrator's call
(`evidence/regate-7ec3f5b-topup14/pin-watch.log`). surface.json sha256 `1bb50067…d7b463` unchanged
since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup14/grep-surface.log` (sha256
`161381183cf95b6e6f51d6680f4591560a5ea8ad1163741d63e32d85ea156c32`), script `run-grep.sh`,
verdicts `VERDICT.md`. The grep-exit lines are identical to pass #14 and the hit-content diff is empty.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(top-level `type` read with `json.load`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50408590315 (slice 20's final run: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`),
mirrored at `ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50408590315/`.
The route at re-gate time is GitHub primary (`gh-slice.sh route allthearcanistgear --kind full
--dry-run`: `ROUTE_BACKEND=github`, `ROUTE_RATIONALE=github primary (pipeline order: 1 GitHub
Actions, 2 Cloudflare Builds, 3 Sengi, 4 Groundbox, 5 CircleCI; GH active 11/20, GH core 98%)`,
`ROUTE_EST_SECONDS=600`; `evidence/regate-7ec3f5b-topup14/route.log`), so a byte-identical rerun
would only re-prove the same bytes.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50408590315 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` primary at GH active 11/20 per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 21)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1661 commits ahead per this pass's reading and the pin
watcher flags hook/worldgen changes, so the orchestrator may run a repin audit first. If the
slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and
prove it in game: empty slots -> `/attribute @s minecraft:max_health get` parses **20**, the worn
`thread_vitality` reads the artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`.
Until then the blocked verdicts stand and no dead code is added.

## Slice 22 — top-up re-dispatch (2026-12-19, sixteenth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package;
**no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup15/` (`gate.log`, `registry-main.toml`, `registry-pr.log`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip **1661 commits ahead** (mixins tip
`4b21053b4915` against the pin's `e59da909`) and the watcher flags hook/worldgen files changed -
run the repin audit before dispatching; the campaign pin is an owner ruling, so a top-up re-gates
at `7ec3f5b` only and a repin audit is the orchestrator's call
(`evidence/regate-7ec3f5b-topup15/pin-watch.log`). surface.json sha256 `1bb50067…d7b463`
unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup15/grep-surface.log` (sha256
`55855b22615e2a176779ffe700ca758f3edbd92c3c45a5132d8ef9de35e7b5e8`), script `run-grep.sh`,
verdicts `VERDICT.md`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; api-source `horizon-mod-vocab/src/item/types.rs:346` and `:514` say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(top-level `type` read with `json.load`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50408590315 (slice 20's final run: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`),
mirrored at `ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50408590315/`.
The route at re-gate time was groundbox fourth (`gh-slice.sh route allthearcanistgear --kind full
--dry-run`: `ROUTE_BACKEND=groundbox`, GH active 24 >= limit 20, Sengi credits-exhausted,
Cloudflare ineligible for slice kinds, Groundbox 0/10, `ROUTE_EST_SECONDS=600`;
`evidence/regate-7ec3f5b-topup15/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg), no frames, no visual claim

CI: backend=github (hosted run 50408590315 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose groundbox fourth at 0/10 active per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 23 — top-up re-dispatch (2026-12-19, seventeenth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (still `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`),
no watched surface landed, `src/` is untouched and the delivered package stays **0.1.4**, 52,771 B,
sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package;
**no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup16/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-pr.log`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip **1664 commits ahead** (mixins tip
`4b21053b4915` against the pin's `e59da909`) and the watcher flags hook/worldgen files changed -
run the repin audit before dispatching; the campaign pin is an owner ruling, so a top-up re-gates
at `7ec3f5b` only and a repin audit is the orchestrator's call
(`evidence/regate-7ec3f5b-topup16/pin-watch.log`). surface.json sha256 `1bb50067…d7b463`
unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup16/grep-surface.log` (sha256
`b094d8c5c19dc0621a9723268db29eb3fccf4ba3307c25f5567f1b6ac1d0edf0`), script `run-grep.sh`,
verdicts `VERDICT.md`. The grep-exit lines are identical to pass #22 and the hit-content diff
against `regate-7ec3f5b-topup15/grep-surface.log` is empty (the only differing line is the
timestamp).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists; api-source `horizon-mod-vocab/src/item/types.rs:352` says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads; the
directory entry excluded) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book.
The coverage table above is unchanged: no family was wired, no unit test was invented, `src/` is
untouched.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50408590315 (slice 20's final run: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`),
mirrored at `ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50408590315/`.
The route at re-gate time was GitHub queued fallback (`gh-slice.sh route allthearcanistgear
--kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 23 >= 20, Cloudflare ineligible
for slice kinds, Sengi credits-exhausted, Groundbox 13/10 at capacity, CircleCI token
invalid/suspended, `ROUTE_EST_SECONDS=600`; `evidence/regate-7ec3f5b-topup16/route.log`), so a
byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (`tools/e2e.sh` launches the game with `--headless` and has no `--offscreen`/`ctl screenshot` leg; the proof run has no `e2e-shots` artifact), no frames, no visual claim

CI: backend=github (hosted run 50408590315 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose GitHub queued fallback with backlog 23 >= 20 per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 23)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1664 commits ahead per this pass's reading and the pin
watcher flags hook/worldgen changes, so the orchestrator may run a repin audit first. If the
slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and
prove it in game: empty slots -> `/attribute @s minecraft:max_health get` parses **20**, the worn
`thread_vitality` reads the artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`.
Until then the blocked verdicts stand and no dead code is added.

## Slice 24 — top-up re-dispatch (2026-12-21, eighteenth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`; the pin watcher's "PIN MOVED" is the upstream tip
1824 commits ahead, an owner-ruled pin decision, not a campaign move), no watched surface landed,
`src/` is untouched and the delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package;
**no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup17/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-pr.log`, `pin-head.log`).

Pin watch: `check-pin-updates.py` exit 2, upstream tip **1824 commits ahead** (mixins latest
`4b21053b4915` against the pin's `e59da909`) and the watcher flags hook/worldgen files changed -
run the repin audit before dispatching; the campaign pin is an owner ruling, so a top-up re-gates
at `7ec3f5b` only and a repin audit is the orchestrator's call
(`evidence/regate-7ec3f5b-topup17/pin-watch.log`). surface.json sha256
`1bb50067…d7b463` unchanged since slice 7.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup17/grep-surface.log` (sha256
`b7fa622527d875a358425f33224e4467b9b041037cd474fe1853370574361f48`), script `run-grep.sh`,
verdicts `VERDICT.md`. The grep-exit lines are identical to pass #23 and the hit-content diff
against `regate-7ec3f5b-topup16/grep-surface.log` is empty (the only differing line is the
timestamp).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads) and
**24 recipe files** - 19 `minecraft:smithing_transform`, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book (top-level `type` read with
`json.load`; `evidence/regate-7ec3f5b-topup17/jar-census.log`). The coverage table above is
unchanged: no family was wired, no unit test was invented, `src/` is untouched.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50408590315 (slice 20's final run: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`),
mirrored at `ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50408590315/`.
The route at re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full
--dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 49 >= 20 with a queue-stalled circuit open,
Sengi unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended, Cloudflare ineligible for slice kinds, `ROUTE_EST_SECONDS=600`;
`evidence/regate-7ec3f5b-topup17/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50408590315 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 49 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 25 — shot-evidence closure (2026-12-21): offscreen frame in the default e2e leg, hosted run 50740520567

Changelog: none for the product. Harness-only: `tools/e2e.sh` now launches with `--offscreen`
(was `--headless`) and the default leg ends with phase E - the full unobtainium set worn (each
piece read back by `equip`), `/attribute @s minecraft:armor get` parsed at the vanilla cap
(**30.0**), one frame captured to `$SHOT_DIR/default-full-set.png` in the same leg. `SHOT_DIR`
defaults to `<port>/e2e-shots`; the hosted workflow exports `e2e-shots/` and uploads it as the
`e2e-shots-<runid>` artifact. `src/`, the manifest and the package are untouched: the delivered
`.hmod` stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`, and the hosted build
reproduced exactly those bytes (package x2 identical) and re-deployed them.

Why: `check-e2e-logs.py --strict --shots` requires recorded shot evidence for a green in-game
harness and a capture call in it, and the owner ruling (2026-12-19) makes "the harness has no
screenshot call" an unacceptable headless reason. The harness was inspected before editing (no
`--offscreen`/`ctl screenshot`/`SHOT_DIR`), the capture was added, and the run below proves it.

### Hosted run 50740520567 (Tier G, GitHub-hosted `ubuntu-24.04`)

Branch `test/github-actions-allthearcanistgear` head `6e56d5f`; run
<https://github.com/AdLf0208/allthearcanistgear/actions/runs/50740520567>; jobs
ladder=success e2e=success; mirror dir
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`.

| Step | Result |
|---|---|
| fmt | `EXIT:0` |
| unit | **13 passed, 0 failed**, `EXIT:0` |
| clippy | `EXIT:0`, 0 warnings |
| package x2 | byte-identical (`BUILD_CMP=identical`), **52,771 B**, sha256 `0c9a6771…e0250` |
| check / fits | `CHECK_EXIT=0` / `FITS_EXIT=0` (`7ec3f5b  made for`) |
| native build | `native-7ec3f5b-8fdb4e28614b`, `EXIT:0` |
| e2e default | **PASS + `EXIT:0`**, phase E parsed `minecraft:armor = 30.0` |
| inverted `SELFTEST` | **FAIL + `EXIT:1`** at the boots assertion `(selftest, must fail)` |
| screenshot gate / mirror | 1 PNG frame captured, `SHOT_GATE=PASS run=50740520567 mod=allthearcanistgear frames=1` |
| package re-deploy | same sha, `PACKAGE_DEPLOYED … size=52771 sha256=0c9a6771…e0250` |

The frame was read-open by this agent against the parsed assertions (chat shows the four
Unobtainium Arcanist pieces equipped and `The value of attribute Armor for entity Player93579 is
30.0`; ten full hearts and a full armour bar). Verdict **PASS-VISUAL**, recorded with the sha256
in `ports/_shared/evidence/allthearcanistgear/visual-verdict-50740520567.md`; the PNG
(`default-full-set.png`, 92,729 B) was deleted locally afterwards, its hash kept in
`shots-50740520567/shots-manifest.txt`. No residual PNG under the evidence tree.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change)

Visual: screenshots read-open 1 frame(s), sha256 af6a5382637a21ba4cc5d55ba156ee07e5f136390f3ffcbb99ace3a06a9b15d4, verdict recorded, PNGs deleted

CI: backend=github (push-triggered hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; `gh-slice.sh dispatch` was refused by admission - GH queued backlog 48 >= 20 - so the run came from prepare's push and carries no ROUTE_DECISION line); single backend: no other backend tried

## Slice 26 — top-up re-dispatch (2026-12-21, nineteenth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package;
**no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup18/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-pr.log`, `pin-head.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 120` then `timeout 240`, both
exit 124), so there is no fresh upstream reading; the last reachable reading (slice 24) had the
upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling, so a top-up
re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup18/grep-surface.log` (sha256
`392b41685e948563d557c7ada9e80dfa00981d0bec0fe559aa0b63118bc1a0b8`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #24 and
the hit-content diff against `regate-7ec3f5b-topup17/grep-surface.log` is empty (the only differing
line is the timestamp).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads) and
**24 recipe files** - 19 `minecraft:smithing_transform`, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book. The coverage table above is
unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (slice 25), so there was nothing to add; this pass
made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 55 >= 20 with a queue-stalled circuit open, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended, Cloudflare ineligible for slice kinds;
`evidence/regate-7ec3f5b-topup18/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 55 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 27 — top-up re-dispatch (2026-12-21, twentieth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup19/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124), so there is no
fresh upstream reading; the last reachable reading (slice 24) had the upstream tip
`7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling, so a top-up re-gates at
`7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup19/grep-surface.log` (sha256
`572af58aba4d64e247fce1327f2bfd4772b8b75f593be9dfa823be8a84f7670f`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #25 and
the normalised hit-content diff against `regate-7ec3f5b-topup18/grep-surface.log` is empty
(`grep-diff-vs-topup18.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its doc says equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads) and
**24 recipe files** - 19 `minecraft:smithing_transform`, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book (`evidence/regate-7ec3f5b-topup19/jar-census.log`).
The coverage table above is unchanged: no family was wired, no unit test was invented, `src/` is
untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (slice 25), so there was nothing to add; this pass
made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 50 >= 20 with a queue-stalled circuit open, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended, Cloudflare ineligible for slice kinds;
`evidence/regate-7ec3f5b-topup19/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 50 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 28 — top-up re-dispatch (2026-12-21, twenty-first pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup20/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124), so there is no
fresh upstream reading; the last reachable reading (slice 24) had the upstream tip
`7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling, so a top-up re-gates at
`7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup20/grep-surface.log` (sha256
`dd2d616c2eedb1a53ccaf6909d7412d37c0b3c2e2f3b2e677a82966cb7c43d16`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #26 and
the normalised hit-content diff against `regate-7ec3f5b-topup19/grep-surface.log` is empty
(`grep-diff-vs-topup19.log`, 0 lines; only the timestamp differs).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads) and
**24 recipe files** - 19 `minecraft:smithing_transform`, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup20/jar-census.log`). The coverage table above is unchanged: no
family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (slice 25), so there was nothing to add; this
pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 47 >= 20 with a queue-stalled circuit open, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended, Cloudflare ineligible for slice kinds;
`evidence/regate-7ec3f5b-topup20/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 47 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 29 — top-up re-dispatch (2026-12-21, twenty-second pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup21/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124), so there is no
fresh upstream reading; the last reachable reading (slice 24) had the upstream tip
`7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling, so a top-up re-gates at
`7ec3f5b` only and a repin audit is the orchestrator's call
(`evidence/regate-7ec3f5b-topup21/pin-watch.log`).

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup21/grep-surface.log` (sha256
`0a83cb60599925d8ae53bed8b43bca7b90c79638fbb55b80bab52e1a4b74668e`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #27 and
the normalised hit-content diff against `regate-7ec3f5b-topup20/grep-surface.log` is empty
(`grep-diff-vs-topup20.log`, 0 lines; only the timestamp differs).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads) and
**24 recipe files** - 19 `minecraft:smithing_transform`, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book (`jar-census.log`, script
`jar-census.py`). The coverage table above is unchanged: no family was wired, no unit test was
invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (slice 25), so there was nothing to add; this
pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 42 >= 20 with a queue-stalled circuit open, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended, Cloudflare ineligible for slice kinds;
`evidence/regate-7ec3f5b-topup21/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 42 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 30 — top-up re-dispatch (2026-12-21, twenty-third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup22/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup22/grep-surface.log` (sha256
`35fdbfb038c1fde4319ca93573c455843c4cfc71a786411b0fb1c6e427ce9b9d`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #28 and
the normalised hit-content diff against `regate-7ec3f5b-topup21/grep-surface.log` is empty
(`grep-diff-vs-topup21.log`, 0 lines; only the timestamp differs).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries): 20 item model files (12 armour + 4 spell books + 4 threads) and
**24 recipe files** - 19 `minecraft:smithing_transform`, 4 `ars_nouveau:enchanting_apparatus`
(threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup22/jar-census.log`, script `jar-census.py`). The coverage table
above is unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (slice 25), so there was nothing to add; this
pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queue-stalled circuit open (run 50756479369 queued, cooldown 14384s
remaining) with GH queued backlog 38 >= 20, Sengi unavailable credits-exhausted, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice
kinds; `evidence/regate-7ec3f5b-topup22/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit and GH queued backlog 38 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 31 — top-up re-dispatch (2026-12-21, twenty-fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup23/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup23/grep-surface.log` (sha256
`cbc648e8716406e5c0921742b45650701d10cf83c13d8c6219f8c5f9abe1dbe8`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #29 and
the normalised hit-content diff against `regate-7ec3f5b-topup22/grep-surface.log` is empty
(`grep-diff-vs-topup22.log`, 0 lines; only the timestamp differs).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup23/jar-census.log`, script `jar-census.py`). The coverage table
above is unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (slice 25), so there was nothing to add; this
pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 42 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup23/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 42 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 32 — top-up re-dispatch (2026-12-21, twenty-fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup24/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup24/grep-surface.log` (sha256
`b69760ac44641888b68e5aaaa5fd180b4bf18e9d3201c16f59ca5df7bdcee349`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #31 and
the normalised hit-content diff against `regate-7ec3f5b-topup23/grep-surface.log` is empty
(`grep-diff-vs-topup23.log`, 0 lines; only the timestamp differs).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup24/jar-census.log`, script `jar-census.py`). The coverage table
above is unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175) and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was nothing to
add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 52 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup24/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 52 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 33 — top-up re-dispatch (2026-12-21, twenty-sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup25/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup25/grep-surface.log` (sha256
`1ab70b2b07010efdfc2e575549d8008fa3304cc930f97b068c897532414218f8`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #32 and
the normalised hit-content diff against `regate-7ec3f5b-topup24/grep-surface.log` is empty
(`grep-diff-vs-topup24.log`, 0 lines; only the timestamp differs).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup25/jar-census.log`, script `jar-census.py`). The coverage table
above is unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175) and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was nothing to
add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50768062427 with GH queued backlog
53 >= 20, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup25/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit and GH queued backlog 53 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 34 — top-up re-dispatch (2026-12-21, twenty-seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup26/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup26/grep-surface.log` (sha256
`c1c3be659eb7d64978cd3bcf704727d97f5b05a4779e0851915d0f67d08178be`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #33 and
the normalised hit-content diff against `regate-7ec3f5b-topup25/grep-surface.log` is empty
(`grep-diff-vs-topup25.log`, 0 lines; only the timestamp differs).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup26/jar-census.log`, script `jar-census.py`). The coverage table
above is unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175) and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was nothing to
add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 50 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup26/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 50 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 35 — top-up re-dispatch (2026-12-21, twenty-eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup27/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup27/grep-surface.log` (sha256
`87c3978b1c92d39896e1940ca58e089e143f6a2d0aecf134f4ad609440cc1cff`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #27 and
the normalised hit-content diff against `regate-7ec3f5b-topup26/grep-surface.log` is empty
(`grep-diff-vs-topup26.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup27/jar-census.log`, script `jar-census.py`). The coverage table
above is unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 46 >= 20 with a queue-stalled circuit open, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended, Cloudflare ineligible for slice kinds;
`evidence/regate-7ec3f5b-topup27/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 46 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 36 — top-up re-dispatch (2026-12-21, twenty-ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup28/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup28/grep-surface.log` (sha256
`451bc8e801be782ad9ad44c52b488668bef01087ef28acc0a3edd4cbd82e7713`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #35 and
the normalised hit-content diff against `regate-7ec3f5b-topup27/grep-surface.log` is empty
(`grep-diff-vs-topup27.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup28/jar-census.log`, script `jar-census.py`). The coverage table
above is unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175) and the default leg ends with phase E capturing
`ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was nothing to
add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50773800156 with GH queued backlog
50 >= 20, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup28/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit and GH queued backlog 50 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 37 — top-up re-dispatch (2026-12-21, thirtieth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup29/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the last reachable reading (slice 24)
had the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the
pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin
audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup29/grep-surface.log` (sha256
`bfcd24dcd9fafaf648a4a92bbd72c5fce99efc7f99dff44f92dd28a48d2d4ff6`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #36 and
the normalised hit-content diff against `regate-7ec3f5b-topup28/grep-surface.log` is empty
(`grep-diff-vs-topup28.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50785061355 with GH queued backlog
45 >= 20, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup29/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit and GH queued backlog 45 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 38 — top-up re-dispatch (2026-12-21, thirty-first pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup30/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the last reachable reading (slice 24)
had the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the
pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin
audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup30/grep-surface.log` (sha256
`4741bfb04a3ea866cce3c7c39168c671b8f4ab7342d6ae789d5fab5ddf67bee4`), script `run-grep.sh`,
verdicts `VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #37 and
the normalised hit-content diff against `regate-7ec3f5b-topup29/grep-surface.log` is empty
(`grep-diff-vs-topup29.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`. The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50791150163 with GH queued backlog
55 >= 20, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup30/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit and GH queued backlog 55 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 39 — top-up re-dispatch (2026-12-21, thirty-second pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup31/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 120`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the last reachable reading (slice 24)
had the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the
pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin
audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup31/grep-surface.log` (sha256
`775d25fd85e5fa898b9498dcff53b3e17a2529b6a94ef6c22aa6c389f046e778`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #38 and the normalised hit-content diff against `regate-7ec3f5b-topup30/grep-surface.log` is
empty (`grep-diff-vs-topup30.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch with nothing in flight. The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
queue-stalled circuit open on run 50792982653 with GH queued backlog 60 >= 20, Cloudflare
ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup31/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50792982653 and GH queued backlog 60 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 40 — top-up re-dispatch (2026-12-21, thirty-third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `71d0f82a7eea0c1d65f72717904c3df00f15a294`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup32/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 120`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the last reachable reading (slice 24)
had the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the
pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin
audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup32/grep-surface.log` (sha256
`a9762ba51d7890d07dfe7abcc5936e9a77f7acf1cbbefa689fce987ad58bfb19`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #39 and the normalised hit-content diff against `regate-7ec3f5b-topup31/grep-surface.log` is
empty (`grep-diff-vs-topup31.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch with nothing in flight. The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
queue-stalled circuit open on run 50792982653 with GH queued backlog 60 >= 20, Cloudflare
ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup32/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50792982653 and GH queued backlog 60 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 41 — top-up re-dispatch (2026-12-21, thirty-fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `984c607375cd2ea16b7e374bfebca9eefaeb7948`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup33/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 120`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the last reachable reading (slice 24)
had the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the
pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin
audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup33/grep-surface.log` (sha256
`1e0b7a39e11fe64d3e74194be6f121fbe46951acde244e1a24193889dce6bad8`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #40 and the normalised hit-content diff against `regate-7ec3f5b-topup32/grep-surface.log` is
empty (`grep-diff-vs-topup32.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch with nothing in flight. The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
queue-stalled circuit open on run 50795148437 with GH queued backlog 59 >= 20, Cloudflare
ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup33/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50795148437 and GH queued backlog 59 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 42 — top-up re-dispatch (2026-12-21, thirty-fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `995fd5fa691e8ec70245c0bd325c37e3606d3e8e`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup34/` (`gate.log`, `registry-main.toml`,
`registry-main-head.sha`, `registry-main-head.err`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 150`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the last reachable reading (slice 24)
had the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the
pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin
audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup34/grep-surface.log` (sha256
`4733f43e5728c718774bb9845f7e819aa5e9fb6554e6e077bf8dac65e7d5038e`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #34 and the normalised hit-content diff against `regate-7ec3f5b-topup33/grep-surface.log` is
empty (`grep-diff-vs-topup33.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`evidence/regate-7ec3f5b-topup34/jar-census.log`, script `jar-census.py`). The coverage table
above is unchanged: no family was wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch with nothing in flight. The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
queue-stalled circuit open on run 50796703202 with GH queued backlog 61 >= 20, Cloudflare
ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup34/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50796703202 and GH queued backlog 61 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 43 — top-up re-dispatch (2026-12-21, thirty-sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `995fd5fa691e8ec70245c0bd325c37e3606d3e8e`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup35/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup35/grep-surface.log` (sha256
`dd42b5187885326f29488b274b95274ec1db31160054285829ea87714d3397aa`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #35 and the normalised hit-content diff against `regate-7ec3f5b-topup34/grep-surface.log` is
empty (`grep-diff-vs-topup34.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch with nothing in flight. The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
queue-stalled circuit open on run 50796294042 with GH queued backlog 41 >= 20, Cloudflare
ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup35/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50796294042 and GH queued backlog 41 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 44 — top-up re-dispatch (2026-12-21, thirty-seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `f99b414c5462a4cee28e05fade81d19a0af16747`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup36/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup36/grep-surface.log` (sha256
`ee6dbef3871b28e79219ff8c810f01c833c2952326423858777d5d2add22b3f7`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical
to pass #36 and the normalised hit-content diff against `regate-7ec3f5b-topup35/grep-surface.log` is
empty (`grep-diff-vs-topup35.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch with nothing in flight. The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
queue-stalled circuit open on run 50798304850 with GH queued backlog 52 >= 20, Cloudflare
ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup36/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50798304850 and GH queued backlog 52 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 45 — top-up re-dispatch (2026-12-21, thirty-eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `f99b414c5462a4cee28e05fade81d19a0af16747`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup37/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup37/grep-surface.log` (sha256
`3a36a3e7f892b2829d9ff4e0f2216d05547a7356d7f3608bc22092758370c79c`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical
to pass #37 and the normalised hit-content diff against `regate-7ec3f5b-topup36/grep-surface.log` is
empty (`grep-diff-vs-topup36.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch with nothing in flight. The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
queue-stalled circuit open on run 50811774693 (queued 1818s, cooldown 14315s remaining) with GH
queued backlog 52 >= 20, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted,
Groundbox unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup37/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50811774693 and GH queued backlog 52 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 46 — top-up re-dispatch (2026-12-21, thirty-ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `f99b414c5462a4cee28e05fade81d19a0af16747`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`)
= the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup38/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup38/grep-surface.log` (sha256
`c37f5c1fd23b284f70968d3450513610a9d0aebbeff8074537bb310cc66f8926`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical
to pass #38 and the normalised hit-content diff against `regate-7ec3f5b-topup37/grep-surface.log` is
empty (`grep-diff-vs-topup37.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch with nothing in flight. The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
queue-stalled circuit open on run 50809031397 (queued 1828s, cooldown 14395s remaining) with GH
queued backlog 47 >= 20, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted,
Groundbox unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup38/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50809031397 and GH queued backlog 47 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 47 — top-up re-dispatch (2026-12-21, fortieth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `f99b414c5462a4cee28e05fade81d19a0af16747`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup39/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup39/grep-surface.log` (sha256
`b210e658949a7bf3e2dd77094b58acff420202e24d4eff523fed39f75f1f3725`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #39 and the normalised hit-content diff against `regate-7ec3f5b-topup38/grep-surface.log` is
empty (`grep-diff-vs-topup38.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50813434719 (queued 1821s, cooldown
14094s remaining) with GH queued backlog 47 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup39/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50813434719 and GH queued backlog 47 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 48 — top-up re-dispatch (2026-12-21, forty-first pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `f99b414c5462a4cee28e05fade81d19a0af16747`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup40/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup40/grep-surface.log` (sha256
`e6f27b17694386dedb394883e3ac5dfe18b8aac10201a61cb9795dfbc4694536`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #40 and the normalised hit-content diff against `regate-7ec3f5b-topup39/grep-surface.log` is
empty (`grep-diff-vs-topup39.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50815606997 (queued 1823s, cooldown 850s
remaining) with GH queued backlog 49 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup40/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50815606997 and GH queued backlog 49 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 49 — top-up re-dispatch (2026-12-21, forty-second pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `a385f189449a75680a0f9b9696eac2a99fcb10a3`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup41/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup41/grep-surface.log` (sha256
`bc902a8c8ddc5efbcb569235b69abbe7778f7c30cb0d437589a648d5aed56545`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #41 and the normalised hit-content diff against `regate-7ec3f5b-topup40/grep-surface.log` is
empty (`grep-diff-vs-topup40.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all.

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50817199929 (queued 1835s, cooldown
14140s remaining) with GH queued backlog 47 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup41/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50817199929, GH queued backlog 47 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 50 — top-up re-dispatch (2026-12-21, forty-third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `a385f189449a75680a0f9b9696eac2a99fcb10a3`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup42/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup42/grep-surface.log` (sha256
`881c401a746933ee628dc278bcba8adbeb98905e9ad681ccf2b25af13a5de8d0`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #42 and the normalised hit-content diff against `regate-7ec3f5b-topup41/grep-surface.log` is
empty (`grep-diff-vs-topup41.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50818808945 (queued 1924s, cooldown
14350s remaining) with GH queued backlog 44 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup42/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50818808945, GH queued backlog 44 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 51 — top-up re-dispatch (2026-12-21, forty-fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `a385f189449a75680a0f9b9696eac2a99fcb10a3`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup43/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup43/grep-surface.log` (sha256
`8c3ddf7f5ca2219b887b5104e4bd592ede41714de3c167a0232fdb857bc1e2b5`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #43 and the normalised hit-content diff against `regate-7ec3f5b-topup42/grep-surface.log` is
empty (`grep-diff-vs-topup42.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50821475924 (queued 1821s, cooldown
14397s remaining) with GH queued backlog 47 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup43/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50821475924, GH queued backlog 47 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 52 — top-up re-dispatch (2026-12-21, forty-fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ff8142c8bf51523008576da7930336ef6a4ca17b`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup44/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup44/grep-surface.log` (sha256
`4d5a7fdb148720fe7317936b6696513d636f096232c806cb303b5d9c0d393a86`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #44 and the normalised hit-content diff against `regate-7ec3f5b-topup43/grep-surface.log` is
empty (`grep-diff-vs-topup43.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50822849563 (queued 1830s, cooldown
14372s remaining) with GH queued backlog 45 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup44/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50822849563, GH queued backlog 45 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 53 — top-up re-dispatch (2026-12-21, forty-sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ff8142c8bf51523008576da7930336ef6a4ca17b`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup45/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup45/grep-surface.log` (sha256
`8d982f9ee03e5eb4b0fc31f6578984b5a9285c80608d340265f3f518658b8115`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #45 and the normalised hit-content diff against `regate-7ec3f5b-topup44/grep-surface.log` is
empty (`grep-diff-vs-topup44.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50824986906 (queued 1832s, cooldown
14397s remaining) with GH queued backlog 40 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup45/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50824986906, GH queued backlog 40 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 54 — top-up re-dispatch (2026-12-21, forty-seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ff8142c8bf51523008576da7930336ef6a4ca17b`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup46/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup46/grep-surface.log` (sha256
`3d7f242ce90d1ee4dcf35bb7780f2b640ba55db26639756b225c8f33d4dfcb7a`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #46 and the normalised hit-content diff against `regate-7ec3f5b-topup45/grep-surface.log` is
empty (`grep-diff-vs-topup45.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50823877864 (queued 1823s, cooldown
14378s remaining) with GH queued backlog 41 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup46/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50823877864, GH queued backlog 41 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 55 — top-up re-dispatch (2026-12-21, forty-eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ff8142c8bf51523008576da7930336ef6a4ca17b`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup47/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup47/grep-surface.log` (sha256
`387c0d214cbfcbe97ba8cd0394457370b93f113f4dbb526ad52a3b4a28e1bd0a`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #47 and the normalised hit-content diff against `regate-7ec3f5b-topup46/grep-surface.log` is
empty (`grep-diff-vs-topup46.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:344-346`, `:513-514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50827510208 (queued 1834s, cooldown
3156s remaining) with GH queued backlog 42 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup47/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50827510208, GH queued backlog 42 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 56 — top-up re-dispatch (2026-12-21, forty-ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ff8142c8bf51523008576da7930336ef6a4ca17b`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup48/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup48/grep-surface.log` (sha256
`1b7ccfdcb1f604753bee19ece661ed202bf4c5623f63782eb1dff047583ef297`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #48 and the normalised hit-content diff against `regate-7ec3f5b-topup47/grep-surface.log` is
empty (`grep-diff-vs-topup47.log`, 0 bytes).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50831139925 (queued 1816s, cooldown
14360s remaining) with GH queued backlog 43 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup48/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50831139925, GH queued backlog 43 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 57 — top-up re-dispatch (2026-12-21, fiftieth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ff8142c8bf51523008576da7930336ef6a4ca17b`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup49/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup49/grep-surface.log` (sha256
`f10f6b4642d7e7a4ba44007af7dfef5f350f6a3b697bab4fc1de9eaca439ba04`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #49 and the normalised hit-content diff against `regate-7ec3f5b-topup48/grep-surface.log` is
empty (`grep-diff-vs-topup48.log`, 0 bytes).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50827861369 (queued 1830s, cooldown
14218s remaining) with GH queued backlog 41 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup49/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50827861369, GH queued backlog 41 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 58 — top-up re-dispatch (2026-12-21, fifty-first pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ff8142c8bf51523008576da7930336ef6a4ca17b`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`;
the first registry-content and PR reads hit a TLS handshake timeout and were retried successfully).
Gate outputs kept in `evidence/regate-7ec3f5b-topup50/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup50/grep-surface.log` (sha256
`214965d68bd00a0e96253a148d488191335aa88d5e65e7790377a4fc11b25966`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #50 and the normalised hit-content diff against `regate-7ec3f5b-topup49/grep-surface.log` is
empty (`grep-diff-vs-topup49.log`, 0 bytes).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50835445608 (queued 1823s, cooldown
14391s remaining) with GH queued backlog 37 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup50/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50835445608, GH queued backlog 37 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 59 — top-up re-dispatch (2026-12-21, fifty-second pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `2d4458cdbf52e1c0426c6b45494613aa755d5b64`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup51/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup51/grep-surface.log` (sha256
`fa644f9e3a739dba2615ffcf643959a89b10e9e9da6a210650f456d968efafc0`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #51 and the normalised hit-content diff against `regate-7ec3f5b-topup50/grep-surface.log` is
empty (`grep-diff-vs-topup50.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50837295531 (queued 1827s, cooldown
14366s remaining) with GH queued backlog 33 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup51/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50837295531, GH queued backlog 33 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 60 — top-up re-dispatch (2026-12-21, fifty-third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `2d4458cdbf52e1c0426c6b45494613aa755d5b64`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup52/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup52/grep-surface.log` (sha256
`92acbbffe19d983b31005d653915241cc2bf5ba5d8d977af641f8ca66b637add`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #52 and the normalised hit-content diff against `regate-7ec3f5b-topup51/grep-surface.log` is
empty (`grep-diff-vs-topup51.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, GH queued backlog 36 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup52/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 36 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 61 — top-up re-dispatch (2026-12-21, fifty-fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `2d4458cdbf52e1c0426c6b45494613aa755d5b64`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup53/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup53/grep-surface.log` (sha256
`35b1e0f50b2cedafde6bf043c898a4004501dc9f57772403aea3edfa8d08c906`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #53 and the normalised hit-content diff against `regate-7ec3f5b-topup52/grep-surface.log` is
empty (`grep-diff-vs-topup52.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50841802874 (queued 1827s, cooldown
3578s remaining) with GH queued backlog 35 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup53/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50841802874, GH queued backlog 35 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 62 — top-up re-dispatch (2026-12-21, fifty-fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `2d4458cdbf52e1c0426c6b45494613aa755d5b64`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup54/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup54/grep-surface.log` (sha256
`3a0b7808bbede32ee36049ecb8a5f8880d76d0eab43ff94f0986d951a92935fe`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #54 and the normalised hit-content diff against `regate-7ec3f5b-topup53/grep-surface.log` is
empty (`grep-diff-vs-topup53.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof at
this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50720567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight). The route at
re-gate time was GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
`ROUTE_BACKEND=github`, queue-stalled circuit open on run 50841802874 (queued 1827s, cooldown
2990s remaining) with GH queued backlog 31 >= 20, Cloudflare ineligible for slice kinds, Sengi
unavailable credits-exhausted, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended; `evidence/regate-7ec3f5b-topup54/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50841802874, GH queued backlog 31 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 62)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1824 commits ahead per the last reachable reading, so
the orchestrator may run a repin audit first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 63 — top-up re-dispatch (2026-12-21, fifty-sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `28bff5d7c39ce029fa4adb8ad60197c5536168b5`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup55/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`, `gh-run-list.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup55/grep-surface.log` (sha256
`81040f91c54e8174d3788bef15fb0491b3676fc50732f07ea5bea7ce4d0b41b5`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #54 and the normalised hit-content diff against `regate-7ec3f5b-topup54/grep-surface.log` is
empty (`grep-diff-vs-topup54.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, queue-stalled circuit open on
run 50838501464 (queued 1822s, cooldown 14285s remaining) with GH queued backlog 37 >= 20,
Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup55/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50838501464 and GH queued backlog 37 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 64 — top-up re-dispatch (2026-12-21, fifty-seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `28bff5d7c39ce029fa4adb8ad60197c5536168b5`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup56/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`package-sha256.log`, `gh-run-list.log`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 240`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup56/grep-surface.log` (sha256
`4a643dbe94293853b4a6a7d2f0ac5a8bb77b8098fb67ceebe0464cef971723fb`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #55 and the normalised hit-content diff against `regate-7ec3f5b-topup55/grep-surface.log` is
empty (`grep-diff-vs-topup55.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, queue-stalled circuit open on
run 50847396547 (queued 1819s, cooldown 1747s remaining) with GH queued backlog 35 >= 20,
Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup56/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with a queue-stalled circuit on run 50847396547 and GH queued backlog 35 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 64)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); the upstream tip is 1824 commits ahead per the last reachable reading, so
the orchestrator may run a repin audit first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 65 — top-up re-dispatch (2026-12-22, fifty-eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `cdc51814a9c03f74ad8f9b5ae49403d17a630394`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup57/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup57/grep-surface.log` (sha256
`444d3d76224e3d4ceb366d7734300d3f21fea4a215313a68d84d422567972e2d`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #56 and the normalised hit-content diff against `regate-7ec3f5b-topup56/grep-surface.log` is
empty (`grep-diff-vs-topup56.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50720567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 21 >= 20 and
GH core 79%, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup57/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 21 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 66 — top-up re-dispatch (2026-12-22, fifty-ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `cdc51814a9c03f74ad8f9b5ae49403d17a630394`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup58/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup58/grep-surface.log` (sha256
`4acafbe663bd51f67faf2a8fa1f8cbb1113f4676f4536f0941ad8a2b6c5d272c`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #57 and the normalised hit-content diff against `regate-7ec3f5b-topup57/grep-surface.log` is
empty (`grep-diff-vs-topup57.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 27 >= 20 and
GH core 95%, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup58/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/none (no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 27 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 67 — top-up re-dispatch (2026-12-22, sixtieth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `cdc51814a9c03f74ad8f9b5ae49403d17a630394`, `mods/allthearcanistgear.toml`
newest record **0.1.4** (published 2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package; **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup59/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup59/grep-surface.log` (sha256
`124c2d26d70e10af24c437474f1bbf4ded95a3fd1754334acd517e01fcb71d0f`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #58 and the normalised hit-content diff against `regate-7ec3f5b-topup58/grep-surface.log` is
empty (`grep-diff-vs-topup58.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 34 >= 20 and
GH core 91%, Cloudflare ineligible for slice kinds, Sengi unavailable credits-exhausted, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup59/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 34 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 68 — top-up re-dispatch (2026-12-22, sixty-first pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `09e857a708f2d3da7876c53f5292f89e2b9a80cc` (moved since the previous pass's
`cdc51814…`), `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17, sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package; **no open
PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup60/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the upstream tip `7da7e25c7480` 1824 commits ahead. The campaign pin is an owner ruling and the pin
checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is
the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup60/grep-surface.log` (sha256
`2776d214caa3884a355487001c3fb69cdc842a9a8ed42ef55d21c3c357c7c27d`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #60 and the normalised hit-content diff against `regate-7ec3f5b-topup59/grep-surface.log` is
empty (`grep-diff-vs-topup59.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 31 >= 20,
GH core 94%, GH health circuit-open on queued run 50937219159 (age 1819s), Cloudflare ineligible
for slice kinds, Sengi unavailable credits-exhausted, Groundbox unavailable quota-exhausted,
CircleCI token invalid/suspended; `evidence/regate-7ec3f5b-topup60/route.log`), so a byte-identical
rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 31 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 69 — top-up re-dispatch (2026-12-22, sixty-second pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `d80cd2f8544526d93e0383562d0b35139699b8e8` (moved since the previous pass's
`09e857a7…`), `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17, sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package; **no open
PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup61/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading (slice 24) had
the pin 1824 commits behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD
is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the
orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup61/grep-surface.log` (sha256
`7dfec06d04ecb293d0df74360c0585c1da6296fb6ec7b60296000595d55d7075`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #61 and the normalised hit-content diff against `regate-7ec3f5b-topup60/grep-surface.log` is
empty (`grep-diff-vs-topup60.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565, slice 25), so there was
nothing to add; this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 37 >= 20, GH
core 91%, GH health circuit-open on queued run 50937219159 (age 1819s), Cloudflare ineligible for
slice kinds, Sengi credits-exhausted, Groundbox quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup61/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 37 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 70 — top-up re-dispatch (2026-12-22, sixty-third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `d80cd2f8544526d93e0383562d0b35139699b8e8` (unchanged since the previous pass),
`mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17, sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package; **no open
PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup62/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `harness-shot-check.log`, `run-gate.sh`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup62/grep-surface.log` (sha256
`7039c196d95a447b404d33cbecbccb3d982d4bc664ed0f6d6bef6ff19be7dd8a`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #62 and the normalised hit-content diff against `regate-7ec3f5b-topup61/grep-surface.log` is
empty (`grep-diff-vs-topup61.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 42 >= 20, GH
core 87%, GH health circuit-open on queued run 50936924089 (age 1809s), Cloudflare ineligible for
slice kinds, Sengi credits-exhausted, Groundbox quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup62/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 42 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 71 — top-up re-dispatch (2026-12-22, sixty-fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `d80cd2f8544526d93e0383562d0b35139699b8e8` (unchanged since the previous pass),
`mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17, sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package; **no open
PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup63/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `harness-shot-check.log`, `run-gate.sh`,
`run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup63/grep-surface.log` (sha256
`e4332752358b72962750d77089da79d7c6e8636d541ca39a457bd57e91037706`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #63 and the normalised hit-content diff against `regate-7ec3f5b-topup62/grep-surface.log` is
empty (`grep-diff-vs-topup62.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; `gh run list`
shows it as the newest run on the branch (completed/success 48m17s, nothing in flight;
`gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued backlog 45 >= 20, GH
core 84%, Cloudflare ineligible for slice kinds, Sengi credits-exhausted, Groundbox
quota-exhausted, CircleCI token invalid/suspended; `evidence/regate-7ec3f5b-topup63/route.log`), so
a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 45 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 72 — top-up re-dispatch (2026-12-22, sixty-fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `d80cd2f8544526d93e0383562d0b35139699b8e8` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17, sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (the first
contents fetch hit HTTP 403; one sparse retry read the entry fresh into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup64/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `harness-shot-check.log`, `run-gate.sh`,
`run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup64/grep-surface.log` (sha256
`bdc6efb7c8ead4a7a07319d5fcbb918bdce8257c470b9eec6723667582eb7095`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #64 and the normalised hit-content diff against `regate-7ec3f5b-topup63/grep-surface.log` is
empty (`grep-diff-vs-topup63.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:346`, `:514`) say equipment evaluators only match vanilla group names today, so the modifier is stored but does not apply |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` was rate-limited (HTTP 403, `gh-run-list.log`), so no fresh branch listing is claimed
and the mirrored run remains the newest known one. The route at re-gate time was GitHub queued
(`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH queued
backlog 24 >= 20, GH core 78%, Cloudflare ineligible for slice kinds, Sengi credits-exhausted,
Groundbox quota-exhausted, CircleCI token invalid/suspended; `evidence/regate-7ec3f5b-topup64/route.log`),
so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH queued backlog 24 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 73 — top-up re-dispatch (2026-12-22, sixty-sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `813049d8759f961fe78927fb6bbfa1c31d326120` (fresh read; it moved since the
previous pass's `d80cd2f8…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (published
2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered
package (the first contents fetch hit HTTP 403; one sparse retry read the entry fresh into
`registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup65/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup65/grep-surface.log` (sha256
`d99787f38eb4653bb56379d8000c8cc847ca0986db82d7e3bba07eeba6c7870b`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #65 and the normalised hit-content diff against `regate-7ec3f5b-topup64/grep-surface.log` is
empty (`grep-diff-vs-topup64.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` (after a rate-limited first try) shows it as the newest run on the branch
(completed/success 48m17s, nothing in flight; `gh-run-list.log`). The route at re-gate time was
GitHub queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`,
active 33 >= limit 20, GH core 98%, Cloudflare ineligible for slice kinds, Sengi credits-exhausted,
Groundbox quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup65/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with active 33 >= limit 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 74 — top-up re-dispatch (2026-12-22, sixty-seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ccb15f94776802d07f15a0579b18689d42e5d621` (fresh read; it moved since the
previous pass's `813049d8…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (published
2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered
package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup66/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup66/grep-surface.log` (sha256
`9686b8278903a142440c82a43d728e22aaad98d808870d818621af5c6f2cb9e0`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #66 and the normalised hit-content diff against `regate-7ec3f5b-topup65/grep-surface.log` is
empty (`grep-diff-vs-topup65.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH circuit-open with a
queue-stalled run and backlog 37 >= 20, GH core 93%; Cloudflare ineligible for slice kinds, Sengi
credits-exhausted, Groundbox quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup66/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH circuit-open and backlog 37 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 75 — top-up re-dispatch (2026-12-22, sixty-eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `2861a72a4ca57e5e6c3974c5171ceb5dceb34aef` (fresh read; it moved since the
previous pass's `ccb15f94…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (published
2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered
package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup67/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup67/grep-surface.log` (sha256
`4c78856b3a245691b92380321368939e620bb206ac5733c65194315e23d17c64`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #67 and the normalised hit-content diff against `regate-7ec3f5b-topup66/grep-surface.log` is
empty (`grep-diff-vs-topup66.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH circuit-open with a
queue-stalled run 50945709917 and backlog 36 >= 20, GH core 88%; Cloudflare ineligible for slice
kinds, Sengi credits-exhausted, Groundbox quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup67/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH circuit-open and backlog 36 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 76 — top-up re-dispatch (2026-12-22, sixty-ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `c5f6faceb2d98664ae79c9bb2b851b17c57a6d7c` (fresh read; it moved since the
previous pass's `2861a72a…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (published
2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered
package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup68/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup68/grep-surface.log` (sha256
`5177f50c2f022e0c228b28e2301f15cc653feecd688119ce10eb5a4de2e8be97`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #68 and the normalised hit-content diff against `regate-7ec3f5b-topup67/grep-surface.log` is
empty (`grep-diff-vs-topup67.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, GH circuit-open with a
queue-stalled run 50951668023 and backlog 32 >= 20, GH core 80%; Cloudflare ineligible for slice
kinds, Sengi at capacity 8/8, Groundbox quota-exhausted, CircleCI token invalid/suspended;
`evidence/regate-7ec3f5b-topup68/route.log`), so a byte-identical rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` with GH circuit-open and backlog 32 >= 20 and every other backend unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 77 — top-up re-dispatch (2026-12-22, seventieth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `2fd618a8d1d97644f892d104adeddaf26580e55b` (fresh read; it moved since the
previous pass's `c5f6face…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (published
2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered
package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup69/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup69/grep-surface.log` (sha256
`3cf9eb40baba943d2611d1f5f4a872382505fd3136a433afe085422a3f8de8dc`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #69 and the normalised hit-content diff against `regate-7ec3f5b-topup68/grep-surface.log` is
empty (`grep-diff-vs-topup68.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was sengi (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=sengi`, availability-aware least
utilization with GitHub unavailable (circuit-open: queue-stalled run 50953229230, backlog 36),
Sengi ready at 5/8, Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare
ineligible for slice kinds; `evidence/regate-7ec3f5b-topup69/route.log`), so a byte-identical rerun
would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=sengi` at 5/8 capacity per ROUTE_RATIONALE with GitHub circuit-open, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 77)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 78 — top-up re-dispatch (2026-12-22, seventy-first pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `e4a748219e08dd255c9250c5f96133b57d39ad89` (fresh read; it moved since the
previous pass's `2fd618a8…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (published
2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered
package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup70/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup70/grep-surface.log` (sha256
`915c54b09506ea46ef964ef457b075647bd715d084d4e594c2c34137c3b7318f`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #70 and the normalised hit-content diff against `regate-7ec3f5b-topup69/grep-surface.log` is
empty (`grep-diff-vs-topup69.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, no eligible provider - GitHub
circuit-open on queue-stalled run 50954952409 (queued, age 1808s), Sengi queued backlog 4 >= 4,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice
kinds; GH core 97%; `evidence/regate-7ec3f5b-topup70/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` (queued) with GitHub circuit-open on queue-stalled run 50954952409, Sengi backlog 4 >= 4, Groundbox quota-exhausted and CircleCI unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 78)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 79 — top-up re-dispatch (2026-12-22, seventy-second pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `e4a748219e08dd255c9250c5f96133b57d39ad89` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup71/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup71/grep-surface.log` (sha256
`b7eae918dd2c04049f656e64c13848d6298a8c2f91f12145a153c16d7af7f51f`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged
since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to
pass #71 and the normalised hit-content diff against `regate-7ec3f5b-topup70/grep-surface.log` is
empty (`grep-diff-vs-topup70.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was GitHub queued (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=github`, no eligible provider - GitHub
circuit-open on queue-stalled run 50956485235 (queued, age 1808s), Sengi at capacity 11/8,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice
kinds; GH core 92%; `evidence/regate-7ec3f5b-topup71/route.log`), so a byte-identical rerun would
only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=github` (queued) with GitHub circuit-open on queue-stalled run 50956485235, Sengi at capacity 11/8, Groundbox quota-exhausted and CircleCI unavailable per ROUTE_RATIONALE, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 79)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 80 — top-up re-dispatch (2026-12-22, seventy-third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `e4a748219e08dd255c9250c5f96133b57d39ad89` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup72/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup72/grep-surface.log` (sha256
`4d0a3bee8febd69bdba284ef7b93448ad45b7cf5ad4a0e581cf16cb8641b9e0b`; differs from the previous
pass only through the embedded run timestamp and listing dates), script `run-grep.sh`, verdicts
`VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #72 and
the normalised hit-content diff against `regate-7ec3f5b-topup71/grep-surface.log` is empty
(`grep-diff-vs-topup71.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was sengi (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=sengi`, managed runner
`sengi-basic-4-ubuntu-2404` at 5/8; GitHub hosted queue over the threshold with queued backlog
29 >= 20 and GH core 87%, Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare
ineligible for slice kinds; `evidence/regate-7ec3f5b-topup72/route.log`), so a byte-identical rerun
would add nothing.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=sengi` at 5/8 capacity per ROUTE_RATIONALE with GitHub queued backlog 29 >= 20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 80)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 81 — top-up re-dispatch (2026-12-22, seventy-fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `e4a748219e08dd255c9250c5f96133b57d39ad89` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup73/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup73/grep-surface.log` (sha256
`26d638ceae5b9a8c0a29d60d2adfb2f95a97fedd8c4cd76267abadc1b85a0626`; differs from the previous
pass only through the embedded run timestamp and listing dates), script `run-grep.sh`, verdicts
`VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #73 and
the normalised hit-content diff against `regate-7ec3f5b-topup72/grep-surface.log` is empty
(`grep-diff-vs-topup72.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was sengi (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=sengi`, managed runner
`sengi-basic-4-ubuntu-2404` at 4/8; GitHub circuit-open on queue-stalled run 50957969164
(queued, age 1808s), Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare
ineligible for slice kinds; GH core 82%; `evidence/regate-7ec3f5b-topup73/route.log`), so a
byte-identical rerun would add nothing.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=sengi` at 4/8 capacity per ROUTE_RATIONALE with GitHub circuit-open on queue-stalled run 50957969164, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 81)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 82 — top-up re-dispatch (2026-12-22, seventy-fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `e4a748219e08dd255c9250c5f96133b57d39ad89` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`).
Gate outputs kept in `evidence/regate-7ec3f5b-topup74/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the last reachable reading had the pin far
behind upstream. The campaign pin is an owner ruling and the pin checkout HEAD is unchanged
(`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup74/grep-surface.log` (sha256
`a4579a937c021a6446d988b0f147410f64098f77763ac712f803c260c97abdb9`; differs from the previous
pass only through the embedded run timestamp and listing dates), script `run-grep.sh`, verdicts
`VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #74 and
the normalised hit-content diff against `regate-7ec3f5b-topup73/grep-surface.log` is empty
(`grep-diff-vs-topup73.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was sengi (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=sengi`, managed runner
`sengi-basic-4-ubuntu-2404` at 5/8; GitHub circuit-open on queue-stalled run 50957436979 (queued,
age 1808s), Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for
slice kinds; GH core 78%; `evidence/regate-7ec3f5b-topup74/route.log`), so a byte-identical rerun
would add nothing.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=sengi` at 5/8 capacity per ROUTE_RATIONALE with GitHub circuit-open on queue-stalled run 50957436979, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 82)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 83 — top-up re-dispatch (2026-12-22, seventy-sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `e4a748219e08dd255c9250c5f96133b57d39ad89` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (owners `["AdLf0208"]`,
`kind = "native-mod"`) = the delivered package (read fresh this pass into `registry-main.toml`);
**no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup75/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log`), so there is no fresh upstream reading; the campaign pin is an owner ruling and
the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup75/grep-surface.log` (sha256
`bcf114368153b0295e7a77e62fa37914ae034584909b55c8c201b992f721ef5b`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #75 and the normalised hit-content diff against
`regate-7ec3f5b-topup74/grep-surface.log` is empty (`grep-diff-vs-topup74.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565), so there was nothing to add;
this pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2 byte-identical,
check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`, `SHOT_GATE=PASS
frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time had no eligible provider and fell back to
`ROUTE_BACKEND=github` queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
GitHub circuit-open on queue-stalled run 50960822473 (queued, age 1807 s), Sengi at capacity
(active 8/8), Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible
for slice kinds; GH core 73%; `evidence/regate-7ec3f5b-topup75/route.log`), so a byte-identical
rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run had no eligible provider and fell back to `ROUTE_BACKEND=github` queued per ROUTE_RATIONALE with GitHub circuit-open on queue-stalled run 50960822473, Sengi at capacity 8/8, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 83)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 84 — top-up re-dispatch (2026-12-22, seventy-seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `596bc2778d1eed79e770ce1d7c78e138ebab6153` (fresh read; main moved since the
previous pass, the entry did not); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup76/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup76/grep-surface.log` (sha256
`c17ff90b134f9ee4beb221e734ea9b6476f566d0601dc0f616127dae7b9aa409`; differs from the previous
pass only through the embedded run timestamp and listing dates), script `run-grep.sh`, verdicts
`VERDICT.md`. surface.json sha256
`1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463` (unchanged since slice 7),
api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are identical to pass #76 and
the normalised hit-content diff against `regate-7ec3f5b-topup75/grep-surface.log` is empty
(`grep-diff-vs-topup75.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was sengi (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=sengi`, managed runner
`sengi-basic-4-ubuntu-2404` at 5/8; GitHub circuit-open on queue-stalled run 50960822473,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
GH core 99%; `evidence/regate-7ec3f5b-topup76/route.log`), so a byte-identical rerun would add
nothing.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=sengi` at 5/8 capacity per ROUTE_RATIONALE with GitHub circuit-open on queue-stalled run 50960822473, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 84)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 85 — top-up re-dispatch (2026-12-22, seventy-eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `fe7718a808d81ec11958013381bce10dc54c8b6d` (fresh read; main moved since the
previous pass, the entry did not); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup77/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup77/grep-surface.log` (sha256
`93db46482cb6e6067badbee674a2c6ba72984bffa7a07213362eb56be43861b3`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #77 and the normalised hit-content diff against
`regate-7ec3f5b-topup76/grep-surface.log` is empty (`grep-diff-vs-topup76.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was sengi (`gh-slice.sh route
allthearcanistgear --kind full --dry-run`: `ROUTE_BACKEND=sengi`, managed runner
`sengi-basic-4-ubuntu-2404` at 7/8; GitHub circuit-open on queue-stalled run 50963432843,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
GH core 94%; `evidence/regate-7ec3f5b-topup77/route.log`), so a byte-identical rerun would add
nothing.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run chose `ROUTE_BACKEND=sengi` at 7/8 capacity per ROUTE_RATIONALE with GitHub circuit-open on queue-stalled run 50963432843, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 85)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 86 — top-up re-dispatch (2026-12-22, seventy-ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `fe7718a808d81ec11958013381bce10dc54c8b6d` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup78/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup78/grep-surface.log` (sha256
`22e71300a7d6616aecfbbefcf6bb36ae3295c4f0c96742dce6f2519f813a59c8`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #78 and the normalised hit-content diff against
`regate-7ec3f5b-topup77/grep-surface.log` is empty (`grep-diff-vs-topup77.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time had no eligible provider and fell back to
`ROUTE_BACKEND=github` queued (`gh-slice.sh route allthearcanistgear --kind full --dry-run`:
GitHub circuit-open on queue-stalled run 50963432843 (queued, age 1813 s), Sengi at capacity
(active 9/8), Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible
for slice kinds; GH core 91%; `evidence/regate-7ec3f5b-topup78/route.log`), so a byte-identical
rerun would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run had no eligible provider and fell back to `ROUTE_BACKEND=github` queued per ROUTE_RATIONALE with GitHub circuit-open on queue-stalled run 50963432843, Sengi at capacity 9/8, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 86)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 87 — top-up re-dispatch (2026-12-22, eightieth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `fe7718a808d81ec11958013381bce10dc54c8b6d` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup79/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup79/grep-surface.log` (sha256
`f73daf9eb17af44df8c5d1bc981a275224cfe82fca58f933f2297a5fd08c3815`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #79 and the normalised hit-content diff against
`regate-7ec3f5b-topup78/grep-surface.log` is empty (`grep-diff-vs-topup78.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was availability-aware
`ROUTE_BACKEND=sengi` (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: GitHub
unavailable circuit-open on queue-stalled run 50964420598 (queued, age 1825 s), Sengi ready 4/8,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice
kinds; GH core 88%; `evidence/regate-7ec3f5b-topup79/route.log`), so a byte-identical rerun would
only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` 4/8 under availability-aware routing with GitHub circuit-open on queue-stalled run 50964420598, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 87)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 88 — top-up re-dispatch (2026-12-22, eighty-first pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `fe7718a808d81ec11958013381bce10dc54c8b6d` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup80/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup80/grep-surface.log` (sha256
`6c242926a09398f6dbb7c4d96eda9a8461e5ca664aa5c0f8c93a52ff3c0f68b4`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #80 and the normalised hit-content diff against
`regate-7ec3f5b-topup79/grep-surface.log` is empty (`grep-diff-vs-topup79.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` as the queued
fallback (`gh-slice.sh route allthearcanistgear --kind full --dry-run`: no eligible provider -
GitHub circuit-open on queue-stalled run 50968180870, Sengi at capacity 8/8, Groundbox
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds; GH core
83%; `evidence/regate-7ec3f5b-topup80/route.log`), so a byte-identical rerun would only re-prove
the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` as the queued fallback with no eligible provider under availability-aware routing (GitHub circuit-open on queue-stalled run 50968180870, Sengi at capacity 8/8, Groundbox quota-exhausted, CircleCI unavailable, Cloudflare ineligible for slice kinds), and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 88)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 89 — top-up re-dispatch (2026-12-22, eighty-second pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `fe7718a808d81ec11958013381bce10dc54c8b6d` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup81/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup81/grep-surface.log` (sha256
`95a9af55ffc0910a819b57f6c7e0d2ccb80d159b7d486d0c50e4ad8b1ea8e43f`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #81 and the normalised hit-content diff against
`regate-7ec3f5b-topup80/grep-surface.log` is empty (`grep-diff-vs-topup80.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub unavailable circuit-open on queue-stalled run 50968180870, Sengi ready
6/8, Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice
kinds; GH core 78%; `evidence/regate-7ec3f5b-topup81/route.log`), so a byte-identical rerun would
only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` 6/8 under availability-aware routing with GitHub circuit-open on queue-stalled run 50968180870, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 89)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 90 — top-up re-dispatch (2026-12-22, eighty-third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `fe7718a808d81ec11958013381bce10dc54c8b6d` (fresh read, unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup82/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup82/grep-surface.log` (sha256
`f2f037751a5c5a5a133b474e1b84812e048e95cce7f70f0b963dec75c6713a9d`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #82 and the normalised hit-content diff against
`regate-7ec3f5b-topup81/grep-surface.log` is empty (`grep-diff-vs-topup81.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: GitHub ready at 15/20 active, core 72%; Sengi at capacity 9/8, Groundbox
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`evidence/regate-7ec3f5b-topup82/route.log`), so a byte-identical rerun would only re-prove the
same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` 15/20 under availability-aware routing with Sengi at capacity 9/8, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 90)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 91 — top-up re-dispatch (2026-12-22, eighty-fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `34053fb1f2db22385463e4e4caab06a50db80e99` (fresh read this pass; the head
moved since the previous pass while the entry is unchanged); `mods/allthearcanistgear.toml` newest
record **0.1.4** (sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the
delivered package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup83/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup83/grep-surface.log` (sha256
`7a275e1843bd240ebc928a45a52f7669b54ae05ce20bbf5dae176e8169f23b97`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #83 and the normalised hit-content diff against
`regate-7ec3f5b-topup82/grep-surface.log` is empty (`grep-diff-vs-topup82.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub ready at 17/20 active, core 96%; Sengi ready at 3/8 with runner label
`sengi-basic-4-ubuntu-2404`; Groundbox quota-exhausted; CircleCI token invalid/suspended;
Cloudflare ineligible for slice kinds; `evidence/regate-7ec3f5b-topup83/route.log`), so a
byte-identical rerun would only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` 3/8 under availability-aware routing with GitHub ready at 17/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 91)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 92 — top-up re-dispatch (2026-12-22, eighty-fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `34053fb1f2db22385463e4e4caab06a50db80e99` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup84/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup84/grep-surface.log` (sha256
`c59ddffb5323da079be768db191481f7069e55b4c5b1b145f35104921515231d`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #84 and the normalised hit-content diff against
`regate-7ec3f5b-topup83/grep-surface.log` is empty (`grep-diff-vs-topup83.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub ready at 19/20 active, core 91%; Sengi ready at 7/8 with runner label
`sengi-basic-4-ubuntu-2404`; Groundbox quota-exhausted; CircleCI token invalid/suspended;
Cloudflare ineligible for slice kinds; `evidence/regate-7ec3f5b-topup84/route.log`), so a
byte-identical rerun would only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` 7/8 under availability-aware routing with GitHub ready at 19/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 92)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 93 — top-up re-dispatch (2026-12-22, eighty-sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `34053fb1f2db22385463e4e4caab06a50db80e99` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup85/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup85/grep-surface.log` (sha256
`07bf96261a92cb053cef81c1a54b133aadc566ddec33a71191983a359b94e8a9`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #85 and the normalised hit-content diff against
`regate-7ec3f5b-topup84/grep-surface.log` is empty (`grep-diff-vs-topup84.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: GitHub ready at 14/20 active, core 87%; Sengi at capacity 9/8; Groundbox
quota-exhausted; CircleCI token invalid/suspended; Cloudflare ineligible for slice kinds;
`evidence/regate-7ec3f5b-topup85/route.log`), so a byte-identical rerun would only re-prove the
same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` 14/20 under availability-aware routing with Sengi at capacity 9/8, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 93)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 94 — top-up re-dispatch (2026-12-22, eighty-seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `34053fb1f2db22385463e4e4caab06a50db80e99` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup86/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup86/grep-surface.log` (sha256
`47c0800610f991426873885ee1c5d88195c9f2dff8bd25fd9d5941baf58ad998`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to pass #86 and the normalised hit-content diff against
`regate-7ec3f5b-topup85/grep-surface.log` is empty (`grep-diff-vs-topup85.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub at capacity 24/20; Sengi ready 6/8 selected; Groundbox quota-exhausted;
CircleCI token invalid/suspended; Cloudflare ineligible for slice kinds; `ROUTE_EST_SECONDS=600`;
`evidence/regate-7ec3f5b-topup86/route.log`), so a byte-identical rerun would only re-prove the
same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` 6/8 under availability-aware routing with GitHub at capacity 24/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Slice 95 — top-up re-dispatch (2026-12-22, eighty-eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `34053fb1f2db22385463e4e4caab06a50db80e99` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup87/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup87/grep-surface.log` (sha256
`a56894cb2cd47cefb422b704dea43fc20532a680ba4ac2e0e642265741049e43`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup86/grep-surface.log` is empty (`grep-diff-vs-topup86.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub ready at 17/20, Sengi ready 3/8 selected, Groundbox quota-exhausted,
CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds; `ROUTE_EST_SECONDS=600`;
`evidence/regate-7ec3f5b-topup87/route.log`), so a byte-identical rerun would only re-prove the
same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` 3/8 under availability-aware routing with GitHub ready at 17/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 95)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 96 — top-up re-dispatch (2026-12-22, eighty-ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `739613f7596258df8426201b558ce89606ad6bbb` (fresh read this pass; the head moved
since the previous pass while the entry is unchanged); `mods/allthearcanistgear.toml` newest
record **0.1.4** (sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the
delivered package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup88/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup88/grep-surface.log` (sha256
`3c2ea64dc7e5e6db56266aae1448b82066df0a73d927e5b31e94550392fd20b3`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup87/grep-surface.log` is empty (`grep-diff-vs-topup87.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: no eligible provider - GitHub at capacity 20/20, Sengi at capacity 8/8,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `evidence/regate-7ec3f5b-topup88/route.log`), so a byte-identical rerun
would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` as the queued fallback with no eligible provider under availability-aware routing (GitHub at capacity 20/20, Sengi at capacity 8/8, Groundbox quota-exhausted, CircleCI unavailable, Cloudflare ineligible for slice kinds), and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 96)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 97 — top-up re-dispatch (2026-12-22, ninetieth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `687357446f77864a235f6fd34bc1ac11c314c268` (fresh read this pass; the head moved
since the previous pass's `739613f7…` while the entry is unchanged); `mods/allthearcanistgear.toml`
newest record **0.1.4** (sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) =
the delivered package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup89/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup89/grep-surface.log` (sha256
`3a6cfaecfaddf860148a7d253939e452c71fcbd6fa17b8ac30285621673abba1`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup88/grep-surface.log` is empty (`grep-diff-vs-topup88.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: no eligible provider - GitHub at capacity 20/20, Sengi at capacity 8/8,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `evidence/regate-7ec3f5b-topup89/route.log`), so a byte-identical rerun
would only queue.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` as the queued fallback with no eligible provider under availability-aware routing (GitHub at capacity 20/20, Sengi at capacity 8/8, Groundbox quota-exhausted, CircleCI unavailable, Cloudflare ineligible for slice kinds), and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 97)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 98 — top-up re-dispatch (2026-12-22, ninety-first pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `687357446f77864a235f6fd34bc1ac11c314c268` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml` after one TLS-timeout retry); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup90/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup90/grep-surface.log` (sha256
`d9a647fa6525caae8a5edcf06d7de2ed4d3c37f296c0bae7e5121257c0febc77`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup89/grep-surface.log` is empty (`grep-diff-vs-topup89.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub ready 19/20 core 95%, Sengi ready 6/8 selected, Groundbox
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `evidence/regate-7ec3f5b-topup90/route.log`), so a byte-identical rerun
would only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` 6/8 under availability-aware least-utilization with GitHub ready at 19/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 98)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 99 — top-up re-dispatch (2026-12-22, ninety-second pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `687357446f77864a235f6fd34bc1ac11c314c268` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup91/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup91/grep-surface.log` (sha256
`f7e13eb556314c5fdde5672ef96b6e94c537d366c1ec69a2c438606e0c1f3c85`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup90/grep-surface.log` is empty (`grep-diff-vs-topup90.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub ready 19/20 core 90%, Sengi ready 7/8 selected, Groundbox
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `evidence/regate-7ec3f5b-topup91/route.log`), so a byte-identical rerun
would only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` 7/8 under availability-aware least-utilization with GitHub ready at 19/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 99)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 100 — top-up re-dispatch (2026-12-22, ninety-third pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `687357446f77864a235f6fd34bc1ac11c314c268` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup92/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup92/grep-surface.log` (sha256
`d671d3613724f048405dc71e85adad6aaf25dc5281a3531bcf3f54f691b1ce3d`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup91/grep-surface.log` is empty (`grep-diff-vs-topup91.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: GitHub ready 19/20 core 87% selected, Sengi at capacity 8/8, Groundbox
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` at 19/20 under availability-aware least-utilization with Sengi at capacity 8/8, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 100)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 101 — top-up re-dispatch (2026-12-22, ninety-fourth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `687357446f77864a235f6fd34bc1ac11c314c268` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup93/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup93/grep-surface.log` (sha256
`5f08f4d4986d5990e3528120c9c4d13f578209b8a5a9a425808390528c611113`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup92/grep-surface.log` is empty (`grep-diff-vs-topup92.log`, 0 lines).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: GitHub ready 19/20 core 82% selected, Sengi at capacity 9/8, Groundbox
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` at 19/20 under availability-aware least-utilization with Sengi at capacity 9/8, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 101)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 102 — top-up re-dispatch (2026-12-22, ninety-fifth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `fdc3a25330074dc07d9e981876b8e4ee9ce8b07c` (fresh read; moved since the
previous pass's `687357446f…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup94/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup94/grep-surface.log` (sha256
`647a3ff7b8b6eee7f0f02d305e0d1027a87ce3128df8359a1937e764e44f8079`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup93/grep-surface.log` is empty (`grep-diff-vs-topup93.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: GitHub ready 14/20 core 77% selected, Sengi ready 6/8 but quota-unverified,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` at 14/20 under availability-aware least-utilization with Sengi ready but quota-unverified, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 102)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 103 — top-up re-dispatch (2026-12-22, ninety-sixth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `f9ec7dbf92716b0691b7a5e258b1273e0b37ecf0` (fresh read; moved since the
previous pass's `fdc3a253…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup95/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup95/grep-surface.log` (sha256
`a5f7085d24e4e6544eb938cb02498d731757f5907439191b30ac3a526e1273bb`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup94/grep-surface.log` is empty (`grep-diff-vs-topup94.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: Sengi ready 4/8 selected, GitHub ready 12/20 core 72%, Groundbox
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` at 4/8 under availability-aware least-utilization with GitHub ready at 12/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 103)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 104 — top-up re-dispatch (2026-12-22, ninety-seventh pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ffeda3d1e0370c382426bb9ecbe8a1bb59e09d5e` (fresh read; moved since the
previous pass's `f9ec7dbf…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup96/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup96/grep-surface.log` (sha256
`56382a9209e9793f32c67eccd685cf2917ddc1fe07327ae0ea13284e0a2a6145`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup95/grep-surface.log` is empty (`grep-diff-vs-topup95.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: GitHub ready 19/20 core 95% selected, Sengi queued backlog 6 >= 4, Groundbox
unavailable quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice
kinds; `ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the
same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` at 19/20 under availability-aware least-utilization with Sengi queued backlog 6 >= 4, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 104)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 105 — top-up re-dispatch (2026-12-22, ninety-eighth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `9eb3f9ef33c61f58ba0ff15eea8319f8c023be9d` (fresh read; moved since the
previous pass's `ffeda3d1…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup97/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup97/grep-surface.log` (sha256
`81df8fbd8b1837d6039b754d354db3165b7455e412a8bb0b6b618ce0d114399a`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup96/grep-surface.log` is empty (`grep-diff-vs-topup96.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 375,904 bytes, 223 entries, 178 files): 20 item model files (12 armour + 4 spell
books + 4 threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi`
(availability-aware least-utilization: GitHub ready active 18/20 core 90%, Sengi ready 6/8
(connection-confirmed, quota-unverified) selected at the lowest ratio, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` at 6/8 under availability-aware least-utilization with GitHub at 18/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 105)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 106 — top-up re-dispatch (2026-12-22, ninety-ninth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `9eb3f9ef33c61f58ba0ff15eea8319f8c023be9d` (fresh read; unchanged since the
previous pass's read); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup98/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup98/grep-surface.log` (sha256
`dcfb25e0bff9b2a15cca941eba60a75dea1fda84f4abde40c2be591f107bfeec`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup97/grep-surface.log` is empty (`grep-diff-vs-topup97.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi`
(availability-aware least-utilization: GitHub ready active 18/20 core 86%, Sengi ready 7/8
(connection-confirmed, quota-unverified) selected at the lowest ratio, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` at 7/8 under availability-aware least-utilization with GitHub at 18/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 106)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 107 — top-up re-dispatch (2026-12-22, hundredth pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `9eb3f9ef33c61f58ba0ff15eea8319f8c023be9d` (fresh read; unchanged since the
previous pass's read); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup99/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup99/grep-surface.log` (sha256
`a694748563614afc2b13b4d51b00fcb7dfc8a93d90173bfef482eae96cd5b9d6`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup98/grep-surface.log` is empty (`grep-diff-vs-topup98.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi`
(availability-aware least-utilization: GitHub ready at capacity active 27/20 core 82%, Sengi ready
6/8 (connection-confirmed, quota-unverified) selected at the lowest ratio, Groundbox unavailable
quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` at 6/8 under availability-aware least-utilization with GitHub at capacity 27/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 107)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 108 — top-up re-dispatch (2026-12-22, 101st pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `9eb3f9ef33c61f58ba0ff15eea8319f8c023be9d` (fresh read; unchanged since the
previous pass's read); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup100/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup100/grep-surface.log` (sha256
`8074a8d0961fc2cc8164b7f835ec20b352e6a64ba797d0a6ef2a309a6280e05c`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup99/grep-surface.log` is empty (`grep-diff-vs-topup99.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 223 entries, 178 files): 20 item model files (12 armour + 4 spell books + 4
threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization: GitHub ready active 18/20 core 78% selected at the lowest ratio, Sengi at
capacity 9/8 with 2 queued, Groundbox unavailable quota-exhausted, CircleCI token
invalid/suspended, Cloudflare ineligible for slice kinds; `ROUTE_EST_SECONDS=600`; `route.log`), so
a byte-identical rerun would only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` at 18/20 under availability-aware least-utilization with Sengi at capacity, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 108)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 109 — top-up re-dispatch (2026-12-22, 102nd pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `863ed579db662428d6ebb5fc599cd400c3eaa271` (fresh read; moved since the
previous pass's `9eb3f9ef…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup101/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup101/grep-surface.log` (sha256
`37e99fc0ee44f96d20216662d77512ce290b44deadbead9e85e249483377ddd0`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup100/grep-surface.log` is empty (`grep-diff-vs-topup100.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 375,904 bytes, 223 entries, 178 files): 20 item model files (12 armour + 4 spell
books + 4 threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub at capacity active 22/20 core 71%, Sengi ready 6/8 (connection-confirmed,
quota-unverified) selected at the lowest eligible ratio, Groundbox unavailable quota-exhausted,
CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds; `ROUTE_EST_SECONDS=600`;
`route.log`), so a byte-identical rerun would only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` at 6/8 under availability-aware least-utilization with GitHub at capacity 22/20, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 109)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 110 — top-up re-dispatch (2026-12-22, 103rd pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `f19ee2984ee1e408ea5b3908ee30ca94c79e9f42` (fresh read; moved since the
previous pass's `863ed579…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup102/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup102/grep-surface.log` (sha256
`ee2ca41797531e0fd08222b07e56c0f0413a2c42e6c5284dc40aa585e0b2bceb`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup101/grep-surface.log` is empty (`grep-diff-vs-topup101.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 375,904 bytes, 223 entries, 178 files): 20 item model files (12 armour + 4 spell
books + 4 threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
routing found no eligible provider: GitHub at capacity active 21/20 core 95%, Sengi ready but
queued backlog 6 >= 4, Groundbox unavailable quota-exhausted, CircleCI token invalid/suspended,
Cloudflare ineligible for slice kinds, so GitHub was selected as the queued fallback;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` as the queued fallback with GitHub at capacity 21/20, Sengi backlog 6, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 110)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 111 — top-up re-dispatch (2026-12-22, 104th pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `f19ee2984ee1e408ea5b3908ee30ca94c79e9f42` (fresh read; unchanged since the
previous pass); `mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17,
sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup103/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup103/grep-surface.log` (sha256
`86c9e1b96c53a8c37d6895c92d01b86caf5086a63d621394077fa254c3ec1dba`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup102/grep-surface.log` is empty (`grep-diff-vs-topup102.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 375,904 bytes, 223 entries, 178 files): 20 item model files (12 armour + 4 spell
books + 4 threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (availability-aware
least-utilization routing: GitHub ready active 18/20 core 90%, Sengi ready but queued backlog 4 >= 4,
Groundbox unavailable quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for
slice kinds, so GitHub was selected as the least-loaded eligible provider;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` via availability-aware least-utilization with GitHub active 18/20, Sengi backlog 4, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 111)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 112 — top-up re-dispatch (2026-12-22, 105th pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ae1e3a5f6120b4c512b18b82735e107498dc12ec` (fresh read this pass);
`mods/allthearcanistgear.toml` newest record **0.1.4** (published 2026-12-17, sha256
`0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered package (read
fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup104/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup104/grep-surface.log` (sha256
`62ec8d0db2014f43794dd9671496279474a5156b8fa4618db9d77ea47063a275`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup103/grep-surface.log` is empty (`grep-diff-vs-topup103.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 375,904 bytes, 223 entries, 178 files): 20 item model files (12 armour + 4 spell
books + 4 threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (GitHub selected
as the queued fallback: GitHub at capacity active 22/20 core 87%, Sengi circuit-open queued-stalled,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` as the queued fallback with GitHub at capacity 22/20, Sengi circuit-open, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 112)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 113 — top-up re-dispatch (2026-12-22, 106th pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `ce495d7dfaa3b22158e82d409fa4ccb1d51b4e29` (fresh read this pass; moved since
the previous pass's `ae1e3a5f…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (published
2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered
package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup105/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup105/grep-surface.log` (sha256
`3668bc0f423c255f63d3e136e8baacdaac088fa97b645089273ff93ab6baacbf`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup104/grep-surface.log` is empty (`grep-diff-vs-topup104.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 375,904 bytes, 223 entries, 178 files): 20 item model files (12 armour + 4 spell
books + 4 threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=github` (GitHub selected
as the queued fallback: GitHub at capacity active 20/20 core 79%, Sengi circuit-open queued-stalled,
Groundbox quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for slice kinds;
`ROUTE_EST_SECONDS=600`; `route.log`), so a byte-identical rerun would only re-prove the same
package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=github` as the queued fallback with GitHub at capacity 20/20, Sengi circuit-open, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 113)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 114 — top-up re-dispatch (2026-12-22, 107th pass): gate re-check at `7ec3f5b`, evidence only

Changelog: none. The campaign pin did not move (pin checkout HEAD
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`), no watched surface landed, `src/` is untouched and the
delivered package stays **0.1.4**, 52,771 B, sha256
`0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

Gate (fresh, this pass): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`);
`dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py`
exit 3 with its generic registry warning, which is the owned-entry case here, not a duplicate;
registry `main` head `8308163bfb9500b42a9adc23f0e8261726348404` (fresh read this pass; moved since
the previous pass's `ce495d7d…`); `mods/allthearcanistgear.toml` newest record **0.1.4** (published
2026-12-17, sha256 `0c9a6771…e0250`, owners `["AdLf0208"]`, `kind = "native-mod"`) = the delivered
package (read fresh this pass into `registry-main.toml`); **no open PR** for the id
(`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> empty).
Gate outputs kept in `evidence/regate-7ec3f5b-topup106/` (`licence-gate.log`, `dispatch-gate.log`,
`precheck.log`, `registry-main.toml`, `registry-main-head.sha`, `registry-pr.log`, `pin-head.log`,
`manifest.log`, `package-sha256.log`, `gh-run-list.log`, `route.log`, `pin-watch.log`,
`harness-shot-check.log`, `jar-census.log`, `run-gate.sh`, `run-grep.sh`, `jar-census.py`,
`VERDICT.md`).

Pin watch: `check-pin-updates.py` did not finish this pass (`timeout 180`, exit 124,
`pin-watch.log` empty), so there is no fresh upstream reading; the campaign pin is an owner ruling
and the pin checkout HEAD is unchanged (`7ec3f5b…`), so a top-up re-gates at `7ec3f5b` only and a
repin audit is the orchestrator's call.

### Re-gate

Evidence: `evidence/regate-7ec3f5b-topup106/grep-surface.log` (sha256
`a90b7590c50e9f0939326e7bb4d1425206d974523423ffcbac211e19dce16e30`; differs from the previous
pass only through the embedded run timestamp), script `run-grep.sh`, verdicts `VERDICT.md`.
surface.json sha256 `1bb50067af03ad3f40321d0ac1657f14951696d43e3c790b3ffe9b9677d7b463`
(unchanged since slice 7), api-source `ports/_shared/sdk/7ec3f5b/crates/`. The grep-exit lines are
identical to the previous pass and the normalised hit-content diff against
`regate-7ec3f5b-topup105/grep-surface.log` is empty (`grep-diff-vs-topup105.log`, 0 lines; 28 greps).

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level`/`SlotLevel`, `PerkUtil`/`countForPerk`, `perk` | grep exit 1, 0 hits (the broad `slot.{0,30}level` hits are anvil/menu prose and hook-name enumeration such as `get_enchantment_level_for.mod_slot`, not a slot level) |
| Named slot group applies | `NamedSlotGroup`/`named_slot` | type exists (`horizon-mod-vocab/src/item/types.rs:352`); its docs (`:514`) say the modifier "is stored but does not yet apply" (equipment evaluators match vanilla group names only) |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | counterparts still `none (Curios' SlotChangeEvent)` / `.Pre`; Horizon's mod-slot hooks (`ModSlotChanged`/`ModSlotWillChange`) are fed only by the mod that owns the slot |
| Apparatus recipe type | `apparatus`/`enchanting_apparatus` | grep exit 1, 0 hits |
| Spell-book component | `spell_book`/`spellbook`, `ars_nouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health`, `recipe_type`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256
`4f047043…ddf3b`, 375,904 bytes, 223 entries, 178 files): 20 item model files (12 armour + 4 spell
books + 4 threads) and **24 recipe files** - 19 `minecraft:smithing_transform`, 4
`ars_nouveau:enchanting_apparatus` (threads), 1 `minecraft:crafting_shapeless` creative spell book
(`jar-census.log`, script `jar-census.py`). The coverage table above is unchanged: no family was
wired, no unit test was invented, `src/` is untouched.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches
`--offscreen` (line 175), defines `SHOT_DIR` (line 70) and the default leg ends with phase E
capturing `ctl screenshot "$SHOT_DIR/default-full-set.png"` (line 565); nothing to add, and this
pass made no port edit at all (`harness-shot-check.log`).

No hosted run was dispatched: no product bytes changed, and the delivered package's hosted proof
at this exact pin is run 50740520567 (slice 25: ladder+e2e green, 13 tests, package x2
byte-identical, check/fits `EXIT:0`, e2e `PASS`/`EXIT:0`, inverted `SELFTEST` FAIL/`EXIT:1`,
`SHOT_GATE=PASS frames=1`), mirrored at
`ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-50740520567/`; this pass's
`gh run list` shows it as the newest run on the branch (completed/success 48m17s, nothing in
flight; `gh-run-list.log`). The route at re-gate time was `ROUTE_BACKEND=sengi` (availability-aware
least-utilization: GitHub ready active 19/20 core 72%, Sengi ready active 4/8 and selected,
Groundbox unavailable quota-exhausted, CircleCI token invalid/suspended, Cloudflare ineligible for
slice kinds; `ROUTE_EST_SECONDS=600`; `route.log`), and the existing run predates this routing, so
a byte-identical rerun would only re-prove the same package.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: headless (no in-game leg ran: evidence-only re-gate at `7ec3f5b`, no watched surface landed and no product bytes changed), no frames, no visual claim

CI: backend=github (hosted run 50740520567 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; this evidence-only pass dispatched no new run because no product bytes changed and the campaign pin did not move; the re-gate-time route dry-run selected `ROUTE_BACKEND=sengi` by availability-aware least-utilization with GitHub active 19/20 core 72%, Sengi active 4/8, Groundbox quota-exhausted, CircleCI unavailable and Cloudflare ineligible for slice kinds, and the existing run predates dispatch routing so it carries no ROUTE_DECISION line from dispatch); single backend: no other backend tried

## Next slice (after slice 114)

Re-gate at the next campaign-pin move with the same watched symbols (`slot_level`,
`PerkUtil`/`countForPerk`, a named slot group whose modifier applies, a stamped
`SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface,
a spell-book component); a repin audit may come first. If the slot-with-level surface lands, wire
`VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots ->
`/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the
artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked
verdicts stand and no dead code is added.

## Slice 79 — re-gate at `ee172b7` and re-cut 0.1.5 for game 26.4.1 (hosted pipeline)

Changelog: re-cut `allthearcanistgear` to the campaign pin `ee172b7b26ebc080a62d0914363e5e3c4de68c84` + mixins `4b21053b491513f3991272cca1898e39889de06c` (launcher 0.2.123, game **26.4.1**). The delivered 0.1.4 named the retired `7ec3f5b` pin, so it was frozen until re-cut; behaviour is unchanged and `src/` is untouched.

Gate (fresh, this slice): `licence-gate.py` exit 0 (`LGPL-3.0-only status=pending -> dispatchable`); `dispatch-gate.py` exit 6 (`OURS on main … publish an Update, never an Add`); `precheck-mod.py` exit 3 with its generic registry warning (the owned-entry case, not a duplicate); registry `main` head `d5670b068be966b13636e06819e3de5f98e974e0`, `mods/allthearcanistgear.toml` newest record **0.1.4** (`kind = "native-mod"`, owners `["AdLf0208"]`, sha256 `0c9a6771…e0250`) = the previous delivered package; **no open PR** for the id (`gh pr list -R horizon-rust/horizon-mods --state open --search 'allthearcanistgear in:title'` -> `[]`). Delivered package before re-cut: 52,771 B, sha256 `0c9a6771e84ca6a541e59f43097831b95b565f9eb7f38b10f5e58f680bae0250`.

### Re-gate at `ee172b7`

Evidence: `evidence/regate-ee172b7/grep-surface.log` (sha256 `d91ca8803aee6d5b4d66ee8a24df4852143be3757fda1829f10692d45bb52dfd`), script `run-grep.sh`, verdicts `VERDICT.md`; surface.json sha256 `701e15ced2e2adae1352a3e672bf7bba7905d87d2d98434572aac7b6f1ac6779`; api-source `ports/_shared/sdk/ee172b7/crates/`.

| Family | Term(s) | Verdict |
|---|---|---|
| Curios slot-with-level | `slot_level\|SlotLevel\|slotlevel`, `PerkUtil\|perk_util\|countForPerk\|count_for_perk`, `perk` | grep exit 1, 0 hits (broad `slot.{0,30}level` hits are anvil prose, `get_enchantment_level_for.mod_slot`, `StorageSlot.level`, `Level cost`, not a slot level) |
| Named slot group whose modifier applies | `NamedSlotGroup\|named_slot` | **DELTA**: `horizon-mod-vocab/src/item/types.rs:405-430,508-540` now carries `NamedSlotGroup.slots: Option<BTreeSet<EquipmentSlot>>` and its docs say a named group applies only in its covered slots (vanilla `EquipmentSlot`s; `None` covers all slots, backward-compatible). Still no Curios slot registry, no `slot_level`, no `PerkUtil`/`countForPerk`, so `VitalityPerk`'s `+2 × slotValue` cannot be counted faithfully and the slot-with-level surface has **not** landed |
| Stamped `SlotChangeEvent` equivalent | `SlotChangeEvent` | `none (Curios' SlotChangeEvent)` / `.Pre` (`hooks/mod_slot_changed.rs:16`, `hooks/mod_slot_will_change.rs:20`) |
| Apparatus recipe type | `apparatus\|enchanting_apparatus` | grep exit 1, 0 hits (generic `register_recipe_type` only) |
| Spell-book component | `spell_book\|spellbook\|SpellBook`, `ars_nouveau\|ArsNouveau`, `caster` | grep exit 1, 0 hits |
| Positive controls | `max_health\|MAX_HEALTH`, `recipe_type\|RecipeType`, `minecraft:armor` | exit 0 (grep works) |

Jar census re-derived exactly from the cached jar (`allthearcanistgear-1.21.1-21.3.2.jar`, sha256 `4f047043…ddf3b`, 223 entries, 178 files): 20 item model files and **24 recipe files** — 19 `minecraft:smithing_transform`, 4 `ars_nouveau:enchanting_apparatus`, 1 `minecraft:crafting_shapeless` (`evidence/regate-ee172b7/jar-census.log`). Coverage table above is unchanged: no dead code added, `blocked(no-curios-slot)`, `blocked(no-spellbook-component)`, `blocked(no-apparatus-recipe-type)` stand.

Harness check before editing (owner screenshot ruling): `tools/e2e.sh` already launches `--offscreen` (line 175), defines `SHOT_DIR` (line 70) and captures `ctl screenshot "$SHOT_DIR/default-full-set.png"` in the default leg (line 565), so no capture needed to be added; the re-cut only re-pointed the shared-bin defaults to `ports/_shared/bin/horizon-ee172b7` and prepared 26.4.1 resources.

### Re-cut

- `bash ports/tools/repin-port.sh allthearcanistgear --bump patch --apply`: `horizon-mod.toml` version `0.1.4 → 0.1.5`, `[native].game` `26.3 → 26.4.1`, `[native].horizon` `7ec3f5b… → ee172b7…`, `[native].mixins` `e59da909… → 4b21053b…`; `.horizon/sdk/` staged from `ports/_shared/sdk/ee172b7/`.
- `Cargo.toml` version `0.1.5`; `README.md` heading `0.1.5`; `tools/e2e.sh` header and shared-bin/RES defaults moved to `horizon-ee172b7` / 26.4.1. `src/` untouched.

### Hosted evidence (run `51673888702`)

Branch `test/github-actions-allthearcanistgear` head `b53263764ed447ec68d7152cfbd70635e1dc2189` carried the exact slice bytes; run <https://github.com/AdLf0208/allthearcanistgear/actions/runs/51673888702> (jobs: ladder=success, e2e=success). Route dry-run before prepare chose `ROUTE_BACKEND=github` (active 17/20, core 90%); `dispatch` was refused by admission (queue backlog 21 >= 20), so the run came from prepare's push and carries no `ROUTE_DECISION` line from dispatch. Logs mirrored under `ports/_shared/evidence/github-actions-probes/allthearcanistgear/run-51673888702/`.

| Step | Result |
|---|---|
| `cargo fmt --check` | `EXIT:0` — `fmt.log` |
| `cargo test` | **13 passed, 0 failed**, `EXIT:0` — `unit.log` |
| `cargo clippy --all-targets -- -D warnings` | `EXIT:0`, **0 warnings** — `clippy.log` |
| package build ×2 | byte-identical (`BUILD_CMP=identical`), **52,803 B**, sha256 `de6081562a82cce683a1789c64a93eb8a2d19849c5433b4d3f3e147b4e9fcecd` — `package-manifest.txt` |
| `cargo horizon-mod check` | `native-mod`, `native-1/ee172b7…/4b21053b…`, for 26.4.1, `CHECK_EXIT=0` — `package-check.log` |
| `cargo horizon-mod fits --build ee172b7…` | `ee172b7  made for`, `FITS_EXIT=0` — `package-fits.log` |
| launcher native-build | `native-ee172b7-35541a9bb190`, `EXIT:0` — `native-build.log` |
| e2e default | **PASS + `EXIT:0`**, phase E parsed `minecraft:armor = 30.0` — `e2e-human.log` |
| inverted `SELFTEST=1` | **FAIL + `EXIT:1`** at `(selftest, must fail)` — `e2e-selftest.log` |
| screenshot gate / mirror | 1 PNG frame captured, `SHOT_GATE=PASS run=51673888702 mod=allthearcanistgear frames=1`, `PACKAGE_DEPLOYED` same sha — `package-deployed.txt`, `shot-gate.txt` |
| `verify-sdk-package.py` | **1/1, exit 0** (runtime byte-identical `88dd505796ec`, 13 tests, 0 warnings, package matches tree) |

The frame was read-open against the parsed assertions: chat shows the four Unobtainium Arcanist pieces equipped on `Player04599` and `The value of attribute Armor for entity Player04599 is 30.0`; ten full hearts and a full armour bar. Verdict **PASS-VISUAL**, recorded with sha256 `c72e4902db7c5726395ce910f0a9dcf19f477a7387ed19fb511ef4af21af7db8` in `ports/_shared/evidence/allthearcanistgear/visual-verdict-51673888702.md`; the PNG was deleted locally afterwards (`PNG_LEFT=0`).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

Visual: screenshots read-open 1 frame(s), sha256 c72e4902db7c5726395ce910f0a9dcf19f477a7387ed19fb511ef4af21af7db8, verdict recorded, PNGs deleted

CI: backend=github (push-triggered hosted run 51673888702 on `test/github-actions-allthearcanistgear`, GitHub-hosted `ubuntu-24.04`; `gh-slice.sh dispatch` was refused by queue-backlog admission, so the run came from prepare's push and carries no `ROUTE_DECISION` line from dispatch); single backend: no other backend tried

## Next slice (after slice 79)

Re-gate at the next campaign-pin move with the same watched symbols, now focusing on the missing half of the perk surface: `slot_level`, `PerkUtil`/`countForPerk`, a Curios accessory slot of level ≥ 4, a stamped `SlotChangeEvent` equivalent, an `enchanting_apparatus` recipe type with a machine surface, and a spell-book component. `NamedSlotGroup.slots` now applies in covered **vanilla** `EquipmentSlot`s, but that alone cannot count `VitalityPerk`'s `slotValue`. If the slot-with-level surface lands, wire `VitalityPerk`'s `+2 x slotValue` `MAX_HEALTH` modifier and prove it in game: empty slots -> `/attribute @s minecraft:max_health get` parses **20**, the worn `thread_vitality` reads the artefact value, and `SELFTEST=perk` inverts one tier to `FAIL`/`EXIT:1`. Until then the blocked verdicts stand and no dead code is added.

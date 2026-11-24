//! All The Arcanist Gear for Horizon — the one `impl Hooks` at the crate root.
//!
//! Upstream's `ArmorEvents.java` gates every protection on a piece worn in a
//! *vanilla* equipment slot, so the surface here is the game's own four armour
//! slots, damage types, fall handling and effect applicability — none of the
//! Ars Nouveau / Curios surface the mod's other families need. The rules live in
//! [`runtime`] and are unit-tested by `cargo test` without a game; this file
//! only converts SDK types to theirs and writes the answers back.
//!
//! | Hook | What it reads / writes |
//! |---|---|
//! | `register` | resolves the twelve armour item keys |
//! | `server_about_to_start` | reads `config/allthearcanistgear.conf` |
//! | `player_tick_post` | reads the four armour slots, caches the loadout by entity id |
//! | `living_fall` | cancels a fall when the boots' tier enables it |
//! | `living_incoming_damage` | cancels drowning, kinetic, fire, breath and wither hits |
//! | `living_drown` | cancels the drowning tick when the hat prevents it |
//! | `mob_effect_applicable` | denies wither / levitation when the leggings prevent it |
pub mod runtime;

use std::collections::BTreeMap;
use std::sync::{Mutex, MutexGuard};

use mod_api::{
    self, ConfigFileError, ConfigFiles, ConfigPath, EffectApplicable, EffectKey, Flow, Hooks,
    HostSide, ItemKey, LivingDrownEvent, LivingFallEvent, LivingIncomingDamageEvent, LoopContext,
    MobEffectApplicableEvent, PlayerRef, PlayerTickPostEvent, Registrar, RegistrationContext,
    ServerAboutToStartEvent, ServerHost,
};

use runtime::{Loadout, Settings, Slot, Tier};

/// The mod instance. One `Default` per session; `Hooks` is `Send + Sync`, so the
/// resolved keys and the cross-hook state are behind short-held mutexes.
/// The two effect keys this slice denies, resolved once at registration.
#[derive(Clone, Copy)]
struct EffectIds {
    wither: EffectKey,
    levitation: EffectKey,
}

#[derive(Default)]
struct Mod {
    ids: Mutex<Vec<(ItemKey, Tier)>>,
    effects: Mutex<Option<EffectIds>>,
    state: Mutex<State>,
}

#[derive(Default)]
struct State {
    config: Settings,
    /// The loadout of each player, keyed by the entity id the damage/fall/
    /// effect hooks carry. Rebuilt at every server player tick, exactly as
    /// upstream reads the worn slots at the moment of the event.
    worn: BTreeMap<u32, Loadout>,
}

impl Mod {
    fn ids(&self) -> MutexGuard<'_, Vec<(ItemKey, Tier)>> {
        self.ids
            .lock()
            .expect("allthearcanistgear item keys lock poisoned")
    }

    fn state(&self) -> MutexGuard<'_, State> {
        self.state
            .lock()
            .expect("allthearcanistgear state lock poisoned")
    }

    /// A short copy of the two values a hook needs; no game call happens under
    /// the lock. An entity we have never ticked wears nothing.
    fn decision(&self, entity: u32) -> (Loadout, Settings) {
        let state = self.state();
        (
            state.worn.get(&entity).copied().unwrap_or_default(),
            state.config.clone(),
        )
    }
}

/// Read `<tier>_<flag>` lines, writing upstream's defaults on first start.
fn load_config(files: &dyn ConfigFiles) -> Settings {
    let Ok(path) = ConfigPath::new(runtime::CONFIG_FILE) else {
        return Settings::default();
    };
    match files.read(&path) {
        Ok(bytes) => runtime::parse_config(&String::from_utf8_lossy(&bytes)),
        Err(ConfigFileError::NotFound) => {
            let config = Settings::default();
            let _ = files.write(&path, runtime::format_config(&config).as_bytes());
            config
        }
        Err(_) => Settings::default(),
    }
}

/// The four armour slots from the inventory report the SDK gives a player.
fn worn(host: &mut dyn ServerHost, ids: &[(ItemKey, Tier)], player: PlayerRef) -> Loadout {
    let mut out = Loadout::default();
    let Some(slots) = player.inventory_slots(host) else {
        return out;
    };
    for (index, stack) in slots {
        if let Some((_, tier)) = ids.iter().find(|(key, _)| *key == stack.item()) {
            out.wear_slot_index(index, Some(*tier));
        }
    }
    out
}

#[mod_api::horizon_mod]
impl Hooks for Mod {
    /// Resolve the twelve ids declared by this same package. A requested key is
    /// validated after all declarations, so a missing item refuses the mod
    /// instead of letting a protection silently never fire.
    fn register(&self, r: &mut dyn Registrar, _context: &RegistrationContext) {
        let mut ids = Vec::with_capacity(12);
        for tier in Tier::ALL {
            for slot in [Slot::Head, Slot::Chest, Slot::Legs, Slot::Feet] {
                ids.push((r.item_key(runtime::item_id(tier, slot)), tier));
            }
        }
        *self.ids() = ids;
        *self
            .effects
            .lock()
            .expect("allthearcanistgear effect keys lock poisoned") = Some(EffectIds {
            wither: r.effect_key("minecraft:wither"),
            levitation: r.effect_key("minecraft:levitation"),
        });
    }

    /// Open the world's config before any player ticks.
    fn server_about_to_start(
        &self,
        host: &mut dyn ServerHost,
        _event: &mut ServerAboutToStartEvent,
    ) {
        self.state().config = load_config(host.config_files());
    }

    /// The end of a player's server tick: rebuild the worn loadout from the
    /// four armour slots. The damage, fall and effect hooks take no inventory
    /// host, so this cache is how they learn what the player is wearing.
    fn player_tick_post(&self, host: HostSide, event: &mut PlayerTickPostEvent) {
        let HostSide::Server(host) = host else {
            return;
        };
        let ids = self.ids();
        let worn = worn(host, &ids, event.player);
        drop(ids);
        self.state().worn.insert(event.player.entity().id(), worn);
    }

    /// Upstream's `onPlayerFall`: the boots' `prevent_fall_damage` cancels the
    /// whole fall handling (damage and landing block effects).
    fn living_fall(&self, _context: &dyn LoopContext, event: &mut LivingFallEvent<'_>) -> Flow {
        let (worn, config) = self.decision(event.entity);
        if runtime::cancels_fall(&worn, &config) {
            Flow::Cancel
        } else {
            Flow::Continue
        }
    }

    /// Upstream's `onEntityHurt`: cancel a hit blocked by the piece in the
    /// matching slot. A cancelled hit leaves no damage, sound, knockback or
    /// cooldown — exactly `Event.setCanceled(true)`.
    fn living_incoming_damage(
        &self,
        _level: &mut dyn mod_api::LevelRandomHost,
        event: &mut LivingIncomingDamageEvent<'_>,
    ) -> Flow {
        if event.cancelled {
            return Flow::Continue;
        }
        let Ok(entity) = u32::try_from(event.entity) else {
            return Flow::Continue;
        };
        let (worn, config) = self.decision(entity);
        if runtime::cancels_damage(&worn, &config, event.source.damage_type) {
            Flow::Cancel
        } else {
            Flow::Continue
        }
    }

    /// Upstream also refills the air supply when drowning is cancelled; the
    /// pin has no air-write helper, so this cancels the drowning tick (no
    /// damage and no bubbles) and records that deviation in `notes.md`.
    fn living_drown(&self, _context: &dyn LoopContext, event: &mut LivingDrownEvent<'_>) -> Flow {
        let (worn, config) = self.decision(event.entity);
        if runtime::cancels_damage(&worn, &config, "minecraft:drown") {
            event.damage_amount = 0.0;
            event.bubble_count = 0;
            Flow::Cancel
        } else {
            Flow::Continue
        }
    }

    /// Upstream's `onEffectApplied`: the leggings deny wither and levitation.
    /// Blindness/darkness belong to the Truesight perk and are not ported.
    fn mob_effect_applicable(
        &self,
        _host: &mut dyn ServerHost,
        event: &mut MobEffectApplicableEvent,
    ) -> Option<EffectApplicable> {
        let effects = (*self
            .effects
            .lock()
            .expect("allthearcanistgear effect keys lock poisoned"))?;
        let id = if event.effect == effects.wither {
            "minecraft:wither"
        } else if event.effect == effects.levitation {
            "minecraft:levitation"
        } else {
            return None;
        };
        let (worn, config) = self.decision(event.entity.id());
        if runtime::denies_effect(&worn, &config, id) {
            Some(EffectApplicable::Deny)
        } else {
            None
        }
    }
}

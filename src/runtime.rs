//! All The Arcanist Gear — pure rules, no `mod_api` types and no I/O.
//!
//! Upstream (`ServerConfig.java`, `ArmorEvents.java`, `ArcanistArmorSet.java`)
//! defines one config per armour tier and gates each protection on the piece
//! worn in a *vanilla* equipment slot. Everything here is testable without a game.

pub const CONFIG_FILE: &str = "allthearcanistgear.conf";

/// The seven protection flags of one armour tier, in `ServerConfig.java`'s
/// `Capabilities` order. Field names are the config keys without the prefix.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Capabilities {
    pub prevent_drowning: bool,
    pub prevent_kinetic: bool,
    pub prevent_fire: bool,
    pub prevent_dragons_breath: bool,
    pub prevent_wither: bool,
    pub prevent_levitation: bool,
    pub prevent_fall_damage: bool,
}

impl Capabilities {
    fn new(
        prevent_drowning: bool,
        prevent_kinetic: bool,
        prevent_fire: bool,
        prevent_dragons_breath: bool,
        prevent_wither: bool,
        prevent_levitation: bool,
        prevent_fall_damage: bool,
    ) -> Self {
        Self {
            prevent_drowning,
            prevent_kinetic,
            prevent_fire,
            prevent_dragons_breath,
            prevent_wither,
            prevent_levitation,
            prevent_fall_damage,
        }
    }

    fn from_flags(f: [bool; 7]) -> Self {
        Self::new(f[0], f[1], f[2], f[3], f[4], f[5], f[6])
    }

    fn flags(self) -> [bool; 7] {
        [
            self.prevent_drowning,
            self.prevent_kinetic,
            self.prevent_fire,
            self.prevent_dragons_breath,
            self.prevent_wither,
            self.prevent_levitation,
            self.prevent_fall_damage,
        ]
    }
}

/// The three armour tiers (`ServerConfig.java`'s three `ArmorSetConfig`s).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Tier {
    Allthemodium,
    Vibranium,
    Unobtainium,
}

impl Tier {
    pub const ALL: [Self; 3] = [Self::Allthemodium, Self::Vibranium, Self::Unobtainium];

    pub fn name(self) -> &'static str {
        match self {
            Self::Allthemodium => "allthemodium",
            Self::Vibranium => "vibranium",
            Self::Unobtainium => "unobtainium",
        }
    }

    fn index(self) -> usize {
        match self {
            Self::Allthemodium => 0,
            Self::Vibranium => 1,
            Self::Unobtainium => 2,
        }
    }

    fn parse(name: &str) -> Option<Self> {
        match name {
            "allthemodium" => Some(Self::Allthemodium),
            "vibranium" => Some(Self::Vibranium),
            "unobtainium" => Some(Self::Unobtainium),
            _ => None,
        }
    }

    /// The capabilities upstream declares in `ServerConfig.java`. `Capabilities`
    /// is `(drowning, kinetic, fire, dragon_breath, wither, levitation, fall)`.
    fn upstream_default(self) -> Capabilities {
        match self {
            Self::Allthemodium => Capabilities::new(true, true, true, false, false, false, true),
            Self::Vibranium => Capabilities::new(true, true, true, false, true, false, true),
            Self::Unobtainium => Capabilities::new(true, true, true, true, true, true, true),
        }
    }
}

/// The four vanilla equipment slots an arcanist piece can occupy.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Slot {
    Head,
    Chest,
    Legs,
    Feet,
}

impl Slot {
    /// The inventory indices the game's equipment report uses (`EquipmentSlot`).
    fn from_inventory_index(index: u32) -> Option<Self> {
        match index {
            36 => Some(Self::Feet),
            37 => Some(Self::Legs),
            38 => Some(Self::Chest),
            39 => Some(Self::Head),
            _ => None,
        }
    }
}

/// `ArcanistArmorSet.java`: `<tier>_hat`, `_robes`, `_leggings`, `_boots`.
pub fn item_id(tier: Tier, slot: Slot) -> &'static str {
    match (tier, slot) {
        (Tier::Allthemodium, Slot::Head) => "allthearcanistgear:allthemodium_hat",
        (Tier::Allthemodium, Slot::Chest) => "allthearcanistgear:allthemodium_robes",
        (Tier::Allthemodium, Slot::Legs) => "allthearcanistgear:allthemodium_leggings",
        (Tier::Allthemodium, Slot::Feet) => "allthearcanistgear:allthemodium_boots",
        (Tier::Vibranium, Slot::Head) => "allthearcanistgear:vibranium_hat",
        (Tier::Vibranium, Slot::Chest) => "allthearcanistgear:vibranium_robes",
        (Tier::Vibranium, Slot::Legs) => "allthearcanistgear:vibranium_leggings",
        (Tier::Vibranium, Slot::Feet) => "allthearcanistgear:vibranium_boots",
        (Tier::Unobtainium, Slot::Head) => "allthearcanistgear:unobtainium_hat",
        (Tier::Unobtainium, Slot::Chest) => "allthearcanistgear:unobtainium_robes",
        (Tier::Unobtainium, Slot::Legs) => "allthearcanistgear:unobtainium_leggings",
        (Tier::Unobtainium, Slot::Feet) => "allthearcanistgear:unobtainium_boots",
    }
}

/// The tier of an item id, or `None` for any other stack (the port's own
/// conversion table from an SDK `ItemKey` back into these pure rules).
pub fn tier_of_item(id: &str) -> Option<(Tier, Slot)> {
    for tier in Tier::ALL {
        for slot in [Slot::Head, Slot::Chest, Slot::Legs, Slot::Feet] {
            if id == item_id(tier, slot) {
                return Some((tier, slot));
            }
        }
    }
    None
}

/// The flags for all three tiers, read from `config/allthearcanistgear.conf`.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Settings {
    tiers: [Capabilities; 3],
}

impl Settings {
    pub fn get(&self, tier: Tier) -> Capabilities {
        self.tiers[tier.index()]
    }

    pub fn get_mut(&mut self, tier: Tier) -> &mut Capabilities {
        &mut self.tiers[tier.index()]
    }
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            tiers: [
                Tier::Allthemodium.upstream_default(),
                Tier::Vibranium.upstream_default(),
                Tier::Unobtainium.upstream_default(),
            ],
        }
    }
}

const FLAG_NAMES: [&str; 7] = [
    "prevent_drowning",
    "prevent_kinetic",
    "prevent_fire",
    "prevent_dragons_breath",
    "prevent_wither",
    "prevent_levitation",
    "prevent_fall_damage",
];

/// Read `<tier>_<flag> = true|false` lines; anything unknown is ignored, which
/// keeps a config written by a newer version loadable.
pub fn parse_config(text: &str) -> Settings {
    let mut config = Settings::default();
    for line in text.lines() {
        let line = line.split('#').next().unwrap_or("").trim();
        let Some((key, value)) = line.split_once('=') else {
            continue;
        };
        let key = key.trim();
        let value = value.trim().eq_ignore_ascii_case("true");
        let Some((tier, flag)) = key.split_once('_') else {
            continue;
        };
        let (Some(tier), Some(index)) = (
            Tier::parse(tier),
            FLAG_NAMES.iter().position(|f| *f == flag),
        ) else {
            continue;
        };
        let mut flags = config.get(tier).flags();
        flags[index] = value;
        *config.get_mut(tier) = Capabilities::from_flags(flags);
    }
    config
}

/// Write the defaults in the same flat shape [`parse_config`] reads.
pub fn format_config(config: &Settings) -> String {
    let mut out = String::from("# All The Arcanist Gear — armour protection flags.\n");
    for tier in Tier::ALL {
        let flags = config.get(tier).flags();
        for (name, value) in FLAG_NAMES.iter().zip(flags) {
            out.push_str(&format!("{}_{} = {}\n", tier.name(), name, value));
        }
    }
    out
}

/// Which upstream protection a damage type asks for (`ArmorEvents.java`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum DamageKind {
    Fall,
    Drowning,
    FlyIntoWall,
    Fire,
    DragonBreath,
    Wither,
    Other,
}

pub fn classify_damage(damage_type: &str) -> DamageKind {
    match damage_type {
        "minecraft:fall" => DamageKind::Fall,
        "minecraft:drown" => DamageKind::Drowning,
        "minecraft:fly_into_wall" => DamageKind::FlyIntoWall,
        // DamageTypeTags.IS_FIRE covers these vanilla damage types.
        "minecraft:in_fire"
        | "minecraft:on_fire"
        | "minecraft:hot_floor"
        | "minecraft:lava"
        | "minecraft:lightning_bolt" => DamageKind::Fire,
        "minecraft:dragon_breath" => DamageKind::DragonBreath,
        "minecraft:wither" => DamageKind::Wither,
        _ => DamageKind::Other,
    }
}

/// The pieces a player wears, keyed by the four vanilla armour slots.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Loadout {
    head: Option<Tier>,
    chest: Option<Tier>,
    legs: Option<Tier>,
    feet: Option<Tier>,
}

impl Loadout {
    pub fn wear(&mut self, slot: Slot, tier: Tier) {
        *self.slot_mut(slot) = Some(tier);
    }

    pub fn wear_slot_index(&mut self, index: u32, tier: Option<Tier>) {
        if let Some(slot) = Slot::from_inventory_index(index) {
            *self.slot_mut(slot) = tier;
        }
    }

    pub fn at(&self, slot: Slot) -> Option<Tier> {
        match slot {
            Slot::Head => self.head,
            Slot::Chest => self.chest,
            Slot::Legs => self.legs,
            Slot::Feet => self.feet,
        }
    }

    fn slot_mut(&mut self, slot: Slot) -> &mut Option<Tier> {
        match slot {
            Slot::Head => &mut self.head,
            Slot::Chest => &mut self.chest,
            Slot::Legs => &mut self.legs,
            Slot::Feet => &mut self.feet,
        }
    }

    fn caps(&self, slot: Slot, config: &Settings) -> Option<Capabilities> {
        self.at(slot).map(|tier| config.get(tier))
    }
}

/// Upstream's fall protection: the boots' own `prevent_fall_damage` flag, at
/// `LivingFallEvent` rather than at the damage hook.
pub fn cancels_fall(loadout: &Loadout, config: &Settings) -> bool {
    loadout
        .caps(Slot::Feet, config)
        .is_some_and(|c| c.prevent_fall_damage)
}

/// Upstream's `ArmorEvents.onEntityHurt`: each damage type is gated on the
/// piece in one slot and that tier's flag. A fall is not a damage hit here.
pub fn cancels_damage(loadout: &Loadout, config: &Settings, damage_type: &str) -> bool {
    match classify_damage(damage_type) {
        DamageKind::Drowning => loadout
            .caps(Slot::Head, config)
            .is_some_and(|c| c.prevent_drowning || c.prevent_kinetic),
        DamageKind::FlyIntoWall => loadout
            .caps(Slot::Head, config)
            .is_some_and(|c| c.prevent_kinetic),
        DamageKind::Fire => loadout
            .caps(Slot::Chest, config)
            .is_some_and(|c| c.prevent_fire),
        DamageKind::DragonBreath => loadout
            .caps(Slot::Chest, config)
            .is_some_and(|c| c.prevent_dragons_breath),
        DamageKind::Wither => loadout
            .caps(Slot::Legs, config)
            .is_some_and(|c| c.prevent_wither),
        DamageKind::Fall | DamageKind::Other => false,
    }
}

/// Upstream's `ArmorEvents.onEffectApplied`: leggings deny wither and
/// levitation. Blindness/darkness belong to the Truesight perk (not ported).
pub fn denies_effect(loadout: &Loadout, config: &Settings, effect: &str) -> bool {
    match effect {
        "minecraft:wither" => loadout
            .caps(Slot::Legs, config)
            .is_some_and(|c| c.prevent_wither),
        "minecraft:levitation" => loadout
            .caps(Slot::Legs, config)
            .is_some_and(|c| c.prevent_levitation),
        _ => false,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn upstream_defaults_are_per_tier() {
        let c = Settings::default();
        // ServerConfig.java: Capabilities(drowning, kinetic, fire, dragon, wither,
        // levitation, fall).
        assert_eq!(
            c.get(Tier::Allthemodium),
            Capabilities::new(true, true, true, false, false, false, true)
        );
        assert_eq!(
            c.get(Tier::Vibranium),
            Capabilities::new(true, true, true, false, true, false, true)
        );
        assert_eq!(
            c.get(Tier::Unobtainium),
            Capabilities::new(true, true, true, true, true, true, true)
        );
    }

    #[test]
    fn config_round_trips_and_a_false_flag_is_honoured() {
        let c = Settings::default();
        let parsed = parse_config(&format_config(&c));
        assert_eq!(parsed, c, "the written config must parse back unchanged");

        let text = format!(
            "{}\nunobtainium_prevent_fall_damage = false\n",
            format_config(&c)
        );
        let parsed = parse_config(&text);
        assert!(!parsed.get(Tier::Unobtainium).prevent_fall_damage);
        assert!(
            parsed.get(Tier::Unobtainium).prevent_fire,
            "only one flag changes"
        );
        assert!(
            parsed.get(Tier::Vibranium).prevent_fall_damage,
            "other tiers unchanged"
        );
    }

    #[test]
    fn equipment_slot_indices_map_to_pieces() {
        let mut w = Loadout::default();
        w.wear_slot_index(36, Some(Tier::Vibranium));
        w.wear_slot_index(37, Some(Tier::Allthemodium));
        w.wear_slot_index(38, Some(Tier::Unobtainium));
        w.wear_slot_index(39, Some(Tier::Vibranium));
        assert_eq!(w.at(Slot::Feet), Some(Tier::Vibranium));
        assert_eq!(w.at(Slot::Legs), Some(Tier::Allthemodium));
        assert_eq!(w.at(Slot::Chest), Some(Tier::Unobtainium));
        assert_eq!(w.at(Slot::Head), Some(Tier::Vibranium));
        w.wear_slot_index(40, Some(Tier::Unobtainium)); // off hand is not armour
        w.wear_slot_index(36, None);
        assert_eq!(w.at(Slot::Feet), None);
        assert_eq!(w.at(Slot::Head), Some(Tier::Vibranium));
    }

    #[test]
    fn all_twelve_armour_ids_bind_to_their_tier_and_slot() {
        for tier in Tier::ALL {
            let ns = format!("allthearcanistgear:{}", tier.name());
            assert_eq!(item_id(tier, Slot::Head), format!("{ns}_hat"));
            assert_eq!(item_id(tier, Slot::Chest), format!("{ns}_robes"));
            assert_eq!(item_id(tier, Slot::Legs), format!("{ns}_leggings"));
            assert_eq!(item_id(tier, Slot::Feet), format!("{ns}_boots"));
        }
    }

    #[test]
    fn boots_cancel_a_fall_only_when_their_tier_enables_it() {
        let cfg = Settings::default();
        let mut w = Loadout::default();
        assert!(!cancels_fall(&w, &cfg), "bare feet do not cancel a fall");
        w.wear(Slot::Feet, Tier::Allthemodium);
        assert!(cancels_fall(&w, &cfg));
        let mut off = Settings::default();
        off.get_mut(Tier::Allthemodium).prevent_fall_damage = false;
        assert!(!cancels_fall(&w, &off), "the config flag is load-bearing");
    }

    #[test]
    fn damage_protections_match_upstream_armor_events() {
        let cfg = Settings::default();
        let mut w = Loadout::default();
        assert!(
            !cancels_damage(&w, &cfg, "minecraft:fall"),
            "fall is a fall hook, not a damage hook"
        );
        assert!(!cancels_damage(&w, &cfg, "minecraft:in_fire"));
        assert_eq!(classify_damage("minecraft:fall"), DamageKind::Fall);
        assert_eq!(classify_damage("minecraft:drown"), DamageKind::Drowning);
        assert_eq!(
            classify_damage("minecraft:fly_into_wall"),
            DamageKind::FlyIntoWall
        );
        assert_eq!(classify_damage("minecraft:in_fire"), DamageKind::Fire);
        assert_eq!(
            classify_damage("minecraft:dragon_breath"),
            DamageKind::DragonBreath
        );
        assert_eq!(classify_damage("minecraft:wither"), DamageKind::Wither);
        assert_eq!(classify_damage("minecraft:generic"), DamageKind::Other);

        // A hat cancels drowning (IS_DROWNING) and fly-into-wall.
        w.wear(Slot::Head, Tier::Allthemodium);
        assert!(cancels_damage(&w, &cfg, "minecraft:drown"));
        assert!(cancels_damage(&w, &cfg, "minecraft:fly_into_wall"));
        assert!(
            !cancels_damage(&w, &cfg, "minecraft:in_fire"),
            "the wrong slot does not protect"
        );
        let mut off = Settings::default();
        off.get_mut(Tier::Allthemodium).prevent_kinetic = false;
        off.get_mut(Tier::Allthemodium).prevent_drowning = false;
        assert!(!cancels_damage(&w, &off, "minecraft:drown"));
        assert!(!cancels_damage(&w, &off, "minecraft:fly_into_wall"));

        // Robes cancel fire, but an allthemodium set cannot cancel dragon breath.
        let mut w = Loadout::default();
        w.wear(Slot::Chest, Tier::Allthemodium);
        assert!(cancels_damage(&w, &cfg, "minecraft:in_fire"));
        assert!(!cancels_damage(&w, &cfg, "minecraft:dragon_breath"));
        w.wear(Slot::Chest, Tier::Unobtainium);
        assert!(cancels_damage(&w, &cfg, "minecraft:dragon_breath"));

        // Leggings cancel wither damage; the tier's flag decides.
        let mut w = Loadout::default();
        w.wear(Slot::Legs, Tier::Allthemodium);
        assert!(!cancels_damage(&w, &cfg, "minecraft:wither"));
        w.wear(Slot::Legs, Tier::Vibranium);
        assert!(cancels_damage(&w, &cfg, "minecraft:wither"));
    }

    #[test]
    fn effects_are_denied_by_the_matching_leggings_only() {
        let cfg = Settings::default();
        let mut w = Loadout::default();
        assert!(!denies_effect(&w, &cfg, "minecraft:wither"));
        assert!(!denies_effect(&w, &cfg, "minecraft:levitation"));
        // Blindness belongs to the Truesight perk (Curios), not the armour.
        w.wear(Slot::Legs, Tier::Unobtainium);
        assert!(!denies_effect(&w, &cfg, "minecraft:blindness"));
        assert!(denies_effect(&w, &cfg, "minecraft:wither"));
        assert!(denies_effect(&w, &cfg, "minecraft:levitation"));
        let mut w = Loadout::default();
        w.wear(Slot::Legs, Tier::Vibranium);
        assert!(denies_effect(&w, &cfg, "minecraft:wither"));
        assert!(
            !denies_effect(&w, &cfg, "minecraft:levitation"),
            "vibranium lacks levitation"
        );
        assert!(!denies_effect(&w, &cfg, "minecraft:darkness"));
    }
}

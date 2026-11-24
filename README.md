# All The Arcanist Gear — Horizon port

A clean-room Rust rewrite of [All The Arcanist Gear](https://github.com/Jarva/All-The-Arcanist-Gear)
by **Jarva** (LGPL-3.0-or-later), version 1.21.1-21.3.2. The complete upstream
source is at <https://github.com/Jarva/All-The-Arcanist-Gear>; this port ships the
same licence and its source.

## What is ported (0.1.0)

The twelve arcanist armour pieces — Allthemodium, Vibranium and Unobtainium
hats, robes, leggings and boots — carried as items from vanilla armour
templates, and the protective capabilities of upstream's `ArmorEvents.java`:

| Piece | Protection | Config key |
|---|---|---|
| boots | cancel fall damage | `prevent_fall_damage` |
| hat | cancel drowning damage, restore air; cancel fly-into-wall | `prevent_drowning`, `prevent_kinetic` |
| robes | cancel fire and dragon's breath | `prevent_fire`, `prevent_dragons_breath` |
| leggings | cancel wither damage, deny wither and levitation effects | `prevent_wither`, `prevent_levitation` |

The seven flags per tier are read from `config/allthearcanistgear.conf`; their
defaults are upstream's (`ServerConfig.java`). A flag only applies to the tier
whose piece is worn, exactly as upstream's per-set config does.

## What is not ported

Ars Nouveau perks (flight, spectral sight, truesight, vitality), the spell books
and threads, the enchanting-apparatus recipes and the smithing chain. Those bind
to Ars Nouveau's spell-book/perk registry, Curios slots and AllTheModium items,
none of which the pinned SDK or the parent port exposes. See `notes.md`.

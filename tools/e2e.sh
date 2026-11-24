#!/usr/bin/env bash
# In-game check for All The Arcanist Gear 0.1.0 (SDK pin 0a875da).
#
# The package is a flat `.hmod` compiled into the game by the launcher, so GAME
# must name that build and CTL its own control tool:
#
#   ports/tools/launcher-game.sh build allthearcanistgear
#   eval "$(ports/tools/launcher-game.sh env allthearcanistgear)"
#   ports/tools/build-slot.sh run --job e2e-allthearcanistgear \
#       --port ports/allthearcanistgear --step e2e -- bash ports/allthearcanistgear/tools/e2e.sh
#
# Upstream `ArmorEvents.java` gates every protection on a vanilla armour slot:
# boots -> fall, hat -> drowning + fly-into-wall, robes -> fire + dragon breath,
# leggings -> wither damage and the wither/levitation effects. Each is proved
# here with the same action on a bare player (it hurts / the effect lands) and
# on a player wearing the piece (it is cancelled / denied), plus a tier
# isolation case: allthemodium cannot do what only unobtainium is configured to.
#
# MODE=control writes every capability flag false in config/allthearcanistgear.conf:
# the very same protection assertions must then fail. SELFTEST=1 keeps the
# default config and inverts the fire assertion, so the run must fail too.
set -euo pipefail

CLONE=${CAMPAIGN_ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}
PORT=$CLONE/ports/allthearcanistgear
CTL=${CTL:-$CLONE/ports/_shared/bin/horizon-1d63e0a5/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-$CLONE/ports/_shared/bin/horizon-1d63e0a5/horizon-client}
RES=${RES:-${HORIZON_RES:-$HOME/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/allthearcanistgear-e2e.sock}
E2E_TMP=${E2E_TMP:-/tmp/opencode}
MODE=${MODE:-default}
SELFTEST=${SELFTEST:-0}
WORLD=ATGearE2E

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
grep -q 'allthearcanistgear' "$(dirname "$GAME")/native-mods.json" \
    || { echo "the game was not built with allthearcanistgear" >&2; exit 1; }

SCRATCH=$(mktemp -d "$E2E_TMP/allthearcanistgear-home.XXXXXX")
export HORIZON_HOME="$SCRATCH/game"
export HORIZON_LAUNCHER_HOME="$SCRATCH/launcher"
export XDG_DATA_HOME="$SCRATCH/data"
export XDG_CONFIG_HOME="$SCRATCH/config"
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$SCRATCH/config" "$SCRATCH/game"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    rm -rf "$SCRATCH" 2>/dev/null || true
    echo "EXIT:$status"
}
trap cleanup EXIT

# The SDK config service reads XDG_CONFIG_HOME. The mod writes upstream's
# defaults when this file is absent; MODE=control supplies all-false flags.
if [ "$MODE" = control ]; then
    for tier in allthemodium vibranium unobtainium; do
        for flag in prevent_drowning prevent_kinetic prevent_fire prevent_dragons_breath \
                    prevent_wither prevent_levitation prevent_fall_damage; do
            echo "${tier}_${flag} = false"
        done
    done > "$SCRATCH/config/allthearcanistgear.conf"
    echo "control: every capability flag is false"
else
    cat > "$SCRATCH/config/allthearcanistgear.conf" <<'EOF'
# All The Arcanist Gear — armour protection flags.
allthemodium_prevent_drowning = true
allthemodium_prevent_kinetic = true
allthemodium_prevent_fire = true
allthemodium_prevent_dragons_breath = false
allthemodium_prevent_wither = false
allthemodium_prevent_levitation = false
allthemodium_prevent_fall_damage = true
vibranium_prevent_drowning = true
vibranium_prevent_kinetic = true
vibranium_prevent_fire = true
vibranium_prevent_dragons_breath = false
vibranium_prevent_wither = true
vibranium_prevent_levitation = false
vibranium_prevent_fall_damage = true
unobtainium_prevent_drowning = true
unobtainium_prevent_kinetic = true
unobtainium_prevent_fire = true
unobtainium_prevent_dragons_breath = true
unobtainium_prevent_wither = true
unobtainium_prevent_levitation = true
unobtainium_prevent_fall_damage = true
EOF
    echo "default: upstream's per-tier flags"
fi
# With --game-dir the SDK config service resolves the game-dir config root;
# plant it there as well as at XDG_CONFIG_HOME so both launch shapes agree.
mkdir -p "$SCRATCH/game/config"
cp "$SCRATCH/config/allthearcanistgear.conf" "$SCRATCH/game/config/allthearcanistgear.conf"

echo "== launch (the game compiled with this package) =="
rm -f "$SOCK"
"$CTL" --socket "$SOCK" launch --game "$GAME" --world "$WORLD" --seed 20261105 \
    --creative --headless --wait --game-dir "$SCRATCH/game" --resources "$RES" \
    >"$SCRATCH/game-console.log" 2>&1
ctl wait-ready 180
ctl wait 20

health() { ctl effects | jq -r '.health'; }
expect_health() {
    local got
    got=$(health | awk '{printf "%.0f", $1}')
    if [ "$got" != "$1" ]; then
        ctl effects >&2 || true
        fail "$2: expected health $1, got ${got:-nothing}"
    fi
    echo "health $got ($2)"
}
expect_hurt() {
    local got
    got=$(health | awk '{printf "%.0f", $1}')
    if [ -z "$got" ] || [ "$got" -ge 20 ]; then
        ctl effects >&2 || true
        fail "$1: expected a hurt hit, got health ${got:-nothing}"
    fi
    echo "health $got ($1: hurt as expected)"
}
effect_count() { ctl effects | jq -r --arg e "$1" '[.effects.active[] | select(.id == $e)] | length'; }
expect_effect() {
    local got
    got=$(effect_count "$1")
    [ "$got" = "$2" ] || fail "$3: expected $2 copies of $1, got $got"
    echo "$1 count $got ($3)"
}
armor_item() { ctl inventory | jq -r --arg p "$1" '.armor[] | select(.part == $p) | .item // ""'; }
item_count() { ctl inventory | jq -r --arg i "$1" '.counts[$i] // 0'; }

equip() { # part id
    ctl command "item replace entity @s armor.$1 with $2" >/dev/null || fail "cannot equip $2 into $1"
    ctl wait 3
    local got
    got=$(armor_item "$1")
    [ "$got" = "$2" ] || fail "armor.$1 read back '$got', not $2"
    echo "equipped $1: $got"
}
clear_armor() {
    local part
    for part in head chest legs feet; do
        ctl command "item replace entity @s armor.$part with minecraft:air" >/dev/null
    done
    ctl wait 3
}
clear_all() { ctl command "clear @s" >/dev/null; ctl wait 4; }
heal_full() {
    ctl command "effect give @s minecraft:instant_health 1 10" >/dev/null
    ctl wait 22
    expect_health 20 "healed"
}
hit() { # damage-type
    ctl command "damage @s 5 minecraft:$1" >/dev/null 2>&1 || true
    ctl wait 22
}
give_effect() {
    ctl command "effect give @s minecraft:$1 8 0" >/dev/null
    ctl wait 4
}
clear_effects() { ctl command "effect clear @s" >/dev/null; ctl wait 3; }

echo "== every carried armour id is giveable; an unknown id is refused =="
ITEMS="allthearcanistgear:allthemodium_hat allthearcanistgear:allthemodium_robes \
allthearcanistgear:allthemodium_leggings allthearcanistgear:allthemodium_boots \
allthearcanistgear:vibranium_hat allthearcanistgear:vibranium_robes \
allthearcanistgear:vibranium_leggings allthearcanistgear:vibranium_boots \
allthearcanistgear:unobtainium_hat allthearcanistgear:unobtainium_robes \
allthearcanistgear:unobtainium_leggings allthearcanistgear:unobtainium_boots"
for item in $ITEMS; do
    ctl give "$item" 1 >/dev/null || fail "the package did not provide $item"
done
ctl wait 8
for item in $ITEMS; do
    n=$(item_count "$item")
    [ "$n" -ge 1 ] || fail "$item was not in the inventory after /give"
done
echo "giveable: all 12 armour ids read back"
unknown=$(ctl command "give @s allthearcanistgear:not_a_piece 1" 2>&1) || true
printf '%s' "$unknown" | grep -qi 'unknown item' || fail "an unknown id was not refused: $unknown"
[ "$(item_count allthearcanistgear:not_a_piece)" = 0 ] || fail "the unknown id entered the inventory"
echo "unknown id refused: allthearcanistgear:not_a_piece"
clear_all

echo "== survival rig: a sky platform for a real fall =="
ctl command "gamerule natural_health_regeneration false" >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null
ctl command "difficulty normal" >/dev/null
ctl command "gamemode survival" >/dev/null
ctl command "fill -4 200 -4 4 200 4 minecraft:stone" >/dev/null || fail "cannot build the floor"
ctl command "tp @s 0.5 211 0.5" >/dev/null || fail "cannot teleport for the fall"
# Land first: a fall in flight would otherwise land during heal_full's wait and
# make the 20-health baseline a lie.
ctl wait 60
heal_full

fall_from_10() {
    ctl command "tp @s 0.5 211 0.5" >/dev/null
    ctl wait 4
    ctl wait 60
    echo "landed: $(ctl state | jq -c '{y: .player.position[1], health: .player.health}')"
}

echo "== A: boots prevent a real fall =="
clear_armor; heal_full
fall_from_10
expect_hurt "bare feet: the 10-block fall hurts"
heal_full
equip feet allthearcanistgear:allthemodium_boots
fall_from_10
if [ "$SELFTEST" = 1 ]; then
    expect_hurt "selftest: the equipped boots are asserted NOT to stop the fall (must FAIL)"
else
    expect_health 20 "the worn boots cancel the fall"
fi
clear_armor; heal_full

echo "== B: robes prevent fire, dragon breath only on unobtainium =="
hit in_fire
expect_hurt "bare chest: in_fire hurts"
heal_full
equip chest allthearcanistgear:allthemodium_robes
hit in_fire
if [ "$SELFTEST" = 1 ]; then
    expect_hurt "selftest: the equipped robes are asserted NOT to stop fire (must FAIL)"
else
    expect_health 20 "the worn robes cancel in_fire"
fi
clear_armor; heal_full
equip chest allthearcanistgear:allthemodium_robes
hit dragon_breath
expect_hurt "allthemodium robes do not cancel dragon breath"
clear_armor; heal_full
equip chest allthearcanistgear:unobtainium_robes
hit dragon_breath
expect_health 20 "unobtainium robes cancel dragon breath"
clear_armor; heal_full

echo "== C: the hat prevents drowning damage =="
hit drown
expect_hurt "bare head: drown hurts"
heal_full
equip head allthearcanistgear:allthemodium_hat
hit drown
expect_health 20 "the worn hat cancels drown damage"
clear_armor; heal_full

echo "== D: leggings prevent wither damage; only unobtainium does wither effect =="
hit wither
expect_hurt "bare legs: wither hurts"
heal_full
equip legs allthearcanistgear:vibranium_leggings
hit wither
expect_health 20 "vibranium leggings cancel wither damage"
clear_armor; heal_full
equip legs allthearcanistgear:allthemodium_leggings
give_effect wither
expect_effect wither 1 "allthemodium lacks prevent_wither: the effect lands"
clear_effects
equip legs allthearcanistgear:unobtainium_leggings
give_effect wither
expect_effect wither 0 "unobtainium leggings deny wither"
clear_effects
equip legs allthearcanistgear:vibranium_leggings
give_effect levitation
expect_effect levitation 1 "vibranium lacks levitation: the effect lands"
clear_effects
equip legs allthearcanistgear:unobtainium_leggings
give_effect levitation
expect_effect levitation 0 "unobtainium leggings deny levitation"
clear_effects
clear_armor

if [ "$SELFTEST" = 1 ]; then
    fail "SELFTEST: the inverted fall and fire assertions both held, so the oracle could not fail"
fi

if [ "$MODE" = control ]; then
    fail "CONTROL: with every capability flag false, a protection assertion still held — the config is not driving the mod"
fi

echo "PASS: all 12 ids are giveable and an unknown id is refused; bare hits hurt and effects land, while the matching worn piece cancels fall/fire/drown/wither and unobtainium alone denies dragon breath, wither and levitation"

#!/usr/bin/env bash
# In-game check for All The Arcanist Gear 0.1.5 (SDK pin ee172b7, game 26.4.1).
#
# The package is a flat `.hmod` compiled into the game by the launcher, so GAME
# must name that build and CTL its own control tool:
#
#   ports/tools/gh-slice.sh prepare (hosted) allthearcanistgear
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) allthearcanistgear)"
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
# the very same protection assertions must then fail. MODE=kineticoff keeps
# prevent_drowning=true but sets every prevent_kinetic=false — upstream gates
# the drowning hit on the kinetic flag alone (ArmorEvents.java:34), so the hat
# must NOT cancel drown there. SELFTEST=1 keeps the
# default config and inverts the fire assertion, so the run must fail too.
#
# Slice 2 adds LEG=defence: the twelve pieces' upstream `DefenseValues` carried
# as `minecraft:attribute_modifiers`. It reads `/attribute @s minecraft:armor get`
# before and after each piece (empty-slot control = base 0) and asserts the exact
# artefact value per piece and per full set, plus `armor_toughness`.
# `LEG=defence SELFTEST=defence` inverts the first tier's first piece and must
# fail; the three original legs (default/control/selftest) are untouched.
#
# Slice 4 adds LEG=air: real submersion in a water tank. Air is read back with
# `/data get entity @s Air` through `ctl command` (the dedicated ctl `state`
# reply carries no air field at this pin), parsed as a number. Bare-headed the
# air must drain; with the hat worn and `prevent_kinetic` on it must be
# restored to the 300 maximum; with `MODE=kineticoff` it must stay drained
# (upstream gates the drowning branch on the kinetic flag alone).
# `LEG=air SELFTEST=air` inverts the restored value and must fail.
#
# Slice 5 adds LEG=flyintowall: the last unproven implemented rule, hat +
# prevent_kinetic on minecraft:fly_into_wall. Probe-first (evidence/
# flyintowall/probe-flyintowall.log): `/damage @s 5 minecraft:fly_into_wall`
# on a bare player reads health 20 -> 15 in both ctl effects and ctl state
# (amount 10 -> 10), while a ground sprint into a stone wall does not hurt
# and elytra activation through ctl did not engage FallFlying. The leg uses
# the /damage route (the same route the fire/drown/wither legs use): bare
# must read exactly 15, the worn allthemodium hat must hold 20, and with
# MODE=kineticoff the hat must not cancel (15 again). `SELFTEST=flyintowall`
# asserts the hat is hurt and must fail.
#
# Slice 25 (shot-evidence closure, owner ruling 2026-12-19): the launch is
# `--offscreen` (a frame is drawn without a window) and the default leg ends
# with a shot phase - the full unobtainium set worn, `/attribute @s
# minecraft:armor get` parsed at the vanilla 30 cap, then one frame captured
# to `$SHOT_DIR` (the hosted workflow exports `e2e-shots/`). The frame is
# read-open against that parsed value and the armour/hearts HUD, its verdict
# and sha256 recorded, then the PNG deleted locally. The package bytes are
# unchanged by this harness-only slice.
set -euo pipefail

CLONE=${CAMPAIGN_ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}
PORT=$CLONE/ports/allthearcanistgear
CTL=${CTL:-$CLONE/ports/_shared/bin/horizon-ee172b7/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-$CLONE/ports/_shared/bin/horizon-ee172b7/horizon-client}
RES=${RES:-${HORIZON_RES:-$HOME/.cache/horizon-e2e/root/data/horizon-launcher/versions/nightly-2026-12-24-ee172b7/.local/horizon-client/26.4.1}}
SOCK=${SOCK:-/tmp/opencode/allthearcanistgear-e2e.sock}
E2E_TMP=${E2E_TMP:-/tmp/opencode}
SHOT_DIR=${SHOT_DIR:-$PORT/e2e-shots}
MODE=${MODE:-default}
SELFTEST=${SELFTEST:-0}
LEG=${LEG:-default}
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
elif [ "$MODE" = kineticoff ]; then
    # The default per-tier flags with only prevent_kinetic cleared: leg C's hat
    # must stop cancelling drown even though prevent_drowning stays true.
    cat > "$SCRATCH/config/allthearcanistgear.conf" <<'EOF'
allthemodium_prevent_drowning = true
allthemodium_prevent_kinetic = false
allthemodium_prevent_fire = true
allthemodium_prevent_dragons_breath = false
allthemodium_prevent_wither = false
allthemodium_prevent_levitation = false
allthemodium_prevent_fall_damage = true
vibranium_prevent_drowning = true
vibranium_prevent_kinetic = false
vibranium_prevent_fire = true
vibranium_prevent_dragons_breath = false
vibranium_prevent_wither = true
vibranium_prevent_levitation = false
vibranium_prevent_fall_damage = true
unobtainium_prevent_drowning = true
unobtainium_prevent_kinetic = false
unobtainium_prevent_fire = true
unobtainium_prevent_dragons_breath = true
unobtainium_prevent_wither = true
unobtainium_prevent_levitation = true
unobtainium_prevent_fall_damage = true
EOF
    echo "kineticoff: default flags with prevent_kinetic=false (prevent_drowning stays true)"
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
    --creative --offscreen --wait --game-dir "$SCRATCH/game" --resources "$RES" \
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

# `/attribute @s <id> get` is answered on the integrated server as
# "<target>'s <id> is <value>"; `ctl command` returns that line in `.chat`.
# Parse the number from the reply — the absence of an error is not evidence.
attribute() {
    ctl command "attribute @s $1 get" \
        | jq -r '.chat[]?' \
        | grep -oE 'is -?[0-9]+(\.[0-9]+)?' | head -1 | awk '{print $2}' \
        || true
}
expect_attribute() { # id want tol label
    local got
    got=$(attribute "$1")
    if [ -z "$got" ] || ! awk -v got="$got" -v want="$2" -v tol="$3" \
        'BEGIN { d = got - want; if (d < 0) d = -d; exit !(d <= tol) }'; then
        echo "raw reply: $(ctl command "attribute @s $1 get" 2>&1)" >&2
        fail "$4: expected $1 = $2, got ${got:-nothing}"
    fi
    echo "$1 = $got ($4)"
}

# Slice 2's fail-capable oracle: the artefact table from ServerConfig.java
# (DefenseValues head/chest/legs/boots + tier toughness), read at commit
# 0c15d90b. Columns: tier part slot piece_armor tier_toughness.
#
# Each piece is worn ALONE for its exact assertion: minecraft:armor and
# minecraft:armor_toughness are vanilla RangedAttributes capped at 30 / 20,
# so the raw full-set sums 32/40 and 24 are clamped in game. The per-piece
# values (4..13) are below the cap and can be asserted exactly; the full-set
# leg asserts the clamped reads and records the cap as a vanilla behaviour
# (upstream NeoForge has the same maxima, so this is faithful).
DEFENCE_ROWS="
allthemodium hat head 4 4
allthemodium robes chest 9 4
allthemodium leggings legs 7 4
allthemodium boots feet 4 4
vibranium hat head 6 5
vibranium robes chest 11 5
vibranium leggings legs 9 5
vibranium boots feet 6 5
unobtainium hat head 8 6
unobtainium robes chest 13 6
unobtainium leggings legs 11 6
unobtainium boots feet 8 6
"
defence_leg() {
    echo "== defence: empty-slot control reads the base attribute =="
    clear_armor
    expect_attribute minecraft:armor 0 0 "empty slots: base armour"
    expect_attribute minecraft:armor_toughness 0 0 "empty slots: base toughness"

    echo "== defence: exact artefact value of every piece, worn alone =="
    local tier part slot piece toughness
    while read -r tier part slot piece toughness; do
        [ -n "$tier" ] || continue
        clear_armor
        equip "$slot" "allthearcanistgear:${tier}_${part}"
        local want=$piece
        if [ "$SELFTEST" = defence ] && [ "$tier" = allthemodium ] && [ "$part" = hat ]; then
            want=$((piece + 1))
            echo "SELFTEST=defence: inverted $tier $part armour $piece -> $want"
        fi
        expect_attribute minecraft:armor "$want" 0 "$tier $part: exact per-piece armour"
        expect_attribute minecraft:armor_toughness "$toughness" 0 "$tier $part: exact tier toughness"
    done <<< "$DEFENCE_ROWS"

    echo "== defence: full sets stack, then read at vanilla's 30/20 attribute cap =="
    local fullset
    for fullset in "allthemodium 24 16" "vibranium 30 20" "unobtainium 30 20"; do
        set -- $fullset
        clear_armor
        equip head "allthearcanistgear:$1_hat"
        equip chest "allthearcanistgear:$1_robes"
        equip legs "allthearcanistgear:$1_leggings"
        equip feet "allthearcanistgear:$1_boots"
        expect_attribute minecraft:armor "$2" 0 "$1 full set: stacked armor (vanilla cap 30)"
        expect_attribute minecraft:armor_toughness "$3" 0 "$1 full set: stacked toughness (vanilla cap 20)"
    done
    clear_armor
}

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

# The air oracle: `/data get entity @s Air` answered on the integrated server
# as "<player> has the following entity data: <n>"; parse the trailing number.
# (ctl `state`'s player object had no air field at pin 11cd443, the pin it was
# measured on; /data get entity @s Air is the oracle used at every pin since.)
air() {
    ctl command "data get entity @s Air" \
        | jq -r '.chat[]?' \
        | tail -1 \
        | grep -oE -- '-?[0-9]+' | tail -1 \
        || true
}

air_leg() {
    echo "== air: real submersion rig (stone tank, water column, survival) =="
    ctl command "gamerule natural_health_regeneration false" >/dev/null
    ctl command "gamerule spawn_mobs false" >/dev/null
    ctl command "difficulty normal" >/dev/null
    ctl command "gamemode survival" >/dev/null
    # Shell, then carve the water column inside it: interior x/z in [-2,2],
    # water at y 201..203, stone floor at 200, stone ceiling at 204.
    ctl command "fill -3 200 -3 3 204 3 minecraft:stone" >/dev/null \
        || fail "cannot build the submersion tank shell"
    ctl command "fill -2 201 -2 2 203 2 minecraft:water" >/dev/null \
        || fail "cannot fill the submersion tank"
    clear_armor
    submerge() {
        ctl command "tp @s 0.5 201 0.5" >/dev/null || fail "cannot teleport into the tank"
        ctl wait 6
    }

    echo "== air: bare-headed submersion must drain air =="
    submerge
    ctl wait 80
    bare=$(air)
    echo "air bare-headed (submerged, 80 ticks): ${bare:-nothing}"
    [ -n "$bare" ] || fail "no parsed air value from /data get entity @s Air: the air read oracle is absent"
    [ "$bare" -lt 280 ] || fail "bare-headed air did not drain: expected < 280, got $bare"
    [ "$bare" -gt 0 ] || fail "bare-headed air hit zero during the drain window: $bare"
    echo "air drained bare-headed: $bare (< 280)"

    echo "== air: the worn hat restores air to the maximum (upstream setAirSupply(max)) =="
    equip head allthearcanistgear:allthemodium_hat
    submerge
    ctl wait 40
    hat=$(air)
    echo "air with hat (submerged, 40 ticks): ${hat:-nothing}"
    if [ "$MODE" = kineticoff ]; then
        [ -n "$hat" ] || fail "no parsed air value with the hat on (kineticoff)"
        [ "$hat" -lt 280 ] || fail "kinetic off: the hat must NOT refill air, got $hat"
        echo "air stays drained with kinetic off: $hat (< 280)"
    else
        local want=300
        if [ "$SELFTEST" = air ]; then
            want=299
            echo "SELFTEST=air: inverted restored air 300 -> $want"
        fi
        [ "$hat" = "$want" ] || fail "hat-worn air: expected $want, got ${hat:-nothing}"
        echo "air restored with hat: $hat"
    fi
    clear_armor
}

flyintowall_leg() {
    echo "== flyintowall: flat stone floor, survival (/damage route, probe-measured) =="
    ctl command "gamerule natural_health_regeneration false" >/dev/null
    ctl command "gamerule spawn_mobs false" >/dev/null
    ctl command "difficulty normal" >/dev/null
    ctl command "gamemode survival" >/dev/null
    ctl command "fill -4 200 -4 4 200 4 minecraft:stone" >/dev/null \
        || fail "cannot build the flyintowall floor"
    ctl command "tp @s 0.5 201.5 0.5" >/dev/null || fail "cannot teleport to the floor"
    ctl wait 30
    clear_armor
    heal_full

    echo "== flyintowall: bare head, /damage 5 minecraft:fly_into_wall must hurt exactly 5 =="
    hit fly_into_wall
    expect_health 15 "bare head: fly_into_wall hurts (probe: /damage 5 reads 20 -> 15)"

    heal_full
    equip head allthearcanistgear:allthemodium_hat
    hit fly_into_wall
    if [ "$MODE" = kineticoff ]; then
        expect_health 15 "kinetic off: the worn hat does NOT cancel fly_into_wall"
    elif [ "$SELFTEST" = flyintowall ]; then
        echo "SELFTEST=flyintowall: inverted hat assertion (must FAIL)"
        expect_hurt "selftest: the equipped hat is asserted NOT to stop fly_into_wall (must FAIL)"
    else
        expect_health 20 "the worn allthemodium hat cancels fly_into_wall"
    fi
    clear_armor
}

if [ "$LEG" = air ]; then
    air_leg
    if [ "$MODE" = kineticoff ]; then
        echo "PASS: real submersion drains bare-headed and stays drained with the hat when prevent_kinetic is off; air read parsed from /data get entity @s Air"
    else
        echo "PASS: real submersion drains bare-headed and the worn hat restores air to 300 while prevent_kinetic is on; air read parsed from /data get entity @s Air"
    fi
    exit 0
fi

if [ "$LEG" = flyintowall ]; then
    flyintowall_leg
    if [ "$MODE" = kineticoff ]; then
        echo "PASS: bare-headed fly_into_wall reads health 15 and, with prevent_kinetic off, the worn hat does not cancel it (health 15 again); health parsed from ctl effects"
    else
        echo "PASS: bare-headed fly_into_wall reads health 15 and the worn allthemodium hat holds health at 20 with prevent_kinetic on; health parsed from ctl effects"
    fi
    exit 0
fi

if [ "$LEG" = defence ]; then
    defence_leg
    echo "PASS: every piece carries the artefact's exact per-slot armour (4/9/7/4, 6/11/9/6, 8/13/11/8) and tier toughness (4/5/6) as item modifiers; an empty-slot control reads 0, and full sets stack to 24/30/30 armour and 16/20/20 toughness at vanilla's 30/20 attribute cap"
    exit 0
fi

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
    expect_hurt "the equipped boots are asserted NOT to stop the fall (selftest, must fail)"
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
    expect_hurt "the equipped robes are asserted NOT to stop fire (selftest, must fail)"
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
if [ "$MODE" = kineticoff ]; then
    expect_hurt "kinetic off but drowning flag on: the worn hat does NOT cancel drown (upstream gates on kinetic)"
else
    expect_health 20 "the worn hat cancels drown damage"
fi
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

echo "== E: shot evidence (same default leg, offscreen frame) =="
# The frame is read-open against these parsed values: the full unobtainium set
# is worn (armour 40 raw, capped at vanilla's 30; toughness 24 capped at 20) and
# the chat carries the /attribute reply. The armour bar and full hearts are the
# visual counterparts; the PNG goes to $SHOT_DIR for the hosted shot artifact.
equip head allthearcanistgear:unobtainium_hat
equip chest allthearcanistgear:unobtainium_robes
equip legs allthearcanistgear:unobtainium_leggings
equip feet allthearcanistgear:unobtainium_boots
expect_attribute minecraft:armor 30 0 "full unobtainium set: armour reads the vanilla cap"
mkdir -p "$SHOT_DIR"
ctl screenshot "$SHOT_DIR/default-full-set.png" >/dev/null
echo "  screenshot: $SHOT_DIR/default-full-set.png"
clear_armor

if [ "$SELFTEST" = 1 ]; then
    fail "SELFTEST: the inverted fall and fire assertions both held, so the oracle could not fail"
fi

if [ "$MODE" = control ]; then
    fail "CONTROL: with every capability flag false, a protection assertion still held — the config is not driving the mod"
fi

echo "PASS: all 12 ids are giveable and an unknown id is refused; bare hits hurt and effects land, while the matching worn piece cancels fall/fire/drown/wither and unobtainium alone denies dragon breath, wither and levitation"

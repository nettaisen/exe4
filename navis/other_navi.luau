--!strict
-- What EXE4's navis other than MegaMan (NaviStats +0x23, 1 to 12) share.

local other_navi = {}

-- What his body hits for, times his level (NaviStats +0x25, his base HP in hundreds: `navi_variant`): 0x0800DE14's,
-- which a navi's init sets (MegaMan's stays 0).
local BODY_DAMAGE = 10

-- 0x0800DE14: the damage his body does to what runs into him (its hit modifier the engine's, as every player's).
function other_navi.set_body_damage(navi: Object)
    navi.damage_word = BODY_DAMAGE * battle.navi(navi.alliance).navi_variant
end

-- The charge times of a charged move (docs/design/exe4-navis.md §4.2), by Charge 0 to 4: EXE4.5's `time`, at which
-- MegaMan's charged shot takes 60, by EXE4's times of that shot (the charge table's row 1, 0x080180B8). Nothing raises
-- one of these navis' Charge past 4.
local MEGAMAN_CHARGE = { 120, 100, 85, 70, 60, 60 }
function other_navi.charge_ticks(time: number): { number }
    local ticks: { number } = {}
    for i, t in MEGAMAN_CHARGE do
        ticks[i] = (time * t + 30) // 60
    end
    return ticks
end

-- The ticks between two uses of a B+Left special (WindMan's wind, ProtoMan's guard), nettai's own: EXE4.5's cost 0xB00
-- of a gauge of the side's (0x0802428A), which fills by 25 a tick from empty (0x08025260).
other_navi.BACK_SPECIAL_TICKS = 113

export type ChargedAttack = {
    -- Its damage at Attack 1, and what each level of Attack after adds.
    damage: number,
    per_attack: number,
    -- Its counter byte's strength: the ROM's, as his story decoder sets it.
    counter: number,
    element: Element,
}

-- A charged move's attack, as a weapon routine fills it: every other attack variable 0. It can't counter, as no charged
-- shot of EXE4's can (a soul's, and routine 0x18's wood tower: the counter byte's 0x80). He is acting from here on, as
-- under EXE4.5's buttons (its 0x080BD0F0; the story's navis never say so), until the attack's exit.
function other_navi.charged_attack(navi: Object, spec: ChargedAttack)
    navi.status.using_action = true
    navi.attack_element = spec.element
    navi.attack_variant = 0
    navi.charged = 0
    navi.attack_lockout = 0
    navi.extra = 0
    navi.attack_word = damage_word.of {
        amount = other_navi.charged_damage(navi, spec.damage, spec.per_attack),
        counter = spec.counter,
        cant_counter = true,
    }
end

-- A charged move's damage by its navi's Attack.
function other_navi.charged_damage(navi: Object, damage: number, per_attack: number): number
    return damage + per_attack * battle.navi(navi.alliance).attack
end

-- A chip as a charged move: its attack as a weapon routine loads it (0x0800D406), its counter byte with it, at the
-- navi's own damage.
function other_navi.load_charged_chip(navi: Object, chip: Chip, damage: number, per_attack: number)
    navi:load_chip_attack(chip)
    local loaded = navi.attack_word
    navi.attack_word = damage_word.of {
        amount = other_navi.charged_damage(navi, damage, per_attack),
        counter = damage_word.counter(loaded),
        cant_counter = damage_word.cant_counter(loaded),
    }
end

return other_navi

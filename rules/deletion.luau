--!strict
-- EXE4's deletion (a navi's action 2, 0x08010850; the role `actions.deletion`): while MegaMan's (NaviStats +0x23 = 0,
-- and not in auto battle, drawn white each tick and by its phase (0x08010880):
--   0 (0x08010890): one fewer alive navi on the side (the count alone, 0x080079C6); its hit region, status visuals,
--     submersion and charge gone; no chip; the hurt animation (2); its reservation let go; its barrier and its
--     visual's link (0x08012DEC: the barrier byte and the object's +0x50, EXE4's link to the barrier's visual);
--   4 (0x080108CA), unless dimmed: its links let go (the first related; AIData +0x60, EXE4's link to the Full Synchro
--     aura, which hiding the navi reads, 0x080E2DBE), the deletion sound (0x6C) and two
--     explosions (effect row 3: one on the navi, one where the allocator's registers say), then 21 ticks;
--   8 (0x08010900): the 21 ticks;
--   0xC (0x08010914): 32 ticks of mosaic and fading, then the damage-carry record forgets it (0x08022218) and it goes,
--     its action kept.
-- Another navi's (0x08010D4C, by its phase, 0x08010D60):
--   0 (0x08010D68): as MegaMan's, but no hurt animation yet, and turned its side's way;
--   4 (0x08010D96), unless dimmed: its first link let go; the hurt animation; explosions over it for 90 ticks (the
--     sparkles' row 1) and a deletion 32 pixels up that lasts them; then 90 ticks, white two in four, and the
--     damage-carry record forgets it, its reservation is let go and it goes, its action kept.
-- (A navi in auto battle has another navi's: the engine runs its own for those.)

local deletion_sprite = asset.sprite("deletion")
local explosion_sprite = asset.sprite("explosion")
local navi_status = require("@exelib/navi_status")
local sparkles = require("../objects/sparkles")

local deletion = {}

local DELETED = asset.sound("deleted")
-- Effect row 3 (0x080E1698: 14-03, animation 0, palette 0).
local EXPLOSION = new.effect { sprite = deletion_sprite, anim = 0, palette = 0, steps = 22 }

-- Another navi's: its explosions (effect row 0) and how long it takes (the sparkles' ticks, 0x080E3368's row 1).
local BURST = new.effect { sprite = explosion_sprite, anim = 0, palette = 0, steps = 27 }
local BURSTING_TICKS = 90
local LIFT = 0x20_0000

-- The phases.
local START, EXPLODE, WAIT, FADE = 0x0, 0x4, 0x8, 0xC

local function go(me: Object, phase: number)
    me.phase, me.phase_init = phase, 0
end

-- 0x08022218: the damage-carry record forgets it.
local function forget_damage(me: Object)
    local side = me.alliance
    local carry = battle.damage_carry(side)
    if carry.target == me then
        carry.target = nil
        battle.set_damage_carry(side, carry)
    end
end

-- 0x08010890 and 0x08010D68: what both begin with.
local function fall(me: Object)
    battle.set_alive_count(me.alliance, battle.alive_count(me.alliance) - 1)
    me.collision:set_region(nil)
    me.collision.confusion_visual = nil
    me.collision.blindness_visual = nil
    me.status_timers.submerged = 0
    me.status.submerged = false
    navi_status.reset_charge(me)
    me.chip = nil
    me.barrier_visual = nil
    me.collision.barrier = BarrierState.none
    go(me, EXPLODE)
end

-- 0x08010890.
local function start(me: Object)
    fall(me)
    me.anim = 2
    me:unreserve_panel(me.future_panel_x, me.future_panel_y)
end

-- 0x080108CA.
local function explode(me: Object)
    if battle.dimmed() then
        return
    end
    me.related1 = nil
    me.prevent_anim = 0
    me.full_synchro_aura = nil
    battle.play_sound(DELETED)
    local pos = me.pos
    battle.effect(pos, EXPLOSION)
    battle.effect_after_spawn(pos.z, EXPLOSION)
    me.timer = 21
    go(me, WAIT)
end

-- 0x08010900.
local function wait(me: Object)
    local t = me.timer - 1
    me.timer = t
    if t == 0 then
        go(me, FADE)
    end
end

-- 0x08010914: blocks of timer / 2 and an alpha of 16 less that, until 32.
local function fade(me: Object)
    local t = me.timer + 1
    me.timer = t
    local sprite = me.sprite
    if t ~= 32 then
        local half = bit32.rshift(t, 1)
        sprite.mosaic = if half ~= 0 then half else nil
        sprite.alpha = 16 - half
        return
    end
    sprite.mosaic = nil
    sprite.alpha = nil
    forget_damage(me)
    me.visible = false
    me:enter_destroy()
end

-- 0x08010D96.
local function burst(me: Object)
    if battle.dimmed() then
        return
    end
    if me.phase_init == 0 then
        me.prevent_anim = 0
        me.related1 = nil
        me.anim = 2
        sparkles.spawn(me, BURSTING_TICKS, BURST, false)
        local p = me.pos
        local shown = battle.effect(Vec3.new(p.x, p.y, p.z + LIFT), EXPLOSION)
        if shown then
            shown.timer = BURSTING_TICKS
        end
        me.timer = BURSTING_TICKS
        me.phase_init = 4
    end
    local t = me.timer - 1
    me.timer = int.u16(t)
    if t < 0 then
        forget_damage(me)
        me:unreserve_panel(me.future_panel_x, me.future_panel_y)
        me:enter_destroy()
    elseif bit32.btest(t, 2) then
        me.sprite.white = true
    end
end

-- Another navi's.
local function other_navi(me: Object)
    if me.phase == START then
        fall(me)
        me.sprite:face(me)
    else
        burst(me)
    end
end

deletion.action = new.action {
    id = "deletion",
    update = function(me: Object)
        if battle.navi(me.alliance).navi.forms == nil then
            return other_navi(me)
        end
        me.sprite.white = true
        local phase = me.phase
        if phase == START then
            start(me)
        elseif phase == EXPLODE then
            explode(me)
        elseif phase == WAIT then
            wait(me)
        elseif phase == FADE then
            fade(me)
        else
            error(string.format("a deletion's phase %#x reads past its table (0x08010880)", phase))
        end
    end,
}

return deletion

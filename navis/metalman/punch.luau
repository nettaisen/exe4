--!strict
-- MetalMan's fist (action 0x68, 0x080F3CE0), his second charged move: he blinks, winds up (animation 15, its sound; the
-- panel ahead lit, on and off, 33 ticks) and punches (animation 10, a counter window of 10 ticks): on the sixth tick a
-- breaking hit on the panel ahead, which breaks if it is solid and free, and if solid with a flash, a shake and its sound; 61 ticks, and he
-- blinks back. Its damage and charge time are EXE4.5's.

local collision = require("../../rules/collision")
local moves = require("../moves")
local other_navi = require("../other_navi")
local regions = require("@exelib/regions")
local sparks = require("../../lib/sparks")
local strike_flash_sprite = asset.sprite("strike_flash")

local punch = {}

local SOUND_WIND_UP = asset.sound("metal_fist")
local SOUND_PUNCH = asset.sound("metal_punch")
-- Its flash on a solid panel (effect row 0x47).
local FLASH = new.effect { sprite = strike_flash_sprite, anim = 0, palette = 0, steps = 22 }

-- 0x080F3DF0.
local function strike(me: Object)
    local x, y = me.panel_x + me.facing, me.panel_y
    battle.hitbox(me, {
        panel_x = x,
        panel_y = y,
        element = Element.null,
        z = 0,
        region = regions.single,
        hit_effect = sparks.breaking,
        target = collision.hits_navis,
        self_type = collision.thrown_break,
        damage = me.attack_word,
        hit_mod = { flinch = true, flash = true },
    })
    if field.solid(x, y) then
        -- (0x08009BAC: where something stands, not even cracked.)
        if field.check(x, y, { occupied = false }) then
            field.break_panel(x, y)
        end
        local cx, cy = field.center(x, y)
        battle.effect(Vec3.new(cx, cy, 0), FLASH, me.alliance)
        battle.shake_camera(1, 40)
        battle.play_sound(SOUND_PUNCH)
    end
end

punch.action = moves.action("metalman/punch/action", {
    moves.blink_out,
    moves.blink_in,
    -- 0x080F3D6E: four times eight ticks, the panel lit in the first four of each.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 15
            battle.play_sound(SOUND_WIND_UP)
        elseif t % 8 >= 1 and t % 8 <= 4 then
            field.highlight(me.panel_x + me.facing, me.panel_y)
        end
        return t == 32
    end,
    -- 0x080F3DBC.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 10
            me:open_counter_window(10)
        elseif t == 5 then
            strike(me)
        end
        return t == 60
    end,
    -- 0x080F3E54.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 4
        end
        return t == 3
    end,
    -- 0x080F3E78.
    function(me: Object, t: number): boolean
        local done = moves.blink_in(me, t)
        if done then
            me.status.moving = false
        end
        return done
    end,
})

punch.weapon = new.weapon {
    id = "metalman/metal_fist",
    charge_ticks = other_navi.charge_ticks(120),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 90, per_attack = 30, counter = 50, element = Element.null })
        return punch.action
    end,
}

return punch

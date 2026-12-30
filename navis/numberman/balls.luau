--!strict
-- NumberMan's number balls (action 0x4E, 0x080F30EC), his second charged move: 21 ticks, then a ball ahead of him on
-- each row, 8 ticks apart (animation 7, each with a counter window of 20 ticks), and 21 ticks. A ball (attack object
-- #0x0C, 0x080CE840) sits 30 ticks, shows its number, which is its HP, and waits till all three roll at once, 2 pixels a
-- tick. One is weak (12 to 20), one middling (30 to 50) and one strong (60 to 90): the weak one's row is seldom the last
-- time's. A ball bursts at what it runs into, or out of HP. Its damage and charge time are nettai's own, to tune.

local collision = require("../../rules/collision")
local other_navi = require("../other_navi")
local rock = require("../../lib/rock")
local sparks = require("../../lib/sparks")
local explosion_sprite = asset.sprite("explosion")

local balls = {}

type BallState = {
    -- The ticks it waits before it rolls, less one (Param2).
    wait: number,
    -- 1 weak, 2 middling, 3 strong (Param3).
    strength: number,
}

local SPRITE = asset.sprite("number_ball")
local SOUND_SET, SOUND_BURST = asset.sound("place"), asset.sound("damage")
local EXPLOSION = new.effect { sprite = explosion_sprite, anim = 0, palette = 0, steps = 27 }
local SIT, SPEED, HEIGHT = 29, 0x2_0000, 16 * 0x10000
-- Gone once its X is more than 150 pixels off the field's middle either way.
local REACH = 150
-- Its HP, by its strength: the least, and how many a draw is over: a navi's of level 7 to 10 (0x080CE904).
local HP = { { 12, 9 }, { 30, 21 }, { 60, 31 } }
-- What it runs into (the hit flags 0x3F800000).
local BURSTS: HitNames = {
    own_object = true,
    enemy_object = true,
    own_body = true,
    enemy_body = true,
    own_other_body = true,
    enemy_other_body = true,
    neutral = true,
}
local SITTING, WAITING, ROLLING = 0x0, 0x4, 0x8

-- 0x080CEA1C: its number, by its parts: the tens' digits are its parts 2 to 11, the ones' 12 to 21.
local function show_number(me: Object)
    local hidden: HiddenParts = {}
    for digit = 0, 9 do
        hidden[2 + digit] = digit ~= me.hp // 10
        hidden[12 + digit] = digit ~= me.hp % 10
    end
    me.sprite.hidden_parts = hidden
end

local function finish(me: Object)
    me.collision:set_region(nil)
    me:enter_destroy()
end

-- 0x080CE998, 0x080CE9C0, 0x080CE9EE.
local function act(me: Object)
    if me.action == ROLLING then
        show_number(me)
        local p = me.pos
        me.pos = Vec3.new(p.x + me.vel.x, p.y, p.z)
        me:set_panel_from_coordinates()
        me:update_collision_panels()
        if math.abs(int.asr(me.pos.x, 16)) > REACH then
            finish(me)
        end
        return
    end
    if me.action == WAITING then
        show_number(me)
    end
    if me.phase_init == 0 then
        if me.action == SITTING then
            me.timer = SIT
            battle.play_sound(SOUND_SET)
        else
            me.anim = 1
            me.sprite.shadow = Shadow.ground
            me.timer = (me.state :: BallState).wait
        end
        me.phase_init = 4
    end
    local left = me.timer - 1
    me.timer = int.u16(left)
    if left < 0 then
        me:set_action(me.action + 4)
    end
end

-- 0x080CE922.
local function tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() then
        battle.effect(me.pos, rock.effects.puff)
        return finish(me)
    end
    if me:take_damage(TakeDamageMode.damage_sound) == DamageTaken.broken or c:hit_any(BURSTS) then
        battle.effect(me.pos, EXPLOSION)
        battle.play_sound(SOUND_BURST)
        return finish(me)
    end
    if not battle.dimmed() then
        act(me)
    end
    c:present()
end

-- 0x080CE864.
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.with_sprite
    me.visible = true
    me.anim, me.anim_loaded = 0, 0xFF
    local least, over = table.unpack(HP[(me.state :: BallState).strength])
    local hp = least + battle.rng_positive() % over
    me.hp, me.max_hp = hp, hp
    me.vel = Vec3.new(me.facing * SPEED, 0, 0)
    me:set_coordinates_from_panel()
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.own_object, collision.hit_by_other_side_or_blockers, { flinch = true, flash = true })
    local c = me.collision
    c:set_hit_effect(sparks.impact)
    c:present()
    me:enter_update()
    tick(me)
end

balls.kind = new.kind {
    id = "numberman/ball",
    pool = Pool.attack,
    state = { wait = schema.u8, strength = schema.u8 },
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            init(me)
            if not me.active then
                return
            end
        elseif l == Lifecycle.update then
            tick(me)
        else
            me:destroy()
            return
        end
        me:update_sprite()
    end,
}

-- The orders the balls come in (0x080F3550), each its strength and its row: four by each row the weak one takes.
local ORDERS = {
    { { 1, 1 }, { 2, 2 }, { 3, 3 } },
    { { 1, 1 }, { 3, 2 }, { 2, 3 } },
    { { 2, 3 }, { 3, 2 }, { 1, 1 } },
    { { 3, 3 }, { 2, 2 }, { 1, 1 } },
    { { 2, 1 }, { 1, 2 }, { 3, 3 } },
    { { 2, 3 }, { 1, 2 }, { 3, 1 } },
    { { 3, 1 }, { 1, 2 }, { 2, 3 } },
    { { 3, 3 }, { 1, 2 }, { 2, 1 } },
    { { 1, 3 }, { 2, 2 }, { 3, 1 } },
    { { 1, 3 }, { 3, 2 }, { 2, 1 } },
    { { 2, 1 }, { 3, 2 }, { 1, 3 } },
    { { 3, 1 }, { 2, 2 }, { 1, 3 } },
}

-- 0x080F34E8: an order at random; after the first time, two in sixteen with the weak ball in the row it was in, else in
-- another (0x080F3598).
local function deal(last: number): number
    if last == 0 then
        return battle.rng_positive() % #ORDERS + 1
    end
    local draw = battle.rng()
    local place = bit32.rshift(draw, 8)
    if bit32.band(draw, 0xF) <= 1 then
        return (last - 1) * 4 + bit32.band(place, 3) + 1
    end
    local i = bit32.band(place, 7)
    return (if i < (last - 1) * 4 then i else i + 4) + 1
end

type State = { timer: number, order: number }

-- 0x080F3146: ball `i` of the three.
local function roll(me: Object, order: number, i: number)
    local strength, row = table.unpack(ORDERS[order][i])
    if strength == 1 then
        (me.state :: NaviState).weak_ball_row = row
    end
    local o = battle.spawn(balls.kind, Vec3.new(row, 0, HEIGHT))
    if o then
        o.panel_x, o.panel_y = me.panel_x + me.facing, row
        o.element = Element.null
        o.alliance = me.alliance
        o.damage_word = me.attack_word
        o.run_while_dimmed = true
        local s = o.state :: BallState
        s.wait, s.strength = 20 + 8 * (3 - i), strength
    end
end

local READY, THROW, RECOVER = 0x0, 0x4, 0x8
local EVERY = 8

balls.action = new.action {
    id = "numberman/balls/action",
    state = { timer = schema.i16, order = schema.u8 },
    update = function(me: Object, s: State)
        if me.step_init == 0 then
            me.step_init = 4
            s.timer = 0
        end
        local t = s.timer
        s.timer = t + 1
        local next_step = nil
        if me.step == READY then
            if t == 20 then
                s.order = deal((me.state :: NaviState).weak_ball_row)
                next_step = THROW
            end
        elseif me.step == THROW then
            if t % EVERY == 0 then
                me.anim = 7
                me:open_counter_window(20)
                roll(me, s.order, t // EVERY + 1)
            end
            if t == 3 * EVERY - 1 then
                next_step = RECOVER
            end
        elseif t == 20 then
            me:exit_attack(true)
        end
        if next_step then
            me.step, me.step_init = next_step, 0
        end
    end,
}

balls.weapon = new.weapon {
    id = "numberman/number_balls",
    charge_ticks = other_navi.charge_ticks(60),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 20, per_attack = 20, counter = 30, element = Element.null })
        return balls.action
    end,
}

return balls

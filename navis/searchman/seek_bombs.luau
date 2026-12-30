--!strict
-- SearchMan's second charged move (`searchman/seek_bombs`, docs/design/exe4-navis.md §4.3): three bombs from out of
-- sight (action 0x3B, 0x080F1030; the bomb, attack object #0x52, 0x080D7B64), at a damage and charge time of nettai's
-- own. He blinks away, submerged (only what reaches under the ground hits him, and that ends the move), lobs a bomb
-- every 40 ticks onto the other side's navi's panel or one beside it, and blinks back in. A bomb lies there for 50
-- ticks and bursts over its panel and the four around it; it can be shot.

local collision = require("../../rules/collision")
local moves = require("../moves")
local other_navi = require("../other_navi")
local panels = require("@exelib/panels")
local regions = require("@exelib/regions")
local sparks = require("../../lib/sparks")

local seek_bombs = {}

local SPRITE = asset.sprite("seek_bomb")
local EXPLOSION = new.effect { sprite = asset.sprite("explosion"), anim = 0, palette = 0, steps = 27 }
local HIDE_SOUND, THROW_SOUND = asset.sound("invisible"), asset.sound("mini_bomb_throw")
local BURST_SOUND, BROKEN = asset.sound("hit_bomb_1"), asset.sound("damage")
local HP = 20
-- Its flight: up at first, falling, and across in 45 ticks, though it lands 4 pixels up before that.
local RISE, FALL, FLIGHT_TICKS, GROUND = 0x6_B000, 0x4F00, 45, 0x4_0000
local LIE_TICKS, BLINK_TICKS = 50, 20
local HIT_MOD: HitModifier = { flinch = true, flash = true }
-- What ends it as it touches it (0x080DF332).
local TOUCHED: HitNames = { enemy_body = true, enemy_other_body = true, neutral = true }
local FLY, LIE, BURST = 0x0, 0x4, 0x8

type BombState = { target_x: number, target_y: number }

-- 0x080D7C64.
local function fly(me: Object, s: BombState)
    if me.phase == 0 then
        me.phase = 4
        local x, y = field.center(s.target_x, s.target_y)
        me.vel = Vec3.new(int.tdiv(x - me.pos.x, FLIGHT_TICKS), int.tdiv(y - me.pos.y, FLIGHT_TICKS), RISE)
    end
    local p, v = me.pos, me.vel
    local z = p.z + v.z
    if v.z < 0 and z <= GROUND then
        me.pos = Vec3.new(p.x + v.x, p.y + v.y, GROUND)
        me.action, me.phase = LIE, 0
        return
    end
    me.pos = Vec3.new(p.x + v.x, p.y + v.y, z)
    me.vel = Vec3.new(v.x, v.y, v.z - FALL)
    me:set_panel_from_coordinates()
    me:update_collision_panels()
end

-- 0x080D7CE8: it blinks white for its last ticks.
local function lie(me: Object)
    if me.phase == 0 then
        me.phase = 4
        me.collision:set_region(regions.single)
        me.timer = LIE_TICKS
        me.anim = 0
    end
    if me.timer < BLINK_TICKS then
        me.sprite.white = me.timer % 4 <= 1
    end
    if not field.solid(me.panel_x, me.panel_y) then
        me:enter_destroy()
        return
    end
    local left = me.timer - 1
    me.timer = int.u16(left)
    if left < 0 then
        me.action = BURST
    end
end

-- 0x080D7D38.
local function burst(me: Object, s: BombState)
    battle.region_effects(s.target_x, s.target_y, regions.plus, me.alliance, EXPLOSION)
    battle.hitbox(me, {
        panel_x = s.target_x,
        panel_y = s.target_y,
        element = Element.null,
        z = 0,
        region = regions.plus,
        hit_effect = nil,
        target = collision.hits_navis,
        self_type = collision.attack,
        damage = me.damage_word,
        hit_mod = HIT_MOD,
    })
    battle.play_sound(BURST_SOUND)
    me:enter_destroy()
end

-- 0x080D7BFE.
local function tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() then
        me:enter_destroy()
    elseif me:take_damage(TakeDamageMode.damage_sound) == DamageTaken.broken then
        battle.play_sound(BROKEN)
        me:enter_destroy()
    elseif c:hit_any(TOUCHED) then
        me:enter_destroy()
    else
        local s = me.state :: BombState
        if me.action == FLY then
            fly(me, s)
        elseif me.action == LIE then
            lie(me)
        else
            burst(me, s)
        end
    end
    if me.lifecycle == Lifecycle.destroy then
        c:set_region(nil)
    end
    c:present()
end

-- 0x080D7B88.
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.ground
    me.anim, me.anim_loaded = 1, 1
    sprite:set_animation(1)
    me.visible = true
    sprite:face(me)
    me:set_coordinates_from_panel()
    me.vel = Vec3.new(me.facing * 0x6_0000, 0x6_0000, me.vel.z)
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.own_object, collision.hit_by_other_side, HIT_MOD)
    me.hp, me.max_hp = HP, HP
    me.collision:set_hit_effect(sparks.impact)
    me.collision:set_region(nil)
    me:enter_update()
    tick(me)
end

seek_bombs.bomb = new.kind {
    id = "searchman/seek_bombs/bomb",
    pool = Pool.attack,
    state = { target_x = schema.u8, target_y = schema.u8 },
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

type State = {
    timer: number,
    -- The panels his first two bombs went to, which no later one goes to (0x080F124A): columns and rows, 0 for none.
    used: { number },
}

local function unused(s: State, x: number, y: number): boolean
    local p = panels.pack(x, y)
    return s.used[1] ~= p and s.used[2] ~= p
end

-- 0x080F1178: about half his bombs go for the navi's own panel, the rest for one beside it.
local function target(me: Object, s: State): (number?, number?)
    local navi = battle.player(1 - me.alliance)
    if navi == nil then
        return nil, nil
    end
    local x, y = navi.panel_x, navi.panel_y
    -- (The original draws one more, for nothing.)
    battle.rng_positive()
    if bit32.rshift(battle.rng_positive(), 7) % 16 <= 6 and unused(s, x, y) then
        return x, y
    end
    local beside: { { number } } = {}
    for _, d in { { 0, -1 }, { me.facing, 0 }, { -me.facing, 0 }, { 0, 1 } } do
        local bx, by = x + d[1], y + d[2]
        if field.valid(bx, by) and unused(s, bx, by) then
            table.insert(beside, { bx, by })
        end
    end
    local draw = battle.rng_positive()
    if #beside > 0 then
        local p = beside[draw % #beside + 1]
        return p[1], p[2]
    elseif unused(s, x, y) then
        return x, y
    end
    return nil, nil
end

local function lob(me: Object, s: State)
    local x, y = target(me, s)
    if x and y then
        local i = if s.used[1] == 0 then 1 elseif s.used[2] == 0 then 2 else nil
        if i then
            s.used[i] = panels.pack(x, y)
        end
        local o = battle.spawn(seek_bombs.bomb, me.pos)
        if o then
            o.panel_x, o.panel_y = me.panel_x, me.panel_y
            o.alliance = me.alliance
            o.damage_word = me.attack_word
            o.related1 = me
            local b = o.state :: BombState
            b.target_x, b.target_y = x, y
        end
    end
    battle.play_sound(THROW_SOUND)
end

local OUT, HIDE, WAIT, LOB, STOP, RISE_UP, IN = 0x0, 0x4, 0x8, 0xC, 0x10, 0x14, 0x18
-- His time submerged: till he ends it.
local NO_END = 0xFFFF
local BOMBS, BETWEEN = 3, 40

seek_bombs.action = new.action {
    id = "searchman/seek_bombs/action",
    state = { timer = schema.i16, used = schema.array(schema.u8, 2) },
    update = function(me: Object, s: State)
        if me.step_init == 0 then
            me.step_init = 4
            s.timer = 0
        end
        local step, t = me.step, s.timer
        s.timer += 1
        local over: boolean
        if step == OUT then
            over = moves.blink_out(me, t)
        elseif step == HIDE then
            if t == 0 then
                me:snap_to_future_panel()
                me.anim = 0
                me.status_timers.submerged = NO_END
                me.status.submerged = true
                me.visible = false
                battle.play_sound(HIDE_SOUND)
            end
            over = t == 3
            if over then
                me.status.moving = false
            end
        elseif step == WAIT then
            if t == 10 then
                me:open_counter_window(20)
            end
            over = t == 29
            if over then
                s.used[1], s.used[2] = 0, 0
            end
        elseif step == LOB then
            over = t == BOMBS * BETWEEN
            if t % BETWEEN == 0 and not over then
                lob(me, s)
            end
        elseif step == STOP then
            over = t == 29
        elseif step == RISE_UP then
            over = t == 2
            if over then
                me.status.moving = true
                me.status_timers.submerged = 0
                me.status.submerged = false
            end
        elseif step == IN then
            if t == 0 then
                me.anim = 3
            end
            if t == 3 then
                me.status.moving = false
                me:exit_attack(true)
            end
            return
        end
        if over then
            me.step, me.step_init = step + 4, 0
        end
        -- 0x080F1664: found out, he stops.
        if step >= WAIT and me.step < IN and me.status_timers.submerged == 0 then
            me:exit_attack(true)
        end
    end,
}

seek_bombs.weapon = new.weapon {
    id = "searchman/seek_bombs",
    charge_ticks = other_navi.charge_ticks(80),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 40, per_attack = 20, counter = 30, element = Element.null })
        -- (Acting, he would be hit as he hides.)
        navi.status.using_action = false
        return seek_bombs.action
    end,
}

return seek_bombs

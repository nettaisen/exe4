--!strict
-- JunkMan's press (action 0x6F, 0x080F4200), his first charged move: he blinks, gathers himself (animation 7, 41 ticks;
-- his next junk is 250 ticks off), raises his arm (animation 10, its sound) and slams it down (animation 15, a counter
-- window of 16 ticks): the press runs out along his row, 10 pixels a tick, and lies there; the crash shakes the screen on
-- the twenty-fourth tick; 51 ticks. The press (attack object #0x98, 0x080E018C) lights the panel its end is over and
-- hits as it comes to one, breaking; the panels behind its end keep a hit (attack object #0x9B, 0x080E05F8) until it
-- touches something. All of it goes as the move ends or is cut short. Its damage and charge time are EXE4.5's.

local collision = require("../../rules/collision")
local looks = require("@exelib/looks")
local moves = require("../moves")
local other_navi = require("../other_navi")
local regions = require("@exelib/regions")
local sparks = require("../../lib/sparks")
local visibility = require("@exelib/visibility")

local press = {}

local SPRITE = asset.sprite("junkman_press")
local SOUND, SOUND_CRASH = asset.sound("junkman_press"), asset.sound("metal_punch")
-- Where the press is drawn, ahead of him; where its end is before its first tick; how far that goes a tick.
local AHEAD, END_AHEAD, SPEED = 80 * 0x10000, 48 * 0x10000, 10 * 0x10000
-- How many of its sprite's steps running out lasts, and his arm's rise.
local OUT_STEPS, RISE_STEPS = 26, 5
local JUNK_WAIT = 250
-- What ends a hit behind its end (0x080DF332).
local TOUCHED: HitNames = { enemy_body = true, enemy_other_body = true, neutral = true }

-- He is still at it (the byte at his +0x73, which his tick clears once he does anything else, 0x080C9498).
local function pressing(navi: Object?): boolean
    return navi ~= nil and navi.active and navi:navi_action() == press.action
end

-- 0x080E0660.
local function stay(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if c:hit_any(TOUCHED) or not pressing(me.related1) then
        c:set_region(nil)
        c:free()
        me:free()
        return
    end
    c:present()
end

press.behind = new.kind {
    id = "junkman/press_behind",
    pool = Pool.attack,
    update = function(me: Object)
        if me.lifecycle ~= Lifecycle.init then
            return stay(me)
        end
        if not field.valid(me.panel_x, me.panel_y) then
            me:free()
            return
        end
        me:set_coordinates_from_panel()
        if not me:create_collision() then
            me:free()
            return
        end
        me.element = Element.null
        me:setup_collision(collision.breaking, collision.hits_navis, { flinch = true, flash = true })
        local c = me.collision
        c:set_hit_effect(nil)
        c:present()
        me:update_collision_panels()
        me:enter_update()
        stay(me)
    end,
}

type State = {
    -- Its end's X, and the last column that came to (0: none yet).
    reach: number,
    column: number,
}

-- 0x080E0278.
local function run_out(me: Object, s: State)
    s.reach = int.i32(s.reach + me.facing * SPEED)
    local x, y = field.panel_at(s.reach, 0, me.alliance), me.panel_y
    field.highlight(x, y)
    if x ~= s.column then
        if s.column ~= 0 then
            local o = battle.spawn(press.behind, Vec3.zero)
            if o then
                o.panel_x, o.panel_y = s.column, y
                o.alliance = me.alliance
                o.damage_word = me.damage_word
                o.related1 = me.related1
            end
        end
        s.column = x
        battle.hitbox(me, {
            panel_x = x,
            panel_y = y,
            element = Element.null,
            z = 0,
            region = regions.single,
            hit_effect = sparks.breaking,
            target = collision.hits_navis,
            self_type = collision.breaking,
            damage = me.damage_word,
            hit_mod = { flinch = true, flash = true, back_far = true },
        })
    end
    if me.sprite.steps >= OUT_STEPS then
        me.phase = 4
    end
end

-- 0x080E0214: seen as he is, while he is at it.
local function tick(me: Object)
    local navi = me.related1 :: Object
    if not pressing(navi) then
        me.visible = false
        me:enter_destroy()
        return
    end
    visibility.copy(me, navi)
    looks.copy(me.sprite, navi.sprite, "color_shader", "white", "mosaic", "alpha")
    if me.phase == 0 then
        run_out(me, me.state :: State)
    end
    me:update_sprite()
end

-- 0x080E01AC.
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.with_sprite
    me.anim, me.anim_loaded = 0, 0
    sprite:set_animation(0)
    sprite.palette = 0
    sprite:face(me)
    me:set_coordinates_from_panel()
    local p = me.pos;
    (me.state :: State).reach = p.x + me.facing * END_AHEAD
    me.pos = Vec3.new(p.x + me.facing * AHEAD, p.y, 0)
    me.visible = true
    me:enter_update()
    tick(me)
end

press.kind = new.kind {
    id = "junkman/press",
    pool = Pool.attack,
    state = { reach = schema.i32, column = schema.u8 },
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            init(me)
        elseif l == Lifecycle.update then
            tick(me)
        else
            me:free()
        end
    end,
}

press.action = moves.action("junkman/press/action", {
    moves.blink_out,
    moves.blink_in,
    -- 0x080F428E.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 7;
            (me.state :: NaviState).junk_wait = JUNK_WAIT
        end
        return t == 40
    end,
    -- 0x080F42B8.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 10
            battle.play_sound(SOUND)
            return false
        end
        return me.sprite.steps >= RISE_STEPS
    end,
    -- 0x080F42E2.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 15
            local o = battle.spawn(press.kind, Vec3.zero)
            if o then
                o.panel_x, o.panel_y = me.panel_x, me.panel_y
                o.alliance = me.alliance
                o.damage_word = me.attack_word
                o.related1 = me
            end
            me:open_counter_window(16)
        elseif t == 23 then
            battle.play_sound(SOUND_CRASH)
            battle.shake_camera(1, 40)
        elseif t == 50 then
            me.status.moving = false
        end
        return t == 50
    end,
})

press.weapon = new.weapon {
    id = "junkman/press",
    charge_ticks = other_navi.charge_ticks(90),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 60, per_attack = 20, counter = 40, element = Element.null })
        return press.action
    end,
}

return press

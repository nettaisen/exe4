--!strict
-- MetalMan's Metal Blade (action 0x66, 0x080F3AB4), his first charged move: he blinks, draws back (animation 7, 26
-- ticks) and throws (animation 16, a counter window of 15 ticks): on the eleventh tick the blade sets off, 26 pixels
-- ahead of him; 61 ticks. The blade (attack object #0x8F, 0x080DF128) flies along his row to the far column, then, from
-- an outer row, up or down that column to the other outer row and back along it, and off the field. What it touches ends
-- it, and it goes with the fight or as the battle is dimmed. Its damage and charge time are EXE4.5's.

local collision = require("../../rules/collision")
local moves = require("../moves")
local other_navi = require("../other_navi")
local sparks = require("../../lib/sparks")

local blade = {}

type State = {
    -- The row it was thrown on, and the place on its way it flies to (from 1).
    row: number,
    leg: number,
}

local SPRITE = asset.sprite("metalman_blade")
local SOUND = asset.sound("boomerang")
local AHEAD, HEIGHT = 26 * 0x10000, 16 * 0x10000
-- Its speed, along either axis: a navi's of level 7 to 10 (the table 0x080DF2F4 by 0x0800DC48).
local SPEED = 0x5_0000
-- Its way by the row it is thrown on (0x080DF318): the panels it turns at, by columns ahead of his side's back; past the
-- last it flies on.
local WAYS = {
    { { 6, 1 }, { 6, 3 }, { 1, 3 } },
    { { 6, 2 } },
    { { 6, 3 }, { 6, 1 }, { 1, 1 } },
}
-- What ends it as it touches it (0x080DF332).
local TOUCHED: HitNames = { enemy_body = true, enemy_other_body = true, neutral = true }
local TURN, FLY = 0x0, 0x4

local function target(me: Object, s: State): (number, number)
    local p = WAYS[s.row][s.leg]
    return if me.alliance == 0 then p[1] else 7 - p[1], p[2]
end

local function toward(from: number, to: number): number
    return if from == to then 0 elseif from < to then SPEED else -SPEED
end

-- Action 0 (0x080DF220): the way to its next place.
local function turn(me: Object, s: State)
    s.leg += 1
    local x, y = target(me, s)
    -- (Its coordinates in whole pixels.)
    local cx, cy = field.center(x, y)
    me.timer, me.timer2 = int.u16(int.asr(cx, 16)), int.u16(int.asr(cy, 16))
    me.vel = Vec3.new(toward(me.panel_x, x), toward(me.panel_y, y), me.vel.z)
    me.action = FLY
end

-- Within a tick's flight of a coordinate (0x080DF2AC).
local function near(at: number, to: number): boolean
    return math.abs(to - at) <= SPEED
end

-- Action 4 (0x080DF28C): on it; but past the last place, onto each as it comes there, to turn.
local function fly(me: Object, s: State)
    local p, v = me.pos, me.vel
    me.pos = Vec3.new(p.x + v.x, p.y + v.y, p.z)
    if s.leg == #WAYS[s.row] then
        return
    end
    local cx, cy = int.shl(int.i16(me.timer), 16), int.shl(int.i16(me.timer2), 16)
    if near(me.pos.x, cx) and near(me.pos.y, cy) then
        me.pos = Vec3.new(cx, cy, p.z)
        me.action = TURN
    end
end

-- 0x080DF1C8.
local function tick(me: Object)
    local s = me.state :: State
    local c = me.collision
    c:remove()
    me:hit_spark()
    local gone = battle.over() or c:hit_any(TOUCHED) or battle.dimmed()
    if not gone then
        if me.action == TURN then
            turn(me, s)
        else
            fly(me, s)
        end
        me:set_panel_from_coordinates()
        me:update_collision_panels()
        gone = not field.valid(me.panel_x, me.panel_y)
    end
    if gone then
        c:set_region(nil)
        c:free()
        me:free()
        return
    end
    c:present()
end

-- 0x080DF14C.
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.ground
    me.anim, me.anim_loaded = 0, 0
    sprite:set_animation(0)
    sprite:face(me)
    me:set_coordinates_from_panel()
    if not me:create_collision() then
        me:free()
        return
    end
    me.element = Element.null
    me:setup_collision(collision.slash, collision.hits_navis, { flinch = true, flash = true })
    local c = me.collision
    c:set_hit_effect(sparks.heavy)
    c:present()
    me.visible = true
    local p = me.pos
    me.pos = Vec3.new(p.x + me.facing * AHEAD, p.y, HEIGHT);
    (me.state :: State).row = me.panel_y
    me:enter_update()
end

blade.kind = new.kind {
    id = "metalman/blade",
    pool = Pool.attack,
    state = { row = schema.u8, leg = schema.u8 },
    update = function(me: Object)
        if me.lifecycle == Lifecycle.init then
            init(me)
        else
            tick(me)
        end
        if me.active then
            me:update_sprite()
        end
    end,
}

-- 0x080DF344.
local function throw(navi: Object)
    local o = battle.spawn(blade.kind, Vec3.zero)
    if o then
        o.panel_x, o.panel_y = navi.panel_x, navi.panel_y
        o.alliance = navi.alliance
        o.damage_word = navi.attack_word
    end
end

blade.action = moves.action("metalman/blade/action", {
    moves.blink_out,
    -- 0x080F3B06.
    function(me: Object, t: number): boolean
        local done = moves.blink_in(me, t)
        if done then
            me.status.moving = false
        end
        return done
    end,
    -- 0x080F3B44.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 7
        end
        return t == 25
    end,
    -- 0x080F3B68.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 16
            me:open_counter_window(15)
        elseif t == 10 then
            battle.play_sound(SOUND)
            throw(me)
        end
        return t == 60
    end,
})

blade.weapon = new.weapon {
    id = "metalman/metal_blade",
    charge_ticks = other_navi.charge_ticks(60),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 20, per_attack = 20, counter = 30, element = Element.null })
        return blade.action
    end,
}

return blade

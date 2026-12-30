--!strict
-- EXE4's gear (attack object #0x76, 0x080DBD94): what its gear stages (the actor lists' entry type 5, 0x080068C0:
-- records 32 to 35, two on the metal fields) roll along a row, back and forth on its panel's side, 50 HP, hitting for
-- 20 what it runs into. Its code is EXE6's `sub_80D385C` by its place in the attack table; what it does is read from
-- EXE4's.
--
-- Its mode (its first parameter) picks its side and what it is: 0 (a stage's, 0x080068C0) rolls on its panel's side
-- for the other side; 1 (a lifetime, a field object of its side's registry) on the side it isn't; 2 (an actor's,
-- 0x080C7C74, with a slot its spawner watches) is another kind of body (collision rows 55 and 20). Effect #0x49
-- (0x080E7244, MetlGer's) passes its own first parameter, 1. The stages' spawner and MetlGer's (`gear.spawn`) are
-- ported; the actor's (0x080C7C74) has no user yet.

local collision = require("../rules/collision")

local gear = {}

export type State = {
    -- Its first parameter (0x080DBDE4).
    mode: number,
    -- The side whose panels it rolls on (its second parameter).
    travel: number,
}

local SPRITE = asset.sprite("gear")
local explosion_sprite = asset.sprite("explosion")
local ROLL = asset.sound("gear")
-- Its breaking (0x080DBF32: 0x6F) and effect 0 (the explosion: 14-00's animation 0).
local BROKEN = asset.sound("hit_bomb_0")
local EXPLOSION = new.effect { sprite = explosion_sprite, anim = 0, palette = 0, steps = 27 }
local HP = 50
-- Its damage word (0x080068D0: 20, its hit parameter 0x94).
local DAMAGE = 0x940014
-- Its speed, 16.16 a tick: half a pixel.
local SPEED = 0x8000
local HIT_MOD: HitModifier = { flinch = true, flash = true }
-- What its timer starts at (a mode-1 gear's lifetime).
local TIMER = 0x708
-- What it rolls onto: a solid panel without another body or a neutral object (0x080DBFB4:
-- `object_checkPanelParameters(0x10, 0x03800000)`).
local ROLLS_ONTO: PanelCondition = { solid = true, own_other_body = false, enemy_other_body = false, neutral = false }

-- Its actions in the framework's numbering (its table's 0, 2 and 6).
local WAIT, DESTROYED, ROLLING = 0, 2, 8

local function state(me: Object): State
    return me.state :: State
end

-- The panel the field position (x, y) is over (`sub_800E258`: the BIOS divisions), as `side` has it
-- (field.panel_at: a line between columns is in the one toward the other side, for either side).
local function panel_at(x: number, y: number, side: number): (number, number)
    return field.panel_at(x, y, side)
end

-- `sub_800E6E8`: whether a move from `old` to `new` along X passed `target`, as `side` sees it
-- (field.passed: along X as its side sees it, a move ahead counting on reaching for either side).
local function passed(new: number, old: number, target: number, side: number): boolean
    return field.passed(new, old, target, side)
end

-- 0x080DBEB2 and the end of 0x080DBF24: hidden, off the field, out of the registry (mode 1), and gone.
local function leave(me: Object)
    me.visible = false
    me.collision:set_region(nil)
    if state(me).mode == 1 then
        obstacle.unregister(me)
    end
    me:enter_destroy()
end

-- 0x080DBEF8: once the fight is on, it no longer runs while paused, shows, and rolls.
local function wait(me: Object)
    if not battle.fighting() then
        return
    end
    me.run_while_paused = false
    me.visible = true
    me:set_action(obstacle.action_byte(me, ROLLING))
end

-- 0x0801013A: back to rolling, no longer running while paused.
local function return_to_idle(me: Object)
    me.run_while_paused = false
    obstacle.return_to_idle(me)
end

-- 0x080DBF24: an explosion, a sound, and it goes.
local function destroyed(me: Object)
    battle.effect(me.pos, EXPLOSION)
    battle.play_sound(BROKEN)
    leave(me)
end

local OWN_AREA: PanelCondition = { own_area = true }

-- 0x080DBF5E: its first tick a sound, and the next panel at once; then, past its panel's center, the next panel
-- along its way, else the one under where it is going. A panel it may roll onto (on the field, solid, no body, its
-- travel side's) it rolls on toward; any other turns it back.
local function rolling(me: Object)
    local x, y
    if me.phase_init == 0 then
        battle.play_sound(ROLL)
        me.phase_init = 4
        x, y = me.panel_x + (if me.vel.x >= 0 then 1 else -1), me.panel_y
    else
        local cx = field.center(me.panel_x, me.panel_y)
        local p, v = me.pos, me.vel
        if passed(p.x + v.x, p.x, cx, me.alliance) then
            x, y = me.panel_x + (if v.x >= 0 then 1 else -1), me.panel_y
        else
            x, y = panel_at(p.x + v.x, p.y, me.alliance)
        end
    end
    -- (Side 1's on a panel of side 1's area, else side 0's.)
    local side = if field.check(x, y, OWN_AREA, 1) then 1 else 0
    if field.valid(x, y) and field.check(x, y, ROLLS_ONTO) and side == state(me).travel then
        local p = me.pos
        me.pos = Vec3.new(p.x + me.vel.x, p.y, p.z)
        me:set_panel_from_coordinates()
        me:set_collision_panel()
    else
        local v = me.vel
        me.vel = Vec3.new(-v.x, v.y, v.z)
    end
end

-- Its action table (0x080DBEDC), by the framework's numbers.
local ACTIONS: { [number]: (Object) -> () } = {
    [WAIT] = wait,
    [1] = return_to_idle,
    [DESTROYED] = destroyed,
    [3] = function(_me: Object) end,
    [4] = obstacle.paralyzed,
    [5] = obstacle.knocked_back,
    [ROLLING] = rolling,
}

-- 0x080DBE6A: hits (never pushed); over the battle, it goes; a mode-1 gear's lifetime; the reaction and its action
-- (0x0801427A, EXE6's `sub_801B878` without LilBoiler's eruption test: destroyed by a touch, the HP as it is; like
-- EXE4's other five reactions it doesn't read the removal request); its sprite, its panel highlighted while it shows,
-- facing its way, and its collision (even on the tick it broke: its region is gone then).
local function tick(me: Object)
    obstacle.take_hits(me, ObstaclePush.ignored)
    if battle.over() then
        return leave(me)
    end
    if state(me).mode == 1 then
        obstacle.tick_lifetime(me)
    end
    local a = obstacle.react(me, ObstacleCrush.destroys)
    if a then
        local action = ACTIONS[a]
        if not action then
            error(string.format("gear action %d reads past its table", a))
        end
        action(me)
    end
    -- (MetalMan's own, mode 2, has a slot in his actor data, 0x080C7C74, which it clears as it goes, 0x080DBEC8, and
    -- an empty slot ends it here, 0x080DBE88: gone, without a last collision. No other gear has one.)
    if state(me).mode == 2 and me.lifecycle == Lifecycle.destroy then
        return
    end
    me:update_sprite()
    if me.visible then
        field.highlight(me.panel_x, me.panel_y)
    end
    me.sprite:face_side(if me.vel.x > 0 then 1 else 0)
    me.collision:present()
end

-- 0x080DBDB4: on its panel, on the ground; its side and its way by its mode; its collision made (presented by its
-- first tick).
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    me.anim = 0
    sprite:set_animation(0)
    sprite:step()
    sprite.shadow = Shadow.with_sprite
    me:set_coordinates_from_panel()
    local p = me.pos
    me.pos = Vec3.new(p.x, p.y, 0)
    me.visible = true
    local s = state(me)
    local panel_side = if field.check(me.panel_x, me.panel_y, OWN_AREA, 1) then 1 else 0
    if s.mode == 0 then
        s.travel = panel_side
        me.alliance = battle.other_side(panel_side)
    elseif s.mode == 1 then
        s.travel = battle.other_side(me.alliance)
    else
        s.travel = panel_side
    end
    me.vel = Vec3.new(if s.travel ~= 0 then SPEED else -SPEED, 0, 0)
    me.hp, me.max_hp = HP, HP
    if not me:create_collision() then
        me:free()
        return
    end
    if s.mode == 2 then
        me:setup_collision(collision.collision_37, collision.hit_by_other_side, HIT_MOD)
    else
        me:setup_collision(collision.neutral_body, collision.everything, HIT_MOD)
    end
    -- (Its status word's bit 0, 0x080DBE5C: the guard's.)
    me.status.guard = true
    me.timer = TIMER
    me.lifecycle = Lifecycle.update
end

gear.kind = new.kind {
    id = "gear",
    pool = Pool.attack,
    state = { mode = schema.u8, travel = schema.u8 },
    -- 0x080DBD94.
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            init(me)
        elseif l == Lifecycle.update then
            tick(me)
        else
            me:destroy()
        end
    end,
    -- 0x080068C0: a gear stage's gear (an actor list's entry type 5), mode 0, running while the battle is paused or
    -- dimmed. (0x080DC006: until its init places it, its position is the spawner's registers, the panel; a mode-1
    -- gear its spawner would register as its side's field object, class 1.)
    place = function(spec: PlaceSpec): Object?
        local o = battle.spawn(gear.kind, Vec3.new(spec.panel_x, spec.panel_y, 0))
        if not o then
            return nil
        end
        o.panel_x, o.panel_y = spec.panel_x, spec.panel_y
        o.damage_word = DAMAGE
        o.run_while_paused = true
        o.run_while_dimmed = true
        return o
    end,
}

-- 0x080DC006: a gear on (x, y) of `alliance`'s, of `element` and the damage word, in `mode` (its first parameter),
-- running while the battle is paused or dimmed; a lifetime gear (mode 1) one of its side's field objects (class 1).
-- (Its position is the spawner's registers until its init places it: the row, the element and the side. MetlGer's
-- controller watches no slot: its +0x60 stays empty.)
function gear.spawn(x: number, y: number, element: Element, alliance: number, mode: number, damage: number): Object?
    local o = battle.spawn(gear.kind, Vec3.new(y, element.byte, alliance))
    if not o then
        return nil
    end
    o.panel_x, o.panel_y = x, y
    o.element = element
    o.alliance = alliance
    o.damage_word = damage
    o.run_while_paused = true
    o.run_while_dimmed = true
    state(o).mode = mode
    if mode == 1 then
        obstacle.register(o, alliance, ObstacleClass.one_a_side)
    end
    return o
end

return gear

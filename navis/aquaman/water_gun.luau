--!strict
-- AquaMan's water guns (action 0x54, 0x080F46A0), his second charged move: a gesture (animation 10, 51 ticks, then 21),
-- and on its thirty-ninth tick his water guns, unless one of the last still stands: by turns two on his own side, on the
-- outer rows' foremost panels, and one among the other side's, on the middle row's; where one way finds no room, the
-- other. A water gun (attack object #0x27, 0x080D1944) comes up on a solid panel nothing stands on; three times over it
-- waits, aims (30 ticks) and sprays (60 ticks): a stream onto the panel ahead, 8 ticks later onto the next too. Of the
-- two, one waits out the other's spray. It is guarded and has 50 HP. Its damage and charge time are nettai's own, to
-- tune.

local collision = require("../../rules/collision")
local moves = require("../moves")
local other_navi = require("../other_navi")
local panels = require("@exelib/panels")
local regions = require("@exelib/regions")
local rock = require("../../lib/rock")
local sparks = require("../../lib/sparks")
local explosion_sprite = asset.sprite("explosion")

local water_gun = {}

type State = {
    -- The ticks it waits each time, before the first time besides, and at its end (its parameters 1 to 3).
    wait: number,
    first_wait: number,
    last_wait: number,
}

local SPRITE = asset.sprite("water_gun")
local SOUND_UP, SOUND_SPRAY, SOUND_BURST = asset.sound("tops"), asset.sound("water_gun"), asset.sound("damage")
local EXPLOSION = new.effect { sprite = explosion_sprite, anim = 0, palette = 0, steps = 27 }
local HP, ROUNDS, SPRAY_Z = 50, 3, 10 * 0x10000
local FREE: PanelCondition = { solid = true, occupied = false }

local function finish(me: Object)
    me.collision:set_region(nil)
    local navi = me.related1
    if navi and navi.active then
        local guns = (navi.state :: NaviState).water_guns
        for i = 1, 2 do
            if guns[i] == me then
                guns[i] = nil
            end
        end
    end
    me:enter_destroy()
end

-- Its stream over the panel `ahead`, for the rest of the spray.
local function spray(me: Object, ahead: number, ticks: number)
    local box = battle.hitbox(me, {
        panel_x = me.panel_x + ahead * me.facing,
        panel_y = me.panel_y,
        element = Element.aqua,
        z = SPRAY_Z,
        region = regions.single,
        hit_effect = sparks.aqua,
        target = collision.hits_navis,
        self_type = collision.attack,
        damage = me.damage_word,
        hit_mod = { flinch = true, flash = true },
    })
    if box then
        box.timer = ticks
    end
end

local UP, WAIT, AIM, SPRAY, SINK, LAST = 0x0, 0x4, 0x8, 0xC, 0x10, 0x14
local AIM_TICKS, SPRAY_TICKS, FAR_SPRAY_TICKS = 30, 60, 52

-- An action's first tick (0x080D1A40's routines): its timer. As it comes up, on a panel it can't stand on it is gone.
local function start(me: Object): number?
    local s = me.state :: State
    local action = me.action
    if action == UP then
        if not field.check(me.panel_x, me.panel_y, FREE) then
            return nil
        end
        me.collision:set_region(regions.single)
        battle.play_sound(SOUND_UP)
        me.timer2 = ROUNDS
        return s.first_wait + 5
    elseif action == WAIT then
        me.anim = 1
        return s.wait
    elseif action == AIM then
        me.anim = 5
        return AIM_TICKS
    elseif action == SPRAY then
        me.anim = 2
        spray(me, 1, SPRAY_TICKS)
        battle.play_sound(SOUND_SPRAY)
        return SPRAY_TICKS
    elseif action == SINK then
        me.anim = 4
        return 4
    end
    return s.last_wait
end

-- An action runs, and the next follows it; but as it sinks another round, while it has one left.
local function act(me: Object)
    local action = me.action
    if me.phase_init == 0 then
        local ticks = start(me)
        if ticks == nil then
            battle.effect(me.pos, rock.effects.puff)
            return finish(me)
        end
        me.timer = ticks
        me.phase_init = 4
    end
    if action == SPRAY and me.timer == FAR_SPRAY_TICKS then
        me.anim = 3
        spray(me, 2, FAR_SPRAY_TICKS)
    end
    local left = me.timer - 1
    me.timer = int.u16(left)
    -- (The middle ones end as it reaches 0, the others a tick later.)
    if left > 0 or left == 0 and (action == UP or action == SINK or action == LAST) then
        return
    end
    if action == LAST then
        battle.effect(me.pos, rock.effects.puff)
        return finish(me)
    end
    if action == SINK then
        me.timer2 -= 1
        me:set_action(if me.timer2 > 0 then WAIT else LAST)
    else
        me:set_action(action + 4)
    end
end

-- 0x080D19D8.
local function tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() then
        battle.effect(me.pos, rock.effects.puff)
        return finish(me)
    end
    if me:take_damage(TakeDamageMode.damage_sound) == DamageTaken.broken then
        battle.effect(me.pos, EXPLOSION)
        battle.play_sound(SOUND_BURST)
        return finish(me)
    end
    if not battle.dimmed() then
        act(me)
    end
    c:present()
end

-- 0x080D196C.
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.with_sprite
    me.visible = true
    me.anim, me.anim_loaded = 0, 0xFF
    me.hp, me.max_hp = HP, HP
    me:set_coordinates_from_panel()
    sprite:face(me)
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.own_body, collision.hit_by_other_side, { flinch = true, flash = true })
    local c = me.collision
    c:set_hit_effect(sparks.impact)
    me.status.guard = true
    c:set_region(nil)
    c:present()
    me:enter_update()
    tick(me)
end

water_gun.kind = new.kind {
    id = "aquaman/set_water_gun",
    pool = Pool.attack,
    state = { wait = schema.u8, first_wait = schema.u8, last_wait = schema.u8 },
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
        if not battle.dimmed() then
            me:update_sprite()
        end
    end,
}

-- 0x080F48C8: a water gun in `row`, on the foremost panel of `side`, if nothing stands there and he has room for it;
-- whether it is out. (Its position is the spawner's registers: the row, the element and 0.)
local function set(navi: Object, side: number, row: number, waits: State): boolean
    local guns = (navi.state :: NaviState).water_guns
    local place = if guns[1] == nil then 1 elseif guns[2] == nil then 2 else nil
    if place == nil then
        return false
    end
    local x = panels.closest_in_row(side, row, { enemy_area = false }, side)
    if x == 0 or not field.check(x, row, FREE) then
        return false
    end
    local o = battle.spawn(water_gun.kind, Vec3.new(row, Element.aqua.byte, 0))
    if not o then
        return false
    end
    o.panel_x, o.panel_y = x, row
    o.element = Element.aqua
    o.alliance = navi.alliance
    o.damage_word = navi.attack_word
    o.run_while_dimmed = true
    o.related1 = navi
    local s = o.state :: State
    s.wait, s.first_wait, s.last_wait = waits.wait, waits.first_wait, waits.last_wait
    guns[place] = o
    return true
end

-- 0x080F46DC.
local function set_guns(navi: Object)
    local guns = (navi.state :: NaviState).water_guns
    if guns[1] or guns[2] then
        return
    end
    local one = navi.attack_variant ~= 0
    for _ = 1, 2 do
        if one then
            if set(navi, 1 - navi.alliance, 2, { wait = 110, first_wait = 0, last_wait = 0 }) then
                return
            end
        else
            local upper = set(navi, navi.alliance, 1, { wait = 80, first_wait = 0, last_wait = 80 })
            local lower = set(navi, navi.alliance, 3, { wait = 80, first_wait = 80, last_wait = 0 })
            if upper or lower then
                return
            end
        end
        one = not one
    end
end

water_gun.action = moves.action("aquaman/water_gun/action", {
    -- 0x080F46C0.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 10
        elseif t == 38 then
            set_guns(me)
        end
        return t == 50
    end,
    -- 0x080F4760.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 0
        end
        return t == 20
    end,
})

water_gun.weapon = new.weapon {
    id = "aquaman/water_gun",
    charge_ticks = other_navi.charge_ticks(60),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 20, per_attack = 10, counter = 20, element = Element.aqua })
        -- Two, then one, by turns (0x080F4BAC).
        local s = navi.state :: NaviState
        navi.attack_variant = if s.one_water_gun then 1 else 0
        s.one_water_gun = not s.one_water_gun
        return water_gun.action
    end,
}

return water_gun

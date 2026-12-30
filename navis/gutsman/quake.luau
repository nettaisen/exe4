--!strict
-- GutsMan's first charged move (`gutsman/hammer`, docs/design/exe4-navis.md §4.3): his hammer (action 0x44, 0x080F050A)
-- at EXE4.5's damage and charge time. He raises it for 20 ticks (animation 10) and brings it down on the panel ahead,
-- where it hits and sets off a quake (attack object #0x1C, 0x080D055C, the GutsMan chip's object at another setting:
-- ../../chips/gutsman/quake). This quake cracks one of the other side's panels at random, and 30 ticks later drops a
-- rock on the other side's navi and on two more of its panels.

local collision = require("../../rules/collision")
local falling_rock = require("../../objects/falling_rock")
local other_navi = require("../other_navi")
local panels = require("@exelib/panels")
local regions = require("@exelib/regions")
local sparks = require("../../lib/sparks")

local quake = {}

local CRASH = asset.sound("metal_punch")
-- The panels it cracks (0x080D0644) and drops rocks on (0x080D07B4), as his side sees them.
local CRACKED: PanelCondition = { solid = true, enemy_area = true }
local UNDER_ROCK: PanelCondition = { enemy_area = true, reserved = false }
-- How many it cracks (EXE4.5's 1, his +0xD), and the rocks beside the navi's, or for a user who can't tell where the
-- navi is.
local CRACKS, ROCKS, STRAY_ROCKS = 1, 2, 3

local ROCK = falling_rock.make("gutsman/hammer/rock")

-- `cond`'s panels but the quake's own, shuffled.
local function shuffled(me: Object, cond: PanelCondition): { number }
    local list = panels.filtered_except(me, cond, me.alliance, me.alliance)
    if #list > 0 then
        panels.shuffle(list, #list, #list)
    end
    return list
end

-- 0x080D05FE.
local function crack(me: Object)
    local list = shuffled(me, CRACKED)
    for i = 1, math.min(CRACKS, #list) do
        field.crack(panels.x(list[i]), panels.y(list[i]))
    end
end

-- 0x080D06BE, and 0x080D0740 for a confused or blind user, whose rocks all miss the navi. (Its panel is reserved while
-- the others are listed, which leaves it out.)
local function drop(me: Object)
    local user = me.related1 :: Object
    local strays = user.status.confused or user.status.blind
    local target = battle.player(1 - me.alliance)
    if strays and not target then
        return
    end
    local function rock(x: number, y: number)
        ROCK.spawn(me, x, y, me.element, me.damage_word)
    end
    if target and not strays then
        rock(target.panel_x, target.panel_y)
    end
    local list = panels.filtered_except(me, UNDER_ROCK, me.alliance, me.alliance)
    if target then
        local i = table.find(list, panels.pack(target.panel_x, target.panel_y))
        if i then
            table.remove(list, i)
        end
    end
    if #list == 0 then
        return
    end
    panels.shuffle(list, #list, #list)
    for i = 1, math.min(if strays then STRAY_ROCKS else ROCKS, #list) do
        rock(panels.x(list[i]), panels.y(list[i]))
    end
end

quake.kind = new.kind {
    id = "gutsman/hammer/quake",
    pool = Pool.attack,
    -- 0x080D055C.
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            local solid = field.valid(me.panel_x, me.panel_y) and field.solid(me.panel_x, me.panel_y)
            if solid then me:enter_update() else me:enter_destroy() end
        elseif l == Lifecycle.update then
            if me.phase_init == 0 then
                battle.play_sound(CRASH)
                battle.shake_camera(1, 40)
                crack(me)
                me.timer = 30
                me.phase_init = 4
            end
            me.timer -= 1
            if me.timer <= 0 then
                drop(me)
                me:enter_destroy()
            end
        else
            me:destroy()
        end
    end,
}

-- 0x080D0894.
local function spawn(me: Object, x: number, y: number)
    local o = battle.spawn(quake.kind, Vec3.new(y, me.attack_element.byte, 0))
    if o then
        o.panel_x, o.panel_y = x, y
        o.element = me.attack_element
        o.related1 = me
        o.damage_word = me.attack_word
        o.alliance = me.alliance
    end
end

local SWING, STAND = 0x0, 0x4
local ANIM = 10

type State = { timer: number }

quake.action = new.action {
    id = "gutsman/hammer/action",
    state = { timer = schema.i16 },
    update = function(me: Object, s: State)
        if me.step_init == 0 then
            me.step_init = 4
            if me.step == SWING then
                me:set_animation(ANIM)
                me:open_counter_window(20)
                s.timer = 40
            else
                me:set_animation(0)
                s.timer = 30
            end
        end
        if me.step == SWING and s.timer == 20 then
            local x, y = me.panel_x + me.facing, me.panel_y
            spawn(me, x, y)
            battle.hitbox(me, {
                panel_x = x,
                panel_y = y,
                element = me.attack_element,
                z = 0x10_0000,
                region = regions.single,
                hit_effect = sparks.heavy,
                target = collision.hits_navis,
                self_type = collision.attack,
                damage = me.attack_word,
                hit_mod = { flinch = true },
            })
        end
        s.timer -= 1
        if s.timer >= 0 then
            return
        end
        if me.step == SWING then
            me.step, me.step_init = STAND, 0
        else
            me:exit_attack(true)
        end
    end,
}

quake.weapon = new.weapon {
    id = "gutsman/hammer",
    charge_ticks = other_navi.charge_ticks(100),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 60, per_attack = 10, counter = 30, element = Element.null })
        return quake.action
    end,
}

return quake

--!strict
-- GutsMan's machine gun (`gutsman/machine_gun`): five short shots (action 0x46, 0x080F069A) at EXE4.5's damage, which
-- gives it as a command. Here six quick presses of B ask for it, as GutsSoul's do for his (0x0800BE50,
-- ../megaman/forms/guts_soul).

local collision = require("../../rules/collision")
local flying_shot = require("../../objects/flying_shot")
local other_navi = require("../other_navi")
local sparks = require("../../lib/sparks")

local machine_gun = {}

local READY, SHOOT, STAND = 0x0, 0x4, 0x8
local ANIM = 7
local SHOTS = 5
local SOUND = asset.sound("machine_gun")
local SHOT_SPRITE = asset.sprite("gutsman_shot")
-- The flying shot's row 5 (0x080CE5B0), and what shows where it runs out (effect row 0x56).
local SHOT = flying_shot.variant {
    hit_mod = { flinch = true },
    element = Element.null,
    spark = sparks.plain,
    sprite = SHOT_SPRITE,
    highlight = true,
    range = 3,
    speed = 0x14_0000,
    end_effect = new.effect { sprite = SHOT_SPRITE, anim = 1, palette = 0, steps = 4 },
}
local SHOT_Z = 0x1C_0000

type State = { timer: number }

machine_gun.action = new.action {
    id = "gutsman/machine_gun/action",
    state = { timer = schema.i16 },
    update = function(me: Object, s: State)
        local step = me.step
        if me.step_init == 0 then
            me.step_init = 4
            if step == READY then
                me:set_animation(ANIM)
                s.timer = 16
            else
                if step == SHOOT then
                    me:set_animation(ANIM)
                end
                s.timer = 10
            end
        end
        if step == SHOOT and s.timer == 7 then
            battle.play_sound(SOUND)
            local x, y = field.center(me.panel_x + me.facing, me.panel_y)
            flying_shot.launch(me, Vec3.new(x, y, SHOT_Z), SHOT, me.attack_word)
        end
        s.timer -= 1
        if s.timer >= 0 then
            return
        end
        if step == READY then
            me.attack_count = SHOTS
            me:open_counter_window(20)
            me.step, me.step_init = SHOOT, 0
        elseif step == SHOOT then
            me.attack_count -= 1
            if me.attack_count > 0 then
                me.step_init = 0
            else
                me.step, me.step_init = STAND, 0
            end
        else
            -- (Presses while he shoots don't count.)
            me.rapid_presses, me.rapid_window = 0, 0
            me.requests.forced_charged_shot = false
            me:exit_attack(true)
        end
    end,
}

machine_gun.weapon = new.weapon {
    id = "gutsman/machine_gun",
    -- (Nothing charges it.)
    charge_ticks = { 60, 60, 60, 60, 60, 60 },
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 2, per_attack = 2, counter = 10, element = Element.null })
        return machine_gun.action
    end,
}

-- GutsSoul's six presses, each within 10 ticks of the last.
local PRESSES, WINDOW = 6, 10

-- 0x0800BE50, in his part of each tick: a press counts and opens the window; the window running out drops the count.
-- At the count he asks for the gun (request 0x20), until he can start it.
function machine_gun.count_presses(navi: Object)
    if not battle.fighting() or battle.dimmed() or navi.requests.forced_charged_shot then
        return
    end
    if navi.pressed.b then
        navi.rapid_presses += 1
        navi.rapid_window = WINDOW
    end
    if navi.rapid_window > 0 then
        navi.rapid_window -= 1
        if navi.rapid_window == 0 then
            navi.rapid_presses = 0
        end
    end
    if navi.rapid_presses >= PRESSES then
        navi.requests.forced_charged_shot = true
    end
end

-- Idle, he starts it in the common idle's place, which would start GutsSoul's: the idle's entry (its wait, a chip no
-- longer in use), then the gun, the count over again.
function machine_gun.start_if_asked(navi: Object)
    if not navi.requests.forced_charged_shot then
        return
    end
    if navi.phase == 0 then
        if navi.phase_init == 0 then
            navi.timer = 10
            navi.navi_flags.chip_in_progress = false
        end
        navi.timer -= 1
    end
    navi.requests.forced_charged_shot = false
    navi.rapid_presses, navi.rapid_window = 0, 0
    navi.navi_flags.controllable = false
    battle.hud(navi.alliance).chip_window = false
    navi:start_weapon(machine_gun.weapon, AttackKind.buster)
end

return machine_gun

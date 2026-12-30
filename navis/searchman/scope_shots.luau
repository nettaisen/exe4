--!strict
-- SearchMan's first charged move (`searchman/scope_shots`, docs/design/exe4-navis.md §4.3): five shots at the other
-- side's navi (action 0x3C, 0x080F12E6) at EXE4.5's count, damage and charge time. He blinks where he stands and aims
-- for 20 ticks (animation 15), a mark on the panel the navi is on, then shoots at that panel every 10 ticks (animation
-- 10): his chips' shot (../../chips/searchman/shot).

local moves = require("../moves")
local other_navi = require("../other_navi")
local shot = require("../../chips/searchman/shot")

local scope_shots = {}

local MARK = asset.sprite("scope_mark")
local MOVE_SOUND, MARK_SOUND = asset.sound("scope_move"), asset.sound("mark")
local SHOT_SOUND = asset.sound("vulcan")
local MARK_Z = 10 * 0x1_0000
local SHOTS = 5
-- The mark's action once it is out and its phase once closed (what the original's registers hold as it sets them).
local OPEN, CLOSED = 0x28, 30

-- The mark (the follow effect's look 0, 0x080E5960): it opens for 20 ticks and is closed for 30. It holds still while
-- dimmed.
scope_shots.mark = new.kind {
    id = "searchman/scope_shots/mark",
    pool = Pool.effect,
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            local sprite = me.sprite
            sprite:load(MARK)
            sprite.shadow = Shadow.with_sprite
            me.anim, me.anim_loaded = 0, 0
            sprite:set_animation(0)
            me.visible = true
            me:enter_update()
        elseif l == Lifecycle.destroy then
            me:free()
            return
        end
        if not battle.dimmed() then
            if me.action ~= OPEN then
                me.action = OPEN
                me.timer = 20
                battle.play_sound(MOVE_SOUND)
            end
            me.timer -= 1
            if me.timer == 0 then
                if me.phase == 0 then
                    me.phase = CLOSED
                    me.anim = 1
                    battle.play_sound(MARK_SOUND)
                    me.timer = 30
                else
                    me:enter_destroy()
                end
            end
        end
        me:update_sprite()
    end,
}

local OUT, IN, AIM, SHOOT, STAND = 0x0, 0x4, 0x8, 0xC, 0x10
local AIM_ANIM, SHOT_ANIM = 15, 10

type State = { timer: number, target_x: number, target_y: number }

-- 0x080F13AE: the panel his shots go to, for as long as he shoots.
local function aim(me: Object, s: State)
    local navi = battle.player(1 - me.alliance)
    s.target_x, s.target_y = if navi then navi.panel_x else 0, if navi then navi.panel_y else 0
    local x, y = field.center(s.target_x, s.target_y)
    local mark = battle.spawn(scope_shots.mark, Vec3.new(x, y, MARK_Z))
    if mark then
        mark.related1 = me
    end
end

scope_shots.action = new.action {
    id = "searchman/scope_shots/action",
    state = { timer = schema.i16, target_x = schema.u8, target_y = schema.u8 },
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
        elseif step == IN then
            over = moves.blink_in(me, t)
            if over then
                me.status.moving = false
            end
        elseif step == AIM then
            if t == 0 then
                me.anim = AIM_ANIM
                me:open_counter_window(20)
                aim(me, s)
            end
            over = t == 20
        elseif step == SHOOT then
            over = t == 10 * SHOTS
            if t % 10 == 0 and not over then
                me:set_animation(SHOT_ANIM)
                battle.play_sound(SHOT_SOUND)
            elseif t % 10 == 4 then
                me.damage_word = me.attack_word
                shot.spawn(me, s.target_x, s.target_y, false)
            end
        else
            if t == 30 then
                me:exit_attack(true)
            end
            return
        end
        if over then
            me.step, me.step_init = step + 4, 0
        end
    end,
}

scope_shots.weapon = new.weapon {
    id = "searchman/scope_shots",
    charge_ticks = other_navi.charge_ticks(80),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 5, per_attack = 5, counter = 10, element = Element.null })
        return scope_shots.action
    end,
}

return scope_shots

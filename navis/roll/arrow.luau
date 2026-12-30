--!strict
-- Roll's first charged move (`roll/arrow`, docs/design/exe4-navis.md §4.3): her arrow (action 0x2D, 0x080EFA9A), which
-- destroys a chip of the navi it hits, at EXE4.5's damage and charge time. She raises her arm for 10 ticks (animation
-- 7), lowers and raises it as the arrow sets off, and stands for 30.

local collision = require("../../rules/collision")
local flying_shot = require("../../objects/flying_shot")
local other_navi = require("../other_navi")
local sparks = require("../../lib/sparks")

local arrow = {}

local AIM, SHOOT, STAND = 0x0, 0x4, 0x8
local ANIM = 7
-- The flying shot's row 6 (0x080CE5B0): RollSoul's arrow at 4 pixels a tick, lighting its panel. (Her story decoder takes
-- a faster row at higher levels, 0x080EF770; EXE4.5's buttons always this one.)
local ARROW = flying_shot.variant {
    is = collision.chip_destruction,
    hit_mod = { flinch = true, flash = true },
    element = Element.null,
    spark = sparks.chip_destruction,
    sprite = asset.sprite("roll_arrow"),
    highlight = true,
    range = 8,
    speed = 0x4_0000,
}
local ARROW_Z = 0x24_0000
local SOUND = asset.sound("roll_arrow")

type State = { timer: number }

-- 0x080EFAF0: the arrow from 8 pixels ahead of her, a pixel up.
local function shoot(me: Object)
    local p = me.pos
    local x = int.i32(p.x + me.facing * 0x8_0000)
    local y = int.i32(bit32.band(p.y, 0xFFFF0000) - 0x1_0000)
    flying_shot.launch(me, Vec3.new(x, y, ARROW_Z), ARROW, me.attack_word)
    battle.play_sound(SOUND)
end

arrow.action = new.action {
    id = "roll/arrow/action",
    state = { timer = schema.i16 },
    update = function(me: Object, s: State)
        local step = me.step
        if me.step_init == 0 then
            me.step_init = 4
            if step == AIM then
                me:set_animation(ANIM)
                me:open_counter_window(20)
                s.timer = 10
            elseif step == SHOOT then
                me:set_animation(ANIM)
                shoot(me)
                s.timer = 6
            else
                me:set_animation(0)
                s.timer = 30
            end
        end
        s.timer -= 1
        if s.timer > 0 then
            return
        end
        if step == STAND then
            me:exit_attack(true)
        else
            me.step, me.step_init = step + 4, 0
        end
    end,
}

arrow.weapon = new.weapon {
    id = "roll/arrow",
    charge_ticks = other_navi.charge_ticks(20),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 10, per_attack = 10, counter = 40, element = Element.null })
        return arrow.action
    end,
}

return arrow

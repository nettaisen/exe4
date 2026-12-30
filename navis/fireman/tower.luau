--!strict
-- FireMan's second charged move (`fireman/tower`, docs/design/exe4-navis.md §4.3): his fire tower (action 0x4C,
-- 0x080F1AAC; the tower, attack object #0x21, 0x080D0FFC), at a damage and charge time of nettai's own. He stands for
-- 51 ticks, throws his fire at the ground (animation 16), and from the panel ahead flames rise one after another
-- (../../chips/flame_line/flame), every 10 ticks, around the panel two ahead. The first panel no flame can stand on ends
-- it.

local flame = require("../../chips/flame_line/flame")
local moves = require("../moves")
local other_navi = require("../other_navi")

local tower = {}

local ERUPT, THROW = asset.sound("flame_line"), asset.sound("hockey_puck")
local ANIM = 16
-- Its flames' panels (0x080D10A0), from its own: { ahead, down }.
local WAY = { { 0, 0 }, { 0, -1 }, { 1, -1 }, { 2, -1 }, { 2, 0 }, { 2, 1 }, { 1, 1 }, { 0, 1 } }
local BETWEEN, BURNS = 10, 90

tower.kind = new.kind {
    id = "fireman/tower/tower",
    pool = Pool.attack,
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            if field.solid(me.panel_x, me.panel_y) then me:enter_update() else me:enter_destroy() end
            return
        elseif l ~= Lifecycle.update then
            me:destroy()
            return
        end
        if me.phase_init == 0 then
            me.phase_init = 4
            battle.play_sound(ERUPT)
            me.timer = 1
        end
        me.timer -= 1
        if me.timer > 0 then
            return
        end
        me.timer = BETWEEN
        local way = WAY[me.timer2 + 1]
        local x, y = me.panel_x + way[1] * me.facing, me.panel_y + way[2]
        if not field.solid(x, y) then
            me:enter_destroy()
            return
        end
        flame.spawn(me, x, y, me.element, me.damage_word, BURNS)
        me.timer2 += 1
        if me.timer2 == #WAY then
            me:enter_destroy()
        end
    end,
}

tower.action = moves.action("fireman/tower/action", {
    -- 0x080F1AD0: not acting until he throws it, nor after.
    function(me: Object, t: number): boolean
        me.status.using_action = false
        return t == 50
    end,
    -- 0x080F1AF6.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = ANIM
            battle.play_sound(THROW)
            me:open_counter_window(20)
        elseif t == 10 then
            local x, y = me.panel_x + me.facing, me.panel_y
            local o = battle.spawn(tower.kind, Vec3.new(y, me.attack_element.byte, 0))
            if o then
                o.panel_x, o.panel_y = x, y
                o.element = me.attack_element
                o.damage_word = me.attack_word
                o.alliance = me.alliance
                o.related1 = me
            end
        end
        return t == 30
    end,
    -- 0x080F1B3E.
    function(_: Object, t: number): boolean
        return t == 50
    end,
})

tower.weapon = new.weapon {
    id = "fireman/tower",
    charge_ticks = other_navi.charge_ticks(70),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 40, per_attack = 20, counter = 10, element = Element.fire })
        return tower.action
    end,
}

return tower

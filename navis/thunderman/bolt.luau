--!strict
-- ThunderMan's second charged move (`thunderman/bolt`, docs/design/exe4-navis.md §4.3): a bolt down his whole row
-- (action 0x57, 0x080F22FC; the bolt, attack object #0x70, 0x080DB3F8), at a damage and charge time of nettai's own. He
-- blinks where he stands (the story's goes to a panel of the other navi's row), gathers it for 33 ticks (animation 7),
-- the panels ahead flickering, and lets it go; then he blinks again (the story's, back) and stands for 50 ticks on the
-- middle row and 30 on the others, 40 more if he is confused or blind.

local collision = require("../../rules/collision")
local moves = require("../moves")
local other_navi = require("../other_navi")
local regions = require("@exelib/regions")
local sparks = require("../../lib/sparks")

local bolt = {}

local SPRITE = asset.sprite("thunderman_ball")
local SOUND = asset.sound("thunder_ball")
-- Its middle, ahead of him.
local AHEAD = 92 * 0x1_0000
local TICKS = 12
local PANELS = 5
local ANIM = 7

-- 0x080DB4CC.
local function highlight_row(me: Object)
    for i = 1, PANELS do
        field.highlight(me.panel_x + i * me.facing, me.panel_y)
    end
end

-- 0x080DB4EA: a hit on each panel ahead to the field's end, the farthest first, for as long as the bolt lasts.
local function hit_row(me: Object)
    for i = PANELS, 1, -1 do
        local x = me.panel_x + i * me.facing
        if field.valid(x, me.panel_y) then
            local hit = battle.hitbox(me, {
                panel_x = x,
                panel_y = me.panel_y,
                element = Element.elec,
                z = 0,
                region = regions.single,
                hit_effect = sparks.elec,
                target = collision.hits_navis,
                self_type = collision.attack,
                damage = me.damage_word,
                hit_mod = { flinch = true, flash = true },
            })
            if hit then
                hit.timer = TICKS
            end
        end
    end
end

bolt.kind = new.kind {
    id = "thunderman/bolt/bolt",
    pool = Pool.attack,
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            local sprite = me.sprite
            sprite:load(SPRITE)
            sprite.shadow = Shadow.with_sprite
            me.anim, me.anim_loaded = 0, 0
            sprite:set_animation(0)
            sprite:face(me)
            me:set_coordinates_from_panel()
            local p = me.pos
            me.pos = Vec3.new(p.x + me.facing * AHEAD, p.y, 0)
            me.visible = true
            me:enter_update()
        elseif l == Lifecycle.update then
            if battle.over() then
                me:enter_destroy()
            else
                if me.phase == 0 then
                    me.phase = 1
                    me.timer = TICKS
                    battle.play_sound(SOUND)
                    hit_row(me)
                    me.anim = 1
                end
                highlight_row(me)
                me.timer -= 1
                if me.timer == 0 then
                    me:enter_destroy()
                end
            end
        else
            me:free()
            return
        end
        me:update_sprite()
    end,
}

-- 0x080C3966.
local function stand_ticks(me: Object): number
    local ticks = if me.future_panel_y == 2 then 50 else 30
    return if me.status.confused or me.status.blind then ticks + 40 else ticks
end

bolt.action = moves.action("thunderman/bolt/action", {
    moves.blink_out,
    -- 0x080F235E: moving still, till he blinks again.
    moves.blink_in,
    -- 0x080F2396.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = ANIM
        elseif t % 8 ~= 0 and t % 8 <= 4 then
            highlight_row(me)
        elseif t == 24 then
            me:open_counter_window(15)
        end
        return t == 32
    end,
    -- 0x080F23DC.
    function(me: Object, t: number): boolean
        if t == 0 then
            local o = battle.spawn(bolt.kind, Vec3.zero)
            if o then
                o.panel_x, o.panel_y = me.panel_x, me.panel_y
                o.damage_word = me.attack_word
                o.alliance = me.alliance
            end
        end
        return t == 13
    end,
    -- 0x080F2406.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 0
        end
        return t == 20
    end,
    -- 0x080F2120, 0x080F214C.
    moves.blink_out,
    function(me: Object, t: number): boolean
        local over = moves.blink_in(me, t)
        if over then
            me.status.moving = false
        end
        return over
    end,
    -- 0x080F218C.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 0
        end
        return t >= stand_ticks(me)
    end,
})

bolt.weapon = new.weapon {
    id = "thunderman/bolt",
    charge_ticks = other_navi.charge_ticks(80),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 20, per_attack = 10, counter = 20, element = Element.elec })
        return bolt.action
    end,
}

return bolt

--!strict
-- AquaMan's shot (action 0x52, 0x080F450E), his first charged move: he draws breath (animation 15, a counter window of
-- 16 ticks, 17 ticks) and spits (animation 7, a burst at his mouth, 11 ticks), and stands 21 ticks. The shot (attack
-- object #0x23, 0x080D12BC) falls from 12 pixels up, 24 ahead of him, onto the panel two columns ahead, 20 ticks later,
-- and splashes over it and the next; off solid ground it is lost. Its damage and charge time are EXE4.5's.

local collision = require("../../rules/collision")
local moves = require("../moves")
local other_navi = require("../other_navi")
local regions = require("@exelib/regions")
local rock = require("../../lib/rock")
local sparks = require("../../lib/sparks")
local bubble_burst_sprite = asset.sprite("bubble_burst")

local shot = {}

local SPRITE = asset.sprite("aquaman_shot")
local SOUND, SOUND_SPLASH = asset.sound("aquaman_shot"), asset.sound("bubble_burst")
-- Effect rows 0x23 and 0x25.
local SPIT = new.effect { sprite = SPRITE, anim = 0, palette = 0, steps = 12 }
local SPLASH = new.effect { sprite = bubble_burst_sprite, anim = 0, palette = 0, steps = 26 }
local AHEAD, HEIGHT = 24 * 0x10000, 12 * 0x10000
local FLIGHT, SPEED, GRAVITY = 20, 0x2CCCC, 0xF5C
local FLYING, LANDED = 0x0, 0x4

local function finish(me: Object)
    me.collision:set_region(nil)
    me:enter_destroy()
end

-- 0x080D1378.
local function fly(me: Object)
    if me.phase_init == 0 then
        me.vel = Vec3.new(me.facing * SPEED, 0, 0)
        me.timer = FLIGHT
        me.phase_init = 4
    end
    local left = me.timer - 1
    me.timer = int.u16(left)
    if left >= 0 then
        local p, v = me.pos, me.vel
        me.pos = Vec3.new(p.x + v.x, p.y, p.z + v.z)
        me.vel = Vec3.new(v.x, v.y, v.z - GRAVITY)
        me:set_panel_from_coordinates()
        me:update_collision_panels()
        return
    end
    local x, y = me.panel_x, me.panel_y
    if not field.solid(x, y) then
        battle.effect(me.pos, rock.effects.puff)
        me:enter_destroy()
        return
    end
    me.collision:set_region(regions.long)
    for ahead = 0, 1 do
        local at = x + ahead * me.facing
        if field.valid(at, y) then
            local cx, cy = field.center(at, y)
            battle.effect(Vec3.new(cx, cy, 0), SPLASH)
        end
    end
    me.visible = false
    battle.play_sound(SOUND_SPLASH)
    me:set_action(LANDED)
end

-- 0x080D133E.
local function tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if c.hit then
        return finish(me)
    end
    if me.action == FLYING then
        fly(me)
    else
        finish(me)
    end
    c:present()
end

-- 0x080D12E0.
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.with_sprite
    me.visible = true
    me.anim, me.anim_loaded = 1, 0xFF
    me:set_panel_from_coordinates()
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.attack, collision.hits_navis, { flinch = true, flash = true })
    local c = me.collision
    c:set_hit_effect(sparks.aqua)
    c:set_region(nil)
    c:present()
    battle.play_sound(SOUND)
    me:enter_update()
    tick(me)
end

shot.kind = new.kind {
    id = "aquaman/shot",
    pool = Pool.attack,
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
        me:update_sprite()
    end,
}

shot.action = moves.action("aquaman/shot/action", {
    -- 0x080F4534.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 15
            me:open_counter_window(16)
        end
        return t == 16
    end,
    -- 0x080F4564.
    function(me: Object, t: number): boolean
        if t == 0 then
            local p = me.pos
            local o = battle.spawn(shot.kind, Vec3.new(p.x + me.facing * AHEAD, p.y, HEIGHT))
            if o then
                o.element = Element.aqua
                o.alliance = me.alliance
                o.damage_word = me.attack_word
            end
            me.anim = 7
            battle.effect(p, SPIT, me.alliance)
        end
        return t == 10
    end,
    -- 0x080F45C2.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 0
        end
        return t == 20
    end,
})

shot.weapon = new.weapon {
    id = "aquaman/shot",
    charge_ticks = other_navi.charge_ticks(30),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 20, per_attack = 20, counter = 20, element = Element.aqua })
        return shot.action
    end,
}

return shot

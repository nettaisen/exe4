--!strict
-- GutsMan's second charged move (`gutsman/punch`, docs/design/exe4-navis.md §4.3): his fist, thrown down his row (action
-- 0x45, 0x080F05BA; the fist, attack object #0x1E, 0x080D0A74). No game gives a player this move: the fist is his
-- story decoder's at his level (0x080F01CF; at lower ones it flies two panels, or he only strikes the one ahead), its
-- damage and charge time nettai's own, to tune in play. It pushes back what it hits.

local collision = require("../../rules/collision")
local other_navi = require("../other_navi")
local regions = require("@exelib/regions")
local rock = require("../../lib/rock")
local sparks = require("../../lib/sparks")

local punch = {}

-- The fist: 0x080D0A60's row 1.
local FIST_SPRITE = asset.sprite("guts_fist")
local FIST_ANIM, FIST_SPEED, FIST_RANGE = 1, 0x4_0000, 8
local FIST_SOUND = asset.sound("set_down")

type FistState = { range: number }

local function finish(me: Object)
    me.collision:set_region(nil)
    me.visible = false
    me:enter_destroy()
end

-- 0x080D0A94.
local function fist_init(me: Object)
    me.visible = true
    local sprite = me.sprite
    sprite:load(FIST_SPRITE)
    me.anim, me.anim_loaded = FIST_ANIM, FIST_ANIM
    sprite:set_animation(FIST_ANIM)
    sprite:step()
    sprite.shadow = Shadow.ground
    sprite:face(me)
    me:set_coordinates_from_panel()
    me.vel = Vec3.new(me.facing * FIST_SPEED, 0, 0)
    ;(me.state :: FistState).range = FIST_RANGE
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.attack, collision.hits_navis, { flinch = true, back = true })
    me.collision:set_hit_effect(sparks.heavy)
    me.collision:present()
    battle.play_sound(FIST_SOUND)
    me:enter_update()
end

-- 0x080D0B28: on until it hits something, leaves the field or has crossed its range (a puff).
local function fist_tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() then
        battle.effect(me.pos, rock.effects.puff)
        return finish(me)
    end
    if c.hit then
        return finish(me)
    end
    local p, before = me.pos, me.panel_x
    me.pos = Vec3.new(int.i32(p.x + me.vel.x), p.y, p.z)
    me:set_panel_from_coordinates()
    if me.panel_x ~= before then
        me:set_collision_panel()
        local s = me.state :: FistState
        s.range -= 1
        if s.range == 0 then
            battle.effect(me.pos, rock.effects.puff)
            return finish(me)
        end
        c:set_region(regions.single)
    end
    if not field.valid(me.panel_x, me.panel_y) then
        return finish(me)
    end
    c:present()
    me:update_sprite()
end

punch.fist = new.kind {
    id = "gutsman/punch/fist",
    pool = Pool.attack,
    state = { range = schema.u8 },
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            fist_init(me)
        elseif l == Lifecycle.update then
            fist_tick(me)
        else
            me:destroy()
        end
    end,
}

-- 0x080D0B9E.
local function throw(me: Object)
    local x, y = me.panel_x + me.facing, me.panel_y
    local o = battle.spawn(punch.fist, Vec3.new(y, me.attack_element.byte, 0x10))
    if o then
        o.panel_x, o.panel_y = x, y
        o.element = me.attack_element
        o.damage_word = me.attack_word
        o.alliance = me.alliance
    end
end

local READY, SWING, STAND = 0x0, 0x4, 0x8
local ANIM = 15

type State = { timer: number }

punch.action = new.action {
    id = "gutsman/punch/action",
    state = { timer = schema.i16 },
    update = function(me: Object, s: State)
        local step = me.step
        if me.step_init == 0 then
            me.step_init = 4
            if step == READY then
                s.timer = 8
            else
                s.timer = 20
                if step == SWING then
                    me:set_animation(ANIM)
                end
            end
        end
        if step == SWING and s.timer == 12 then
            me:open_counter_window(20)
            throw(me)
        end
        s.timer -= 1
        if s.timer >= 0 then
            return
        end
        if step == STAND then
            me.related1 = nil
            me:exit_attack(true)
        else
            me.step, me.step_init = step + 4, 0
        end
    end,
}

punch.weapon = new.weapon {
    id = "gutsman/punch",
    charge_ticks = other_navi.charge_ticks(60),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 40, per_attack = 20, counter = 50, element = Element.null })
        return punch.action
    end,
}

return punch

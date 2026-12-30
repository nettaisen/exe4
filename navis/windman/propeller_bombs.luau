--!strict
-- WindMan's second charged move (`windman/propeller_bombs`, docs/design/exe4-navis.md §4.3): two propeller bombs (action
-- 0x41, 0x080F0C9E; the bomb, attack object #0x65, 0x080D9FA0), at a damage and charge time of nettai's own. His wind
-- blows, either way by chance, and he throws one bomb that goes up his column and one that goes down.

local collision = require("../../rules/collision")
local gale = require("./gale")
local other_navi = require("../other_navi")
local rock = require("../../lib/rock")
local sparks = require("../../lib/sparks")

local propeller_bombs = {}

local SPRITE = asset.sprite("prop_bomb")
local EXPLOSION = new.effect { sprite = asset.sprite("explosion"), anim = 0, palette = 0, steps = 27 }
local SOUND, BROKEN = asset.sound("prop_bomb"), asset.sound("damage")
local HP = 40
-- Its speed, 1/16 pixels a tick (0x080F0A70, his at his highest level).
local SPEED = 0x20 * 0x1000
-- What it goes at as it hits it or is hit by it (its hit flags 0x3F800000).
local HITS: HitNames = {
    own_object = true,
    enemy_object = true,
    own_body = true,
    enemy_body = true,
    own_other_body = true,
    enemy_other_body = true,
    neutral = true,
}
-- Its way: it hovers; along its column to the field's edge; ahead to the other navi's column; along that, off the field.
local HOVER, ALONG, AHEAD, ACROSS = 0x0, 0x4, 0x8, 0xC

type BombState = { up: boolean }

local function finish(me: Object)
    me.collision:set_region(nil)
    me:enter_destroy()
end

local function moved(me: Object)
    me:set_panel_from_coordinates()
    me:update_collision_panels()
end

local function hover(me: Object)
    if me.phase_init == 0 then
        battle.play_sound(SOUND)
        me.timer = 5
        me.phase_init = 4
    end
    local left = me.timer - 1
    me.timer = int.u16(left)
    if left < 0 then
        me.anim = 0
        me:set_action(ALONG)
    end
end

-- 0x080DA0FA.
local function along(me: Object)
    local at_center = me.phase_init == 0
    me.phase_init = 4
    while true do
        if at_center then
            local y = me.panel_y + if me.vel.y >= 0 then 1 else -1
            if not field.valid(me.panel_x, y) then
                me:set_coordinates_from_panel()
                me:update_collision_panels()
                me.vel = Vec3.new(me.vel.x, -me.vel.y, me.vel.z)
                me:set_action(AHEAD)
                return
            end
            me.future_panel_x, me.future_panel_y = me.panel_x, y
        end
        local _, ty = field.center(me.future_panel_x, me.future_panel_y)
        local p = me.pos
        local y = int.i32(p.y + me.vel.y)
        me.pos = Vec3.new(p.x, y, p.z)
        if not field.passed(y, p.y, ty) then
            break
        end
        at_center = true
    end
    moved(me)
end

-- 0x080DA162.
local function ahead(me: Object)
    local at_center = me.phase_init == 0
    me.phase_init = 4
    while true do
        if at_center then
            me.future_panel_x, me.future_panel_y = me.panel_x + me.facing, me.panel_y
        end
        local tx = field.center(me.future_panel_x, me.future_panel_y)
        local p = me.pos
        local x = int.i32(p.x + me.vel.x)
        me.pos = Vec3.new(x, p.y, p.z)
        if not field.passed(x, p.x, tx, me.alliance) then
            break
        end
        local navi = battle.player(1 - me.alliance)
        if navi and (navi.panel_x - me.panel_x) * me.facing <= 0 then
            me:set_action(ACROSS)
            return
        end
        at_center = true
    end
    moved(me)
end

-- 0x080DA1C6.
local function across(me: Object)
    local p = me.pos
    me.pos = Vec3.new(p.x, int.i32(p.y + me.vel.y), p.z)
    moved(me)
    if not field.valid(me.panel_x, me.panel_y) then
        battle.effect(me.pos, rock.effects.puff)
        finish(me)
    end
end

-- 0x080DA040.
local function tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() then
        battle.effect(me.pos, rock.effects.puff)
        finish(me)
        return
    elseif c:hit_any(HITS) then
        finish(me)
        return
    elseif me:take_damage(TakeDamageMode.damage_sound) == DamageTaken.broken then
        battle.effect(me.pos, EXPLOSION)
        battle.play_sound(BROKEN)
        finish(me)
        return
    end
    if not battle.dimmed() then
        local action = me.action
        if action == HOVER then
            hover(me)
        elseif action == ALONG then
            along(me)
        elseif action == AHEAD then
            ahead(me)
        else
            across(me)
        end
    end
    c:present()
end

-- 0x080D9FC8.
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.ground
    me.visible = true
    me.anim, me.anim_loaded = 1, 0xFF
    me.hp, me.max_hp = HP, HP
    me:set_coordinates_from_panel()
    me.vel = Vec3.new(me.facing * SPEED, if (me.state :: BombState).up then -SPEED else SPEED, me.vel.z)
    sprite:face(me)
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.own_object, collision.hit_by_other_side, { flinch = true, flash = true })
    me.collision:set_hit_effect(sparks.impact)
    me.collision:present()
    me:enter_update()
    tick(me)
end

propeller_bombs.bomb = new.kind {
    id = "windman/propeller_bombs/bomb",
    pool = Pool.attack,
    state = { up = schema.bool },
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            init(me)
        elseif l == Lifecycle.update then
            tick(me)
        else
            me:destroy()
        end
        if not battle.dimmed() then
            me:update_sprite()
        end
    end,
}

-- 0x080DA1F6.
local function throw(me: Object, up: boolean)
    local x, y = me.panel_x + me.facing, me.panel_y
    local o = battle.spawn(propeller_bombs.bomb, Vec3.new(y, me.attack_element.byte, if up then 0x14_0000 else 0x10_0000))
    if o then
        (o.state :: BombState).up = up
        o.panel_x, o.panel_y = x, y
        o.element = me.attack_element
        o.alliance = me.alliance
        o.damage_word = me.attack_word
        o.run_while_dimmed = true
        o.related1 = me
    end
end

local START, FIRST, SECOND, STAND = 0x0, 0x4, 0x8, 0xC
local ANIM = 7

type State = { timer: number }

propeller_bombs.action = new.action {
    id = "windman/propeller_bombs/action",
    state = { timer = schema.i16 },
    update = function(me: Object, s: State)
        local step = me.step
        if me.step_init == 0 then
            me.step_init = 4
            if step == START then
                gale.start(me, bit32.band(battle.rng_positive(), 1) ~= 0)
                s.timer = 20
            elseif step == STAND then
                s.timer = 40
            else
                if step == FIRST then
                    me:open_counter_window(20)
                end
                s.timer = 30
            end
        end
        if (step == FIRST or step == SECOND) and s.timer == 7 then
            me:set_animation(ANIM)
        end
        s.timer -= 1
        if s.timer > 0 or (s.timer == 0 and step ~= START) then
            return
        end
        if step == STAND then
            me:set_animation(0)
            me:exit_attack(true)
            return
        elseif step ~= START then
            throw(me, step == FIRST)
        end
        me.step, me.step_init = step + 4, 0
    end,
}

propeller_bombs.weapon = new.weapon {
    id = "windman/propeller_bombs",
    charge_ticks = other_navi.charge_ticks(80),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 40, per_attack = 20, counter = 30, element = Element.null })
        return propeller_bombs.action
    end,
}

return propeller_bombs

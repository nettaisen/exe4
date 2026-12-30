--!strict
-- WindMan's first charged move (`windman/tornados`, docs/design/exe4-navis.md §4.3): his tornados (action 0x42,
-- 0x080F0DC4; the tornado, attack object #0x67, 0x080DA430), at a damage and charge time of nettai's own. His wind
-- blows, pulling, and 50 ticks on he sets three tornados off (animation 16), 45 ticks apart.

local collision = require("../../rules/collision")
local gale = require("./gale")
local other_navi = require("../other_navi")

local tornados = {}

local SPRITE = asset.sprite("windman_tornado")
local SOUND = asset.sound("tornado")
local SPEED = 0x3_0000
-- Its way: to the next row; ahead while the panels are its side's; along the column to the field's edge; back until it
-- leaves the screen, 130 pixels from the middle.
local TO_ROW, AHEAD, ALONG, BACK = 0x0, 0x4, 0x8, 0xC
local EDGE = 130

local function finish(me: Object)
    me.collision:set_region(nil)
    me:enter_destroy()
end

local function sign(v: number): number
    return if v >= 0 then 1 else -1
end

local function moved(me: Object)
    me:set_panel_from_coordinates()
    me:update_collision_panels()
end

-- Down or up a tick: true as it reaches the center of the row it goes to.
local function step_y(me: Object): boolean
    local _, ty = field.center(me.future_panel_x, me.future_panel_y)
    local p = me.pos
    local y = int.i32(p.y + me.vel.y)
    me.pos = Vec3.new(p.x, y, p.z)
    return field.passed(y, p.y, ty)
end

local function off_screen(me: Object): boolean
    local x = me.pos.x // 0x1_0000
    return x < -EDGE or x > EDGE
end

-- The row after its own on its way, if there is one.
local function next_row(me: Object): boolean
    local y = me.panel_y + sign(me.vel.y)
    if not field.valid(me.panel_x, y) then
        return false
    end
    me.future_panel_x, me.future_panel_y = me.panel_x, y
    return true
end

-- 0x080DA524.
local function to_row(me: Object)
    local there = false
    if me.phase_init == 0 then
        me.phase_init = 4
        there = not next_row(me)
    end
    if there or step_y(me) then
        me.vel = Vec3.new(me.vel.x, -me.vel.y, me.vel.z)
        me:set_action(AHEAD)
        return
    end
    moved(me)
end

-- 0x080DA584: at each panel's center, on to the next ahead while this one is its own side's.
local function ahead(me: Object)
    local at_center = me.phase_init == 0
    me.phase_init = 4
    while true do
        if at_center then
            local panel = field.panel(me.panel_x, me.panel_y)
            if not panel or panel.alliance ~= me.alliance then
                me:set_coordinates_from_panel()
                me.vel = Vec3.new(-me.vel.x, me.vel.y, me.vel.z)
                me:set_action(ALONG)
                return
            end
            me.future_panel_x, me.future_panel_y = me.panel_x + sign(me.vel.x), me.panel_y
        end
        local tx = field.center(me.future_panel_x, me.future_panel_y)
        local p = me.pos
        local x = int.i32(p.x + me.vel.x)
        me.pos = Vec3.new(x, p.y, p.z)
        if not field.passed(x, p.x, tx, me.alliance) then
            break
        end
        at_center = true
    end
    if off_screen(me) then
        finish(me)
    else
        moved(me)
    end
end

-- 0x080DA606.
local function along(me: Object)
    local at_center = me.phase_init == 0
    me.phase_init = 4
    repeat
        if at_center and not next_row(me) then
            me:set_coordinates_from_panel()
            me:set_action(BACK)
            return
        end
        at_center = step_y(me)
    until not at_center
    moved(me)
end

-- 0x080DA664.
local function back(me: Object)
    local p = me.pos
    me.pos = Vec3.new(int.i32(p.x + me.vel.x), p.y, p.z)
    if off_screen(me) then
        finish(me)
    else
        moved(me)
    end
end

-- 0x080DA4D2: gone with its first hit, and as the battle ends.
local function tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() or c.hit then
        c:set_region(nil)
        me.lifecycle = Lifecycle.destroy
        return
    end
    local action = me.action
    if action == TO_ROW then
        to_row(me)
    elseif action == AHEAD then
        ahead(me)
    elseif action == ALONG then
        along(me)
    else
        back(me)
    end
    field.highlight(me.panel_x, me.panel_y)
    c:present()
end

-- 0x080DA454.
local function init(me: Object)
    if battle.over() then
        me:free()
        return
    end
    me.visible = true
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.with_sprite
    me.anim = 0
    sprite:set_animation(0)
    sprite:step()
    sprite:face(me)
    me:set_coordinates_from_panel()
    me.pos = Vec3.new(me.pos.x, me.pos.y, 0)
    me.timer = 0
    me.vel = Vec3.new(me.facing * SPEED, SPEED, me.vel.z)
    battle.play_sound(SOUND)
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.pushing, collision.hits_navis, { flinch = true, flash = true })
    me.collision:present()
    me:enter_update()
    tick(me)
end

tornados.tornado = new.kind {
    id = "windman/tornados/tornado",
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

-- 0x080DA690.
local function send(me: Object)
    local x, y = me.panel_x + me.facing, me.panel_y
    local o = battle.spawn(tornados.tornado, Vec3.new(y, me.attack_element.byte, 0))
    if o then
        o.element = me.attack_element
        o.panel_x, o.panel_y = x, y
        o.damage_word = me.attack_word
        o.alliance = me.alliance
        o.related1 = me
    end
end

local START, WAIT, SEND, STAND = 0x0, 0x4, 0x8, 0xC
local ANIM = 16
local TORNADOS = 3

type State = { timer: number }

tornados.action = new.action {
    id = "windman/tornados/action",
    state = { timer = schema.i16 },
    update = function(me: Object, s: State)
        local step = me.step
        if step == START then
            gale.start(me, true)
            s.timer = 50
            me.attack_count = TORNADOS
            me.step = WAIT
            return
        end
        if step == SEND then
            if me.step_init == 0 then
                me.step_init = 4
                me:set_animation(ANIM)
                me:open_counter_window(20)
                s.timer = 15
            end
            if s.timer == 10 then
                send(me)
            end
        elseif step == STAND and me.step_init == 0 then
            me.step_init = 4
            s.timer = 50
        end
        s.timer -= 1
        if s.timer >= 0 then
            return
        end
        if step == WAIT then
            me.step, me.step_init = SEND, 0
        elseif step == SEND then
            me.attack_count -= 1
            if me.attack_count > 0 then
                s.timer = 30
                me.step, me.step_init = WAIT, 0
            else
                me.step, me.step_init = STAND, 0
            end
        else
            me:set_animation(0)
            me:exit_attack(true)
        end
    end,
}

tornados.weapon = new.weapon {
    id = "windman/tornados",
    charge_ticks = other_navi.charge_ticks(70),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 20, per_attack = 10, counter = 30, element = Element.null })
        return tornados.action
    end,
}

return tornados

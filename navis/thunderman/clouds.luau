--!strict
-- ThunderMan's clouds, which circle the field all through the fight (his init's, 0x0800DBAC): an unseen controller
-- (actor #0x33, 0x080C3AF0) that leads one cloud (attack #0x6A, 0x080DAA90) around a loop of twelve panels, the outer
-- panels of a block five wide on the other side's end (0x080C3D58); from where it is, with the other side's navi in its
-- row or column and no bolt of its own out, the cloud sends one along it (attack #0x6F, 0x080DB284), which paralyzes.
-- Their speeds and waits go by a tier of his level's (NaviStats +0x25, `navi_variant`), their damage by the level.

local collision = require("../../rules/collision")
local regions = require("@exelib/regions")
local sparks = require("../../lib/sparks")
local status = require("../../rules/status")

local clouds = {}

local HIT_MOD: HitModifier = { flinch = true, flash = true }

-- The tier by the level, 0 to 10 (0x0800DBD8), and what goes by it: the cloud's speed along each axis (0x080C3D74),
-- the bolt's (0x080DAC0C) and how long it gathers (0x080DAC20). (Those two have a fourth row no level reaches.)
local TIER = { 0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2 }
local SPEED = { 0x1_0000, 0x1_5000, 0x1_A000 }
local BOLT_SPEED = { 0x3_0000, 0x3_8000, 0x3_8000 }
local BOLT_WAIT = { 40, 30, 25 }
-- His clouds' damage a level, and its hit parameter (0x0800DBC0).
local DAMAGE, HIT_PARAMETER = 8, 0x14

-- The loop (0x080C3D58), as side 1 has it (side 0's columns are 7 less these); a corner puts the cloud on its center
-- (the original's row's bit 7).
type Stop = { x: number, y: number, corner: boolean }
local function stop(x: number, y: number, corner: boolean?): Stop
    return { x = x, y = y, corner = corner == true }
end
local LOOP: { Stop } = {
    stop(1, 1, true), stop(2, 1), stop(3, 1), stop(4, 1), stop(5, 1, true), stop(5, 2),
    stop(5, 3, true), stop(4, 3), stop(3, 3), stop(2, 3), stop(1, 3, true), stop(1, 2),
}
-- Where it starts (from 0).
local START = 4

-- The bolt (0x080DB284).
type BoltState = {
    -- Ticks left gathering (its +5).
    wait: number,
}
local BOLT_SPRITE = asset.sprite("thunder_ball")
local GATHER, STRIKE = asset.sound("thunderman_cloud"), asset.sound("spark")
local GATHERING, FLYING = 0x0, 0x4
-- What ends it (0x3F800000): anything it touches.
local TOUCHED: HitNames = {
    own_object = true,
    enemy_object = true,
    own_body = true,
    enemy_body = true,
    own_other_body = true,
    enemy_other_body = true,
    neutral = true,
}

type CloudState = {
    -- Its bolt is out (+4), its tier (+5), ticks until it may send another (+6) and since it last hit (+7), and the
    -- panel it hit from (+0x14; none yet: 0).
    bolt_out: boolean,
    tier: number,
    cooldown: number,
    since_hit: number,
    hit_x: number,
    hit_y: number,
}
local CLOUD_SPRITE = asset.sprite("thunderman_cloud")
-- Between its bolts, and between its hits on one panel.
local COOLDOWN, HIT_EVERY = 30, 60

-- 0x080DB2A8: on its panel, 4 pixels up the field; elec, at navis, no flinch of its own, paralyzing for 90 ticks.
local function bolt_init(me: Object)
    local sprite = me.sprite
    sprite:load(BOLT_SPRITE)
    sprite.shadow = Shadow.with_sprite
    me.anim, me.anim_loaded = 0, 0
    sprite:set_animation(0)
    sprite:step()
    sprite:face(me)
    me:set_coordinates_from_panel()
    local p = me.pos
    me.pos = Vec3.new(p.x, p.y - 0x4_0000, 0)
    if not me:create_collision() then
        me:free()
        return
    end
    me.element = Element.elec
    me:setup_collision(collision.attack, collision.hits_navis, {})
    local c = me.collision
    c:set_hit_effect(sparks.elec)
    c:present()
    c.status_base = status.paralyze_90
    me.visible = true
    me:enter_update()
end

-- 0x080DB32E: gone at the battle's end, at a touch or off the field, its cloud free to send the next; else it gathers
-- (0x080DB394), then flies (0x080DB3BC).
local function bolt_tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() or c:hit_any(TOUCHED) or not (battle.dimmed() or field.valid(me.panel_x, me.panel_y)) then
        c:set_region(nil)
        local cloud = me.related1
        if cloud and cloud.active then
            (cloud.state :: CloudState).bolt_out = false
        end
        me:enter_destroy()
    elseif not battle.dimmed() then
        local s = me.state :: BoltState
        if me.action == GATHERING then
            if me.phase == 0 then
                battle.play_sound(GATHER)
                me.phase = 1
            end
            s.wait = int.u8(s.wait - 1)
            if s.wait == 0 then
                battle.play_sound(STRIKE)
                me.action = FLYING
            end
        else
            me.pos += me.vel
        end
        me:set_panel_from_coordinates()
        me:set_collision_panel()
    end
    c:present()
end

local bolt_kind = new.kind {
    id = "thunderman/bolt",
    pool = Pool.attack,
    state = { wait = schema.u8 },
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            bolt_init(me)
            if not me.active then
                return
            end
        elseif l == Lifecycle.update then
            bolt_tick(me)
        else
            me:destroy()
            return
        end
        me:update_sprite()
    end,
}
clouds.bolt_kind = bolt_kind

-- 0x080DABB4 (skipped under event flag 0x1187 and in the operated mode, 0x080DAB54): with no bolt out and none just
-- sent, the other side's navi in its column or its row (its own panel in its place where there is none): a bolt on its
-- panel along it, toward the navi.
local function strike(me: Object)
    local s = me.state :: CloudState
    if s.cooldown ~= 0 or s.bolt_out then
        return
    end
    local enemy = battle.player(battle.other_side(me.alliance)) or me
    local x, y = enemy.panel_x, enemy.panel_y
    local speed = BOLT_SPEED[s.tier + 1]
    local vel
    if x == me.panel_x then
        vel = Vec3.new(0, if y >= me.panel_y then speed else -speed, 0)
    elseif y == me.panel_y then
        -- (On its own panel the original's goes to the right: the test above took that case.)
        vel = Vec3.new(if x >= me.panel_x then speed else -speed, 0, 0)
    else
        return
    end
    -- 0x080DB3D0.
    local o = battle.spawn(bolt_kind, Vec3.new(me.panel_x, me.panel_y, 0))
    if o then
        o.panel_x, o.panel_y = me.panel_x, me.panel_y
        o.vel = vel
        o.damage_word = me.damage_word
        o.alliance = me.alliance
        o.related1 = me;
        (o.state :: BoltState).wait = BOLT_WAIT[s.tier + 1]
    end
    s.cooldown = COOLDOWN
    s.bolt_out = true
end

-- 0x080DAAB4: on the ground where its controller put it, at navis, with no spark.
local function cloud_init(me: Object)
    local sprite = me.sprite
    sprite:load(CLOUD_SPRITE)
    sprite.shadow = Shadow.ground
    me.anim, me.anim_loaded = 0, 0
    sprite:set_animation(0)
    sprite:step()
    sprite:face(me)
    local p = me.pos
    me.pos = Vec3.new(p.x, p.y, 0)
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.attack, collision.hits_navis, HIT_MOD)
    local c = me.collision
    c:set_hit_effect(nil)
    c:present()
    me.visible = true
    me:enter_update()
end

-- 0x080DAB24: nothing before the fight; gone at the battle's end; its bolt (0x080DABB4); its animation 1 while it may
-- send none; its panel under it. It hits as it comes onto a panel and every 60 ticks on it.
local function cloud_tick(me: Object)
    if not battle.fighting() then
        return
    end
    me.run_while_paused = false
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() then
        c:set_region(nil)
        c:free()
        me:free()
        return
    end
    local s = me.state :: CloudState
    local function hit()
        s.since_hit = 0
        c:set_region(regions.single)
    end
    if not battle.dimmed() then
        strike(me)
        if s.cooldown ~= 0 then
            s.cooldown -= 1
            me.anim = 1
        else
            me.anim = 0
        end
        me:set_panel_from_coordinates()
        me:set_collision_panel()
        c:set_region(nil)
        if me.panel_x ~= s.hit_x or me.panel_y ~= s.hit_y then
            s.hit_x, s.hit_y = me.panel_x, me.panel_y
            hit()
        end
    end
    if s.since_hit + 1 >= HIT_EVERY then
        hit()
    end
    s.since_hit += 1
    c:present()
end

local cloud_kind = new.kind {
    id = "thunderman/cloud",
    pool = Pool.attack,
    state = {
        bolt_out = schema.bool,
        tier = schema.u8,
        cooldown = schema.u8,
        since_hit = schema.u8,
        hit_x = schema.u8,
        hit_y = schema.u8,
    },
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            cloud_init(me)
        elseif l == Lifecycle.update then
            cloud_tick(me)
        else
            me:destroy()
            return
        end
        if me.active then
            -- (0x080144FE: paused too.)
            me:update_sprite_even_paused()
        end
    end,
}
clouds.cloud_kind = cloud_kind

-- The controller (0x080C3AF0).
type State = {
    cloud: Object?,
    tier: number,
    -- The stop it goes to next, the one it is at and the one before (+0x74 to +0x76), from 0.
    next: number,
    at: number,
    before: number,
    -- The center it heads for (the cloud's +0x20 and +0x48).
    to_x: number,
    to_y: number,
}
local ONWARD, WAITING, BACK = 0x0, 0x4, 0x8
-- What stands in its way (0x03800000).
local BODIES: PanelFlags = { own_other_body = true, enemy_other_body = true, neutral = true }

-- 0x080C3D38: a stop's panel.
local function panel_of(me: Object, i: number): (number, number)
    local at = LOOP[i + 1]
    return if me.alliance == 0 then 7 - at.x else at.x, at.y
end

local function blocked(me: Object, i: number): boolean
    local x, y = panel_of(me, i)
    return field.any(x, y, BODIES)
end

-- 0x080C3C88: the cloud toward a stop, at its speed along each axis it is off by.
local function head_to(me: Object, i: number)
    local s = me.state :: State
    local cloud = s.cloud :: Object
    local speed = SPEED[s.tier + 1]
    s.to_x, s.to_y = field.center(panel_of(me, i))
    local function toward(from: number, to: number): number
        return if from == to then 0 elseif from < to then speed else -speed
    end
    cloud.vel = Vec3.new(toward(cloud.pos.x, s.to_x), toward(cloud.pos.y, s.to_y), 0)
end

-- 0x080C3C50: within a step of where it heads, along both axes.
local function arrived(me: Object): boolean
    local s = me.state :: State
    local speed, p = SPEED[s.tier + 1], (s.cloud :: Object).pos
    return math.abs(s.to_x - p.x) <= speed and math.abs(s.to_y - p.y) <= speed
end

-- 0x080C3CF8.
local function put_there(me: Object)
    local s = me.state :: State
    (s.cloud :: Object).pos = Vec3.new(s.to_x, s.to_y, (s.cloud :: Object).pos.z)
end

-- 0x080C3C3C.
local function step(me: Object)
    local cloud = (me.state :: State).cloud :: Object
    cloud.pos += cloud.vel
end

-- 0x080C3D04.
local function set_at(me: Object, i: number)
    local s = me.state :: State
    s.at = i
    s.next = (i + 1) % #LOOP
    s.before = (i - 1) % #LOOP
end

-- 0x080C3B14: the cloud at its start, on its way to the next stop.
local function init(me: Object)
    local s = me.state :: State
    set_at(me, START)
    local x, y = panel_of(me, START)
    -- 0x080DAC24.
    local cx, cy = field.center(x, y)
    local cloud = battle.spawn(cloud_kind, Vec3.new(cx, cy, 0))
    if not cloud then
        -- (The original's reads on through a null pointer.)
        me:free()
        return
    end
    cloud.damage_word = me.damage_word
    cloud.alliance = me.alliance
    cloud.panel_x, cloud.panel_y = x, y
    cloud.run_while_paused = true
    cloud.run_while_dimmed = true;
    (cloud.state :: CloudState).tier = s.tier
    s.cloud = cloud
    head_to(me, s.next)
    me.action = ONWARD
    me:enter_update()
end

-- 0x080C3B40: in the fight and not dimmed, onward (0x080C3BAC); a body on the next stop turns it back to the one it
-- was at (0x080C3C0A), where it waits for the way to clear (0x080C3BE0), a body there too sending it a stop back.
local function tick(me: Object)
    if not battle.fighting() then
        return
    end
    if battle.over() then
        me:free()
        return
    end
    me.run_while_paused = false
    if battle.dimmed() then
        return
    end
    local s = me.state :: State
    local ahead = blocked(me, s.next)
    local both = ahead and blocked(me, s.at)
    if me.action == ONWARD then
        if ahead then
            head_to(me, s.at)
            me.action = BACK
        elseif arrived(me) then
            if LOOP[s.next + 1].corner then
                put_there(me)
            end
            set_at(me, s.next)
            head_to(me, s.next)
        else
            step(me)
        end
    elseif me.action == WAITING then
        if both then
            set_at(me, s.before)
            head_to(me, s.at)
            me.action = BACK
        elseif not ahead then
            head_to(me, s.next)
            me.action = ONWARD
        end
    elseif not arrived(me) then
        step(me)
    else
        put_there(me)
        if ahead and not both then
            me.action = WAITING
        else
            head_to(me, s.next)
            me.action = ONWARD
        end
    end
end

local kind = new.kind {
    id = "thunderman/clouds",
    pool = Pool.actor,
    state = {
        cloud = schema.object,
        tier = schema.u8,
        next = schema.u8,
        at = schema.u8,
        before = schema.u8,
        to_x = schema.i32,
        to_y = schema.i32,
    },
    update = function(me: Object)
        local l = me.lifecycle
        if l == Lifecycle.init then
            init(me)
        elseif l == Lifecycle.update then
            tick(me)
        else
            me:destroy()
        end
    end,
}
clouds.kind = kind

-- 0x0800DBAC and 0x080C3D84: his clouds, at his level.
function clouds.spawn(navi: Object)
    local level = battle.navi(navi.alliance).navi_variant
    local o = battle.spawn(kind, Vec3.zero)
    if o then
        o.alliance = navi.alliance
        o.damage_word = damage_word.of { amount = DAMAGE * level, counter = HIT_PARAMETER }
        o.related1 = navi
        o.run_while_paused = true
        o.run_while_dimmed = true;
        (o.state :: State).tier = TIER[level + 1]
    end
end

return clouds

--!strict
-- ThunderMan's clouds, which circle the field all through the fight (his init's, 0x0800DBAC): an unseen controller
-- (actor #0x33, 0x080C3AF0) that leads one cloud (attack #0x6A, 0x080DAA90) around a loop of twelve panels, the outer
-- panels of a block five wide on the other side's end (0x080C3D58). Its speed goes by a tier of his level's (NaviStats
-- +0x25, `navi_variant`).
--
-- The cloud is as strong as EXE4.5's in its fights under the player's buttons (its event flag 0x1E30 off, 0x080083FC;
-- its cloud 0x080A1734): it paralyzes for 90 ticks what it touches, with no damage, no flinch and no counter strength.
-- EXE4's story cloud instead hits for 8 a level, and with the other side's navi in its row or column sends a bolt along
-- it (attack #0x6F, 0x080DB284), which EXE4.5's never does (0x080A17EC).

local collision = require("../../rules/collision")
local regions = require("@exelib/regions")
local status = require("../../rules/status")

local clouds = {}

-- The tier by the level, 0 to 10 (0x0800DBD8), and the cloud's speed along each axis by it (0x080C3D74; its fourth row
-- no level reaches).
local TIER = { 0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2 }
local SPEED = { 0x1_0000, 0x1_5000, 0x1_A000 }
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

type CloudState = {
    -- Ticks since it was last armed (+7), and the panel it was armed on (+0x14; none yet: 0).
    since_armed: number,
    armed_x: number,
    armed_y: number,
}

local CLOUD_SPRITE = asset.sprite("thunderman_cloud")
-- On one panel it is armed again every 100 ticks (EXE4.5's 0x080A183E; EXE4's 60).
local ARM_EVERY = 100

-- 0x080DAAB4: on the ground where its controller put it, at navis, with no spark; its touch paralyzes (EXE4.5's
-- 0x080A177C).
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
    me:setup_collision(collision.attack, collision.hits_navis, {})
    local c = me.collision
    c:set_hit_effect(nil)
    c.status_base = status.paralyze_90
    c:present()
    me.visible = true
    me:enter_update()
end

-- 0x080DAB24, as EXE4.5 has it (0x080A17A8): nothing before the fight; gone at the battle's end; its panel under it. It
-- is armed as it comes onto a panel and every 100 ticks on it, until it touches something.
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
    local function arm()
        s.since_armed = 0
        c:set_region(regions.single)
    end
    if c.hit then
        c:set_region(nil)
    end
    if not battle.dimmed() then
        me:set_panel_from_coordinates()
        me:set_collision_panel()
        if me.panel_x ~= s.armed_x or me.panel_y ~= s.armed_y then
            s.armed_x, s.armed_y = me.panel_x, me.panel_y
            arm()
        end
    end
    if s.since_armed + 1 >= ARM_EVERY then
        arm()
    end
    s.since_armed += 1
    c:present()
end

local cloud_kind = new.kind {
    id = "thunderman/cloud",
    pool = Pool.attack,
    state = { since_armed = schema.u8, armed_x = schema.u8, armed_y = schema.u8 },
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
    cloud.alliance = me.alliance
    cloud.panel_x, cloud.panel_y = x, y
    cloud.run_while_paused = true
    cloud.run_while_dimmed = true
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
        o.related1 = navi
        o.run_while_paused = true
        o.run_while_dimmed = true;
        (o.state :: State).tier = TIER[level + 1]
    end
end

return clouds

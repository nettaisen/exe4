--!strict
-- EXE4's wind (effect object #0x41, 0x080E6820; EXE6's `sub_80E5244` by its place, the navis' AI wind, which no EXE6
-- stage places): what its wind stages (the actor lists' entry type 6, 0x080068DE: records 88 to 95) put off the field
-- for each side. Unseen, with a sound as it starts, it blows a gust (objects/gust) from the other side's first panel of
-- a row toward that side, the rows by turns (2, 1, 3, ...), 13 ticks after the last, while its side has no wind of the
-- battle's registry (a chip's: a stage's waits).
--
-- It tracks its gusts in two slots (+0x60, +0x61) and would wait with both full; but the gust spawner's word store
-- (objects/gust) only ever fills the first, so while its first gust is out each gust goes into the second slot, which
-- reads 0, and ends at once unseen.
--
-- Its third parameter is 1 from a stage (0x080E6932), whose wind waits on its side's registered one and leaves the
-- registry alone; a navi's (0x080E68F8: WindSoul's status reset's) has 0, registers itself as its side's wind, and its
-- end clears that.

local gust = require("./gust")
local panels = require("@exelib/panels")
local registry = require("@exelib/wind/registry")
local winds = require("../rules/wind")

local wind = {}

export type State = {
    -- Its gusts' slots (the original's +0x60 and +0x61).
    gusts: { number },
    -- The row the next gust is for, counting down from 3 by turns (+0x6C).
    row: number,
    -- How its gusts blow (its first parameter: bit 0 pulls, bit 7 unseen).
    pulls: boolean,
    unseen: boolean,
    -- A stage's (its third parameter): it waits while its side has a registered wind.
    waits: boolean,
    -- The ticks it has left (0: no end of its own).
    left: number,
}

local function state(me: Object): State
    return me.state :: State
end

-- Its start (0x080E6846: 0x121).
local START = asset.sound("wind")
-- The ticks it waits after a gust (Timer2).
local WAIT = 12
-- The panel a gust starts on (0x080E69AC, by side): the other side's.
local PANELS: PanelCondition = { enemy_area = true }

local NEUTRAL: PanelFlags = { neutral = true }

-- 0x080E6950: the panel of row `y` a gust starts on, 0 for none: the other side's first panel from the far edge
-- (`object_getClosestPanelMatchingRowFiltered` for the other side), none where a neutral object stands; a wind with a
-- first parameter (one that pulls or is unseen) walks on along its side's forward to the last panel before a neutral
-- object or the field's edge.
local function start_panel(me: Object, s: State, y: number): number
    local side = me.alliance
    if side > 1 then
        error(string.format("wind side %d reads past its panel table (0x080E69AC)", side))
    end
    local x = panels.closest_in_row(battle.other_side(side), y, PANELS, side)
    -- (A panel with a neutral object: an obstacle's body.)
    if field.any(x, y, NEUTRAL) then
        return 0
    end
    if not (s.pulls or s.unseen) then
        return x
    end
    local dir = panels.side_direction(side)
    repeat
        x += dir
    until x < 1 or x > 6 or field.any(x, y, NEUTRAL)
    return x - dir
end

-- 0x080E687C: a gust when its side's registered wind (a stage's) and its slots let it, for the next row by turns,
-- tracked in its first free slot; then the wait.
local function blow(me: Object)
    local s = state(me)
    if s.waits and winds.of(me.alliance).object ~= nil then
        return
    end
    if s.gusts[1] ~= 0 and s.gusts[2] ~= 0 then
        return
    end
    local slot = if s.gusts[1] == 0 then 0 else 1
    s.row -= 1
    if s.row == 0 then
        s.row = 3
    end
    local x = start_panel(me, s, s.row)
    if x == 0 then
        return
    end
    gust.spawn(x, s.row, me.alliance, { pulls = s.pulls, unseen = s.unseen }, 0, me, slot)
    me.timer2 = WAIT
    me.phase = 4
end

-- 0x080E68D0: the wait.
local function wait(me: Object)
    me.timer2 -= 1
    if me.timer2 == 0 then
        me.phase = 0
    end
end

-- 0x080E6858: by its phase.
local function tick(me: Object)
    local s = state(me)
    if s.left > 0 then
        s.left -= 1
        local navi = me.related1
        if s.left == 0 or navi == nil or navi.hp == 0 then
            me:enter_destroy()
            return
        end
    end
    local p = me.phase
    if p == 0 then
        blow(me)
    elseif p == 4 then
        wait(me)
    else
        error(string.format("wind phase %#x reads past its table (0x080E6874)", p))
    end
end

wind.kind = new.kind {
    id = "wind",
    pool = Pool.effect,
    state = { gusts = schema.array(schema.u8, 2), row = schema.u8, pulls = schema.bool, unseen = schema.bool, waits = schema.bool, left = schema.u16 },
    -- 0x080E6820.
    update = function(me: Object)
        local l = me.lifecycle
        local s = state(me)
        if l == Lifecycle.init then
            -- 0x080E6840: the row count, the sound, and its first update at once.
            s.row = 3
            battle.play_sound(START)
            me.lifecycle = Lifecycle.update
            tick(me)
        elseif l == Lifecycle.update then
            tick(me)
        else
            -- 0x080E68E0: one that registered itself is no side's wind; its slots empty.
            if not s.waits then
                registry.clear(winds.of, me)
            end
            s.gusts[1], s.gusts[2] = 0, 0
            me:free()
        end
    end,
    -- 0x080068DE, 0x080E6932: a wind stage's wind (an actor list's entry type 6) of the entry's side (it has no
    -- panel); its first parameter the entry's first byte, 0 in every record (it pushes, seen); not running while
    -- dimmed. (Its position is the spawner's registers.)
    place = function(spec: PlaceSpec): Object?
        local o = battle.spawn(wind.kind, Vec3.zero)
        if not o then
            return nil
        end
        local s = state(o)
        s.waits = true
        o.alliance = spec.side
        o.run_while_dimmed = false
        return o
    end,
}

-- 0x080E68F8: a navi's wind (WindSoul's, 0x0800E108): none while its side's wind is an obstacle's (a Fan's); else of
-- the navi's side, its first parameter 1 (it pulls, seen), not running while dimmed (its header flag 0x10 cleared),
-- registered as its side's wind, a navi's, whose last one ends. (Its position is the spawner's registers.) `spec`, where
-- given: which way it blows (WindMan's), and the ticks it lasts, while the navi does.
function wind.navi(navi: Object, spec: { pulls: boolean, ticks: number }?): Object?
    local slot = winds.of(navi.alliance)
    if slot.object ~= nil and slot.source == "obstacle" then
        return nil
    end
    local o = battle.spawn(wind.kind, Vec3.zero)
    if not o then
        return nil
    end
    o.alliance = navi.alliance
    o.run_while_dimmed = false
    local s = state(o)
    s.pulls = spec == nil or spec.pulls
    if spec then
        s.left = spec.ticks
        o.related1 = navi
    end
    registry.set(winds.of, o, navi.alliance, "navi")
    return o
end

-- `navi`'s wind blows away from him.
function wind.pushes(navi: Object): boolean
    local slot = winds.of(navi.alliance)
    return slot.object ~= nil and slot.source == "navi" and battle.player(navi.alliance) == navi and not state(slot.object).pulls
end

-- `side`'s wind, if a navi's blows, pulls from its next gust on, or pushes: true if one does.
function wind.turn(side: number, pulls: boolean): boolean
    local slot = winds.of(side)
    if slot.object == nil or slot.source ~= "navi" then
        return false
    end
    state(slot.object).pulls = pulls
    return true
end

-- `side`'s wind ends, if a navi's blows: true if one did.
function wind.stop(side: number): boolean
    local slot = winds.of(side)
    if slot.object == nil or slot.source ~= "navi" then
        return false
    end
    slot.object:enter_destroy()
    return true
end

return wind

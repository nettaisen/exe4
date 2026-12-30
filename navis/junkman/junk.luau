--!strict
-- The junk that comes down beside JunkMan all through the fight (his part of each tick, 0x0800E03E: 0x080C94AE):
-- every 120 ticks, a piece in his second column (attack #0x96, 0x080DFD54), in a row that holds none, which stands 21
-- ticks and then slides toward the other side until it is off the field. A hit breaks it loose: slower, with 10 HP,
-- until they are gone. Its strength is EXE4.5's, whose code is this one but for that (0x0800EA9C, 0x0808DD9A): 10
-- damage that can't counter, not 20 a level, and every 120 ticks, not 30. (What each row and wait is, a navi's state:
-- `NaviState`, types.d.luau.)

local collision = require("../../rules/collision")
local panels = require("@exelib/panels")
local regions = require("@exelib/regions")
local sparks = require("../../lib/sparks")

local junk = {}

type State = {
    -- The panel it last hit from (+0x14; none yet: 0), and it has sounded in its phase (+0xB).
    hit_x: number,
    hit_y: number,
}

local SPRITE = asset.sprite("junkman_junk")
local explosion_sprite = asset.sprite("explosion")
local EXPLOSION = new.effect { sprite = explosion_sprite, anim = 0, palette = 0, steps = 27 }
local BURST, BROKEN = asset.sound("hit_bomb_1"), asset.sound("damage")
local DOWN, SLIDES = asset.sound("tops"), asset.sound("wood_strike")
local HIT_MOD: HitModifier = { flinch = true, flash = true }

-- EXE4.5's: the ticks between two pieces (its 0x0808DDD4: always, as EXE4's operated mode, 0x080C94E8), and the damage
-- word (its 0x0800EABA: 0x0080000A).
local EVERY = 120
local DAMAGE = damage_word.of { amount = 10, counter = 0, cant_counter = true }
-- Whether it comes down again in the row of the third last piece, by a draw's low four bits (0x080C9578).
local SAME_ROW = {
    true, false, true, true, true, true, false, true, false, true, true, true, true, false, true, true,
}
-- Its first phase, standing; its HP as it comes, and once broken loose; its speeds then, and as it slides, one of three
-- by a draw (0x080DFF34).
local STANDS, LOOSE_HP = 20, 10
-- How many of its sprite's steps its standing animation lasts (its last frame's flag, 0x080DFED0).
local STANDING_STEPS = 8
local LOOSE_SPEED = 0xC000
local SPEEDS = { 0x2_0000, 0x3_0000, 0x3_C000 }
local STANDING, SLIDING = 0x0, 0x4
-- Its animations: standing, about to slide, broken loose.
local ABOUT, LOOSE = 1, 2

-- What ends it as it touches it (0x080DF332), and what takes its region (0x080DFF44).
local TOUCHED: HitNames = { enemy_body = true, enemy_other_body = true, neutral = true }
local TAKES_REGION: HitNames = { enemy_attack = true, enemy_object = true, enemy_body = true, enemy_other_body = true }

-- 0x080DFE96: its row free again; gone.
local function finish(me: Object)
    local navi = me.related1
    if navi and navi.active then
        (navi.state :: NaviState).junk_rows[me.timer2] = false
    end
    local c = me.collision
    c:set_region(nil)
    c:free()
    me:free()
end

-- 0x080DFEB8.
local function stand(me: Object)
    if me.phase_init == 0 then
        me.timer = STANDS
        battle.play_sound(DOWN)
        me.phase_init = 4
    end
    if me.sprite.steps >= STANDING_STEPS and me.anim ~= LOOSE then
        me.anim = ABOUT
    end
    local left = me.timer - 1
    me.timer = int.u16(left)
    if left < 0 then
        me.phase, me.phase_init = SLIDING, 0
    end
end

-- 0x080DFEF0.
local function slide(me: Object)
    if me.phase_init == 0 then
        battle.play_sound(SLIDES)
        if me.anim ~= LOOSE then
            local speed = SPEEDS[bit32.band(battle.rng(), 0xFF) % 3 + 1]
            me.vel = Vec3.new(panels.side_direction(me.alliance) * speed, 0, 0)
        end
        me.phase_init = 4
    end
    local p = me.pos
    me.pos = Vec3.new(p.x + me.vel.x, p.y, p.z)
end

-- 0x080DFDF2.
local function tick(me: Object)
    local c = me.collision
    c:remove()
    me:hit_spark()
    if battle.over() then
        return finish(me)
    end
    if me:take_damage(TakeDamageMode.damage_sound) == DamageTaken.broken then
        if me.anim == LOOSE then
            battle.effect(me.pos, EXPLOSION)
            battle.play_sound(BURST)
            battle.play_sound(BROKEN)
            return finish(me)
        end
        me.anim = LOOSE
        battle.play_sound(BROKEN)
        me.hp, me.max_hp = LOOSE_HP, LOOSE_HP
        me.status.guard = true
        me.vel = Vec3.new(panels.side_direction(me.alliance) * LOOSE_SPEED, 0, 0)
    elseif c:hit_any(TOUCHED) then
        return finish(me)
    end
    local s = me.state :: State
    if me.panel_x ~= s.hit_x or me.panel_y ~= s.hit_y then
        s.hit_x, s.hit_y = me.panel_x, me.panel_y
        c:set_region(regions.single)
    end
    if c:hit_any(TAKES_REGION) then
        c:set_region(nil)
    end
    if not battle.dimmed() then
        if me.phase == STANDING then
            stand(me)
        else
            slide(me)
        end
        me:set_panel_from_coordinates()
        me:set_collision_panel()
        if not field.valid(me.panel_x, me.panel_y) then
            return finish(me)
        end
        me:update_sprite()
    end
    c:present()
end

-- 0x080DFD74: on its panel, turned either way by a draw; an object of his side's with 1 HP; its first tick.
local function init(me: Object)
    local sprite = me.sprite
    sprite:load(SPRITE)
    sprite.shadow = Shadow.ground
    me.anim, me.anim_loaded = 0, 0
    sprite:set_animation(0)
    sprite:step()
    sprite.palette = 0
    sprite:face_side(bit32.band(battle.rng(), 1))
    me:set_coordinates_from_panel()
    local p = me.pos
    me.pos = Vec3.new(p.x, p.y, 0)
    if not me:create_collision() then
        me:free()
        return
    end
    me:setup_collision(collision.own_object, collision.hit_by_other_side_or_blockers, HIT_MOD)
    me.hp, me.max_hp = 1, 1
    local c = me.collision
    c:set_hit_effect(sparks.heavy)
    c:present()
    me.visible = true
    me:enter_update()
    tick(me)
end

junk.kind = new.kind {
    id = "junkman/junk",
    pool = Pool.attack,
    state = { hit_x = schema.u8, hit_y = schema.u8 },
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

-- 0x080DFF60: a piece in `row`, which holds it until it goes.
local function drop(navi: Object, row: number)
    local o = battle.spawn(junk.kind, Vec3.zero)
    if not o then
        return
    end
    o.panel_x, o.panel_y = if navi.alliance == 0 then 2 else 5, row
    o.alliance = navi.alliance
    o.damage_word = DAMAGE
    o.related1 = navi
    o.run_while_dimmed = true
    -- (Its row, whatever panel it slides over; its rows are his state's.)
    o.timer2 = row;
    (navi.state :: NaviState).junk_rows[row] = true
end

-- His init's part (0x080C927C): the first piece at the first tick of the fight. (A draw of his is his story decoder's.)
function junk.start(navi: Object)
    battle.rng()
    local s = navi.state :: NaviState
    s.junk_wait = 1
end

-- 0x080C94AE.
function junk.tick(navi: Object)
    if not battle.fighting() or battle.dimmed() then
        return
    end
    local s = navi.state :: NaviState
    s.junk_wait = int.u32(s.junk_wait - 1)
    if s.junk_wait ~= 0 then
        return
    end
    s.junk_wait = EVERY
    local rows, last = s.junk_rows, s.junk_last
    local row = nil
    -- The third last piece's row again, by a draw, if it is free.
    if last[3] ~= 0 and SAME_ROW[bit32.band(battle.rng(), 0xF) + 1] and not rows[last[3]] then
        row = last[3]
    else
        local free: { number } = {}
        for y = 1, 3 do
            if not rows[y] then
                table.insert(free, y)
            end
        end
        if #free == 0 then
            return
        end
        row = if #free == 1 then free[1] else free[bit32.band(battle.rng(), 0xFF) % #free + 1]
    end
    last[3], last[2], last[1] = last[2], last[1], row
    drop(navi, row)
end

return junk

--!strict
-- WoodMan's wood towers (action 0x6B, 0x080F4DA0), his first charged move: he crouches (animation 4, 7 ticks), leaps on
-- the spot, out of reach (54 ticks), and lands with a shake and a crash (animation 7), then (animation 10, a counter
-- window of 20 ticks) three or four towers (chips/woodman/tower) rise at random on the other side's panels, one of them
-- under the other navi. One set of towers and 11 ticks from it, as EXE4.5's buttons ask for (its 0x08023E9A: the story's
-- have up to three sets); its damage and charge time are EXE4.5's.

local moves = require("../moves")
local other_navi = require("../other_navi")
local panels = require("@exelib/panels")
local regions = require("@exelib/regions")
local towers = require("../../chips/woodman/tower")

local tower = {}

local SOUND_LAND = asset.sound("metal_punch")
-- Up 27 pixels a tick, a pixel less each.
local LEAP_SPEED, GRAVITY = 0x1B_0000, 0x1_0000
local LANDING_STEPS = 7
local ENEMY_AREA: PanelCondition = { enemy_area = true }

-- 0x080F4F70.
local function raise(me: Object)
    local count = bit32.band(battle.rng_positive(), 1) + 3
    -- (Shuffled from its side's order: docs/engine/side-symmetry.md.)
    local list = panels.filtered_except(me, ENEMY_AREA, me.alliance, me.alliance)
    local n = #list
    if n == 0 then
        return
    end
    panels.shuffle(list, n, n)
    local enemy = battle.player(1 - me.alliance)
    if n > 3 and enemy then
        local i = table.find(list, panels.pack(enemy.panel_x, enemy.panel_y))
        if i then
            list[1], list[i] = list[i], list[1]
        end
    end
    for i = math.min(n, count), 1, -1 do
        towers.raise(me, panels.x(list[i]), panels.y(list[i]), {
            element = me.attack_element,
            damage = me.attack_word,
            hit_mod = { flinch = true, flash = true },
            sounds = i == 1,
        })
    end
end

tower.action = moves.action("woodman/tower/action", {
    -- 0x080F4DCC.
    function(me: Object, t: number): boolean
        if t == 0 then
            if not me:can_move() then
                me:exit_attack(true)
                return false
            end
            me.anim = 4
            me.status.moving = true
        end
        return t == 6
    end,
    -- 0x080F4E4C.
    function(me: Object, t: number): boolean
        local p = me.pos
        local rise = LEAP_SPEED - t * GRAVITY
        me.pos = Vec3.new(p.x, p.y, p.z + rise)
        if rise == GRAVITY then
            me.anim = 15
        end
        if t < 53 then
            me.collision:set_region(nil)
            me.status.float_shoe = true
            return false
        end
        me:snap_to_future_panel()
        me.pos = Vec3.new(me.pos.x, me.pos.y, 0)
        me.collision:set_region(regions.single)
        -- (The original's lands without his FloatShoes, had he them.)
        me.status.float_shoe = battle.navi(me.alliance).float_shoes
        battle.shake_camera(2, 15)
        battle.play_sound(SOUND_LAND)
        me.anim = 7
        me.status.moving = false
        me.status.move_complete = true
        return true
    end,
    -- 0x080F4F08.
    function(me: Object, _t: number): boolean
        if me.sprite.steps < LANDING_STEPS then
            return false
        end
        me.anim = 10
        return true
    end,
    -- 0x080F4F22.
    function(me: Object, t: number): boolean
        if t == 0 then
            me:open_counter_window(20)
        end
        return t == 10
    end,
    -- 0x080F4F50.
    function(me: Object, t: number): boolean
        if t == 0 then
            raise(me)
        end
        return t == 10
    end,
})

tower.weapon = new.weapon {
    id = "woodman/wood_tower",
    charge_ticks = other_navi.charge_ticks(70),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 40, per_attack = 20, counter = 40, element = Element.wood })
        return tower.action
    end,
}

return tower

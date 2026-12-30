--!strict
-- EXE4's MetalMan (navi 9, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-09, 0x08017F98), his element (none: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. Two
-- gears roll on the row between the sides from his init on (0x0800DC24: 0x080C795C, objects/gear), and he wears his
-- fist (chips/metalman/fist). His buster breaks what it hits (docs/design/exe4-navis.md §4.3: MetalSoul's).

local charges = require("./placeholder_charges")
local fist = require("../chips/metalman/fist")
local gear = require("../objects/gear")
local metal_buster = require("./megaman/forms/metal_soul/buster")
local other_navi = require("./other_navi")
local metalman_sprite = asset.sprite("metalman")

local navi: NaviDef = {
    sprite = metalman_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("metalman_win"), lose = asset.banner("metalman_deleted") },
    weapons = { buster = metal_buster.weapon, charge_shot = charges.first, second_charge_shot = charges.second },
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -7, 34 },
    shield = { 16, 6 },
    barrier = { 0, 12 },
    aura = { 0, 16 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
        -- 0x080F3FE8: 20 a level, the hit parameter 30.
        local damage = damage_word.of { amount = 20 * battle.navi(navi.alliance).navi_variant, counter = 30 }
        for _, x in { 3, 4 } do
            gear.spawn(x, 2, Element.null, navi.alliance, 2, damage)
        end
        local p = navi.pos
        local held = fist.spawn(navi, Vec3.new(p.x, p.y - 0x10000, p.z), navi.alliance)
        if held then
            held.run_while_paused = true
        end
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 9,
        aura_anim = 0,
        chip_icons_at = { -5, -79 },
        status_mark = { 12, 72 },
    },
}

return { metalman = navi }

--!strict
-- EXE4's AquaMan (navi 11, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-0b, 0x08017F98), his element (aqua: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He
-- wears his spout (his init, 0x0800DC88: actor #0x5C at +0x74); an image of him doesn't. He charges his shot
-- (./shot) or his water guns (./water_gun).

local buster = require("./megaman/weapons/buster")
local other_navi = require("./other_navi")
local shot = require("@self/shot")
local water_gun = require("@self/water_gun")
local spout = require("../chips/aquaman/spout")
local aquaman_sprite = asset.sprite("aquaman")

local navi: NaviDef = {
    sprite = aquaman_sprite,
    element = Element.aqua,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 1,
    banners = { win = asset.banner("aquaman_win"), lose = asset.banner("aquaman_deleted") },
    weapons = { buster = buster.weapon, charge_shot = shot.weapon, second_charge_shot = water_gun.weapon },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.bluemoon,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -13, 12 },
    shield = { 20, 0 },
    barrier = { 0, 0 },
    aura = { 0, 0 },
    charge_glow = { 0, -10 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
        navi.related2 = spout.spawn(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 11,
        aura_anim = 12,
        chip_icons_at = { -6, -60 },
        status_mark = { 2, 60 },
    },
}

return { aquaman = navi }

--!strict
-- EXE4's NumberMan (navi 8, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-08, 0x08017F98), his element (none: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He
-- wears his face (his init, 0x0800DC18: actor #0x5C at +0x74); an image of him doesn't. He charges his die (./die)
-- or his number balls (./balls).

local buster = require("./megaman/weapons/buster")
local face = require("../chips/numberman/face")
local other_navi = require("./other_navi")
local die = require("@self/die")
local balls = require("@self/balls")
local numberman_sprite = asset.sprite("numberman")

local navi: NaviDef = {
    sprite = numberman_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 1,
    banners = { win = asset.banner("numberman_win"), lose = asset.banner("numberman_deleted") },
    weapons = { buster = buster.weapon, charge_shot = die.weapon, second_charge_shot = balls.weapon },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.bluemoon,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -10, 25 },
    shield = { 16, 0 },
    barrier = { 0, 8 },
    aura = { 0, 8 },
    charge_glow = { 0, 0 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
        navi.related2 = face.spawn(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 8,
        aura_anim = 9,
        chip_icons_at = { -5, -70 },
        status_mark = { 2, 70 },
    },
}

return { numberman = navi }

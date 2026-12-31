--!strict
-- EXE4's ThunderMan (navi 6, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-06, 0x08017F98), his element (elec: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. His
-- clouds circle the field from his init on (0x0800DBAC: ./clouds). He charges lightning (./lightning)
-- or a bolt down his row (./bolt).

local bolt = require("@self/bolt")
local buster = require("./megaman/weapons/buster")
local clouds = require("@self/clouds")
local lightning = require("@self/lightning")
local other_navi = require("./other_navi")
local thunderman_sprite = asset.sprite("thunderman")

local navi: NaviDef = {
    sprite = thunderman_sprite,
    element = Element.elec,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("thunderman_win"), lose = asset.banner("thunderman_deleted") },
    weapons = {
        buster = buster.weapon,
        charge_shot = lightning.weapon,
        second_charge_shot = bolt.weapon,
    },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.redsun,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -10, 32 },
    shield = { 16, 0 },
    barrier = { 0, 8 },
    aura = { 0, 8 },
    charge_glow = { 0, 8 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
        clouds.spawn(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 6,
        aura_anim = 2,
        chip_icons_at = { -4, -72 },
        status_mark = { 12, 68 },
    },
}

return { thunderman = navi }

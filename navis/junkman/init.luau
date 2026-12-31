--!strict
-- EXE4's JunkMan (navi 10, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-0a, 0x08017F98), his element (none: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He
-- casts no shadow (0x08011AA8). Junk comes down beside him all through the fight (his init, 0x0800DC54, and his part
-- of each tick, 0x0800E03E: ./junk). He charges his press (./press) or Poltrgst (./poltergeist).

local buster = require("./megaman/weapons/buster")
local junk = require("@self/junk")
local other_navi = require("./other_navi")
local press = require("@self/press")
local poltergeist = require("@self/poltergeist")
local junkman_sprite = asset.sprite("junkman")

local navi: NaviDef = {
    sprite = junkman_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("junkman_win"), lose = asset.banner("junkman_deleted") },
    weapons = { buster = buster.weapon, charge_shot = press.weapon, second_charge_shot = poltergeist },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.bluemoon,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -3, 16 },
    shield = { 28, 0 },
    barrier = { 3, 0 },
    aura = { 3, 8 },
    charge_glow = { 0, 0 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
        navi.sprite.shadow = Shadow.with_sprite
        junk.start(navi)
    end,
    tick = junk.tick,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 10,
        aura_anim = 7,
        chip_icons_at = { 4, -60 },
        status_mark = { 8, 62 },
    },
}

return { junkman = navi }

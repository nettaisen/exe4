--!strict
-- EXE4's ProtoMan (navi 7, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-07, 0x08017F98), his element (none: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He
-- wears nothing. He charges LongSwrd or WideSwrd (./swords) and guards on B+Left (./guard).
--
-- (What his init, 0x0800DBE4, and his part of each tick, 0x0800E02A, keep at +0x60 to +0x6C is his story slashes' own:
-- while one waits, a hit he takes is parried and cuts the wait short, 0x080C5FFC. Only those actions, 0x5C to 0x5F, set
-- +0x68 for it, 0x080F2764, and no button starts one.)

local buster = require("./megaman/weapons/buster")
local guard = require("@self/guard")
local other_navi = require("./other_navi")
local swords = require("@self/swords")
local protoman_sprite = asset.sprite("protoman")

local navi: NaviDef = {
    sprite = protoman_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("protoman_win"), lose = asset.banner("protoman_deleted") },
    weapons = {
        buster = buster.weapon,
        charge_shot = swords.long_sword,
        second_charge_shot = swords.wide_sword,
        back_special = guard.weapon,
    },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.bluemoon,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -7, 27 },
    shield = { 16, 0 },
    barrier = { 0, 0 },
    aura = { 0, 0 },
    charge_glow = { 0, 0 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 7,
        aura_anim = 1,
        chip_icons_at = { -1, -62 },
        status_mark = { 8, 62 },
    },
}

return { protoman = navi }

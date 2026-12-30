--!strict
-- EXE4's ProtoMan (navi 7, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-07, 0x08017F98), his element (none: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He
-- wears nothing. (His init, 0x0800DBE4, also clears what his guard keeps, +0x68 and +0x6C, and sets his level's tier
-- and damage word, +0x64 and AIData +0x78, for his own moves, which aren't ported yet.)

local buster = require("./megaman/weapons/buster")
local charges = require("./placeholder_charges")
local other_navi = require("./other_navi")
local protoman_sprite = asset.sprite("protoman")

local navi: NaviDef = {
    sprite = protoman_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("protoman_win"), lose = asset.banner("protoman_deleted") },
    weapons = { buster = buster.weapon, charge_shot = charges.first, second_charge_shot = charges.second },
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -7, 27 },
    shield = { 16, 0 },
    barrier = { 0, 0 },
    aura = { 0, 0 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 7,
        aura_anim = 0,
        chip_icons_at = { -1, -62 },
        status_mark = { 8, 62 },
    },
}

return { protoman = navi }

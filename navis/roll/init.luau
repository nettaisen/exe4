--!strict
-- EXE4's Roll (navi 1, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of EXE4.5,
-- whose player's buttons run her in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi: her battle
-- sprite (08-01, 0x08017F98), her element (none: her enemy record's), her move lag (4 for every navi a player operates,
-- 0x0800C3ED), her banners (0x08008548), her palettes a version (0x0800B9B1) and her identity. She wears nothing and
-- has no hook of her own. She charges her arrow (./arrow) or a barrier (./barrier).

local arrow = require("@self/arrow")
local barrier = require("@self/barrier")
local buster = require("./megaman/weapons/buster")
local other_navi = require("./other_navi")
local roll_sprite = asset.sprite("roll")

local navi: NaviDef = {
    sprite = roll_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("roll_win"), lose = asset.banner("roll_deleted") },
    weapons = { buster = buster.weapon, charge_shot = arrow.weapon, second_charge_shot = barrier.weapon },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.redsun,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -13, 36 },
    shield = { 16, 6 },
    barrier = { 0, 8 },
    aura = { 0, 8 },
    charge_glow = { 0, 8 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 1,
        aura_anim = 6,
        chip_icons_at = { 0, -67 },
        status_mark = { 0, 56 },
    },
}

return { roll = navi }

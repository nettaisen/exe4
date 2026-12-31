--!strict
-- EXE4's WoodMan (navi 12, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-0c, 0x08017F98), his element (wood: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He
-- wears nothing and has no hook of his own. He charges his wood towers (./tower) or his leaves (./leaves).

local buster = require("./megaman/weapons/buster")
local other_navi = require("./other_navi")
local tower = require("@self/tower")
local leaves = require("@self/leaves")
local woodman_sprite = asset.sprite("woodman")

local navi: NaviDef = {
    sprite = woodman_sprite,
    element = Element.wood,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("woodman_win"), lose = asset.banner("woodman_deleted") },
    weapons = { buster = buster.weapon, charge_shot = tower.weapon, second_charge_shot = leaves.weapon },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.bluemoon,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -3, 36 },
    shield = { 24, 6 },
    barrier = { 0, 10 },
    aura = { 0, 10 },
    charge_glow = { -3, 10 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 12,
        aura_anim = 11,
        chip_icons_at = { -9, -77 },
        status_mark = { 0, 77 },
    },
}

return { woodman = navi }

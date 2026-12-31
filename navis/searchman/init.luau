--!strict
-- EXE4's SearchMan (navi 4, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of
-- EXE4.5, whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi:
-- his battle sprite (08-04, 0x08017F98), his element (none: his enemy record's), his move lag (4 for every navi a
-- player operates, 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He
-- wears nothing and has no hook of his own. He charges shots through his scope (./scope_shots) or seeking bombs
-- (./seek_bombs).

local buster = require("./megaman/weapons/buster")
local other_navi = require("./other_navi")
local scope_shots = require("@self/scope_shots")
local seek_bombs = require("@self/seek_bombs")
local searchman_sprite = asset.sprite("searchman")

local navi: NaviDef = {
    sprite = searchman_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("searchman_win"), lose = asset.banner("searchman_deleted") },
    weapons = {
        buster = buster.weapon,
        charge_shot = scope_shots.weapon,
        second_charge_shot = seek_bombs.weapon,
    },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.redsun,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -4, 32 },
    shield = { 24, 0 },
    barrier = { 0, 0 },
    aura = { 0, 6 },
    charge_glow = { 0, 0 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 4,
        aura_anim = 3,
        chip_icons_at = { 0, -64 },
        status_mark = { 8, 56 },
    },
}

return { searchman = navi }

--!strict
-- EXE4's GutsMan (navi 2, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of EXE4.5,
-- whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi: his battle
-- sprite (08-02, 0x08017F98), his element (none: his enemy record's), his move lag (4 for every navi a player operates,
-- 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He wears nothing. He charges
-- his hammer (./quake) or his fist (./punch), and six quick presses of B fire his machine gun (./machine_gun).

local buster = require("./megaman/weapons/buster")
local machine_gun = require("@self/machine_gun")
local other_navi = require("./other_navi")
local punch = require("@self/punch")
local quake = require("@self/quake")
local gutsman_sprite = asset.sprite("gutsman")

local navi: NaviDef = {
    sprite = gutsman_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 1,
    banners = { win = asset.banner("gutsman_win"), lose = asset.banner("gutsman_deleted") },
    weapons = { buster = buster.weapon, charge_shot = quake.weapon, second_charge_shot = punch.weapon },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.redsun,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -4, 27 },
    shield = { 24, 0 },
    barrier = { 0, 0 },
    aura = { 0, 0 },
    charge_glow = { 0, 0 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
    end,
    tick = machine_gun.count_presses,
    idle = machine_gun.start_if_asked,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 2,
        aura_anim = 7,
        chip_icons_at = { -8, -59 },
        status_mark = { 8, 59 },
    },
}

return { gutsman = navi }

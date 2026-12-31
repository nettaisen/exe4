--!strict
-- EXE4's WindMan (navi 3, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of EXE4.5,
-- whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi: his battle
-- sprite (08-03, 0x08017F98), his element (none: his enemy record's), his move lag (4 for every navi a player operates,
-- 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He wears two swirls (his
-- init, 0x0800DB72: actor #0x5C twice, at +0x64 and +0x68), and so does an image of him. He charges tornados (./tornados)
-- or propeller bombs (./propeller_bombs), B+Left turns his wind on and off, and Y turns it around (./gale).

local buster = require("./megaman/weapons/buster")
local gale = require("@self/gale")
local other_navi = require("./other_navi")
local propeller_bombs = require("@self/propeller_bombs")
local swirl = require("../chips/windman/swirl")
local tornados = require("@self/tornados")
local windman_sprite = asset.sprite("windman")

local navi: NaviDef = {
    sprite = windman_sprite,
    element = Element.null,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 2,
    banners = { win = asset.banner("windman_win"), lose = asset.banner("windman_deleted") },
    weapons = {
        buster = buster.weapon,
        charge_shot = tornados.weapon,
        second_charge_shot = propeller_bombs.weapon,
        back_special = gale.fan,
        second_back_special = gale.wind,
    },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.redsun,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -10, 34 },
    shield = { 14, 16 },
    barrier = { 0, 16 },
    aura = { 0, 16 },
    charge_glow = { -4, 20 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 3,
        aura_anim = 5,
        chip_icons_at = { -12, -84 },
        status_mark = { -4, 74 },
        parts = {
            own = function(wearer: Object)
                swirl.front.spawn(wearer)
                swirl.back.spawn(wearer)
            end,
        },
    },
}

return { windman = navi }

--!strict
-- EXE4's FireMan (navi 5, NaviStats +0x23), whom no netbattle of the original's has: a navi of its story and of EXE4.5,
-- whose player's buttons run him in EXE4's own code (docs/design/exe4-navis.md). From EXE4's tables by navi: his battle
-- sprite (08-05, 0x08017F98), his element (fire: his enemy record's), his move lag (4 for every navi a player operates,
-- 0x0800C3ED), his banners (0x08008548), his palettes a version (0x0800B9B1) and his identity. He wears the flames on
-- his head (his init, 0x0800DB9C: the form overlay, actor #0x57, at +0x60), which start over as a flinch, a drag or a
-- paralysis does (0x0800DCFC, 0x0800DD6A, 0x0800DDDA); an image of him doesn't. He charges his
-- flamethrower (./flamethrower) or a fire tower (./tower).

local buster = require("./megaman/weapons/buster")
local flamethrower = require("@self/flamethrower")
local other_navi = require("./other_navi")
local soul = require("./megaman/forms/soul")
local tower = require("@self/tower")
local fireman_sprite = asset.sprite("fireman")

-- The flames on his head (10-08).
local FLAMES = soul.overlay(asset.sprite("fireman_flame"))

local navi: NaviDef = {
    sprite = fireman_sprite,
    element = Element.fire,
    -- (EXE4's buster adds 1 to Attack itself: megaman/weapons/buster.)
    buster_bonus = 0,
    move_lag = { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4 },
    palette_step = 1,
    banners = { win = asset.banner("fireman_win"), lose = asset.banner("fireman_deleted") },
    weapons = {
        buster = buster.weapon,
        charge_shot = flamethrower.weapon,
        second_charge_shot = tower.weapon,
    },
    -- The version whose saves own its soul (rules/builds' groups).
    version = Version.redsun,
    fresh = { hp = 100, mega_level = 5, giga_level = 1 },
    held_flame = { -10, 30 },
    shield = { 16, 0 },
    barrier = { 0, 8 },
    aura = { 0, 8 },
    charge_glow = { 0, 8 },
    post_init = function(navi: Object)
        other_navi.set_body_damage(navi)
        FLAMES.put_on(navi)
    end,
    -- (0x080CC61A: the flames' animation loads again.) His flamethrower's go out.
    interrupted = function(navi: Object)
        local flames = navi.related2
        if flames then
            flames.anim_loaded = 0xFF
        end
        flamethrower.put_out(navi)
    end,
    identity = new.identity {
        class = IdentityClass.player,
        version = 0,
        actor_type = ActorType.player,
        ai_index = 5,
        aura_anim = 2,
        chip_icons_at = { 3, -72 },
        status_mark = { 0, 77 },
    },
}

return { fireman = navi }

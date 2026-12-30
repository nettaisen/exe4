--!strict
-- Statuses (0x08018550, EXE6's `off_80209EC`: four groups, paralysis, confusion, blindness and immobilization,
-- four levels each where EXE5's have six; their bytes are compat's): what a hit's status does to its target. The
-- timers are at the collision record's +0x10 to +0x16, and each raises its timer's request. Rows past a group's end
-- read the next groups' rows, named for what they read, as EXE5's; those past the table's end, which nothing
-- inflicts, it leaves out.
-- Written by tools/exe4/gen_rules.py (bn6battle-verify) from the EXE4 ROM; people own it now.

local status = {
    paralyze_90 = new.status {
        id = "paralyze_90",
        duration = 90,
        timer = StatusKind.paralyze,
    },
    paralyze_120 = new.status {
        id = "paralyze_120",
        duration = 120,
        timer = StatusKind.paralyze,
    },
    paralyze_150 = new.status {
        id = "paralyze_150",
        duration = 150,
        timer = StatusKind.paralyze,
    },
    paralyze_4 = new.status {
        id = "paralyze_4",
        duration = 4,
        timer = StatusKind.paralyze,
    },
    confuse_480_past_paralyze = new.status {
        id = "confuse_480_past_paralyze",
        duration = 480,
        timer = StatusKind.confuse,
    },
    confuse_720_past_paralyze = new.status {
        id = "confuse_720_past_paralyze",
        duration = 720,
        timer = StatusKind.confuse,
    },
    confuse_960_past_paralyze = new.status {
        id = "confuse_960_past_paralyze",
        duration = 960,
        timer = StatusKind.confuse,
    },
    confuse_4_past_paralyze = new.status {
        id = "confuse_4_past_paralyze",
        duration = 4,
        timer = StatusKind.confuse,
    },
    blind_480_past_paralyze = new.status {
        id = "blind_480_past_paralyze",
        duration = 480,
        timer = StatusKind.blind,
    },
    blind_720_past_paralyze = new.status {
        id = "blind_720_past_paralyze",
        duration = 720,
        timer = StatusKind.blind,
    },
    blind_1200_past_paralyze = new.status {
        id = "blind_1200_past_paralyze",
        duration = 1200,
        timer = StatusKind.blind,
    },
    blind_4_past_paralyze = new.status {
        id = "blind_4_past_paralyze",
        duration = 4,
        timer = StatusKind.blind,
    },
    immobilize_2_past_paralyze = new.status {
        id = "immobilize_2_past_paralyze",
        duration = 2,
        timer = StatusKind.immobilize,
    },
    immobilize_60_past_paralyze = new.status {
        id = "immobilize_60_past_paralyze",
        duration = 60,
        timer = StatusKind.immobilize,
    },
    immobilize_120_past_paralyze = new.status {
        id = "immobilize_120_past_paralyze",
        duration = 120,
        timer = StatusKind.immobilize,
    },
    immobilize_4_past_paralyze = new.status {
        id = "immobilize_4_past_paralyze",
        duration = 4,
        timer = StatusKind.immobilize,
    },
    confuse_480 = new.status {
        id = "confuse_480",
        duration = 480,
        timer = StatusKind.confuse,
    },
    confuse_720 = new.status {
        id = "confuse_720",
        duration = 720,
        timer = StatusKind.confuse,
    },
    confuse_960 = new.status {
        id = "confuse_960",
        duration = 960,
        timer = StatusKind.confuse,
    },
    confuse_4 = new.status {
        id = "confuse_4",
        duration = 4,
        timer = StatusKind.confuse,
    },
    blind_480_past_confuse = new.status {
        id = "blind_480_past_confuse",
        duration = 480,
        timer = StatusKind.blind,
    },
    blind_720_past_confuse = new.status {
        id = "blind_720_past_confuse",
        duration = 720,
        timer = StatusKind.blind,
    },
    blind_1200_past_confuse = new.status {
        id = "blind_1200_past_confuse",
        duration = 1200,
        timer = StatusKind.blind,
    },
    blind_4_past_confuse = new.status {
        id = "blind_4_past_confuse",
        duration = 4,
        timer = StatusKind.blind,
    },
    immobilize_2_past_confuse = new.status {
        id = "immobilize_2_past_confuse",
        duration = 2,
        timer = StatusKind.immobilize,
    },
    immobilize_60_past_confuse = new.status {
        id = "immobilize_60_past_confuse",
        duration = 60,
        timer = StatusKind.immobilize,
    },
    immobilize_120_past_confuse = new.status {
        id = "immobilize_120_past_confuse",
        duration = 120,
        timer = StatusKind.immobilize,
    },
    immobilize_4_past_confuse = new.status {
        id = "immobilize_4_past_confuse",
        duration = 4,
        timer = StatusKind.immobilize,
    },
    blind_480 = new.status {
        id = "blind_480",
        duration = 480,
        timer = StatusKind.blind,
    },
    blind_720 = new.status {
        id = "blind_720",
        duration = 720,
        timer = StatusKind.blind,
    },
    blind_1200 = new.status {
        id = "blind_1200",
        duration = 1200,
        timer = StatusKind.blind,
    },
    blind_4 = new.status {
        id = "blind_4",
        duration = 4,
        timer = StatusKind.blind,
    },
    immobilize_2_past_blind = new.status {
        id = "immobilize_2_past_blind",
        duration = 2,
        timer = StatusKind.immobilize,
    },
    immobilize_60_past_blind = new.status {
        id = "immobilize_60_past_blind",
        duration = 60,
        timer = StatusKind.immobilize,
    },
    immobilize_120_past_blind = new.status {
        id = "immobilize_120_past_blind",
        duration = 120,
        timer = StatusKind.immobilize,
    },
    immobilize_4_past_blind = new.status {
        id = "immobilize_4_past_blind",
        duration = 4,
        timer = StatusKind.immobilize,
    },
    immobilize_2 = new.status {
        id = "immobilize_2",
        duration = 2,
        timer = StatusKind.immobilize,
    },
    immobilize_60 = new.status {
        id = "immobilize_60",
        duration = 60,
        timer = StatusKind.immobilize,
    },
    immobilize_120 = new.status {
        id = "immobilize_120",
        duration = 120,
        timer = StatusKind.immobilize,
    },
    immobilize_4 = new.status {
        id = "immobilize_4",
        duration = 4,
        timer = StatusKind.immobilize,
    },
    -- The status rules, EXE4's as read and, where exe4-map.md §18 lists a gap, the nearest the engine can say. Its
    -- NaviCust's HP bug drains a point every NaviStats +0x0E ticks (0x0800C164: the byte is the period, no table),
    -- through a pause; its custom screen's every +0x0F ticks while the side's selection runs (0x0800C194: the
    -- status's bit 0).
    rules = {
        hp_drain = { periods = "stat", stops_while_paused = false },
        custom_drain = { periods = "stat", status = { selecting = true } },
        -- No per-form tick of the framework's: the player's update (0x080EAECC) runs a table's entry by navi
        -- (0x0800DFCC: JunkMan's, and ProtoMan's guard while it is up, the others' empty), before the statuses and
        -- the action.
        form_tick = false,
        own_tick_before_status = true,
        -- A soul's weapon load (0x0800BD48) sets AIData +0x0C to +0x0F alone: its B+Left special (+0x00) stays as the
        -- status reset loaded it, the navi's (0x0800D8C2), or the soul's own routine's (ProtoSoul's).
        form_keeps_back_special = true,
        -- The mercy flash hides the navi while its timer's bit 1 is clear (0x08010430).
        flash_hides_on_clear = true,
        -- Its status block (0x08013A48) is EXE5's order: the flash's timer first, whatever the battle's flags
        -- (0x080134F6), then the slides, a drag and a flinch, which end a paralysis unless a counter just made it.
        reactions = "flash_timer_first",
        -- Its reaction actions are plain (0x08010960, 0x080109FA, 0x08010ABC, 0x08010C16): none marks the action in
        -- use; the flinch and the paralysis keep the height, the paralysis snaps sliding or not and counts no
        -- reaction; the drag counts none.
        reaction_actions = "plain",
        -- A drag takes the flinch's pose (0x08010ABC), and keeps it to its end, to idle (0x08010C16).
        drag = { poses = { otherwise = 1 }, ending = "keeps_pose" },
        -- A hit's NaviCust bug is taken (0x0800D9E8) before the HP bug drains (0x0800C164); no no-charge drive.
        bugs_before_drain = true,
        no_charge_drive = false,
        -- A player's hit drains its side's gauge with the HP and shows only with HP left; at 0 HP the rules are asked
        -- after (0x08013A48: 0x0800AB9E, 0x0800EBC8); every other loss takes the HP alone (0x0800AB92).
        hp_loss = "hit_drains_gauge",
        -- Every console hears a navi's hit as `hit` (0x6B), a navi in auto battle's (NaviStats +0x26 = 1) as
        -- `auto_battle_hit` (0x6D): its hit intake, 0x08013A8C.
        hit_sound = "by_navi",
        -- A barrier (0x08012DF8) runs whenever its navi does (its timer counts in the intro's pause); wind takes it
        -- away at once (0x08012E1E), the hit absorbed all the same. A regrowing one (type 4, BlakBarr's: 0x08012E44),
        -- worn down, is back with 150 HP 180 ticks later.
        barrier = { stops_while_paused = false, wind = "takes_away", regrowing = { after = 180, hp = 150 } },
        -- Its defensive chips (0x08023048): AntiDmg catches a hit of any damage (one of none passes), AntiSwrd any
        -- sword's hit (the hit flags 0x2000); no status arms a trap. A caught hit leaves the navi's pending requests
        -- (0x080230A2 zeroes the hit alone).
        anti_traps = { damage_min = 1, armed_swallows_below = false, sword_spares = {}, drops_requests = {} },
        -- A chip-destroying hit (hit flag 0x10: 0x0801325A) takes a player's whole hand, the cursor back at its first
        -- chip. (It ends the navi's chip requests too, 0x08013280: the engine's own, for a request with no chip left.)
        chip_destruction = "hand",
        -- EXE4's emotions (0x0800F49C, in its order: the first that holds is the side's): in a soul (NaviStats +0x24,
        -- neither 0 nor 15) the soul's (its face the soul form's); angry (AIData +0x2E, anger's ticks); a mood of 0
        -- (the dark MegaMan's: evil); Full Synchro (0xFF); a mood under 65 worried; else normal.
        -- (The other navis are never worried, nettai's own: it does nothing but keep MegaMan from Double Soul.) Its setter
        -- (0x0800F4DE) leaves a mood of 0, and anger's end goes through it (0x0800C608).
        emotion = {
            mood_held = "at_zero",
            anger_end = "through_setter",
            order = {
                { emotion = "soul", when = { { in_form = true } } },
                { emotion = "angry", when = { { angry = true } } },
                { emotion = "evil", when = { { mood = 0 } } },
                { emotion = "full_synchro", when = { { mood = Mood.full_synchro } } },
                { emotion = "worried", when = { { mood_below = 65, changes_form = true } } },
                { emotion = "normal" },
            },
            -- What the framework does by them: Full Synchro and anger double the next damaging chip (0x0800D54E), Full
            -- Synchro with its aura besides (0x0800D9AE); evil or in a soul, anger doesn't start (0x0800C56E: the
            -- soul, 0x0800C57E: the emotion 5; the framework's `tired`). The buster knows no emotion.
            roles = { full_synchro = "full_synchro", angry = "angry", evil = "tired", soul = "tired" },
            -- A hit's counter byte wears the receiver's mood, a counter hit's counting 0xFF and wearing 0x7F
            -- (0x08012C10), and what a tick's hits counted raises the hitter's, to 0xFF (Full Synchro) at most
            -- (0x080131E4: 0x0800F4FA). A chip's use leaves Full Synchro at 0x99 (0x0800D568) and plays the boost's
            -- sound for it alone (anger's ends silent, 0x0800D57C).
            hit_mood = "counter_counts",
            hitter_gain = "to_full",
            full_synchro_spent = 0x99,
            anger_boost_sound = false,
            -- (No `anger_damage`: only 120 ticks stunned ask for anger, 0x0800C540; no damage does.)
        },
        -- (A soul's break by a weakness hit: EXE5's until the souls are read.)
        form_break = "any_form",
        weakness_hit_breaks_form = false,
        -- The weakness mark shows for the damage of the element the navi is weak to (0x080133CE, the table at
        -- 0x08013408), as EXE5's.
        weakness_mark = "weak_element_damage",
        -- A navi runs through a pause until it takes control (0x08010A88 clears its header flag 0x04, and the object
        -- loop skips it while paused from then on); its status block has no pause handler, and runs its action
        -- (0x08013C2A).
        paused_navi = "stops_at_control",
        -- Its status timers count while paused (0x0800AE58 has no pause test): before it takes control, through the
        -- round's first paused ticks.
        timers_while_paused = true,
        -- Its idle (MegaMan's, 0x080EEB38) stands the navi (animation 0) on each tick past its first phase
        -- (0x080EEBAC), the 10 ticks after a reaction's end: a drag's kept pose (`drag`) holds those ticks.
        idle_stands = true,
        -- Its idle hands the step it would take to the rules (0x080EEC78: in the dark soul its AI, 0x0800E4F8, in
        -- place of the pad's step: ./auto_battle's `controller`).
        idle_asks_controller = true,
        -- (No `link_body_damage`: EXE4 has no counterpart of EXE6's `sub_80142B0` or `sub_80142C2`, so a navi's body
        -- hits for its object's zeroed damage, in a link battle too: the lab's WhitWeb webs take none from it.)
    },
}

return status

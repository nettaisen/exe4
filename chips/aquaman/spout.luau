--!strict
-- The spout on AquaMan's head (actor #0x5C's sprite row 1, 10-0C; its Param2 1: with the fight on, it follows him from
-- its first update): his chips' AquaMan's (./navi) and the navi's own (navis/aquaman).

return require("@exelib/numberman/face").make {
    id = "aquaman/spout",
    sprite = asset.sprite("aquaman_spout"),
    follows_in_fight = true,
}

--!strict
-- NumberMan's face (actor #0x5C's sprite row 0, 10-06; its Param2 1: with the fight on, it follows him from its first
-- update): his chips' NumberMan's (./navi) and the navi's own (navis/numberman).

return require("@exelib/numberman/face").make {
    id = "numberman/face",
    sprite = asset.sprite("numberman_face"),
    follows_in_fight = true,
}

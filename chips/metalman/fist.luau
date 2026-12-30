--!strict
-- MetalMan's fist: the follow effect's look 5 (sprite 10-39), whose routine (0x080E5AC8) hides it but while he stands
-- in his animation 0, then shows it as he is, on his panel a pixel up, with his blending and mosaic; once the fight is
-- on it no longer runs while paused. His chips' MetalMan's (./navi) and the navi's own (navis/metalman).

local follow_effect = require("@exelib/follow_effect")
local looks = require("@exelib/looks")
local visibility = require("@exelib/visibility")

return follow_effect.make {
    id = "metalman/fist",
    sprite = asset.sprite("metalman_fist"),
    anim = 0,
    palette = 0,
    copies_visibility = false,
    update = function(me: Object)
        if battle.fighting() then
            me.run_while_paused = false
        end
        me.visible = false
        local owner = me.related1 :: Object
        if owner.anim ~= 0 then
            return
        end
        visibility.copy(me, owner)
        me.panel_x, me.panel_y = owner.panel_x, owner.panel_y
        me:set_coordinates_from_panel()
        looks.copy(me.sprite, owner.sprite, "alpha", "mosaic")
        local p = me.pos
        me.pos = Vec3.new(p.x, p.y - 0x10000, p.z)
    end,
}

--!strict
-- Stand-ins for the other navis' two charged moves (docs/design/exe4-navis.md §4.3), until each navi's own are ported:
-- MegaMan's charged shot, and the Cannon a patch card gives him. A navi whose moves are its own doesn't name this.

local charged_shot = require("./megaman/weapons/charged_shot")
local chips = require("./megaman/weapons/chips")

return { first = charged_shot.weapon, second = chips.cannon }

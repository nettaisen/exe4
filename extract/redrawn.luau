--!strict
-- Which picture of the Legacy Collection's chip gallery is each chip's (@exelib/extract/redrawn).

local redrawn = require("@exelib/extract/redrawn")

local CHIPS = redrawn.CHIPS

-- The chips whose picture is another's in other colors, but not pixel for pixel.
local LIKE = { dark_bomb = "mini_bomb" }

local function gallery(key: string, place: number): Art?
    -- (EXE4's have no DeltaRay; EXE6's is the same picture.)
    if key == "delta_ray_edge" then
        return art.gallery(CHIPS.exe6, 303)
    end
    -- (Nor the dark chips, 187 to 194; those after them are from 201.)
    if place == 0 or (place >= 187 and place <= 194) then
        return nil
    end
    return art.gallery(CHIPS.exe4, if place >= 195 then place + 6 else place)
end

return function(chips: { ChipArt })
    redrawn.fill(chips, gallery, LIKE)
end

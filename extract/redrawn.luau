--!strict
-- Which of the Legacy Collection's own pictures is whose (@exelib/extract/redrawn).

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

-- The sets the patch cards were sold in.
local CARDS = {
    { first = 1, small = 0x39F1_9117, large = 0xCD81_0379 },
    { first = 31, small = 0x007C_ADD2, large = 0xF40C_3FBC },
    { first = 61, small = 0x1707_B991, large = 0xE377_2BFF },
    { first = 91, small = 0x7366_D458, large = 0x8716_4636 },
    { first = 121, small = 0x4B64_3835, large = 0xBF14_AA5B },
    { first = 133, small = 0xB226_A2EA, large = 0x18D8_9E27 },
}

local pictures = {}

-- Give the chips their pictures redrawn.
function pictures.chips(chips: { ChipArt })
    redrawn.fill(chips, gallery, LIKE)
end

-- The collection's pictures of the rest.
function pictures.collection(): CollectionPictures
    return {
        patch_cards = redrawn.patch_cards(CARDS),
        illustrations = redrawn.ILLUSTRATIONS,
    }
end

return pictures

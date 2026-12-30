--!strict
-- The number of a side's navi (NaviStats +0x23, which 0x0800D7CA reads by the actor's side: MegaMan's 0, the other
-- navis' 1 to 12): what an actor of its side holds for a chip animates by it, whoever the actor is. It is the AI
-- index of the navi's `identity`.

return function(me: Object): number
    return battle.navi(me.alliance).navi.identity.ai_index :: number
end

--!strict
-- The actions of the other navis' charged moves (docs/design/exe4-navis.md §4.3): each a list of steps, run in order,
-- and past the last the attack's exit that keeps the lockout (0x0800CA28). And the blink most of them open with, out
-- and in again on the spot: the story's navis go to a panel between the two (animation 4, then 3), a player's stays.

local moves = {}

-- A step, at its tick `t` (from 0, its first): true once it is over.
export type Step = (me: Object, t: number) -> boolean

type State = { timer: number }

function moves.action(id: string, steps: { Step }): Action
    return new.action {
        id = id,
        state = { timer = schema.i16 },
        update = function(me: Object, s: State)
            local i = me.step // 4 + 1
            local step = steps[i]
            if step == nil then
                error(string.format("%s's phase %#x reads past its phase table", id, me.step))
            end
            if me.step_init == 0 then
                me.step_init = 4
                s.timer = 0
            end
            local t = s.timer
            s.timer = t + 1
            if not step(me, t) then
                return
            end
            if i == #steps then
                me:exit_attack(true)
                return
            end
            me.step, me.step_init = i * 4, 0
        end,
    }
end

local BLINK = 4

-- Out (0x080F3ADC, 0x080F3D10, 0x080F422C): moving from here on.
function moves.blink_out(me: Object, t: number): boolean
    if t == 0 then
        me.anim = 4
        me.status.moving = true
    end
    return t == BLINK - 1
end

-- And in, on the panel he moves to: his own (0x080F3B06, 0x080F3D3A, 0x080F4256).
function moves.blink_in(me: Object, t: number): boolean
    if t == 0 then
        me:snap_to_future_panel()
        me.anim = 3
    end
    return t == BLINK - 1
end

return moves

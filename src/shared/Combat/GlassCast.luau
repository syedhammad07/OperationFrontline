--!strict
-- Which window panes a shot goes through before something solid stops it. The
-- server uses it to break them, and the shooter's own screen to show it at
-- once. Panes never collide, so they stop neither bullets nor sight lines.

local GlassCast = {}

GlassCast.TAG = "Pane" -- CollectionService tag on every pane (Maps/Houses)
GlassCast.BROKEN = "Broken" -- attribute, set by the server
GlassCast.MAX_PANES = 6 -- by one bullet

-- Calls `smash` for each pane on the way along `reach` (a direction times its
-- range). `smash` must take the pane out of `panes`' rays, or the cast stops.
-- `panes` sees only glass, `solid` only what stops a bullet; `world` is
-- Workspace, or anything with :Raycast so tests can fake it.
function GlassCast.along(
	world: any,
	panes: any,
	solid: any,
	origin: Vector3,
	reach: Vector3,
	smash: (pane: any) -> ()
): number
	local count = 0
	local last: any = nil
	while count < GlassCast.MAX_PANES do
		local hit = world:Raycast(origin, reach, panes)
		if not hit or hit.Instance == last then
			break
		end
		if world:Raycast(origin, hit.Position - origin, solid) then
			break -- a wall is in front of it
		end
		last = hit.Instance
		smash(last)
		count += 1
	end
	return count
end

return GlassCast

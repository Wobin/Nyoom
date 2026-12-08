local math_abs = math.abs
local math_sqrt = math.sqrt

local MIN_RANGE = 0.5

local Target = {
	MAX_RANGE = 21,
	MIN_DOT = 0.94,
}

function Target.pick(origin, forward, candidates, max_range, min_dot)
	local ox, oy = origin[1], origin[2]
	local fx, fy = forward[1], forward[2]
	local best_unit = nil
	local best_offset = nil
	local best_distance = nil

	for i = 1, #candidates do
		local candidate = candidates[i]
		local dx, dy = candidate.x - ox, candidate.y - oy
		local distance = math_sqrt(dx * dx + dy * dy)

		if distance > MIN_RANGE and distance <= max_range then
			local along = dx * fx + dy * fy

			if along / distance >= min_dot then
				local offset = math_abs(dx * fy - dy * fx)

				if best_offset == nil or offset < best_offset or (offset == best_offset and distance < best_distance) then
					best_unit = candidate.unit
					best_offset = offset
					best_distance = distance
				end
			end
		end
	end

	return best_unit
end

return Target

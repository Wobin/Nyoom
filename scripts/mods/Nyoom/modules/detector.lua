local pairs = pairs
local setmetatable = setmetatable

local Detector = {}
Detector.__index = Detector

function Detector.new(deps)
	return setmetatable({
		_trigger_state = deps.trigger_state,
		_on_dash = deps.on_dash,
		_active = {},
		_seen = {},
	}, Detector)
end

function Detector:poll(units)
	local active = self._active
	local seen = self._seen
	local trigger_state = self._trigger_state

	for unit in pairs(seen) do
		seen[unit] = nil
	end

	for i = 1, #units do
		local unit = units[i]
		local is_active, target_unit = trigger_state(unit)

		seen[unit] = true

		if is_active then
			if not active[unit] then
				active[unit] = true
				self._on_dash(unit, target_unit)
			end
		else
			active[unit] = false
		end
	end

	for unit in pairs(active) do
		if not seen[unit] then
			active[unit] = nil
		end
	end
end

function Detector:forget(unit)
	self._active[unit] = nil
end

function Detector:reset()
	local active = self._active

	for unit in pairs(active) do
		active[unit] = nil
	end
end

return Detector

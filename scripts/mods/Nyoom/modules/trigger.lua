local setmetatable = setmetatable

local Trigger = {}
Trigger.__index = Trigger

function Trigger.new(deps)
	return setmetatable({
		_unit_alive = deps.unit_alive,
		_is_player_unit = deps.is_player_unit,
		_local_player_unit = deps.local_player_unit,
		_unit_data_of = deps.unit_data_of,
	}, Trigger)
end

function Trigger:valid_target(unit, candidate)
	return candidate ~= nil and candidate ~= unit and self._unit_alive(candidate) and self._is_player_unit(candidate)
end

function Trigger:state(unit, template)
	if not template or not self._unit_alive(unit) then
		return false, nil
	end

	local unit_data = self._unit_data_of(unit)
	local lunge = unit_data and unit_data:read_component("lunge_character_state")

	if not lunge or not lunge.is_lunging or lunge.lunge_template ~= template then
		return false, nil
	end

	if unit == self._local_player_unit() then
		local lunge_target = lunge.lunge_target

		if self:valid_target(unit, lunge_target) then
			return true, lunge_target
		end
	end

	local finder = unit_data:read_component("action_module_target_finder")
	local finder_target = finder and finder.target_unit_1

	if self:valid_target(unit, finder_target) then
		return true, finder_target
	end

	return true, nil
end

return Trigger

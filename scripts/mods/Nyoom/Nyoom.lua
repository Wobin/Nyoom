--[[
	Name: Nyoom
	Author: Wobin
	Date: 05/12/2026
	Repository: https://github.com/Wobin/Nyoom
]]--

local mod = get_mod("Nyoom")
mod.version = mod.get_metadata and mod:get_metadata("version") or "unknown"

local Detector = mod:io_dofile("Nyoom/scripts/mods/Nyoom/modules/detector")
local Target = mod:io_dofile("Nyoom/scripts/mods/Nyoom/modules/target")
local Sweep = mod:io_dofile("Nyoom/scripts/mods/Nyoom/modules/sweep")
local Trigger = mod:io_dofile("Nyoom/scripts/mods/Nyoom/modules/trigger")

local SWIFT_RESPONSE_TEMPLATE = "dauntless_syringe"
local TEST_TEMPLATE = "zealot_dash"
local SOURCE_HEIGHT = 1.0

local pairs = pairs
local math_sqrt = math.sqrt

local state = mod:persistent_table("nyoom")

state.playing = state.playing or {}

mod._settings = mod._settings or {}

local detector = nil
local sweep = nil
local in_level = false
local units = {}

-- Settings

local function refresh_settings()
	local s = mod._settings

	s.volume = mod:get("nyoom_volume") or 100
	s.max_distance = mod:get("nyoom_max_distance") or 40

	if mod:get("nyoom_test_zealot") == true then
		s.template = TEST_TEMPLATE
	else
		s.template = SWIFT_RESPONSE_TEMPLATE
	end
end

refresh_settings()

-- Unit helpers

local function unit_alive(unit)
	return unit ~= nil and Unit.alive(unit)
end

local function local_player_unit()
	local player = Managers.player and Managers.player:local_player_safe(1)

	return player and player.player_unit
end

local function position_of(unit)
	if not unit_alive(unit) then
		return nil
	end

	local position = Unit.world_position(unit, 1)

	return position.x, position.y, position.z + SOURCE_HEIGHT
end

local function make_position(x, y, z)
	return Vector3(x, y, z)
end

local function collect_player_units()
	for i = #units, 1, -1 do
		units[i] = nil
	end

	local player_manager = Managers.player

	if not player_manager then
		return units
	end

	local count = 0

	for _, player in pairs(player_manager:players()) do
		local unit = player.player_unit

		if unit_alive(unit) then
			count = count + 1
			units[count] = unit
		end
	end

	return units
end

-- Trigger

local function is_player_unit(candidate)
	for i = 1, #units do
		if units[i] == candidate then
			return true
		end
	end

	return false
end

local function unit_data_of(unit)
	return ScriptUnit.has_extension(unit, "unit_data_system")
end

local trigger = Trigger.new({
	unit_alive = unit_alive,
	is_player_unit = is_player_unit,
	local_player_unit = local_player_unit,
	unit_data_of = unit_data_of,
})

local function trigger_state(unit)
	return trigger:state(unit, mod._settings.template)
end

-- Target estimate

local function estimated_target(unit)
	local position = Unit.world_position(unit, 1)
	local forward = Quaternion.forward(Unit.world_rotation(unit, 1))
	local fx, fy = forward.x, forward.y
	local length = math_sqrt(fx * fx + fy * fy)

	if length < 0.001 then
		return nil
	end

	local candidates = {}

	for _, player in pairs(Managers.player:players()) do
		local other = player.player_unit

		if other ~= unit and unit_alive(other) then
			local other_position = Unit.world_position(other, 1)

			candidates[#candidates + 1] = {
				unit = other,
				x = other_position.x,
				y = other_position.y,
				z = other_position.z,
			}
		end
	end

	return Target.pick({ position.x, position.y, position.z }, { fx / length, fy / length }, candidates, Target.MAX_RANGE, Target.MIN_DOT)
end

-- Wiring

local function on_dash(unit, target_unit)
	if not sweep or not unit_alive(unit) then
		return
	end

	if target_unit == nil then
		target_unit = estimated_target(unit)
	end

	sweep:start(unit, target_unit)
end

local function stop_everything()
	if detector then
		detector:reset()
	end

	if sweep then
		sweep:stop_all()
	end
end

local function build(sa)
	sweep = Sweep.new({
		sa = sa,
		settings = mod._settings,
		position_of = position_of,
		make_position = make_position,
		playing = state.playing,
		log = function(fmt, ...)
			mod:info(fmt, ...)
		end,
	})

	sweep:stop_all()

	detector = Detector.new({
		trigger_state = trigger_state,
		on_dash = on_dash,
	})
end

-- Lifecycle

local function sync_in_level()
	local ui = Managers.ui

	in_level = ui ~= nil and ui:get_current_sub_state_name() == "GameplayStateRun"
end

mod.on_all_mods_loaded = function()
	mod:info("Nyoom v%s loaded", tostring(mod.version))

	local sa = get_mod("SimpleAudio")

	if not sa then
		mod:info("SimpleAudio not found; playback disabled")

		return
	end

	build(sa)
	sync_in_level()
end

mod.on_game_state_changed = function(status, state_name)
	if status == "enter" then
		in_level = state_name == "GameplayStateRun"
	end

	if status == "exit" and (state_name == "StateGameplay" or state_name == "GameplayStateRun") then
		in_level = false
		stop_everything()
	end
end

mod.on_setting_changed = function()
	local previous = mod._settings.template

	refresh_settings()

	if detector and mod._settings.template ~= previous then
		detector:reset()
	end
end

mod.update = function(dt)
	if not sweep or not in_level or not mod:is_enabled() then
		return
	end

	if mod._settings.template then
		detector:poll(collect_player_units())
	end

	if sweep:active() then
		sweep:update(dt)
	end
end

mod.on_disabled = function()
	stop_everything()
end

mod.on_unload = function()
	stop_everything()
end

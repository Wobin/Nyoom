local next = next
local pairs = pairs
local pcall = pcall
local setmetatable = setmetatable
local tostring = tostring

local PATH = "mods/Nyoom/audio/nyoom.wav"
local CLIP_LENGTH = 1.3
local REMIX_INTERVAL = 0.05
local EXPIRE_AFTER = 2.3
local DECAY = 0
local MIN_DISTANCE = 1

local Sweep = {}
Sweep.__index = Sweep

function Sweep.new(deps)
	return setmetatable({
		_sa = deps.sa,
		_settings = deps.settings,
		_position_of = deps.position_of,
		_make_position = deps.make_position,
		_playing = deps.playing,
		_log = deps.log,
		_token = 0,
		_disabled = false,
	}, Sweep)
end

function Sweep:start(unit, target_unit)
	if self._disabled then
		return false
	end

	local position_of = self._position_of
	local sx, sy, sz = position_of(unit)

	if sx == nil then
		return false
	end

	local sa = self._sa
	local playing = self._playing
	local previous = playing[unit]

	if previous then
		playing[unit] = nil
		sa.stop_file(previous.pid)
	end

	local token = self._token + 1

	self._token = token

	local tx, ty, tz = nil, nil, nil

	if target_unit ~= nil then
		tx, ty, tz = position_of(target_unit)
	end

	local settings = self._settings
	local play_settings = {
		audio_type = "sfx",
		volume = settings.volume,
		on_finished = function()
			local entry = playing[unit]

			if entry and entry.token == token then
				playing[unit] = nil
			end
		end,
	}
	local ok, pid = pcall(sa.play_file, PATH, play_settings, self._make_position(sx, sy, sz), DECAY, MIN_DISTANCE, settings.max_distance)

	if not ok or not pid then
		self._disabled = true
		self._log("Nyoom: playback failed and is disabled until reload (%s)", tostring(pid))

		return false
	end

	playing[unit] = {
		pid = pid,
		token = token,
		elapsed = 0,
		since_remix = 0,
		target = target_unit,
		sx = sx, sy = sy, sz = sz,
		lx = sx, ly = sy, lz = sz,
		tx = tx, ty = ty, tz = tz,
	}

	return true
end

function Sweep:_remix(unit, entry)
	local position_of = self._position_of
	local x, y, z = position_of(unit)

	if x ~= nil then
		entry.lx, entry.ly, entry.lz = x, y, z
	end

	if entry.target ~= nil then
		local tx, ty, tz = position_of(entry.target)

		if tx ~= nil then
			entry.tx, entry.ty, entry.tz = tx, ty, tz
		end
	end

	local px, py, pz

	if entry.tx ~= nil then
		local fraction = entry.elapsed / CLIP_LENGTH

		if fraction > 1 then
			fraction = 1
		end

		px = entry.sx + (entry.tx - entry.sx) * fraction
		py = entry.sy + (entry.ty - entry.sy) * fraction
		pz = entry.sz + (entry.tz - entry.sz) * fraction
	else
		px, py, pz = entry.lx, entry.ly, entry.lz
	end

	self._sa.set_position(entry.pid, self._make_position(px, py, pz), DECAY, MIN_DISTANCE, self._settings.max_distance)
end

function Sweep:update(dt)
	local playing = self._playing

	for unit, entry in pairs(playing) do
		local elapsed = entry.elapsed + dt

		entry.elapsed = elapsed

		if elapsed >= EXPIRE_AFTER then
			playing[unit] = nil
			self._sa.stop_file(entry.pid)
		else
			local since_remix = entry.since_remix + dt

			if since_remix >= REMIX_INTERVAL then
				entry.since_remix = 0
				self:_remix(unit, entry)
			else
				entry.since_remix = since_remix
			end
		end
	end
end

function Sweep:stop_all()
	local playing = self._playing
	local sa = self._sa

	for unit, entry in pairs(playing) do
		playing[unit] = nil

		if entry.pid then
			sa.stop_file(entry.pid)
		end
	end
end

function Sweep:active()
	return next(self._playing) ~= nil
end

return Sweep

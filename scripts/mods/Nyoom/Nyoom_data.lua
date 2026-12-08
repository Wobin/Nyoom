local mod = get_mod("Nyoom")

local function numeric(setting_id, default_value, min, max)
	return {
		setting_id = setting_id,
		type = "numeric",
		default_value = default_value,
		range = { min, max },
		decimals_number = 0,
	}
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	allow_rehooking = true,
	options = {
		widgets = {
			numeric("nyoom_volume", 100, 0, 200),
			numeric("nyoom_max_distance", 40, 5, 100),
			{
				setting_id = "nyoom_test_zealot",
				type = "checkbox",
				default_value = false,
			},
		},
	},
}

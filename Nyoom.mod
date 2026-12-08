return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Nyoom` encountered an error loading the Darktide Mod Framework.")

		new_mod("Nyoom", {
			mod_script       = "Nyoom/scripts/mods/Nyoom/Nyoom",
			mod_data         = "Nyoom/scripts/mods/Nyoom/Nyoom_data",
			mod_localization = "Nyoom/scripts/mods/Nyoom/Nyoom_localization",
		})
	end,
	packages = {},
	load_after = {
		"SimpleAudio",
	},
}

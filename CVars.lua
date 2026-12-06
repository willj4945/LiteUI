-- Sane defaults applied through Blizzard's own console variables: no addon code runs
-- afterwards, the client does the work. Shown once on first login (confirm/decline),
-- re-applied any time with `/lui cvars`. Graphics quality is never touched.
local _, ns = ...

ns.CVAR_PRESET = {
	-- Nameplates (Blizzard's own plates, configured instead of replaced)
	{ "nameplateShowEnemies", "1" },
	{ "nameplateShowFriends", "0" },
	{ "nameplateShowAll", "1" },
	{ "nameplateMaxDistance", "41" },
	{ "nameplateOtherTopInset", "0.08" },
	{ "nameplateOtherBottomInset", "0.1" },
	{ "ShowClassColorInNameplate", "1" },
	{ "ShowClassColorInFriendlyNameplate", "1" },
	-- Action bars: hide empty slots on bars without abilities
	{ "alwaysShowActionBars", "0" },
	-- Party / raid frames
	{ "raidFramesDisplayClassColor", "1" },
	{ "raidOptionDisplayPets", "0" },
	-- Camera
	{ "cameraDistanceMaxZoomFactor", "2.6" },
	{ "cameraSmoothStyle", "0" },
	-- Combat text: damage on, healing spam off
	{ "floatingCombatTextCombatDamage", "1" },
	{ "floatingCombatTextCombatHealing", "0" },
	-- Quality of life
	{ "autoLootDefault", "1" },
	{ "lootUnderMouse", "0" },
	{ "autoQuestWatch", "1" },
	{ "instantQuestText", "1" },
	{ "showTutorials", "0" },
	{ "chatClassColorOverride", "0" },     -- class-colored names in chat
	{ "UnitNameFriendlyPlayerName", "1" },
	{ "statusText", "1" },
	{ "statusTextDisplay", "NUMERIC" },
	-- Cheap performance wins (cosmetic effects / background FPS)
	{ "ffxDeath", "0" },
	{ "ffxGlow", "0" },
	{ "maxFPSBk", "30" },
}

local function CVarExists(name)
	if C_CVar and C_CVar.GetCVarInfo then
		return C_CVar.GetCVarInfo(name) ~= nil
	end
	return GetCVar(name) ~= nil
end

function ns.SetCVarIfExists(name, value)
	if not CVarExists(name) then return false end
	local setter = (C_CVar and C_CVar.SetCVar) or SetCVar
	setter(name, value)
	return true
end

function ns.ApplyCVars()
	if InCombatLockdown() then
		ns.Print("in combat; CVars will be applied when combat ends.")
		ns.RunOutOfCombat(ns.ApplyCVars)
		return
	end
	local set, skipped = 0, 0
	local setter = (C_CVar and C_CVar.SetCVar) or SetCVar
	for _, kv in ipairs(ns.CVAR_PRESET) do
		if CVarExists(kv[1]) then
			setter(kv[1], kv[2])
			set = set + 1
		else
			skipped = skipped + 1
		end
	end
	ns.db.cvarsPrompted = true
	ns.Print(("applied %d settings (%d not present in this client)."):format(set, skipped))
end

StaticPopupDialogs.LITEUI_CVARS = {
	text = "LiteUI: apply recommended settings?\n\nNameplates, class colors, camera distance, auto-loot, "
		.. "instant quest text, no tutorials, and a few cheap performance tweaks.\n"
		.. "Graphics quality is not changed. Re-run any time with /lui cvars.",
	button1 = YES,
	button2 = NO,
	OnAccept = function() ns.ApplyCVars() end,
	OnCancel = function() ns.db.cvarsPrompted = true end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

function ns.PromptCVars()
	StaticPopup_Show("LITEUI_CVARS")
end

ns.RegisterModule("cvars", function()
	if not ns.db.cvarsPrompted then
		C_Timer.After(3, ns.PromptCVars)
	end
end)

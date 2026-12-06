-- One-shot chat organisation using Blizzard's own chat-window functions (FCF_*), so the
-- result is stored by the client like any manual setup. Nothing here runs after setup.
--
-- Tabs: General | Combat Log | Whispers | Guild | Trade | Loot
local _, ns = ...

-- Groups moved out of General into the Loot tab.
local LOOT_GROUPS = { "LOOT", "MONEY", "CURRENCY", "SKILL", "TRADESKILLS", "OPENING", "PET_INFO",
	"COMBAT_XP_GAIN", "COMBAT_HONOR_GAIN", "COMBAT_FACTION_CHANGE", "COMBAT_GUILD_XP_GAIN" }
local TRADE_CHANNELS = { "Trade", "LookingForGroup" }

local TABS = {
	{ name = "Whispers", groups = { "WHISPER", "BN_WHISPER", "BN_CONVERSATION" } },
	{ name = "Guild",    groups = { "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" } },
	{ name = "Trade",    groups = {}, channels = TRADE_CHANNELS },
	{ name = "Loot",     groups = LOOT_GROUPS },
}

local FONT_SIZE = 13

local function KnownGroup(group)
	return not ChatTypeGroup or ChatTypeGroup[group] ~= nil
end

local function AddGroups(frame, groups)
	for _, g in ipairs(groups) do
		if KnownGroup(g) then ChatFrame_AddMessageGroup(frame, g) end
	end
end

local function RemoveGroups(frame, groups)
	for _, g in ipairs(groups) do
		if KnownGroup(g) then ChatFrame_RemoveMessageGroup(frame, g) end
	end
end

local function ClearFrame(frame)
	if ChatFrame_RemoveAllMessageGroups then ChatFrame_RemoveAllMessageGroups(frame) end
	if ChatFrame_RemoveAllChannels then
		ChatFrame_RemoveAllChannels(frame)
	elseif GetChatWindowChannels and ChatFrame_RemoveChannel then
		local list = { GetChatWindowChannels(frame:GetID()) }
		for i = 1, #list, 2 do ChatFrame_RemoveChannel(frame, list[i]) end
	end
end

-- Newest window with this name (FCF_OpenNewWindow reuses the first free slot, and the
-- shown/docked flags lag behind on some clients, so match by name only).
local function FindWindow(name)
	for i = (NUM_CHAT_WINDOWS or 10), 1, -1 do
		local n = FCF_GetChatWindowInfo(i)
		if n == name and _G["ChatFrame" .. i] then return _G["ChatFrame" .. i] end
	end
end

local function OpenTab(tab)
	local frame = FindWindow(tab.name)
	if not frame then
		frame = FCF_OpenNewWindow(tab.name)
		frame = (type(frame) == "table" and frame) or FindWindow(tab.name)
	end
	if not frame then error(tab.name .. " tab: window not found after creating it") end
	ClearFrame(frame)
	AddGroups(frame, tab.groups)
	if tab.channels then
		for _, ch in ipairs(tab.channels) do ChatFrame_AddChannel(frame, ch) end
	end
	return true
end

local function Run()
	if not (FCF_ResetChatWindows and FCF_OpenNewWindow and ChatFrame_AddMessageGroup) then
		ns.Print("chat setup is not supported by this client.")
		return
	end
	FCF_ResetChatWindows()

	local general = ChatFrame1
	RemoveGroups(general, LOOT_GROUPS)
	if ChatFrame_RemoveChannel then
		for _, ch in ipairs(TRADE_CHANNELS) do ChatFrame_RemoveChannel(general, ch) end
	end

	local made, failed = {}, {}
	for _, tab in ipairs(TABS) do
		if ns.Safe(OpenTab, tab) then
			made[#made + 1] = tab.name
		else
			failed[#failed + 1] = tab.name
		end
	end

	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local f = _G["ChatFrame" .. i]
		if f and FCF_SetChatWindowFontSize then FCF_SetChatWindowFontSize(nil, f, FONT_SIZE) end
	end

	-- Position: Edit Mode clients store chat in the layout (/lui layout); others store it here.
	local editMode = ns.EditModeSupported and ns.EditModeSupported() and Enum.EditModeSystem.ChatFrame ~= nil
	if not editMode and general.SetUserPlaced then
		local w, h = ns.CHAT_SIZE[1], ns.CHAT_SIZE[2]
		general:ClearAllPoints()
		general:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 12, 12)
		general:SetSize(w, h)
		if FCF_SavePositionAndDimensions then FCF_SavePositionAndDimensions(general) end
	end
	if FCF_SelectDockFrame then FCF_SelectDockFrame(general) end
	ns.Print("chat organised: General, Combat Log" .. (#made > 0 and (", " .. table.concat(made, ", ")) or "") .. ".")
	if #failed > 0 then
		ns.Print("|cffff8080could not configure:|r " .. table.concat(failed, ", ") .. " (see /lui errors).")
	end
end

function ns.SetupChat()
	if InCombatLockdown() then
		ns.Print("in combat; chat setup will run when combat ends.")
		ns.RunOutOfCombat(ns.SetupChat)
		return
	end
	ns.Safe(Run)
end

-- Full setup: chat, hide empty bar slots, then the Edit Mode import popup (left on screen
-- last, since it needs one paste from the user). Offered once, then via /lui setup.
function ns.SetupAll()
	ns.db.setupPrompted = true
	ns.SetupChat()
	if ns.SetCVarIfExists then ns.SetCVarIfExists("alwaysShowActionBars", "0") end
	if ns.ApplyLayout() then
		ns.Print("almost done: paste the layout in Edit Mode > Import, Save, then /reload.")
	else
		ns.Print("setup done - type /reload to finish.")
	end
end

StaticPopupDialogs.LITEUI_SETUP = {
	text = "LiteUI: organise your UI?\n\nAction bars stacked bottom-center (empty slots hidden), unit frames "
		.. "and cast bar above them, meters bottom-right (the layout is handed to Edit Mode's Import), "
		.. "and chat reset to tabs:\n"
		.. "General, Combat Log, Whispers, Guild, Trade, Loot.\n\n"
		.. "|cffff8080This resets your chat windows (custom tabs are removed).|r",
	button1 = YES,
	button2 = NO,
	OnAccept = function() ns.SetupAll() end,
	OnCancel = function() ns.db.setupPrompted = true end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

function ns.PromptSetup()
	StaticPopup_Show("LITEUI_SETUP")
end

ns.RegisterModule("setup", function()
	if not ns.db.setupPrompted then
		C_Timer.After(4, ns.PromptSetup)
	end
end)

-- LiteUI: core namespace, event dispatch, saved variables, combat queue.
-- Design rules: no libraries, no OnUpdate, post-hooks only, one event frame.
local addonName, ns = ...

ns.name = addonName
ns.modules = {}       -- ordered list of { name, init }
ns.moduleByName = {}

-- Defaults --------------------------------------------------------------------
ns.defaults = {
	modules = {
		actionbars = true,
		units      = true,
		auras      = true,
		tooltip    = true,
		chat       = true,
		minimap    = true,
		declutter  = true,
		movers     = true,
		meters     = true,
		threat     = true,
		fade       = true,
		xpbars     = true,
	},
	moversSave = false,   -- remember dragged window positions across sessions
	positions  = {},      -- [frameName] = { point, relPoint, x, y }
	cvarsPrompted = false,
	setupPrompted = false,
}

local function merge(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			merge(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
	return dst
end

function ns.ResetDB()
	wipe(ns.db)
	merge(ns.db, ns.defaults)
end

-- Output ----------------------------------------------------------------------
local PREFIX = "|cff33bbffLiteUI|r: "
function ns.Print(...)
	DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. string.join(" ", tostringall(...)))
end

-- Module registry ---------------------------------------------------------------
-- ns.RegisterModule("chat", function() ... end)
-- Modules whose DB toggle is false are never initialised: no hooks, no events.
function ns.RegisterModule(name, init)
	local m = { name = name, init = init }
	ns.modules[#ns.modules + 1] = m
	ns.moduleByName[name] = m
end

function ns.IsEnabled(name)
	local v = ns.db.modules[name]
	return v == nil or v == true
end

-- Event dispatch ----------------------------------------------------------------
local events = CreateFrame("Frame")
local handlers = {}   -- [event] = { fn, fn, ... }

function ns.On(event, fn)
	local list = handlers[event]
	if not list then
		list = {}
		handlers[event] = list
		events:RegisterEvent(event)
	end
	list[#list + 1] = fn
end

function ns.Off(event, fn)
	local list = handlers[event]
	if not list then return end
	-- Build a new list so a dispatch loop already running over the old one is unaffected.
	local kept = {}
	for i = 1, #list do
		if list[i] ~= fn then kept[#kept + 1] = list[i] end
	end
	handlers[event] = kept
	if #kept == 0 then
		handlers[event] = nil
		events:UnregisterEvent(event)
	end
end

events:SetScript("OnEvent", function(_, event, ...)
	local list = handlers[event]
	if not list then return end
	for i = 1, #list do list[i](event, ...) end
end)

-- Load-on-demand Blizzard addons: run fn once when `addon` is (or already was) loaded.
local lodWaiting = {}
function ns.OnAddonLoaded(addon, fn)
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	if loaded and loaded(addon) then
		fn()
		return
	end
	lodWaiting[addon] = lodWaiting[addon] or {}
	table.insert(lodWaiting[addon], fn)
end

-- Combat-safe queue -------------------------------------------------------------
local combatQueue = {}
function ns.RunOutOfCombat(fn)
	if InCombatLockdown() then
		combatQueue[#combatQueue + 1] = fn
	else
		fn()
	end
end

ns.On("PLAYER_REGEN_ENABLED", function()
	if #combatQueue == 0 then return end
	local q = combatQueue
	combatQueue = {}
	for i = 1, #q do q[i]() end
end)

-- Error isolation: one broken skin target must never break the whole addon.
-- Failures are always recorded (capped) so `/lui errors` can show what broke at login.
ns.errors = {}
function ns.Safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		if #ns.errors < 20 then ns.errors[#ns.errors + 1] = tostring(err) end
		if ns.debug then ns.Print("|cffff5555error|r", err) end
	end
	return ok
end

-- Boot ----------------------------------------------------------------------------
local function OnAddonLoaded(_, addon)
	if addon == addonName then
		LiteUIDB = merge(LiteUIDB or {}, ns.defaults)
		ns.db = LiteUIDB
	end
	local waiting = lodWaiting[addon]
	if waiting then
		lodWaiting[addon] = nil
		for i = 1, #waiting do ns.Safe(waiting[i]) end
	end
end
ns.On("ADDON_LOADED", OnAddonLoaded)

local function OnLogin(event)
	for _, m in ipairs(ns.modules) do
		if ns.IsEnabled(m.name) then
			if not ns.Safe(m.init) then
				ns.errors[#ns.errors] = m.name .. ": " .. ns.errors[#ns.errors]
			end
		end
	end
	ns.Off(event, OnLogin)
	-- Free init closures we will never call again.
	for _, m in ipairs(ns.modules) do m.init = nil end
end
ns.On("PLAYER_LOGIN", OnLogin)

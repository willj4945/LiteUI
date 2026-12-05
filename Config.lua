-- /lui slash commands. No options GUI: nothing extra in memory.
local addonName, ns = ...

local TOGGLES = { "actionbars", "units", "auras", "tooltip", "chat", "minimap", "declutter", "movers", "cvars" }

local function Help()
	ns.Print("commands:")
	print("  /lui status              - show module states")
	print("  /lui toggle <module>     - enable/disable a module (needs /reload)")
	print("  /lui cvars               - apply the recommended settings preset")
	print("  /lui layout              - create + activate the 'LiteUI' Edit Mode layout")
	print("  /lui layout export       - show an Edit Mode import string")
	print("  /lui movers save on|off  - remember dragged window positions across sessions")
	print("  /lui movers reset        - forget dragged window positions")
	print("  /lui mem                 - LiteUI memory use")
	print("  /lui reset               - restore all LiteUI defaults (needs /reload)")
	print("  modules: " .. table.concat(TOGGLES, ", "))
end

local function Status()
	for _, name in ipairs(TOGGLES) do
		print(("  %-11s %s"):format(name, ns.IsEnabled(name) and "|cff55ff55on|r" or "|cffff5555off|r"))
	end
	print(("  movers save %s"):format(ns.db.moversSave and "on" or "off"))
end

local function Mem()
	UpdateAddOnMemoryUsage()
	ns.Print(("%.1f KB"):format(GetAddOnMemoryUsage(addonName)))
end

local function Toggle(name)
	if not name or not tContains(TOGGLES, name) then
		ns.Print("unknown module. Try: " .. table.concat(TOGGLES, ", "))
		return
	end
	ns.db.modules[name] = not ns.IsEnabled(name)
	ns.Print(("%s %s - type /reload to apply."):format(name, ns.db.modules[name] and "enabled" or "disabled"))
end

SLASH_LITEUI1 = "/lui"
SLASH_LITEUI2 = "/liteui"
SlashCmdList.LITEUI = function(msg)
	local cmd, a, b = strsplit(" ", (msg or ""):lower():trim())
	if cmd == "toggle" then Toggle(a)
	elseif cmd == "status" then Status()
	elseif cmd == "cvars" then ns.ApplyCVars()
	elseif cmd == "layout" then
		if a == "export" then ns.ExportLayout() else ns.ApplyLayout() end
	elseif cmd == "movers" then
		if a == "save" and (b == "on" or b == "off") then
			ns.SetMoverSave(b == "on")
			ns.Print("mover positions " .. (b == "on" and "saved across sessions." or "kept for this session only."))
		elseif a == "reset" then
			ns.ResetMovers()
			ns.Print("mover positions cleared.")
		else
			Help()
		end
	elseif cmd == "mem" then Mem()
	elseif cmd == "reset" then
		ns.ResetDB()
		ns.Print("defaults restored - type /reload.")
	elseif cmd == "debug" then
		ns.debug = not ns.debug
		ns.Print("debug " .. (ns.debug and "on" or "off"))
	else
		Help()
	end
end

-- /lui slash commands. No options GUI: nothing extra in memory.
local addonName, ns = ...

local TOGGLES = { "actionbars", "units", "auras", "tooltip", "chat", "minimap", "declutter", "movers", "meters", "threat", "fade", "xpbars", "cvars" }

local function Help()
	ns.Print("commands:")
	print("  /lui setup               - organise everything: bars, frames, meters + chat tabs")
	print("  /lui bars                - arrange bars/frames only (Edit Mode import string)")
	print("  /lui chat                - reset chat to General/Combat Log/Whispers/Guild/Trade/Loot")
	print("  /lui status              - show module states")
	print("  /lui toggle <module>     - enable/disable a module (needs /reload)")
	print("  /lui cvars               - apply the recommended settings preset")
	print("  /lui movers save on|off  - remember dragged window positions across sessions")
	print("  /lui movers reset        - forget dragged window positions")
	print("  /lui mem                 - LiteUI memory use")
	print("  /lui errors              - show anything that failed to style")
	print("  /lui inspect             - name the frame under the mouse (for bug reports)")
	print("  /lui dump <Frame|editmode> - save frame/layout details to SavedVariables (for bug reports)")
	print("  /lui threat              - show/hide a sample threat window to check placement")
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

local function Errors()
	if #ns.errors == 0 then ns.Print("no errors recorded.") return end
	ns.Print(#ns.errors .. " error(s):")
	for _, e in ipairs(ns.errors) do print("  " .. e) end
end

local function Inspect()
	local f
	if GetMouseFoci then f = GetMouseFoci()[1] elseif GetMouseFocus then f = GetMouseFocus() end
	if not f then ns.Print("nothing under the mouse.") return end
	local chain = {}
	while f and #chain < 8 do
		chain[#chain + 1] = (f.GetName and f:GetName()) or ("<" .. (f.GetObjectType and f:GetObjectType() or "?") .. ">")
		f = f.GetParent and f:GetParent()
	end
	ns.Print(table.concat(chain, " < "))
end

-- Writes structure (not data) of a frame or the active Edit Mode layout into LiteUIDB.dump,
-- readable after /reload in WTF/Account/<name>/SavedVariables/LiteUI.lua.
local function Dump(target)
	local out = {}
	if target == "editmode" then
		if not (C_EditMode and C_EditMode.GetLayouts and Enum and Enum.EditModeSystem) then
			ns.Print("no Edit Mode API.") return
		end
		local names = {}
		for k, v in pairs(Enum.EditModeSystem) do names[v] = k end
		local info = C_EditMode.GetLayouts()
		out[#out + 1] = "activeLayout=" .. tostring(info.activeLayout) .. " userLayouts=" .. #info.layouts
		for _, l in ipairs(info.layouts) do out[#out + 1] = "layout: " .. tostring(l.layoutName) end
		local presets = EditModePresetLayoutManager and EditModePresetLayoutManager.GetCopyOfPresetLayouts
			and EditModePresetLayoutManager:GetCopyOfPresetLayouts() or {}
		local all = {}
		for _, l in ipairs(presets) do all[#all + 1] = l end
		for _, l in ipairs(info.layouts) do all[#all + 1] = l end
		local active = all[info.activeLayout]
		for _, sys in ipairs(active and active.systems or {}) do
			local settings = {}
			for _, kv in ipairs(sys.settings or {}) do settings[#settings + 1] = kv.setting .. "=" .. tostring(kv.value) end
			local a = sys.anchorInfo or {}
			out[#out + 1] = ("%s[%s] %s @%s,%s,%s,%s"):format(names[sys.system] or sys.system,
				tostring(sys.systemIndex), table.concat(settings, ","), tostring(a.point),
				tostring(a.relativePoint), tostring(a.offsetX), tostring(a.offsetY))
		end
	else
		local f = target and _G[target]
		if type(f) ~= "table" then ns.Print("usage: /lui dump <FrameName|editmode>") return end
		for k, v in pairs(f) do
			if type(k) == "string" then
				local t = type(v)
				if t == "table" and v.GetObjectType then t = v:GetObjectType() end
				out[#out + 1] = k .. ": " .. t
			end
		end
		local mt = getmetatable(f)
		if mt and type(mt.__index) == "table" then
			for k, v in pairs(mt.__index) do
				if type(v) == "function" and type(k) == "string" and k:find("^%u") then out[#out + 1] = "method " .. k end
			end
		end
		if f.GetRegions then
			for i, r in ipairs({ f:GetRegions() }) do out[#out + 1] = ("region %d: %s %s"):format(i, r:GetObjectType(), tostring(r:GetName())) end
		end
		if f.GetChildren then
			for i, c in ipairs({ f:GetChildren() }) do out[#out + 1] = ("child %d: %s %s"):format(i, c:GetObjectType(), tostring(c:GetName())) end
		end
	end
	table.sort(out)
	ns.db.dump = ns.db.dump or {}
	ns.db.dump[target] = out
	ns.Print(("dumped %d entries for %s - /reload, then share SavedVariables/LiteUI.lua."):format(#out, target))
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
	elseif cmd == "setup" then ns.PromptSetup()
	elseif cmd == "bars" then ns.ApplyLayout()
	elseif cmd == "chat" then ns.SetupChat()
	elseif cmd == "errors" then Errors()
	elseif cmd == "inspect" then Inspect()
	elseif cmd == "threat" then ns.ToggleThreatTest()
	elseif cmd == "dump" then
		-- keep the frame name's case
		local raw = select(2, strsplit(" ", (msg or ""):trim()))
		Dump(a == "editmode" and "editmode" or raw)
	elseif cmd == "cvars" then ns.ApplyCVars()
	elseif cmd == "layout" then
		ns.ApplyLayout()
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

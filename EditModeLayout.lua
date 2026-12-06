-- Layout through Blizzard's Edit Mode (so positions are stored and applied by the client,
-- not by addon code at runtime). `/lui layout` builds a "LiteUI" account layout from your
-- current one: bars 1-3 stacked bottom-center, stance/pet above, bars 4-5 vertical on the
-- right edge, empty slots hidden, unit frames and cast bar above the bars, chat bottom-left,
-- damage/threat meters stacked bottom-right at one uniform size.
-- Every enum is looked up by name; anything this client lacks is skipped.
local _, ns = ...

local LAYOUT_NAME = "LiteUI"

-- Uniform sizes (UI units).
local CHAT_W, CHAT_H   = 400, 190
ns.CHAT_SIZE = { CHAT_W, CHAT_H }
local METER_W, METER_H = 320, 150
local METER_GAP        = 6
local RIGHT_BARS_SPACE = 96   -- room kept free for the two vertical bars at the right edge

local H12 = { -- one horizontal row of 12, no empty slots
	{ "Orientation", 0 }, { "NumRows", 1 }, { "NumIcons", 12 }, { "AlwaysShowButtons", 0 },
}
local V12 = { -- one vertical column of 12, no empty slots
	{ "Orientation", 1 }, { "NumRows", 1 }, { "NumIcons", 12 }, { "AlwaysShowButtons", 0 },
}
local MAIN = {
	{ "Orientation", 0 }, { "NumRows", 1 }, { "NumIcons", 12 }, { "AlwaysShowButtons", 0 },
	{ "HideBarArt", 1 }, { "HideBarScrolling", 1 },
}
local HIDE_EMPTY = { { "AlwaysShowButtons", 0 } }

-- { system, indexEnum, indexName, point, relPoint, x, y, settings }
local AB, ABI = "ActionBar", "EditModeActionBarSystemIndices"
local UF, UFI = "UnitFrame", "EditModeUnitFrameSystemIndices"
local CD, CDI = "CooldownViewer", "EditModeCooldownViewerSystemIndices"
local PLACEMENTS = {
	{ AB, ABI, "MainBar",      "BOTTOM", "BOTTOM",    0,  20, MAIN },
	{ AB, ABI, "Bar2",         "BOTTOM", "BOTTOM",    0,  62, H12 },
	{ AB, ABI, "Bar3",         "BOTTOM", "BOTTOM",    0, 104, H12 },
	{ AB, ABI, "Bar4",         "RIGHT",  "RIGHT",    -4, -40, V12 },
	{ AB, ABI, "Bar5",         "RIGHT",  "RIGHT",   -46, -40, V12 },
	{ AB, ABI, "Bar6",         nil, nil, nil, nil, HIDE_EMPTY },
	{ AB, ABI, "Bar7",         nil, nil, nil, nil, HIDE_EMPTY },
	{ AB, ABI, "Bar8",         nil, nil, nil, nil, HIDE_EMPTY },
	{ AB, ABI, "StanceBar",    "BOTTOM", "BOTTOM", -150, 148 },
	{ AB, ABI, "PetActionBar", "BOTTOM", "BOTTOM",  150, 148 },
	{ CD, CDI, "Essential",    "BOTTOM", "BOTTOM",    0, 192 },
	{ CD, CDI, "Utility",      "BOTTOM", "BOTTOM",    0, 236 },
	{ "CastBar", nil, nil,     "BOTTOM", "BOTTOM",    0, 282 },
	{ UF, UFI, "Player",       "BOTTOM", "BOTTOM", -290, 300 },
	{ UF, UFI, "Target",       "BOTTOM", "BOTTOM",  290, 300 },
	{ UF, UFI, "Focus",        "BOTTOM", "BOTTOM",  290, 420 },
	{ "ChatFrame", nil, nil,   "BOTTOMLEFT", "BOTTOMLEFT", 12, 12, nil, { CHAT_W, CHAT_H } },
}

local function Supported()
	return C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts
		and C_EditMode.SetActiveLayout and Enum and Enum.EditModeSystem
end
ns.EditModeSupported = Supported

local function PresetLayouts()
	if EditModePresetLayoutManager and EditModePresetLayoutManager.GetCopyOfPresetLayouts then
		return EditModePresetLayoutManager:GetCopyOfPresetLayouts()
	end
	return {}
end

local function ActiveLayout(info, presets)
	local all = {}
	for _, l in ipairs(presets) do all[#all + 1] = l end
	for _, l in ipairs(info.layouts) do all[#all + 1] = l end
	return all[info.activeLayout]
end

-- The settings enum for a system is named "EditMode<System>Setting".
local function SettingEnum(sysName)
	return Enum["EditMode" .. sysName .. "Setting"]
end

local function SetSetting(s, enum, name, value)
	local id = enum and enum[name]
	if id == nil then return false end
	s.settings = s.settings or {}
	for _, kv in ipairs(s.settings) do
		if kv.setting == id then kv.value = value return true end
	end
	table.insert(s.settings, { setting = id, value = value })
	return true
end

-- Size settings come in two shapes: Width/Height, or Width/Height split into Hundreds + TensAndOnes.
local function SetSize(s, enum, w, h)
	if not enum then return end
	if enum.WidthHundreds then
		SetSetting(s, enum, "WidthHundreds", math.floor(w / 100))
		SetSetting(s, enum, "WidthTensAndOnes", w % 100)
		SetSetting(s, enum, "HeightHundreds", math.floor(h / 100))
		SetSetting(s, enum, "HeightTensAndOnes", h % 100)
	else
		SetSetting(s, enum, "Width", w)
		SetSetting(s, enum, "Height", h)
	end
end

local function Anchor(s, point, relPoint, x, y)
	s.isInDefaultPosition = false
	s.anchorInfo = s.anchorInfo or {}
	s.anchorInfo.point = point
	s.anchorInfo.relativeTo = "UIParent"
	s.anchorInfo.relativePoint = relPoint
	s.anchorInfo.offsetX = x
	s.anchorInfo.offsetY = y
end

local function FindSystem(layout, sys, idx)
	for _, s in ipairs(layout.systems) do
		if s.system == sys and (idx == nil or s.systemIndex == idx) then return s end
	end
end

local function Place(layout, sysName, idxTable, idxName, point, relPoint, x, y, settings, size)
	local sys = Enum.EditModeSystem[sysName]
	if sys == nil then return false end
	local idx
	if idxTable then
		local t = Enum[idxTable]
		idx = t and t[idxName]
		if idx == nil then return false end
	end
	local s = FindSystem(layout, sys, idx)
	if not s then return false end
	if point then Anchor(s, point, relPoint, x, y) end
	local enum = SettingEnum(sysName)
	if settings then
		for _, kv in ipairs(settings) do SetSetting(s, enum, kv[1], kv[2]) end
	end
	if size then SetSize(s, enum, size[1], size[2]) end
	return true
end

-- Damage meter / threat windows: any Edit Mode system whose name mentions Meter or Threat.
-- Each window gets the same size and they stack bottom-right, left of the vertical bars.
local function PlaceMeters(layout)
	local names = {}
	for name in pairs(Enum.EditModeSystem) do
		if name:find("Meter") or name:find("Threat") then names[#names + 1] = name end
	end
	table.sort(names, function(a, b) -- damage first (bottom), then threat, then anything else
		local ra = a:find("Damage") and 1 or a:find("Threat") and 2 or 3
		local rb = b:find("Damage") and 1 or b:find("Threat") and 2 or 3
		if ra ~= rb then return ra < rb end
		return a < b
	end)
	local placed, y = 0, 12
	for _, name in ipairs(names) do
		local sys = Enum.EditModeSystem[name]
		local enum = SettingEnum(name)
		local windows = {}
		for _, s in ipairs(layout.systems) do
			if s.system == sys then windows[#windows + 1] = s end
		end
		table.sort(windows, function(a, b) return (a.systemIndex or 0) < (b.systemIndex or 0) end)
		for _, s in ipairs(windows) do
			Anchor(s, "BOTTOMRIGHT", "BOTTOMRIGHT", -RIGHT_BARS_SPACE, y)
			SetSize(s, enum, METER_W, METER_H)
			y = y + METER_H + METER_GAP
			placed = placed + 1
		end
	end
	return placed
end

local function BuildLayout()
	local info = C_EditMode.GetLayouts()
	local presets = PresetLayouts()
	local base = ActiveLayout(info, presets) or presets[1] or info.layouts[1]
	if not base or not base.systems then return nil, info, presets end
	local layout = CopyTable(base)
	layout.layoutName = LAYOUT_NAME
	layout.layoutType = Enum.EditModeLayoutType and Enum.EditModeLayoutType.Account or layout.layoutType
	local placed = 0
	for _, p in ipairs(PLACEMENTS) do
		if Place(layout, unpack(p, 1, 10)) then placed = placed + 1 end
	end
	placed = placed + PlaceMeters(layout)
	return layout, info, presets, placed
end

function ns.ApplyLayout()
	if not Supported() then
		ns.Print("Edit Mode API not available in this client; arrange frames with Edit Mode manually.")
		return false
	end
	if InCombatLockdown() then
		ns.Print("in combat; layout will be applied when combat ends.")
		ns.RunOutOfCombat(ns.ApplyLayout)
		return false
	end
	local layout, info, presets, placed = BuildLayout()
	if not layout then
		ns.Print("could not read the current Edit Mode layout.")
		return false
	end
	local slot
	for i, l in ipairs(info.layouts) do
		if l.layoutName == LAYOUT_NAME then slot = i break end
	end
	slot = slot or (#info.layouts + 1)
	info.layouts[slot] = layout
	info.activeLayout = #presets + slot
	C_EditMode.SaveLayouts(info)
	C_EditMode.SetActiveLayout(info.activeLayout)
	ns.Print(("Edit Mode layout '%s' saved and activated (%d frames arranged). /reload recommended.")
		:format(LAYOUT_NAME, placed or 0))
	return true
end

StaticPopupDialogs.LITEUI_EXPORT = {
	text = "LiteUI Edit Mode layout: copy (Ctrl+C), then paste in Edit Mode > Import.",
	button1 = OKAY or "Okay",
	hasEditBox = true,
	editBoxWidth = 320,
	OnShow = function(self, data)
		local eb = self.editBox or self.EditBox
		eb:SetText(data or self.data or "")
		eb:HighlightText()
		eb:SetFocus()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

function ns.ExportLayout()
	if not Supported() or not C_EditMode.ConvertLayoutInfoToString then
		ns.Print("Edit Mode export not available in this client.")
		return
	end
	local layout = BuildLayout()
	if not layout then return end
	local str = C_EditMode.ConvertLayoutInfoToString(layout)
	StaticPopup_Show("LITEUI_EXPORT", nil, nil, str)
end

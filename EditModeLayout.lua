-- Layout through Blizzard's Edit Mode (so positions are stored and applied by the client,
-- not by addon code at runtime). `/lui layout` builds a "LiteUI" account layout from your
-- current one, moves the key systems into a compact centered arrangement, saves and
-- activates it. `/lui layout export` prints an import string for sharing.
-- Everything is guarded: if this client's Edit Mode API differs, we say so and stop.
local _, ns = ...

local LAYOUT_NAME = "LiteUI"

-- { systemEnumName, indexEnumTable, indexName, point, relPoint, x, y }
-- Any entry whose enum is missing in this client is skipped.
local PLACEMENTS = {
	{ "ActionBar", "EditModeActionBarSystemIndices", "MainBar",     "BOTTOM", "BOTTOM",    0,   24 },
	{ "ActionBar", "EditModeActionBarSystemIndices", "Bar2",        "BOTTOM", "BOTTOM",    0,   64 },
	{ "ActionBar", "EditModeActionBarSystemIndices", "Bar3",        "BOTTOM", "BOTTOM",    0,  104 },
	{ "UnitFrame", "EditModeUnitFrameSystemIndices", "Player",      "CENTER", "CENTER", -290, -190 },
	{ "UnitFrame", "EditModeUnitFrameSystemIndices", "Target",      "CENTER", "CENTER",  290, -190 },
	{ "UnitFrame", "EditModeUnitFrameSystemIndices", "Focus",       "CENTER", "CENTER",  290,  -80 },
	{ "CastBar",   nil,                              nil,           "BOTTOM", "BOTTOM",    0,  250 },
	{ "CooldownViewer", "EditModeCooldownViewerSystemIndices", "Essential", "BOTTOM", "BOTTOM", 0, 160 },
	{ "CooldownViewer", "EditModeCooldownViewerSystemIndices", "Utility",   "BOTTOM", "BOTTOM", 0, 200 },
	{ "DamageMeter", nil,                            nil,           "BOTTOMRIGHT", "BOTTOMRIGHT", -16, 200 },
}

local function Supported()
	return C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts
		and C_EditMode.SetActiveLayout and Enum and Enum.EditModeSystem
end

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

local function Place(layout, sysName, idxTable, idxName, point, relPoint, x, y)
	local sys = Enum.EditModeSystem[sysName]
	if sys == nil then return false end
	local idx
	if idxTable then
		local t = Enum[idxTable]
		idx = t and t[idxName]
		if idx == nil then return false end
	end
	for _, s in ipairs(layout.systems) do
		if s.system == sys and (idx == nil or s.systemIndex == idx) then
			s.isInDefaultPosition = false
			s.anchorInfo = s.anchorInfo or {}
			s.anchorInfo.point = point
			s.anchorInfo.relativeTo = "UIParent"
			s.anchorInfo.relativePoint = relPoint
			s.anchorInfo.offsetX = x
			s.anchorInfo.offsetY = y
			return true
		end
	end
	return false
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
		if Place(layout, unpack(p)) then placed = placed + 1 end
	end
	return layout, info, presets, placed
end

function ns.ApplyLayout()
	if not Supported() then
		ns.Print("Edit Mode API not available in this client; arrange frames with Edit Mode manually.")
		return
	end
	if InCombatLockdown() then
		ns.Print("in combat; layout will be applied when combat ends.")
		ns.RunOutOfCombat(ns.ApplyLayout)
		return
	end
	local layout, info, presets, placed = BuildLayout()
	if not layout then
		ns.Print("could not read the current Edit Mode layout.")
		return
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
	ns.Print(("Edit Mode layout '%s' saved and activated (%d frames placed). /reload recommended.")
		:format(LAYOUT_NAME, placed or 0))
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

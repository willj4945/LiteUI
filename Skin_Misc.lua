-- Tooltip, chat, minimap and general declutter. Each is its own toggleable module.
local _, ns = ...
local S = ns.Style

-- Tooltip ---------------------------------------------------------------------------
local TOOLTIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
	"EmbeddedItemTooltip", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "WorldMapTooltip" }

local function FlattenTooltip(tt)
	if not tt or tt:IsForbidden() then return end
	if tt.NineSlice then
		tt.NineSlice:SetAlpha(0)
		S.CreateBorder(tt, 0)
	elseif tt.SetBackdrop then
		tt:SetBackdrop(S.backdrop)
		tt:SetBackdropColor(S.BG[1], S.BG[2], S.BG[3], 0.92)
		tt:SetBackdropBorderColor(0, 0, 0, 1)
	end
end

local function OnTooltipUnit(tt)
	if not tt or tt:IsForbidden() or tt ~= GameTooltip then return end
	local _, unit = tt:GetUnit()
	if not unit then return end
	local c = S.ClassColor(unit)
	if c and GameTooltipTextLeft1 then GameTooltipTextLeft1:SetTextColor(c.r, c.g, c.b) end
	local bar = GameTooltipStatusBar
	if bar then
		if c then bar:SetStatusBarColor(c.r, c.g, c.b) else bar:SetStatusBarColor(0.2, 0.8, 0.2) end
	end
end

ns.RegisterModule("tooltip", function()
	for _, name in ipairs(TOOLTIPS) do ns.Safe(FlattenTooltip, _G[name]) end
	-- Blizzard re-applies its NineSlice style on every show; re-flatten after it.
	if SharedTooltip_SetBackdropStyle then
		hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tt)
			if tt and not tt:IsForbidden() and tt.NineSlice then tt.NineSlice:SetAlpha(0) end
		end)
	end
	local bar = GameTooltipStatusBar
	if bar then
		S.SetFlatBar(bar)
		bar:SetHeight(4)
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", GameTooltip, "BOTTOMLEFT", 1, -2)
		bar:SetPoint("TOPRIGHT", GameTooltip, "BOTTOMRIGHT", -1, -2)
		S.CreateBorder(bar)
	end
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, OnTooltipUnit)
	elseif GameTooltip:HasScript("OnTooltipSetUnit") then
		GameTooltip:HookScript("OnTooltipSetUnit", OnTooltipUnit)
	end
end)

-- Chat ----------------------------------------------------------------------------------
local function SkinChatFrame(i)
	local name = "ChatFrame" .. i
	local cf = _G[name]
	if not cf or not S.Once(cf) then return end
	S.KeepHidden(_G[name .. "ButtonFrame"])
	-- Background/edge art of the frame and its tab.
	for _, tex in ipairs(CHAT_FRAME_TEXTURES or {}) do S.Hide(_G[name .. tex]) end
	for _, part in ipairs({ "Left", "Middle", "Right", "SelectedLeft", "SelectedMiddle", "SelectedRight",
		"HighlightLeft", "HighlightMiddle", "HighlightRight", "ActiveLeft", "ActiveMiddle", "ActiveRight" }) do
		local tab = _G[name .. "Tab"]
		S.Hide(_G[name .. "Tab" .. part] or (tab and tab[part]))
	end
	-- Edit box: flat with a 1px border.
	local eb = _G[name .. "EditBox"]
	if eb then
		for _, part in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do
			S.Hide(_G[name .. "EditBox" .. part] or eb[part])
		end
		S.CreateBorder(eb, -2)
		eb:SetAltArrowKeyMode(false) -- arrow keys move the cursor, no Alt needed
	end
end

ns.RegisterModule("chat", function()
	for i = 1, (NUM_CHAT_WINDOWS or 10) do ns.Safe(SkinChatFrame, i) end
	S.KeepHidden(ChatFrameMenuButton)
	S.KeepHidden(ChatFrameChannelButton)
	S.KeepHidden(QuickJoinToastButton)
	S.KeepHidden(ChatFrameToggleVoiceDeafenButton)
	S.KeepHidden(ChatFrameToggleVoiceMuteButton)
	-- Temporary windows (whispers in their own tab) are created later.
	if FCF_OpenTemporaryWindow then
		hooksecurefunc("FCF_OpenTemporaryWindow", function()
			for i = 1, (NUM_CHAT_WINDOWS or 10) + 10 do
				if _G["ChatFrame" .. i] then ns.Safe(SkinChatFrame, i) end
			end
		end)
	end
end)

-- Minimap -----------------------------------------------------------------------------------
-- Square map, 1px border, no backdrop box, zone text + clock inside the map edges,
-- addon buttons hidden until the cursor is over the map.
local SQUARE_MASK = "Interface\\ChatFrame\\ChatFrameBackground"
local mapButtons = {}   -- addon buttons we fade
local BLIZZ_PREFIX = { "MiniMap", "Minimap", "GameTime", "TimeManager", "Queue", "Expansion",
	"GarrisonLanding", "Battlefield", "LFG", "HybridMinimap" }

local function IsBlizzard(name)
	if not name then return true end -- anonymous children are Blizzard art/pins
	for _, p in ipairs(BLIZZ_PREFIX) do
		if name:sub(1, #p) == p then return true end
	end
	return false
end

local function SetButtonsShown(shown)
	for b in pairs(mapButtons) do b:SetAlpha(shown and 1 or 0) end
end

local function OnMapLeave()
	if not Minimap:IsMouseOver(6, -6, -6, 6) then SetButtonsShown(false) end
end

local function CollectButtons()
	for _, child in ipairs({ Minimap:GetChildren() }) do
		local name = child.GetName and child:GetName()
		if not mapButtons[child] and child:IsObjectType("Button")
			and (name and (name:find("^LibDBIcon10_") or not IsBlizzard(name))) then
			mapButtons[child] = true
			child:SetAlpha(0)
			child:HookScript("OnEnter", function() SetButtonsShown(true) end)
			child:HookScript("OnLeave", OnMapLeave)
		end
	end
end

local applyingMask
local function ApplyMask()
	if applyingMask then return end
	applyingMask = true
	Minimap:SetMaskTexture(SQUARE_MASK)
	applyingMask = false
end

local function FlattenHeader(M)
	-- Zone text: inside the top edge of the map.
	local zone = (MinimapCluster and MinimapCluster.ZoneTextButton) or MinimapZoneTextButton
	local zoneText = MinimapZoneText or (zone and zone.Text)
	if zone then
		zone:SetParent(M)
		zone:ClearAllPoints()
		zone:SetPoint("TOP", M, "TOP", 0, -3)
		zone:SetFrameLevel(M:GetFrameLevel() + 5)
	end
	if zoneText then S.SetFont(zoneText, 11, "OUTLINE") end
	S.Hide(MinimapCluster and MinimapCluster.BorderTop)
	S.Hide(MinimapBorderTop)
	-- Clock: bottom edge of the map, no background art.
	ns.OnAddonLoaded("Blizzard_TimeManager", function()
		local clock = TimeManagerClockButton
		if not clock then return end
		for _, r in ipairs({ clock:GetRegions() }) do
			if r:IsObjectType("Texture") then r:SetAlpha(0) end
		end
		clock:ClearAllPoints()
		clock:SetPoint("BOTTOM", M, "BOTTOM", 0, -2)
		if TimeManagerClockTicker then S.SetFont(TimeManagerClockTicker, 11, "OUTLINE") end
	end)
end

ns.RegisterModule("minimap", function()
	local M = Minimap
	if not M then return end
	ApplyMask()
	-- Blizzard (or another addon) may reset the mask later; put ours back each time.
	hooksecurefunc(M, "SetMaskTexture", function(_, tex)
		if tex ~= SQUARE_MASK then ApplyMask() end
	end)
	-- Border only: no fill, so nothing dark ever shows behind the map.
	S.CreateBorder(M, 1, true)
	-- Convention read by minimap-button libraries.
	if not GetMinimapShape then
		function GetMinimapShape() return "SQUARE" end -- luacheck: ignore 111
	end
	for _, obj in ipairs({ MinimapBorder, MinimapCompassTexture, MinimapNorthTag,
		M.Background, MinimapCluster and MinimapCluster.Background }) do
		S.Hide(obj)
	end
	-- Round backdrop art: hide its textures, not the frame (it parents real buttons).
	if MinimapBackdrop then
		for _, r in ipairs({ MinimapBackdrop:GetRegions() }) do
			if r:IsObjectType("Texture") then r:SetAlpha(0) end
		end
	end
	for _, f in ipairs({ MinimapZoomIn, MinimapZoomOut, M.ZoomIn, M.ZoomOut,
		MiniMapWorldMapButton, MinimapToggleButton }) do
		S.KeepHidden(f)
	end
	ns.Safe(FlattenHeader, M)

	M:EnableMouseWheel(true)
	M:HookScript("OnMouseWheel", function(self, delta)
		local z = self:GetZoom() + (delta > 0 and 1 or -1)
		if z >= 0 and z <= self:GetZoomLevels() - 1 then self:SetZoom(z) end
	end)

	-- Addon buttons: invisible until hover. Scan now and once more after late-loading addons.
	M:HookScript("OnEnter", function() SetButtonsShown(true) end)
	M:HookScript("OnLeave", OnMapLeave)
	CollectButtons()
	C_Timer.After(5, function() ns.Safe(CollectButtons); ns.Safe(ApplyMask) end)
end)

-- Meters (built-in damage meter / threat) ----------------------------------------------------------
-- Frame names are best guesses; anything missing is skipped. `/lui inspect` over a meter
-- prints its real name so it can be added here.
local METER_FRAMES = { "DamageMeter", "DamageMeterFrame", "ThreatMeter", "ThreatMeterFrame",
	"ThreatFrame", "CombatMeter" }
for i = 1, 4 do
	METER_FRAMES[#METER_FRAMES + 1] = "DamageMeterSessionWindow" .. i
	METER_FRAMES[#METER_FRAMES + 1] = "ThreatMeterWindow" .. i
end

local function SkinMeterTree(frame, depth)
	if depth > 4 or not frame or frame:IsForbidden() then return end
	if frame:IsObjectType("StatusBar") then
		if S.Once(frame) then S.SetFlatBar(frame) end
	end
	for _, r in ipairs({ frame:GetRegions() }) do
		if r:IsObjectType("FontString") and S.Once(r) then S.SetFont(r, 11, "OUTLINE") end
	end
	for _, c in ipairs({ frame:GetChildren() }) do SkinMeterTree(c, depth + 1) end
end

-- Hide the art of header/background children but keep their text and buttons.
local function FlattenArt(parent)
	for _, key in ipairs({ "Header", "TitleBar", "Background", "Bg" }) do
		local c = parent[key]
		if type(c) == "table" and c.GetObjectType then
			if c:IsObjectType("Texture") then
				c:SetAlpha(0)
			elseif c.GetRegions then
				for _, r in ipairs({ c:GetRegions() }) do
					if r:IsObjectType("Texture") then r:SetAlpha(0) end
				end
			end
		end
	end
end

local function SkinMeter(f)
	if f.NineSlice then f.NineSlice:SetAlpha(0) end
	S.Hide(f.Border)
	FlattenArt(f)
	S.CreateBorder(f)
	SkinMeterTree(f, 0)
	-- Rows are pooled and created as data arrives: re-walk after Blizzard refreshes.
	local function rewalk() ns.Safe(SkinMeterTree, f, 0) end
	f:HookScript("OnShow", rewalk)
	for _, m in ipairs({ "Refresh", "Update", "UpdateBars", "Layout" }) do
		if type(f[m]) == "function" then hooksecurefunc(f, m, rewalk) break end
	end
end

local function SkinAllMeters()
	for _, name in ipairs(METER_FRAMES) do
		local f = _G[name]
		if type(f) == "table" and f.GetObjectType and S.Once(f) then ns.Safe(SkinMeter, f) end
	end
end
ns.SkinAllMeters = SkinAllMeters

-- Session windows are created after login (and when you add one), so look again whenever
-- the meter could have changed. Each look is a short name list; skinned frames are skipped.
local meterHooked = false
local function HookMeterRoot()
	local root = _G.DamageMeter
	if meterHooked or type(root) ~= "table" or not root.HookScript then return end
	meterHooked = true
	root:HookScript("OnShow", SkinAllMeters)
	for _, m in ipairs({ "AddSessionWindow", "CreateSessionWindow", "SetupSessionWindow",
		"AcquireSessionWindow", "OnSessionWindowAdded" }) do
		if type(root[m]) == "function" then
			hooksecurefunc(root, m, function() ns.Safe(SkinAllMeters) end)
		end
	end
end

local function Rescan()
	ns.Safe(HookMeterRoot)
	ns.Safe(SkinAllMeters)
end

ns.RegisterModule("meters", function()
	Rescan()
	ns.OnAddonLoaded("Blizzard_DamageMeter", Rescan)
	ns.On("PLAYER_ENTERING_WORLD", Rescan)
	ns.On("PLAYER_REGEN_DISABLED", Rescan)
	C_Timer.After(3, Rescan)
end)

-- Declutter -------------------------------------------------------------------------------------
-- Only cosmetic, non-protected frames. (Bag slots stay: Fade.lua shows them on hover.)
ns.RegisterModule("declutter", function()
	S.KeepHidden(KeyRingButton)
end)

-- XP / reputation bars -------------------------------------------------------------------------
-- Thin and flat under action bar 1 (Edit Mode places them; we size and restyle). Blizzard's
-- colors are kept; the text shows only while hovering the bar.
local XP_HEIGHT = 6

local function TrackingContainers()
	local list = {}
	local m = _G.StatusTrackingBarManager
	if type(m) == "table" then
		for _, key in ipairs({ "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }) do
			if type(m[key]) == "table" then list[#list + 1] = m[key] end
		end
		if #list == 0 and type(m.bars) == "table" then
			for _, b in pairs(m.bars) do list[#list + 1] = b end
		end
	end
	if #list == 0 then -- classic-style bars
		for _, f in ipairs({ _G.MainMenuExpBar, _G.ReputationWatchBar }) do
			if type(f) == "table" then list[#list + 1] = f end
		end
	end
	return list
end

-- Walk a bar container once: flat StatusBars, hide art textures, collect text.
local function StyleTracking(frame, texts, depth)
	if depth > 4 or not frame or frame:IsForbidden() then return end
	if frame:IsObjectType("StatusBar") then
		S.SetFlatBar(frame)
		S.CreateBorder(frame)
	end
	for _, r in ipairs({ frame:GetRegions() }) do
		if r:IsObjectType("FontString") then
			texts[#texts + 1] = r
		elseif r:IsObjectType("Texture") and not frame:IsObjectType("StatusBar") then
			r:SetAlpha(0) -- frame art, end caps, tick marks (the bar fill lives on the StatusBar)
		end
	end
	for _, c in ipairs({ frame:GetChildren() }) do StyleTracking(c, texts, depth + 1) end
end

local function SizeTracking(c)
	if c:IsProtected() and InCombatLockdown() then return end
	local main = _G.MainActionBar or _G.MainMenuBar
	local w = main and main.GetWidth and main:GetWidth()
	if w and w > 100 then c:SetWidth(w) end
	c:SetHeight(XP_HEIGHT)
	for _, child in ipairs({ c:GetChildren() }) do
		if child:IsObjectType("StatusBar") or child.StatusBar then
			child:SetHeight(XP_HEIGHT)
			if w and w > 100 then child:SetWidth(w) end
		end
	end
end

local function SetTextsShown(texts, shown)
	for _, t in ipairs(texts) do t:SetAlpha(shown and 1 or 0) end
end

ns.RegisterModule("xpbars", function()
	for _, c in ipairs(TrackingContainers()) do
		if S.Once(c) then
			local texts = {}
			ns.Safe(StyleTracking, c, texts, 0)
			SetTextsShown(texts, false)
			c:HookScript("OnEnter", function() SetTextsShown(texts, true) end)
			c:HookScript("OnLeave", function() SetTextsShown(texts, false) end)
			ns.RunOutOfCombat(function() ns.Safe(SizeTracking, c) end)
		end
	end
	-- Blizzard re-lays bars out when what is tracked changes; re-apply our size after it.
	local m = _G.StatusTrackingBarManager
	if type(m) == "table" then
		for _, fn in ipairs({ "UpdateBarsShown", "LayoutBars", "UpdateBarTicks" }) do
			if type(m[fn]) == "function" then
				hooksecurefunc(m, fn, function()
					for _, c in ipairs(TrackingContainers()) do
						ns.RunOutOfCombat(function() ns.Safe(SizeTracking, c) end)
					end
				end)
				break
			end
		end
	end
end)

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
ns.RegisterModule("minimap", function()
	local M = Minimap
	if not M then return end
	M:SetMaskTexture(S.FLAT)                 -- square
	S.CreateBorder(M, 1, true)
	-- Convention read by minimap-button libraries.
	if not GetMinimapShape then
		function GetMinimapShape() return "SQUARE" end -- luacheck: ignore 111
	end
	for _, obj in ipairs({ MinimapBorder, MinimapBorderTop, MinimapCompassTexture, MinimapNorthTag,
		MinimapCluster and MinimapCluster.BorderTop }) do
		S.Hide(obj)
	end
	for _, f in ipairs({ MinimapZoomIn, MinimapZoomOut, M.ZoomIn, M.ZoomOut,
		MiniMapWorldMapButton, MinimapToggleButton }) do
		S.KeepHidden(f)
	end
	M:EnableMouseWheel(true)
	M:HookScript("OnMouseWheel", function(self, delta)
		local z = self:GetZoom() + (delta > 0 and 1 or -1)
		if z >= 0 and z <= self:GetZoomLevels() - 1 then self:SetZoom(z) end
	end)
end)

-- Declutter -------------------------------------------------------------------------------------
-- Only cosmetic, non-protected frames. Backpack button stays; bag slots are reachable by it.
ns.RegisterModule("declutter", function()
	for i = 0, 3 do S.KeepHidden(_G["CharacterBag" .. i .. "Slot"]) end
	S.KeepHidden(KeyRingButton)
end)

-- Action bars: flat 1px button borders, cropped icons, tidy text, no end-cap art.
-- Layout is left to Blizzard's Edit Mode; nothing here moves a protected frame.
local _, ns = ...
local S = ns.Style

local BAR_PREFIXES = {
	"ActionButton",
	"MultiBarBottomLeftButton",
	"MultiBarBottomRightButton",
	"MultiBarRightButton",
	"MultiBarLeftButton",
	"MultiBar5Button",
	"MultiBar6Button",
	"MultiBar7Button",
	"PetActionButton",
	"StanceButton",
}

local function SkinButton(button)
	if not button or not S.Once(button) then return end
	local name = button:GetName()
	local icon = button.icon or (name and _G[name .. "Icon"])
	S.CropIcon(icon)

	-- Blizzard's rounded frame art.
	local normal = button.GetNormalTexture and button:GetNormalTexture()
	if normal then normal:SetAlpha(0) end
	S.Hide(button.NormalTexture)
	if button.IconMask and icon and icon.RemoveMaskTexture then
		icon:RemoveMaskTexture(button.IconMask)
	end
	S.Hide(button.SlotArt)
	S.Hide(button.SlotBackground)
	S.Hide(name and _G[name .. "FloatingBG"])

	S.CreateIconBorder(button)

	local hotkey = button.HotKey or (name and _G[name .. "HotKey"])
	if hotkey then
		S.SetFont(hotkey, 11, "OUTLINE")
		hotkey:ClearAllPoints()
		hotkey:SetPoint("TOPRIGHT", button, "TOPRIGHT", -1, -2)
	end
	local count = button.Count or (name and _G[name .. "Count"])
	if count then S.SetFont(count, 12, "OUTLINE") end
	local macro = button.Name or (name and _G[name .. "Name"])
	if macro then macro:SetAlpha(0) end -- macro names are clutter; icon says enough
end

local function HideEndCaps()
	-- Names differ between client generations; every lookup is guarded.
	local art = MainMenuBar and (MainMenuBar.EndCaps or MainMenuBarArtFrame)
	if art then
		S.Hide(art.LeftEndCap); S.Hide(art.RightEndCap)
	end
	S.Hide(MainMenuBarLeftEndCap)
	S.Hide(MainMenuBarRightEndCap)
	if MainMenuBar and MainMenuBar.BorderArt then S.Hide(MainMenuBar.BorderArt) end
	if MainMenuBarArtFrameBackground then S.Hide(MainMenuBarArtFrameBackground.BackgroundLarge); S.Hide(MainMenuBarArtFrameBackground.BackgroundSmall) end
	for i = 0, 3 do S.Hide(_G["MainMenuBarTexture" .. i]); S.Hide(_G["MainMenuMaxLevelBar" .. i]) end
end

ns.RegisterModule("actionbars", function()
	for _, prefix in ipairs(BAR_PREFIXES) do
		for i = 1, 12 do
			local b = _G[prefix .. i]
			if b then ns.Safe(SkinButton, b) end
		end
	end
	ns.Safe(HideEndCaps)

	-- Flyouts / extra buttons that are created later.
	if SpellFlyout and SpellFlyout.HookScript then
		SpellFlyout:HookScript("OnShow", function()
			for i = 1, 20 do
				local b = _G["SpellFlyoutButton" .. i]
				if not b then break end
				ns.Safe(SkinButton, b)
			end
		end)
	end
	if ExtraActionButton1 then ns.Safe(SkinButton, ExtraActionButton1) end
end)

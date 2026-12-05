-- Unit frames: flat bars, class-colored health. Blizzard frames stay in charge of layout.
-- Party/raid frames use Blizzard's own "Display Class Colors" option; we only swap textures.
local _, ns = ...
local S = ns.Style

local function ColorHealth(bar, unit)
	if not bar or bar:IsForbidden() then return end
	unit = unit or bar.unit
	local c = S.ClassColor(unit)
	if c then bar:SetStatusBarColor(c.r, c.g, c.b) end
end

local function SkinUnitFrame(frame, healthBar, manaBar)
	if not frame or not S.Once(frame) then return end
	S.SetFlatBar(healthBar)
	S.SetFlatBar(manaBar)
end

local function SkinCastBar(bar)
	if not bar or not S.Once(bar) then return end
	S.SetFlatBar(bar)
	S.Hide(bar.Border)
	S.Hide(bar.Flash)
	S.CreateBorder(bar)
	if bar.Text then S.SetFont(bar.Text, 11, "OUTLINE") end
	if bar.Icon then S.CropIcon(bar.Icon) end
end

local function SkinCompact(frame)
	if not frame or frame:IsForbidden() or not S.Once(frame) then return end
	S.SetFlatBar(frame.healthBar)
	S.SetFlatBar(frame.powerBar)
	if frame.background then frame.background:SetColorTexture(0.05, 0.05, 0.05, 0.9) end
	if frame.name then S.SetFont(frame.name, 11, "OUTLINE") end
end

ns.RegisterModule("units", function()
	-- Player / target / focus / party (names guarded: Forever may differ from retail).
	local P = PlayerFrame
	if P then
		local content = P.PlayerFrameContent and P.PlayerFrameContent.PlayerFrameContentMain
		SkinUnitFrame(P,
			(content and content.HealthBarsContainer and content.HealthBarsContainer.HealthBar) or PlayerFrameHealthBar,
			(content and content.ManaBarArea and content.ManaBarArea.ManaBar) or PlayerFrameManaBar)
	end
	local T = TargetFrame
	if T then
		local content = T.TargetFrameContent and T.TargetFrameContent.TargetFrameContentMain
		SkinUnitFrame(T,
			(content and content.HealthBarsContainer and content.HealthBarsContainer.HealthBar) or TargetFrameHealthBar,
			(content and content.ManaBar) or TargetFrameManaBar)
	end
	if FocusFrame then SkinUnitFrame(FocusFrame, FocusFrameHealthBar, FocusFrameManaBar) end
	if TargetFrameToT then SkinUnitFrame(TargetFrameToT, TargetFrameToTHealthBar, TargetFrameToTManaBar) end
	if PetFrame then SkinUnitFrame(PetFrame, PetFrameHealthBar, PetFrameManaBar) end
	for i = 1, 4 do
		local f = _G["PartyMemberFrame" .. i]
		if f then SkinUnitFrame(f, _G["PartyMemberFrame" .. i .. "HealthBar"], _G["PartyMemberFrame" .. i .. "ManaBar"]) end
	end

	-- Class-colored health on Blizzard's own update path (post-hook, never replaced).
	if UnitFrameHealthBar_Update then
		hooksecurefunc("UnitFrameHealthBar_Update", ColorHealth)
	end
	if HealthBar_OnValueChanged then
		hooksecurefunc("HealthBar_OnValueChanged", function(bar) ColorHealth(bar) end)
	end

	SkinCastBar(PlayerCastingBarFrame or CastingBarFrame)
	SkinCastBar(TargetFrameSpellBar)

	-- Compact party/raid frames (created lazily by Blizzard).
	if DefaultCompactUnitFrameSetup then
		hooksecurefunc("DefaultCompactUnitFrameSetup", SkinCompact)
	end
	if DefaultCompactMiniFrameSetup then
		hooksecurefunc("DefaultCompactMiniFrameSetup", SkinCompact)
	end
end)

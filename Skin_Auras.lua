-- Buffs/debuffs: cropped icons and 1px borders. Debuff borders keep Blizzard's
-- dispel-type color (we only restyle, never recolor information).
local _, ns = ...
local S = ns.Style

local function SkinAura(button)
	if not button or not S.Once(button) then return end
	local name = button.GetName and button:GetName()
	local icon = button.Icon or button.icon or (name and _G[name .. "Icon"])
	S.CropIcon(icon)
	local border = button.DebuffBorder or button.Border or (name and _G[name .. "Border"])
	if border and border.SetTexCoord then
		-- Turn Blizzard's debuff-type frame into a thin colored outline.
		border:SetTexture(S.FLAT)
		border:SetDrawLayer("BACKGROUND")
		border:ClearAllPoints()
		border:SetPoint("TOPLEFT", icon or button, "TOPLEFT", -1, 1)
		border:SetPoint("BOTTOMRIGHT", icon or button, "BOTTOMRIGHT", 1, -1)
	else
		S.CreateIconBorder(button)
	end
	local duration = button.Duration or button.duration or (name and _G[name .. "Duration"])
	if duration then S.SetFont(duration, 10, "OUTLINE") end
	local count = button.Count or button.count or (name and _G[name .. "Count"])
	if count then S.SetFont(count, 11, "OUTLINE") end
end

local function SkinAll()
	-- Modern pooled aura frames (Edit Mode era).
	for _, container in ipairs({ BuffFrame, DebuffFrame }) do
		if container and container.auraFrames then
			for _, b in ipairs(container.auraFrames) do SkinAura(b) end
		end
	end
	-- Classic-style named buttons.
	for i = 1, (BUFF_MAX_DISPLAY or 32) do
		local b = _G["BuffButton" .. i]
		if b then SkinAura(b) end
	end
	for i = 1, (DEBUFF_MAX_DISPLAY or 16) do
		local b = _G["DebuffButton" .. i]
		if b then SkinAura(b) end
	end
	for i = 1, 3 do
		local b = _G["TempEnchant" .. i]
		if b then SkinAura(b) end
	end
end

ns.RegisterModule("auras", function()
	SkinAll()
	-- Aura buttons are created on demand; re-scan after Blizzard updates (S.Once keeps it cheap).
	if AuraButton_Update then
		-- Classic path: skin only the button Blizzard just touched.
		hooksecurefunc("AuraButton_Update", function(buttonName, index)
			local b = _G[buttonName .. index]
			if b then SkinAura(b) end
		end)
	elseif BuffFrame and BuffFrame.UpdateAuraButtons then
		hooksecurefunc(BuffFrame, "UpdateAuraButtons", SkinAll)
	elseif BuffFrame_Update then
		hooksecurefunc("BuffFrame_Update", SkinAll)
	end
	if DebuffFrame and DebuffFrame.UpdateAuraButtons then
		hooksecurefunc(DebuffFrame, "UpdateAuraButtons", SkinAll)
	end
end)

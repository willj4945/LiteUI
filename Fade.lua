-- Micro menu + bag buttons: invisible until the cursor is over them. Keybinds still work.
-- SetAlpha only (never Show/Hide or moving), so it is safe on protected buttons in combat.
-- No OnUpdate: shown on a member's OnEnter, hidden on OnLeave once no member is hovered.
local _, ns = ...

local MICRO_NAMES = { "CharacterMicroButton", "SpellbookMicroButton", "PlayerSpellsMicroButton",
	"TalentMicroButton", "ProfessionMicroButton", "AchievementMicroButton", "QuestLogMicroButton",
	"GuildMicroButton", "SocialsMicroButton", "LFGMicroButton", "PVPMicroButton", "CollectionsMicroButton",
	"EJMicroButton", "WorldMapMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton" }
local BAG_NAMES = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot",
	"CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot", "BagBarExpandToggle" }

local members = {}     -- [frame] = true: everything that fades together
local containers = {}  -- parent bars whose alpha we drive (children inherit it)
local pinned = false   -- kept visible while the backpack is open

local function Add(f)
	if type(f) == "table" and f.SetAlpha and not members[f] then
		members[f] = true
		return true
	end
end

local function SetShown(shown)
	local a = (shown or pinned) and 1 or 0
	for f in pairs(members) do f:SetAlpha(a) end
	for _, c in ipairs(containers) do c:SetAlpha(a) end
end

local function AnyHovered()
	for _, c in ipairs(containers) do
		if c:IsMouseOver() then return true end
	end
	for f in pairs(members) do
		if f:IsVisible() and f:IsMouseOver() then return true end
	end
	return false
end

local function OnEnter() SetShown(true) end
local function OnLeave() if not AnyHovered() then SetShown(false) end end

local function Collect()
	-- Modern containers (Edit Mode era) parent the buttons; fading them fades everything.
	for _, c in ipairs({ _G.MicroMenu, _G.MicroMenuContainer, _G.BagsBar, _G.MicroButtonAndBagsBar }) do
		if type(c) == "table" and c.SetAlpha then
			containers[#containers + 1] = c
			for _, child in ipairs({ c:GetChildren() }) do Add(child) end
		end
	end
	for _, n in ipairs(MICRO_NAMES) do Add(_G[n]) end
	for _, n in ipairs(BAG_NAMES) do Add(_G[n]) end
	for f in pairs(members) do
		f:HookScript("OnEnter", OnEnter)
		f:HookScript("OnLeave", OnLeave)
	end
	for _, c in ipairs(containers) do
		c:HookScript("OnEnter", OnEnter)
		c:HookScript("OnLeave", OnLeave)
	end
end

ns.RegisterModule("fade", function()
	Collect()
	-- Keep visible while the backpack is open, so you can see and drag bags.
	local bag = _G.ContainerFrameCombinedBags or _G.ContainerFrame1
	if type(bag) == "table" and bag.HookScript then
		bag:HookScript("OnShow", function() pinned = true; SetShown(true) end)
		bag:HookScript("OnHide", function() pinned = false; OnLeave() end)
	end
	SetShown(false)
end)

-- Movers: drag Blizzard windows by their body. Positions last for the session,
-- or across sessions with `/lui movers save on`. Hooks only (HookScript /
-- hooksecurefunc); protected frames are never moved in combat.
local _, ns = ...

-- [frameName] = load-on-demand addon that creates it (or false if always loaded)
local PANELS = {
	CharacterFrame = false, SpellBookFrame = false, QuestLogFrame = false, FriendsFrame = false,
	MerchantFrame = false, GossipFrame = false, QuestFrame = false, MailFrame = false,
	TradeFrame = false, TaxiFrame = false, DressUpFrame = false, BankFrame = false,
	PVPFrame = false, HelpFrame = false, LFGParentFrame = false, WorldStateScoreFrame = false,
	PlayerTalentFrame = "Blizzard_TalentUI", TalentFrame = "Blizzard_TalentUI",
	TradeSkillFrame = "Blizzard_TradeSkillUI", CraftFrame = "Blizzard_CraftUI",
	ClassTrainerFrame = "Blizzard_TrainerUI", AuctionFrame = "Blizzard_AuctionUI",
	AuctionHouseFrame = "Blizzard_AuctionHouseUI", MacroFrame = "Blizzard_MacroUI",
	InspectFrame = "Blizzard_InspectUI", ProfessionsFrame = "Blizzard_Professions",
	PlayerSpellsFrame = "Blizzard_PlayerSpells", CollectionsJournal = "Blizzard_Collections",
	EncounterJournal = "Blizzard_EncounterJournal", KeyBindingFrame = "Blizzard_BindingUI",
	GuildBankFrame = "Blizzard_GuildBankUI", ItemSocketingFrame = "Blizzard_ItemSocketingUI",
}

local positions = {} -- active store: session table or LiteUIDB.positions
local movable = setmetatable({}, { __mode = "k" })
local moved = {}  -- frames with a stored position, for cheap re-apply

local function CanTouch(f)
	return not (InCombatLockdown() and f:IsProtected())
end

local function Apply(f)
	local p = positions[f:GetName()]
	if not p or not CanTouch(f) then return end
	f:ClearAllPoints()
	f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

local function OnDragStart(f)
	if CanTouch(f) then f:StartMoving() end
end

local function OnDragStop(f)
	if not CanTouch(f) then return end
	f:StopMovingOrSizing()
	f:SetUserPlaced(false) -- keep layout-cache.txt clean; we own the position
	local point, _, relPoint, x, y = f:GetPoint(1)
	if point then
		positions[f:GetName()] = { point, relPoint, math.floor(x + 0.5), math.floor(y + 0.5) }
		moved[f] = true
	end
end

local function MakeMovable(name)
	local f = _G[name]
	if not f or movable[f] or not f.SetMovable then return end
	if not CanTouch(f) then
		ns.RunOutOfCombat(function() MakeMovable(name) end)
		return
	end
	movable[f] = true
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:HookScript("OnDragStart", OnDragStart)
	f:HookScript("OnDragStop", OnDragStop)
	f:HookScript("OnShow", Apply)
	if positions[name] then moved[f] = true end
end

function ns.SetMoverSave(on)
	ns.db.moversSave = on and true or false
	if on then
		for k, v in pairs(positions) do ns.db.positions[k] = v end
		positions = ns.db.positions
	else
		wipe(ns.db.positions)
	end
end

function ns.ResetMovers()
	wipe(positions)
	wipe(moved)
end

ns.RegisterModule("movers", function()
	positions = ns.db.moversSave and ns.db.positions or {}
	for name, lod in pairs(PANELS) do
		if lod then
			ns.OnAddonLoaded(lod, function() MakeMovable(name) end)
		else
			MakeMovable(name)
		end
	end
	-- Blizzard re-anchors panels whenever the panel stack changes; restore ours afterwards.
	if UpdateUIPanelPositions then
		hooksecurefunc("UpdateUIPanelPositions", function()
			for f in pairs(moved) do
				if f:IsShown() then Apply(f) end
			end
		end)
	end
end)

-- Threat window: Forever's damage meter has no threat mode, so this fills that gap only.
-- Sits directly above the built-in damage meter at the same width and in the same flat
-- style. Event-driven and throttled (max 4 updates/s); hidden, and idle, unless you have
-- an attackable target while in combat or in a group.
local _, ns = ...
local S = ns.Style

local ROWS, ROW_H, TITLE_H = 5, 16, 16
local THROTTLE = 0.25

local frame, title, rows
local pending, testMode = false, false
local entries = {}  -- reused scratch table: { unit, name, pct, tanking }
local pool = {}

local function Build()
	frame = CreateFrame("Frame", "LiteUIThreat", UIParent)
	frame:SetSize(300, TITLE_H + ROWS * (ROW_H + 1) + 4)
	frame:SetFrameStrata("LOW")
	S.CreateBorder(frame, 0)
	frame:Hide()

	title = frame:CreateFontString(nil, "OVERLAY")
	S.SetFont(title, 11, "OUTLINE")
	title:SetPoint("TOPLEFT", 6, -3)
	title:SetText("Threat")

	rows = {}
	for i = 1, ROWS do
		local bar = CreateFrame("StatusBar", nil, frame)
		S.SetFlatBar(bar)
		bar:SetMinMaxValues(0, 100)
		bar:SetHeight(ROW_H)
		bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -(TITLE_H + 2 + (i - 1) * (ROW_H + 1)))
		bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -(TITLE_H + 2 + (i - 1) * (ROW_H + 1)))
		local bg = bar:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(1, 1, 1, 0.06)
		bar.name = bar:CreateFontString(nil, "OVERLAY")
		S.SetFont(bar.name, 11, "OUTLINE")
		bar.name:SetPoint("LEFT", 4, 0)
		bar.pct = bar:CreateFontString(nil, "OVERLAY")
		S.SetFont(bar.pct, 11, "OUTLINE")
		bar.pct:SetPoint("RIGHT", -4, 0)
		bar:Hide()
		rows[i] = bar
	end
end

-- Follow the damage meter: same width, directly above it. Not a protected frame, so this is
-- safe any time; re-run each time we show, in case the meter was moved or resized.
local function Anchor()
	local meter = _G.DamageMeterSessionWindow1
	frame:ClearAllPoints()
	if type(meter) == "table" and meter.IsShown and meter:IsShown() then
		frame:SetWidth(meter:GetWidth())
		frame:SetPoint("BOTTOMLEFT", meter, "TOPLEFT", 0, 4)
	else
		frame:SetWidth(320)
		frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -96, 180)
	end
end

local function Entry(i)
	local e = pool[i]
	if not e then e = {}; pool[i] = e end
	return e
end

local function Collect()
	wipe(entries)
	local n = 0
	local function add(unit)
		if not UnitExists(unit) then return end
		local tanking, _, scaled = UnitDetailedThreatSituation(unit, "target")
		if not scaled then return end
		n = n + 1
		local e = Entry(n)
		e.unit, e.name, e.pct, e.tanking = unit, UnitName(unit), scaled, tanking
		entries[n] = e
	end
	add("player")
	add("pet")
	if IsInRaid() then
		for i = 1, GetNumGroupMembers() do add("raid" .. i) end
	elseif IsInGroup() then
		for i = 1, 4 do add("party" .. i); add("partypet" .. i) end
	end
	table.sort(entries, function(a, b) return a.pct > b.pct end)
	return n
end

local function Paint(list, count)
	for i = 1, ROWS do
		local bar, e = rows[i], list[i]
		if e and i <= count then
			bar:SetValue(e.pct)
			local c = S.ClassColor(e.unit)
			if c then bar:SetStatusBarColor(c.r, c.g, c.b) else bar:SetStatusBarColor(0.6, 0.6, 0.6) end
			local isMe = UnitIsUnit and UnitIsUnit(e.unit, "player")
			bar.name:SetText((e.tanking and "|cffff5555>|r " or "") .. (isMe and "|cffffffff" or "") .. (e.name or "?"))
			bar.pct:SetText(("%d%%"):format(e.pct + 0.5))
			bar:Show()
		else
			bar:Hide()
		end
	end
end

local function ShouldShow()
	if testMode then return true end
	return UnitExists("target") and UnitCanAttack("player", "target")
		and (UnitAffectingCombat("player") or IsInGroup())
end

local function Update()
	pending = false
	if testMode then return end
	if not ShouldShow() then
		frame:Hide()
		return
	end
	local n = Collect()
	if n == 0 then
		frame:Hide()
		return
	end
	if not frame:IsShown() then Anchor(); frame:Show() end
	Paint(entries, n)
end

local function Queue()
	if pending then return end
	pending = true
	C_Timer.After(THROTTLE, Update)
end

function ns.ToggleThreatTest()
	if not frame then ns.Print("threat module is off (/lui toggle threat).") return end
	testMode = not testMode
	if testMode then
		local sample = {
			{ unit = "player", name = UnitName("player"), pct = 100, tanking = true },
			{ unit = "none", name = "Healer", pct = 72 },
			{ unit = "none", name = "Rogue", pct = 64 },
			{ unit = "none", name = "Mage", pct = 41 },
		}
		Anchor()
		frame:Show()
		Paint(sample, #sample)
		ns.Print("threat test on (run /lui threat again to hide).")
	else
		frame:Hide()
		Queue()
		ns.Print("threat test off.")
	end
end

ns.RegisterModule("threat", function()
	Build()
	for _, ev in ipairs({ "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_TARGET_CHANGED",
		"GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
		ns.On(ev, Queue)
	end
end)

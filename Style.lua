-- Shared look: flat texture, 1px dark borders, one font. No media files shipped.
local _, ns = ...

local S = {}
ns.Style = S

S.FLAT   = "Interface\\Buttons\\WHITE8X8"
S.FONT   = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
S.BG     = { 0.05, 0.05, 0.05, 0.85 }
S.BORDER = { 0, 0, 0, 1 }
S.ICON_CROP = { 0.08, 0.92, 0.08, 0.92 }

-- State lives in weak-keyed tables owned by LiteUI, never as fields on Blizzard frames
-- (writing keys into Blizzard frame tables can spread taint).
local skinned = setmetatable({}, { __mode = "k" })
local borders = setmetatable({}, { __mode = "k" })
local hidden  = setmetatable({}, { __mode = "k" })
S.skinned = skinned
S.borders = borders

-- Returns true the first time it is called for `obj`, false afterwards.
function S.Once(obj)
	if not obj or skinned[obj] then return false end
	skinned[obj] = true
	return true
end

local backdrop = {
	bgFile = S.FLAT,
	edgeFile = S.FLAT,
	edgeSize = 1,
	insets = { left = 1, right = 1, top = 1, bottom = 1 },
}
S.backdrop = backdrop

-- Adds a 1px border (and optional dark fill) behind `frame` without touching its scripts.
-- outset: pixels the border extends past the frame (default 1).
function S.CreateBorder(frame, outset, noFill)
	if not frame then return end
	if borders[frame] then return borders[frame] end
	outset = outset or 1
	local parent = frame.CreateTexture and frame or frame:GetParent()
	local b = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	b:SetPoint("TOPLEFT", frame, "TOPLEFT", -outset, outset)
	b:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", outset, -outset)
	local lvl = (parent.GetFrameLevel and parent:GetFrameLevel()) or 1
	b:SetFrameLevel(math.max(lvl - 1, 0))
	b:SetBackdrop(backdrop)
	b:SetBackdropColor(S.BG[1], S.BG[2], S.BG[3], noFill and 0 or S.BG[4])
	b:SetBackdropBorderColor(S.BORDER[1], S.BORDER[2], S.BORDER[3], S.BORDER[4])
	borders[frame] = b
	return b
end

-- Border drawn on top (for icons, where the fill must not cover the texture).
function S.CreateIconBorder(frame)
	if not frame or borders[frame] then return end
	local b = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	b:SetAllPoints(frame)
	b:SetBackdrop({ edgeFile = S.FLAT, edgeSize = 1 })
	b:SetBackdropBorderColor(0, 0, 0, 1)
	b:SetFrameLevel(frame:GetFrameLevel() + 1)
	borders[frame] = b
	return b
end

function S.SetFlatBar(bar)
	if bar and bar.SetStatusBarTexture then
		bar:SetStatusBarTexture(S.FLAT)
	end
end

function S.CropIcon(tex)
	if tex and tex.SetTexCoord then
		tex:SetTexCoord(S.ICON_CROP[1], S.ICON_CROP[2], S.ICON_CROP[3], S.ICON_CROP[4])
	end
end

function S.SetFont(fs, size, flags)
	if fs and fs.SetFont then
		local _, cur = fs:GetFont()
		fs:SetFont(S.FONT, size or cur or 12, flags or "OUTLINE")
	end
end

function S.Hide(obj)
	if type(obj) ~= "table" then return end
	if obj.SetAlpha then obj:SetAlpha(0) end
	if obj.SetTexture then obj:SetTexture(nil) end
end

-- Hide a frame and keep it hidden without replacing its methods (taint-free):
-- re-hide after Blizzard shows it. Only use on non-protected frames.
function S.KeepHidden(frame)
	if type(frame) ~= "table" or hidden[frame] or not frame.Hide then return end
	hidden[frame] = true
	frame:Hide()
	hooksecurefunc(frame, "Show", frame.Hide)
end

function S.ClassColor(unit)
	if not unit or not UnitIsPlayer(unit) then return end
	local _, class = UnitClass(unit)
	local c = class and (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[class]
	return c
end

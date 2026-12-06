std = "lua51"
max_line_length = false
self = false
unused_args = false
-- Our only intentional globals.
globals = { "LiteUIDB", "SLASH_LITEUI1", "SLASH_LITEUI2", "SlashCmdList", "StaticPopupDialogs", "GetMinimapShape" }
read_globals = {
	-- Lua/WoW utility
	"wipe", "strsplit", "tostringall", "tContains", "CopyTable", "hooksecurefunc", "string", "table",
	"CreateFrame", "C_Timer", "C_AddOns", "C_CVar", "C_EditMode", "Enum", "IsAddOnLoaded",
	"InCombatLockdown", "UnitIsPlayer", "UnitClass", "GetCVar", "SetCVar",
	"UpdateAddOnMemoryUsage", "GetAddOnMemoryUsage", "StaticPopup_Show",
	"RAID_CLASS_COLORS", "CUSTOM_CLASS_COLORS", "STANDARD_TEXT_FONT", "DEFAULT_CHAT_FRAME",
	"YES", "NO", "OKAY", "NUM_CHAT_WINDOWS", "CHAT_FRAME_TEXTURES", "BUFF_MAX_DISPLAY", "DEBUFF_MAX_DISPLAY",
	"UIParent", "TooltipDataProcessor", "EditModePresetLayoutManager",
	-- Blizzard frames / functions we hook or skin
	"MainMenuBar", "MainMenuBarArtFrame", "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap",
	"MainMenuBarArtFrameBackground", "SpellFlyout", "ExtraActionButton1",
	"PlayerFrame", "TargetFrame", "FocusFrame", "TargetFrameToT", "PetFrame",
	"PlayerFrameHealthBar", "PlayerFrameManaBar", "TargetFrameHealthBar", "TargetFrameManaBar",
	"FocusFrameHealthBar", "FocusFrameManaBar", "TargetFrameToTHealthBar", "TargetFrameToTManaBar",
	"PetFrameHealthBar", "PetFrameManaBar", "PlayerCastingBarFrame", "CastingBarFrame", "TargetFrameSpellBar",
	"UnitFrameHealthBar_Update", "HealthBar_OnValueChanged", "DefaultCompactUnitFrameSetup",
	"DefaultCompactMiniFrameSetup", "BuffFrame", "DebuffFrame", "AuraButton_Update", "BuffFrame_Update",
	"GameTooltip", "GameTooltipTextLeft1", "GameTooltipStatusBar", "SharedTooltip_SetBackdropStyle",
	"ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton",
	"ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton", "FCF_OpenTemporaryWindow",
	"Minimap", "MinimapBorder", "MinimapBorderTop", "MinimapCompassTexture", "MinimapNorthTag",
	"MinimapCluster", "MinimapZoomIn", "MinimapZoomOut", "MiniMapWorldMapButton", "MinimapToggleButton",
	"KeyRingButton", "UpdateUIPanelPositions",
	-- chat setup / minimap / inspect (v1.1)
	"ChatFrame1", "ChatFrame_AddChannel", "ChatFrame_AddMessageGroup", "ChatFrame_RemoveAllChannels",
	"ChatFrame_RemoveAllMessageGroups", "ChatFrame_RemoveChannel", "ChatFrame_RemoveMessageGroup", "ChatTypeGroup",
	"FCF_GetChatWindowInfo", "FCF_OpenNewWindow", "FCF_ResetChatWindows", "FCF_SavePositionAndDimensions",
	"FCF_SelectDockFrame", "FCF_SetChatWindowFontSize", "GetChatWindowChannels", "GetMouseFoci", "GetMouseFocus",
	"MinimapBackdrop", "MinimapZoneText", "MinimapZoneTextButton", "TimeManagerClockButton", "TimeManagerClockTicker",
	-- threat / dump (v1.2)
	"UnitDetailedThreatSituation", "UnitCanAttack", "UnitExists", "UnitName", "UnitIsUnit", "IsInRaid", "IsInGroup",
	"GetNumGroupMembers", "UnitAffectingCombat",
	"_G",
}

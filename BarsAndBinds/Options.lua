--[[
	Interface -> AddOns -> Bars & Binds: info, commands, credits and a button
	that opens the main window (the same one as /bnb).
]]
local addonName, BB = ...
local UI = BB.UI
local C = UI.C

local panel = CreateFrame("Frame", "BarsAndBindsOptions", UIParent)
panel.name = "Bars & Binds"

local COMMANDS = {
	{"/bnb", "Opens the Bars & Binds window"},
	{"/bnb bars save <name>", "Saves your action bars as a profile"},
	{"/bnb bars restore <name>", "Applies a saved action bar profile"},
	{"/bnb bars delete <name>", "Deletes an action bar profile"},
	{"/bnb bars rename <old> <new>", "Renames an action bar profile"},
	{"/bnb bars list", "Lists the saved action bar profiles"},
	{"/bnb bars errors", "Shows what failed in the last restore"},
	{"/bnb bars link \"<spell 1>\" \"<spell 2>\"", "Uses one spell if the other is missing"},
	{"/bnb bars macro", "Toggles recreating deleted macros"},
	{"/bnb bars count", "Toggles checking items are in your bags"},
	{"/bnb bars rank", "Toggles restoring the highest spell rank"},
	{"/bnb keys save <name>", "Saves your key bindings as a profile"},
	{"/bnb keys restore <name>", "Applies a saved key binding profile"},
	{"/bnb keys delete <name>", "Deletes a key binding profile"},
	{"/bnb keys rename <old> <new>", "Renames a key binding profile"},
	{"/bnb keys list", "Lists the saved key binding profiles"},
	{"/bnb keys clear", "Deletes ALL key binding profiles"},
}

local title = UI.Text(panel, "title", C.gold)
title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
title:SetText("Bars & Binds")

local version = UI.Text(panel, "small", C.dim)
version:SetPoint("LEFT", title, "RIGHT", 8, -1)
version:SetText("v" .. BB.version)

local about = UI.Text(panel, "normal", C.text)
about:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -42)
about:SetWidth(590)
about:SetHeight(32)
about:SetJustifyH("LEFT")
about:SetJustifyV("TOP")
about:SetText("Save and restore your action bars and key bindings as named profiles, and share them with other players using export / import strings.")

local open = UI.Button(panel, "Open Bars & Binds window", 220, function()
	-- Close the Interface Options (and the game menu behind it) first
	HideUIPanel(InterfaceOptionsFrame)
	if GameMenuFrame and GameMenuFrame:IsShown() then
		HideUIPanel(GameMenuFrame)
	end
	BB.UI:Open()
end)
open:SetHeight(24)
open:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -82)

-- Commands
local commands = UI.Box(panel, "Commands", 590, 290)
commands:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -118)

local y = -34
for _, command in ipairs(COMMANDS) do
	local name = UI.Text(commands, "small", C.text)
	name:SetPoint("TOPLEFT", commands, "TOPLEFT", 12, y)
	name:SetWidth(260)
	name:SetHeight(14)
	name:SetJustifyH("LEFT")
	name:SetText(command[1])

	local description = UI.Text(commands, "small", C.dim)
	description:SetPoint("TOPLEFT", commands, "TOPLEFT", 280, y)
	description:SetWidth(300)
	description:SetHeight(14)
	description:SetJustifyH("LEFT")
	description:SetText(command[2])

	y = y - 14
end

-- Credits
local credits = UI.Box(panel, "Credits", 590, 112)
credits:SetPoint("TOPLEFT", commands, "BOTTOMLEFT", 0, -10)

local text = UI.Text(credits, "small", C.dim)
text:SetPoint("TOPLEFT", credits, "TOPLEFT", 12, -32)
text:SetWidth(566)
text:SetJustifyH("LEFT")
text:SetJustifyV("TOP")
text:SetText(
	"Bars & Binds was created by " .. UI.Color("Chupanki", C.gold) .. ".\n\n" ..
	"It is based on two earlier addons and brings their features together in one:\n" ..
	UI.Color("Action Bar Saver 2", C.text) .. " by Shadowed: action bar profiles.\n" ..
	UI.Color("Key Bindings Profiler", C.text) .. " by zimeng: key binding profiles.")

InterfaceOptions_AddCategory(panel)

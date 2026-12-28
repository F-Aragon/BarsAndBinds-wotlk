--[[
	Main window (/bnb). It only talks to BB.Bars / BB.Keys (GetProfiles, Save,
	Restore, Rename, Delete) and refreshes on BARS_CHANGED / KEYS_CHANGED.
]]
local addonName, BB = ...
local L = BB.L
local UI = BB.UI
local C = UI.C

local ROWS = 8
local ROW_HEIGHT = 20
local FRAME_WIDTH, FRAME_HEIGHT = 560, 580
local LIST_WIDTH = 520

UI.ROWS, UI.ROW_HEIGHT, UI.LIST_WIDTH = ROWS, ROW_HEIGHT, LIST_WIDTH

local panels = {}
local tabs = {}

---------------------------------------------------------------------
-- Profile list helpers (shared with the export tab)
---------------------------------------------------------------------
UI.COLUMNS = {
	{key = "name",  title = "Profile",   x = 8,   w = 148, font = "normal", color = C.text},
	{key = "class", title = "Class",     x = 160, w = 90},
	{key = "char",  title = "Character", x = 254, w = 140},
	{key = "date",  title = "Date",      x = 398, w = 84},
}

local function escape(text)
	return (string.gsub(text, "|", "||"))
end

function UI.GetCells(item, dim)
	local meta = item.meta or {}
	local unknown = UI.Color("?", C.dim)
	local name = escape(item.name)
	if dim then name = UI.Color(name, C.dim) end

	return {
		kind = (item.kind == "bars") and UI.Color("Bars", C.text) or UI.Color("Keys", C.dim),
		name = name,
		class = BB:FormatClass(item.class or meta.class),
		char = meta.char and escape(meta.char) or unknown,
		date = meta.date and BB:FormatDate(meta.date) or unknown,
	}
end

-- A fixed height makes a long text end in "..." instead of wrapping
function UI.CreateCells(row, columns)
	row.cells = {}
	for _, column in ipairs(columns) do
		local fs = UI.Text(row, column.font or "small", column.color or C.dim)
		fs:SetPoint("LEFT", row, "LEFT", column.x, 0)
		fs:SetWidth(column.w)
		fs:SetHeight(ROW_HEIGHT)
		fs:SetJustifyH("LEFT")
		fs:SetJustifyV("MIDDLE")
		row.cells[column.key] = fs
	end
end

function UI.SetCells(row, item, dim)
	local cells = UI.GetCells(item, dim)
	for key, fs in pairs(row.cells) do
		fs:SetText(cells[key] or "")
	end
end

function UI.CreateHeaders(parent, x, y, columns)
	for _, column in ipairs(columns) do
		local fs = UI.Text(parent, "small", C.dim)
		fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x + column.x, y)
		fs:SetWidth(column.w)
		fs:SetJustifyH("LEFT")
		fs:SetText(column.title)
	end
end

function UI.ShowItemTooltip(row)
	local item = row.item
	if not item then return end
	local meta = item.meta or {}
	local dim, text, bad = C.dim, C.text, C.bad

	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(escape(item.name), text[1], text[2], text[3])
	GameTooltip:AddDoubleLine("Type:", (item.kind == "bars") and "Action bars" or "Key bindings", dim[1], dim[2], dim[3], text[1], text[2], text[3])
	GameTooltip:AddDoubleLine("Class:", BB:FormatClass(item.class or meta.class), dim[1], dim[2], dim[3], text[1], text[2], text[3])
	GameTooltip:AddDoubleLine("Character:", meta.char and escape(meta.char) or "Unknown", dim[1], dim[2], dim[3], text[1], text[2], text[3])
	GameTooltip:AddDoubleLine("Saved:", meta.date and BB:FormatDate(meta.date, true) or "Unknown", dim[1], dim[2], dim[3], text[1], text[2], text[3])
	if item.restorable == false then
		GameTooltip:AddLine("Saved by another class: it cannot be restored with this character.", bad[1], bad[2], bad[3], true)
	end
	GameTooltip:Show()
end

---------------------------------------------------------------------
-- Panel (Action Bars / Key Bindings)
---------------------------------------------------------------------
local function setEnabled(button, enabled)
	if enabled then button:Enable() else button:Disable() end
end

local function refreshPanel(panel)
	local items = panel.module:GetProfiles()

	local selected
	for _, item in ipairs(items) do
		if item.id == panel.selected then
			selected = item
			break
		end
	end
	if not selected then panel.selected = nil end
	panel.selectedItem = selected

	panel.list:SetData(items)

	-- Profiles of another class can be renamed and deleted, but not restored
	local hasSelection = selected ~= nil
	setEnabled(panel.restoreButton, hasSelection and selected.restorable and not InCombatLockdown())
	setEnabled(panel.renameButton, hasSelection)
	setEnabled(panel.deleteButton, hasSelection)

	if hasSelection and not selected.restorable then
		panel.warning:Show()
	else
		panel.warning:Hide()
	end

	if panel.checks then
		for _, check in ipairs(panel.checks) do
			check:SetChecked(BB.db.bars[check.option] and 1 or nil)
		end
	end

	panel.label:SetText(panel.getLabel())
end

local function doSave(panel)
	local name = BB:NormalizeName(panel.editBox:GetText())
	if name == "" then
		BB:Print(L["Type a profile name first."])
		return
	end
	panel.editBox:ClearFocus()

	local function save()
		panel.selected = BB:ProfileId(panel.kind, BB.playerClass, name)
		panel.module:Save(name)
	end

	-- Saving always goes to the class you are playing
	if panel.module:HasProfile(name) then
		UI.Confirm(string.format("A profile named \"%s\" already exists. Overwrite it?", name), save)
	else
		save()
	end
end

local function doRename(panel)
	local item = panel.selectedItem
	if not item then return end

	UI.Prompt(string.format("New name for the profile \"%s\":", item.name), item.name, function(text)
		local new = BB:NormalizeName(text)
		if panel.module:Rename(item.name, new, item.class) then
			panel.selected = BB:ProfileId(item.kind, item.class, new)
			panel.refresh()
		end
	end)
end

local function doDelete(panel)
	local item = panel.selectedItem
	if not item then return end

	UI.Confirm(string.format("Delete the profile \"%s\"?", item.name), function()
		panel.module:Delete(item.name, item.class)
	end)
end

local function createPanel(parent, kind, module, getLabel)
	local panel = {kind = kind, module = module, getLabel = getLabel}
	panel.refresh = function() refreshPanel(panel) end

	local frame = CreateFrame("Frame", nil, parent)
	frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, -72)
	frame:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -20, 36)
	panel.frame = frame

	panel.label = UI.Text(frame, "normal", C.text)
	panel.label:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, 0)

	UI.CreateHeaders(frame, 1, -22, UI.COLUMNS)

	panel.list = UI.List(frame, {
		rows = ROWS, rowHeight = ROW_HEIGHT, width = LIST_WIDTH,
		createRow = function(row)
			UI.CreateCells(row, UI.COLUMNS)
			row:SetScript("OnClick", function(self)
				if self.item then
					panel.selected = self.item.id
					panel.editBox:SetText(self.item.name)
				end
				panel.editBox:ClearFocus()
				panel.refresh()
			end)
			row:SetScript("OnEnter", UI.ShowItemTooltip)
			row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		end,
		updateRow = function(row, item)
			UI.SetCells(row, item, not item.restorable)
			row:SetSelected(item.id == panel.selected)
		end,
	})
	panel.list:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -38)
	panel.list.empty:SetText("No profiles saved yet.")

	local nameLabel = UI.Text(frame, "small", C.dim)
	nameLabel:SetPoint("TOPLEFT", panel.list, "BOTTOMLEFT", 2, -12)
	nameLabel:SetText("Profile name (saved with the character you are playing)")

	panel.editBox = UI.EditBox(frame, 240, 24)
	panel.editBox:SetPoint("TOPLEFT", nameLabel, "BOTTOMLEFT", -2, -5)
	panel.editBox:SetMaxLetters(40)
	panel.editBox:SetScript("OnEnterPressed", function() doSave(panel) end)
	panel.editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

	local save = UI.Button(frame, "Save", 90, function() doSave(panel) end)
	save:SetHeight(24)
	save:SetPoint("LEFT", panel.editBox, "RIGHT", 8, 0)

	panel.restoreButton = UI.Button(frame, "Restore", 105, function()
		local item = panel.selectedItem
		if item and item.restorable then
			panel.module:Restore(item.name, item.class)
		end
	end)
	panel.restoreButton:SetPoint("TOPLEFT", panel.editBox, "BOTTOMLEFT", 0, -14)

	panel.renameButton = UI.Button(frame, "Rename", 105, function() doRename(panel) end)
	panel.renameButton:SetPoint("LEFT", panel.restoreButton, "RIGHT", 6, 0)

	panel.deleteButton = UI.Button(frame, "Delete", 105, function() doDelete(panel) end)
	panel.deleteButton:SetPoint("LEFT", panel.renameButton, "RIGHT", 6, 0)

	panel.warning = UI.Text(frame, "small", C.bad)
	panel.warning:SetPoint("LEFT", panel.deleteButton, "RIGHT", 12, 0)
	panel.warning:SetWidth(170)
	panel.warning:SetHeight(30)
	panel.warning:SetJustifyH("LEFT")
	panel.warning:SetText("Another class: it cannot be restored here.")
	panel.warning:Hide()

	return panel
end

---------------------------------------------------------------------
-- Window
---------------------------------------------------------------------
local function showTab(index)
	for i, panel in ipairs(panels) do
		if i == index then panel.frame:Show() else panel.frame:Hide() end
		tabs[i]:SetSelected(i == index)
	end
end

local RESTORE_OPTIONS = {
	{option = "macro", label = "Recreate deleted macros",
		note = "Macros that no longer exist are created again when you restore."},
	{option = "checkCount", label = "Check items in your bags",
		note = "An item button is only restored if you have the item."},
	{option = "restoreRank", label = "Restore highest spell rank",
		note = "Uses the highest rank you know instead of the saved one."},
}

local function createOptions(panel)
	local box = UI.Box(panel.frame, "Restore options", LIST_WIDTH, 158)
	box:SetPoint("TOPLEFT", panel.restoreButton, "BOTTOMLEFT", 0, -16)

	panel.checks = {}
	local previous
	for i, entry in ipairs(RESTORE_OPTIONS) do
		local check = UI.Check(box, 16)
		check:SetLabel(entry.label)
		check.option = entry.option
		check:SetScript("OnClick", function(self)
			BB.Bars:SetOption(entry.option, self:GetChecked() and true or false)
		end)

		if previous then
			check:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", -24, -10)
		else
			check:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -32)
		end

		local note = UI.Note(box, entry.note, LIST_WIDTH - 60)
		note:SetPoint("TOPLEFT", check, "BOTTOMLEFT", 24, -3)

		panel.checks[i] = check
		previous = note
	end
end

function UI:Create()
	local frame = UI.Window("BarsAndBindsFrame", "Bars & Binds", FRAME_WIDTH, FRAME_HEIGHT)
	self.frame = frame

	local version = UI.Text(frame, "small", C.dim)
	version:SetPoint("BOTTOM", frame, "BOTTOM", 0, 14)
	version:SetText("Bars & Binds v" .. BB.version)

	local barsPanel = createPanel(frame, "bars", BB.Bars, function()
		return "Action bar profiles - you are playing a " .. BB:FormatClass(BB.playerClass)
	end)
	local keysPanel = createPanel(frame, "keys", BB.Keys, function()
		return "Key binding profiles - shared by all your characters"
	end)
	panels[1], panels[2] = barsPanel, keysPanel
	panels[3] = BB.TransferUI:CreatePanel(frame)

	createOptions(barsPanel)

	local note = UI.Note(keysPanel.frame, "Restoring a key binding profile replaces your current key bindings with the saved ones.", LIST_WIDTH)
	note:SetPoint("TOPLEFT", keysPanel.restoreButton, "BOTTOMLEFT", 0, -16)

	local names = {"Action Bars", "Key Bindings", "Export / Import"}
	for i = 1, 3 do
		tabs[i] = UI.Button(frame, names[i], 120, function() showTab(i) end)
		if i == 1 then
			tabs[i]:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -40)
		else
			tabs[i]:SetPoint("LEFT", tabs[i - 1], "RIGHT", 4, 0)
		end
	end

	frame:SetScript("OnShow", function() BB.UI:Refresh() end)

	-- The Restore button is disabled in combat
	frame:RegisterEvent("PLAYER_REGEN_DISABLED")
	frame:RegisterEvent("PLAYER_REGEN_ENABLED")
	frame:SetScript("OnEvent", function() BB.UI:Refresh() end)

	showTab(1)
end

function UI:Refresh()
	if not self.frame then return end
	for _, panel in ipairs(panels) do
		panel.refresh()
	end
end

local function ensureFrame()
	if not BB.db then
		BB:Print("Addon is not loaded yet.")
		return false
	end
	if not UI.frame then
		UI:Create()
	end
	return true
end

function UI:Open()
	if ensureFrame() then self.frame:Show() end
end

function UI:Toggle()
	if not ensureFrame() then return end
	if self.frame:IsShown() then self.frame:Hide() else self.frame:Show() end
end

BB:RegisterCallback("BARS_CHANGED", function() UI:Refresh() end)
BB:RegisterCallback("KEYS_CHANGED", function() UI:Refresh() end)

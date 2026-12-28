--[[
	Export / Import tab and its two windows.
	  - tab: every saved profile (bars of all classes + keys) with a check box
	  - "Export selected" opens a window with ONE string holding all of them
	  - "Import..." opens a window where you paste such a string
]]
local addonName, BB = ...
local UI = BB.UI
local C = UI.C

local TransferUI = {}
BB.TransferUI = TransferUI

local ROWS, ROW_HEIGHT, LIST_WIDTH = UI.ROWS, UI.ROW_HEIGHT, UI.LIST_WIDTH

-- x is relative to the row, which starts with the check box
local COLUMNS = {
	{key = "kind",  title = "Type",      x = 28,  w = 34},
	{key = "name",  title = "Profile",   x = 64,  w = 120, font = "normal", color = C.text},
	{key = "class", title = "Class",     x = 188, w = 76},
	{key = "char",  title = "Character", x = 268, w = 120},
	{key = "date",  title = "Date",      x = 392, w = 88},
}

---------------------------------------------------------------------
-- Text window shared by export and import
---------------------------------------------------------------------
local function createTextWindow(name, title)
	local w = {}
	w.frame = UI.Window(name, title, 480, 400)

	-- Five lines fit; anything taller would be cut with "..."
	w.info = UI.Text(w.frame, "small", C.dim)
	w.info:SetPoint("TOPLEFT", w.frame, "TOPLEFT", 20, -42)
	w.info:SetWidth(440)
	w.info:SetHeight(70)
	w.info:SetJustifyH("LEFT")
	w.info:SetJustifyV("TOP")

	w.box = UI.TextBox(w.frame, 444, 190)
	w.box:SetPoint("TOPLEFT", w.frame, "TOPLEFT", 18, -118)
	w.edit, w.scroll = w.box.edit, w.box.scroll

	w.status = UI.Text(w.frame, "small", C.bad)
	w.status:SetPoint("TOPLEFT", w.box, "BOTTOMLEFT", 2, -8)
	w.status:SetWidth(440)
	w.status:SetJustifyH("LEFT")

	return w
end

---------------------------------------------------------------------
-- Export window
---------------------------------------------------------------------
function TransferUI:ShowExport(text, numBars, numKeys)
	if not self.export then
		local w = createTextWindow("BarsAndBindsExportFrame", "Export profiles")
		self.export = w

		-- Read only: any edit puts the text back
		w.edit:SetScript("OnTextChanged", function(edit, userInput)
			if userInput then
				edit:SetText(TransferUI.exportText or "")
				edit:HighlightText()
			end
			w.scroll:UpdateScrollChildRect()
		end)
		w.edit:SetScript("OnEditFocusGained", function(edit) edit:HighlightText() end)

		local selectAll = UI.Button(w.frame, "Select all", 120, function()
			w.edit:SetFocus()
			w.edit:HighlightText()
		end)
		selectAll:SetPoint("BOTTOMRIGHT", w.frame, "BOTTOM", -6, 16)

		local close = UI.Button(w.frame, "Close", 120, function() w.frame:Hide() end)
		close:SetPoint("BOTTOMLEFT", w.frame, "BOTTOM", 6, 16)
	end

	local w = self.export
	self.exportText = text
	w.info:SetText(string.format("%d action bar profile(s) and %d key binding profile(s) in a single string. Press Ctrl+C to copy it, then paste it wherever you want to keep it.", numBars, numKeys))
	w.status:SetText("")

	w.frame:Show()
	w.edit:SetText(text)
	w.scroll:SetVerticalScroll(0)
	w.edit:SetFocus()
	w.edit:HighlightText()
end

---------------------------------------------------------------------
-- Import window
---------------------------------------------------------------------
function TransferUI:ApplyImport(data)
	local numBars, numKeys = BB.Transfer:Apply(data)
	BB:Print(string.format("Imported %d action bar profile(s) and %d key binding profile(s).", numBars, numKeys))

	if self.import then
		self.import.edit:SetText("")
		self.import.status:SetText("")
		self.import.frame:Hide()
	end
end

function TransferUI:DoImport()
	local w = self.import
	local data, err = BB.Transfer:Parse(w.edit:GetText())

	if not data then
		w.status:SetText(err)
		return
	end

	w.status:SetText("")
	local collisions = BB.Transfer:CountCollisions(data)
	if collisions > 0 then
		UI.Confirm(string.format("%d profile(s) in that text already exist and will be overwritten. Continue?", collisions), function()
			TransferUI:ApplyImport(data)
		end)
	else
		self:ApplyImport(data)
	end
end

function TransferUI:ShowImport()
	if not self.import then
		local w = createTextWindow("BarsAndBindsImportFrame", "Import profiles")
		self.import = w

		w.info:SetText("Paste an export string below and click Import. Every profile inside it will be added. Action bar profiles saved by another class can only be restored on that class.")

		w.edit:SetScript("OnTextChanged", function()
			w.scroll:UpdateScrollChildRect()
			w.status:SetText("")
		end)

		local import = UI.Button(w.frame, "Import", 120, function() TransferUI:DoImport() end)
		import:SetPoint("BOTTOMRIGHT", w.frame, "BOTTOM", -6, 16)

		local cancel = UI.Button(w.frame, "Cancel", 120, function() w.frame:Hide() end)
		cancel:SetPoint("BOTTOMLEFT", w.frame, "BOTTOM", 6, 16)
	end

	local w = self.import
	w.status:SetText("")
	w.frame:Show()
	w.edit:SetText("")
	w.edit:SetFocus()
end

---------------------------------------------------------------------
-- Tab content
---------------------------------------------------------------------
function TransferUI:CreatePanel(parent)
	local panel = {items = {}, selected = {}}

	local frame = CreateFrame("Frame", nil, parent)
	frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, -72)
	frame:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -20, 36)
	panel.frame = frame

	local label = UI.Text(frame, "normal", C.text)
	label:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, 0)
	label:SetText("Select the profiles to export")

	UI.CreateHeaders(frame, 1, -22, COLUMNS)

	local count = UI.Text(frame, "small", C.dim)
	local exportButton

	local function updateButtons()
		local n = 0
		for _ in pairs(panel.selected) do n = n + 1 end
		count:SetText(n .. " selected")
		if n > 0 then exportButton:Enable() else exportButton:Disable() end
	end

	local list = UI.List(frame, {
		rows = ROWS, rowHeight = ROW_HEIGHT, width = LIST_WIDTH,
		createRow = function(row)
			-- The whole row is clickable; the check box is only the indicator
			row.check = UI.Check(row, 14)
			row.check:SetPoint("LEFT", row, "LEFT", 8, 0)
			row.check:EnableMouse(false)

			UI.CreateCells(row, COLUMNS)

			row:SetScript("OnClick", function(self)
				if self.item then
					local id = self.item.id
					panel.selected[id] = (not panel.selected[id]) and true or nil
					self.check:SetChecked(panel.selected[id] and 1 or nil)
					updateButtons()
				end
			end)
			row:SetScript("OnEnter", UI.ShowItemTooltip)
			row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		end,
		updateRow = function(row, item)
			UI.SetCells(row, item)
			row.check:SetChecked(panel.selected[item.id] and 1 or nil)
		end,
	})
	list:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -38)
	list.empty:SetText("No profiles saved yet.")
	panel.list = list

	panel.refresh = function()
		panel.items = BB.Transfer:GetAvailable()

		-- Forget selections of profiles that no longer exist
		local valid = {}
		for _, item in ipairs(panel.items) do valid[item.id] = true end
		for id in pairs(panel.selected) do
			if not valid[id] then panel.selected[id] = nil end
		end

		list:SetData(panel.items)
		updateButtons()
	end

	local selectAll = UI.Button(frame, "Select all", 105, function()
		for _, item in ipairs(panel.items) do panel.selected[item.id] = true end
		panel.refresh()
	end)
	selectAll:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -12)

	local selectNone = UI.Button(frame, "Select none", 105, function()
		for id in pairs(panel.selected) do panel.selected[id] = nil end
		panel.refresh()
	end)
	selectNone:SetPoint("LEFT", selectAll, "RIGHT", 6, 0)

	count:SetPoint("LEFT", selectNone, "RIGHT", 12, 0)

	exportButton = UI.Button(frame, "Export selected", 165, function()
		local chosen = {}
		for _, item in ipairs(panel.items) do
			if panel.selected[item.id] then table.insert(chosen, item) end
		end
		if #chosen == 0 then return end

		local text, numBars, numKeys = BB.Transfer:Export(chosen)
		TransferUI:ShowExport(text, numBars, numKeys)
	end)
	exportButton:SetPoint("TOPLEFT", selectAll, "BOTTOMLEFT", 0, -10)

	local importButton = UI.Button(frame, "Import...", 165, function() TransferUI:ShowImport() end)
	importButton:SetPoint("LEFT", exportButton, "RIGHT", 10, 0)

	local note = UI.Note(frame, "All the selected profiles go into one single text. Importing that text adds every profile inside it; profiles with the same name are replaced after asking you first.", LIST_WIDTH)
	note:SetPoint("TOPLEFT", exportButton, "BOTTOMLEFT", 0, -16)

	return panel
end

--[[
	Widgets and palette. Everything is drawn with one flat backdrop (plain
	texture, 1 px border): no Blizzard templates. Colors live only in UI.C.
]]
local addonName, BB = ...

local UI = {}
BB.UI = UI

local FLAT = "Interface\\Buttons\\WHITE8X8"
local floor, max, min = math.floor, math.max, math.min

local C = {
	bg     = {0.06, 0.06, 0.07, 0.98},
	panel  = {0.11, 0.11, 0.12, 1},
	panel2 = {0.15, 0.15, 0.17, 1},
	field  = {0.04, 0.04, 0.05, 1},
	border = {0.28, 0.28, 0.31, 1},
	hover  = {0.22, 0.22, 0.25, 1},
	gold   = {1, 0.82, 0, 1},
	text   = {0.92, 0.92, 0.92, 1},
	dim    = {0.55, 0.55, 0.58, 1},
	good   = {0.3, 1, 0.3, 1},
	bad    = {1, 0.4, 0.3, 1},
}
UI.C = C

---------------------------------------------------------------------
-- Basics
---------------------------------------------------------------------
function UI.Hex(c)
	return string.format("%02x%02x%02x", floor(c[1] * 255 + 0.5), floor(c[2] * 255 + 0.5), floor(c[3] * 255 + 0.5))
end

function UI.Color(text, c)
	return "|cff" .. UI.Hex(c) .. text .. "|r"
end

function UI.Flat(frame, bg, border)
	bg, border = bg or C.panel, border or C.border
	frame:SetBackdrop({
		bgFile = FLAT, edgeFile = FLAT, edgeSize = 1,
		insets = {left = 1, right = 1, top = 1, bottom = 1},
	})
	frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
	frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
end

-- Own font objects: changing one here changes every window
local function makeFont(name, size, color)
	local font = CreateFont(name)
	font:SetFont(STANDARD_TEXT_FONT, size, "")
	font:SetTextColor(color[1], color[2], color[3], color[4] or 1)
	return font
end

UI.Fonts = {
	normal = makeFont("BarsAndBindsFontNormal", 12, C.text),
	small  = makeFont("BarsAndBindsFontSmall", 11, C.dim),
	title  = makeFont("BarsAndBindsFontTitle", 14, C.gold),
}

function UI.Text(parent, font, color, layer)
	local fs = parent:CreateFontString(nil, layer or "ARTWORK")
	fs:SetFontObject(UI.Fonts[font or "normal"])
	color = color or C.text
	fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
	return fs
end

-- Gray explanation under an option
function UI.Note(parent, text, width)
	local note = UI.Text(parent, "small", C.dim)
	if width then note:SetWidth(width) end
	note:SetJustifyH("LEFT")
	note:SetJustifyV("TOP")
	note:SetText(text)
	return note
end

-- Framed group with a gold title
function UI.Box(parent, title, width, height)
	local box = CreateFrame("Frame", nil, parent)
	if width then box:SetWidth(width) end
	if height then box:SetHeight(height) end
	UI.Flat(box, C.panel, C.border)

	if title then
		box.title = UI.Text(box, "normal", C.gold)
		box.title:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -9)
		box.title:SetText(title)
	end
	return box
end

---------------------------------------------------------------------
-- Button (also the tabs: SetSelected marks the active one)
---------------------------------------------------------------------
local function paintButton(b)
	local bg, text = C.panel2, C.text

	if not b:IsEnabled() then
		bg, text = C.panel, C.dim
	elseif b.isDown then
		bg = C.field
	elseif b.isHover then
		bg = C.hover
	end
	if b.isSelected then text = C.gold end

	b:SetBackdropColor(bg[1], bg[2], bg[3], 1)
	b.label:SetTextColor(text[1], text[2], text[3], 1)

	if b.isSelected then b.accent:Show() else b.accent:Hide() end
end

function UI.Button(parent, text, width, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(width)
	b:SetHeight(22)
	UI.Flat(b, C.panel2, C.border)

	b.label = UI.Text(b, "normal", C.text, "OVERLAY")
	b.label:SetPoint("CENTER", b, "CENTER", 0, 0)

	b.accent = b:CreateTexture(nil, "OVERLAY")
	b.accent:SetTexture(FLAT)
	b.accent:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
	b.accent:SetHeight(2)
	b.accent:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
	b.accent:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)

	b.SetText = function(self, value) self.label:SetText(value) end
	b.GetText = function(self) return self.label:GetText() end
	b.SetSelected = function(self, flag)
		self.isSelected = flag and true or false
		paintButton(self)
	end

	b:SetScript("OnEnter", function(self) self.isHover = true paintButton(self) end)
	b:SetScript("OnLeave", function(self) self.isHover, self.isDown = false, false paintButton(self) end)
	b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then self.isDown = true paintButton(self) end end)
	b:SetScript("OnMouseUp", function(self) self.isDown = false paintButton(self) end)
	if onClick then b:SetScript("OnClick", onClick) end

	hooksecurefunc(b, "Enable", paintButton)
	hooksecurefunc(b, "Disable", paintButton)

	b:SetText(text or "")
	paintButton(b)
	return b
end

---------------------------------------------------------------------
-- Check box
---------------------------------------------------------------------
function UI.Check(parent, size)
	size = size or 16
	local box = CreateFrame("CheckButton", nil, parent)
	box:SetWidth(size)
	box:SetHeight(size)
	UI.Flat(box, C.field, C.border)

	box:SetCheckedTexture(FLAT)
	local mark = box:GetCheckedTexture()
	mark:ClearAllPoints()
	mark:SetPoint("TOPLEFT", box, "TOPLEFT", 4, -4)
	mark:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -4, 4)
	mark:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)

	box:SetHighlightTexture(FLAT, "ADD")
	box:GetHighlightTexture():SetVertexColor(C.hover[1], C.hover[2], C.hover[3], 0.4)

	box.SetLabel = function(self, value)
		if not self.label then
			self.label = UI.Text(self, "normal", C.text)
			self.label:SetPoint("LEFT", self, "RIGHT", 8, 0)
		end
		self.label:SetText(value)
		self:SetHitRectInsets(0, -(self.label:GetStringWidth() + 8), 0, 0)
	end
	return box
end

---------------------------------------------------------------------
-- Edit box (single line)
---------------------------------------------------------------------
function UI.EditBox(parent, width, height)
	local edit = CreateFrame("EditBox", nil, parent)
	edit:SetWidth(width)
	edit:SetHeight(height or 24)
	UI.Flat(edit, C.field, C.border)
	edit:SetFontObject(UI.Fonts.normal)
	edit:SetTextInsets(6, 6, 0, 0)
	edit:SetAutoFocus(false)

	edit:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(C.gold[1], C.gold[2], C.gold[3], 1) end)
	edit:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 1) end)
	return edit
end

---------------------------------------------------------------------
-- Scroll bar: draggable thumb, click on the track pages.
-- Update(total, visible, offset) positions it; onScroll(value) is called
-- when the user moves it. It hides itself when nothing can scroll.
---------------------------------------------------------------------
function UI.ScrollBar(parent, height, onScroll)
	local bar = CreateFrame("Frame", nil, parent)
	bar:SetWidth(8)
	bar:SetHeight(height)
	UI.Flat(bar, C.field, C.border)
	bar:EnableMouse(true)

	local thumb = CreateFrame("Frame", nil, bar)
	thumb:SetWidth(6)
	thumb:EnableMouse(true)
	UI.Flat(thumb, C.panel2, C.border)
	bar.thumb = thumb

	local total, visible, offset = 0, 0, 0

	local function range() return total - visible end
	local function thumbHeight() return max(16, (height - 2) * visible / total) end

	function bar:Update(newTotal, newVisible, newOffset)
		total, visible, offset = newTotal, newVisible, newOffset
		if total <= visible then
			self:Hide()
			return
		end
		self:Show()

		local h = thumbHeight()
		thumb:SetHeight(h)
		thumb:ClearAllPoints()
		thumb:SetPoint("TOP", self, "TOP", 0, -1 - (height - 2 - h) * min(1, offset / range()))
	end

	local function stopDrag()
		bar:SetScript("OnUpdate", nil)
		thumb:SetBackdropColor(C.panel2[1], C.panel2[2], C.panel2[3], 1)
	end

	thumb:SetScript("OnMouseDown", function(self)
		local scale = self:GetEffectiveScale()
		local startY = select(2, GetCursorPosition()) / scale
		local startOffset = offset
		self:SetBackdropColor(C.hover[1], C.hover[2], C.hover[3], 1)

		-- Only runs while the thumb is being dragged
		bar:SetScript("OnUpdate", function()
			if not IsMouseButtonDown("LeftButton") then
				stopDrag()
				return
			end
			local travel = height - 2 - thumbHeight()
			if travel <= 0 then return end
			local y = select(2, GetCursorPosition()) / scale
			onScroll(max(0, min(range(), startOffset + (startY - y) / travel * range())))
		end)
	end)
	thumb:SetScript("OnMouseUp", stopDrag)
	bar:SetScript("OnHide", stopDrag)

	bar:SetScript("OnMouseDown", function(self)
		local y = select(2, GetCursorPosition()) / self:GetEffectiveScale()
		if y > thumb:GetTop() then
			onScroll(max(0, offset - visible))
		else
			onScroll(min(range(), offset + visible))
		end
	end)

	return bar
end

---------------------------------------------------------------------
-- List row: striped, hover, selected (gold mark on the left)
---------------------------------------------------------------------
function UI.Row(parent, width, height, index)
	local row = CreateFrame("Button", nil, parent)
	row:SetWidth(width)
	row:SetHeight(height)

	local shade = (index % 2 == 0) and C.panel or C.field
	local bg = row:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(row)
	bg:SetTexture(FLAT)
	bg:SetVertexColor(shade[1], shade[2], shade[3], 1)

	local selected = row:CreateTexture(nil, "BORDER")
	selected:SetAllPoints(row)
	selected:SetTexture(FLAT)
	selected:SetVertexColor(C.panel2[1], C.panel2[2], C.panel2[3], 1)
	selected:Hide()

	local mark = row:CreateTexture(nil, "ARTWORK")
	mark:SetTexture(FLAT)
	mark:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
	mark:SetWidth(2)
	mark:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
	mark:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	mark:Hide()

	row:SetHighlightTexture(FLAT, "ADD")
	row:GetHighlightTexture():SetVertexColor(C.hover[1], C.hover[2], C.hover[3], 0.5)

	row.SetSelected = function(self, flag)
		if flag then selected:Show() mark:Show() else selected:Hide() mark:Hide() end
	end
	return row
end

---------------------------------------------------------------------
-- List with its own scroll. Rows are created once and reused.
--   cfg: rows, rowHeight, width, createRow(row, i), updateRow(row, item)
--   list:SetData(items)  list:Refresh()  list.empty (text when there is no data)
---------------------------------------------------------------------
function UI.List(parent, cfg)
	local count, rowHeight = cfg.rows, cfg.rowHeight

	local list = CreateFrame("Frame", nil, parent)
	list:SetWidth(cfg.width)
	list:SetHeight(count * rowHeight + 2)
	UI.Flat(list, C.field, C.border)
	list:EnableMouseWheel(true)

	list.rows, list.data, list.offset = {}, {}, 0

	local function wheel(_, delta) list:SetOffset(list.offset - delta) end
	list:SetScript("OnMouseWheel", wheel)

	local bar = UI.ScrollBar(list, count * rowHeight, function(value) list:SetOffset(floor(value + 0.5)) end)
	bar:SetPoint("TOPRIGHT", list, "TOPRIGHT", -1, -1)

	local rowWidth = cfg.width - 12
	for i = 1, count do
		local row = UI.Row(list, rowWidth, rowHeight, i)
		row:SetPoint("TOPLEFT", list, "TOPLEFT", 1, -1 - (i - 1) * rowHeight)
		row:EnableMouseWheel(true)
		row:SetScript("OnMouseWheel", wheel)
		if cfg.createRow then cfg.createRow(row, i) end
		list.rows[i] = row
	end

	list.empty = UI.Text(list, "normal", C.dim)
	list.empty:SetPoint("CENTER", list, "CENTER", 0, 0)

	function list:Refresh()
		for i = 1, count do
			local row = self.rows[i]
			local item = self.data[self.offset + i]
			if item then
				row.item = item
				cfg.updateRow(row, item)
				row:Show()
			else
				row.item = nil
				row:Hide()
			end
		end

		if #self.data == 0 then self.empty:Show() else self.empty:Hide() end
		bar:Update(#self.data, count, self.offset)
	end

	function list:SetOffset(value)
		value = max(0, min(max(0, #self.data - count), value))
		if value ~= self.offset then
			self.offset = value
			self:Refresh()
		end
	end

	function list:SetData(data)
		self.data = data
		self.offset = min(self.offset, max(0, #data - count))
		self:Refresh()
	end

	return list
end

---------------------------------------------------------------------
-- Multi line text with its own scroll (export / import)
---------------------------------------------------------------------
function UI.TextBox(parent, width, height)
	local box = CreateFrame("Frame", nil, parent)
	box:SetWidth(width)
	box:SetHeight(height)
	UI.Flat(box, C.field, C.border)

	local visible = height - 8

	local scroll = CreateFrame("ScrollFrame", nil, box)
	scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 4, -4)
	scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -16, 4)

	local edit = CreateFrame("EditBox", nil, scroll)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetFontObject(UI.Fonts.normal)
	edit:SetWidth(width - 24)
	edit:SetHeight(visible)
	edit:SetMaxLetters(0)
	scroll:SetScrollChild(edit)

	local bar = UI.ScrollBar(box, visible, function(value) scroll:SetVerticalScroll(value) end)
	bar:SetPoint("TOPRIGHT", box, "TOPRIGHT", -4, -4)

	scroll:SetScript("OnScrollRangeChanged", function(self, _, yRange)
		bar:Update(yRange + visible, visible, self:GetVerticalScroll())
	end)
	scroll:SetScript("OnVerticalScroll", function(self, offset)
		bar:Update(self:GetVerticalScrollRange() + visible, visible, offset)
	end)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		self:SetVerticalScroll(max(0, min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - delta * 24)))
	end)

	-- Keep the cursor in view while typing or pasting
	edit:SetScript("OnCursorChanged", function(self, x, y, w, h)
		y = -y
		local offset = scroll:GetVerticalScroll()
		if y < offset then
			scroll:SetVerticalScroll(y)
		else
			y = y + h - scroll:GetHeight()
			if y > offset then scroll:SetVerticalScroll(y) end
		end
	end)
	edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

	box:EnableMouse(true)
	box:SetScript("OnMouseDown", function() edit:SetFocus() end)

	box.scroll, box.edit = scroll, edit
	return box
end

---------------------------------------------------------------------
-- Window: draggable, title bar, closes with ESC
---------------------------------------------------------------------
function UI.Window(name, title, width, height)
	local f = CreateFrame("Frame", name, UIParent)
	f:SetWidth(width)
	f:SetHeight(height)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	UI.Flat(f, C.bg, C.border)
	f:Hide()

	local bar = f:CreateTexture(nil, "BACKGROUND")
	bar:SetTexture(FLAT)
	bar:SetVertexColor(C.panel[1], C.panel[2], C.panel[3], 1)
	bar:SetHeight(28)
	bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)

	local line = f:CreateTexture(nil, "BORDER")
	line:SetTexture(FLAT)
	line:SetVertexColor(C.border[1], C.border[2], C.border[3], 1)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
	line:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)

	f.title = UI.Text(f, "title", C.gold)
	f.title:SetPoint("LEFT", bar, "LEFT", 12, 0)
	f.title:SetText(title)

	local close = UI.Button(f, "x", 22, function() f:Hide() end)
	close:SetHeight(20)
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -5, -4)

	table.insert(UISpecialFrames, name)
	return f
end

---------------------------------------------------------------------
-- Dialogs: Confirm(text, onAccept) and Prompt(text, initial, onAccept)
---------------------------------------------------------------------
local dialog

local function getDialog()
	if dialog then return dialog end

	local d = UI.Window("BarsAndBindsDialog", "Bars & Binds", 340, 150)
	d:SetFrameStrata("FULLSCREEN_DIALOG")

	d.text = UI.Text(d, "normal", C.text)
	d.text:SetPoint("TOPLEFT", d, "TOPLEFT", 16, -42)
	d.text:SetWidth(308)
	d.text:SetHeight(40)
	d.text:SetJustifyH("LEFT")
	d.text:SetJustifyV("TOP")

	d.edit = UI.EditBox(d, 308, 24)
	d.edit:SetPoint("TOPLEFT", d, "TOPLEFT", 16, -86)

	local function accept()
		local callback, value = d.onAccept, d.edit:GetText()
		d:Hide()
		if callback then callback(value) end
	end

	d.accept = UI.Button(d, "OK", 100, accept)
	d.accept:SetPoint("BOTTOMRIGHT", d, "BOTTOM", -4, 14)
	d.cancel = UI.Button(d, "Cancel", 100, function() d:Hide() end)
	d.cancel:SetPoint("BOTTOMLEFT", d, "BOTTOM", 4, 14)

	d.edit:SetScript("OnEnterPressed", accept)
	d.edit:SetScript("OnEscapePressed", function() d:Hide() end)

	dialog = d
	return d
end

function UI.Confirm(text, onAccept)
	local d = getDialog()
	d.onAccept = onAccept
	d.text:SetText(text)
	d.edit:Hide()
	d:SetHeight(120)
	d.accept:SetText("Yes")
	d.cancel:SetText("No")
	d:Show()
end

function UI.Prompt(text, initial, onAccept)
	local d = getDialog()
	d.onAccept = onAccept
	d.text:SetText(text)
	d.edit:Show()
	d.edit:SetText(initial or "")
	d:SetHeight(150)
	d.accept:SetText("OK")
	d.cancel:SetText("Cancel")
	d:Show()
	d.edit:SetFocus()
	d.edit:HighlightText()
end

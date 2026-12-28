--[[
	Core: namespace, saved variables, callbacks, shared helpers.
	The UI only uses BB.Bars / BB.Keys and listens to BB:RegisterCallback with
	"LOADED", "BARS_CHANGED" and "KEYS_CHANGED".
]]
local addonName, BB = ...
_G.BarsAndBinds = BB

BB.version = GetAddOnMetadata(addonName, "Version") or "1.0"

local L = setmetatable(BB.locals or {}, {__index = function(_, key) return key end})
BB.L = L

local defaults = {
	meta = {},               -- meta[profileId] = {char=, class=, date=}
	bars = {
		macro = true,        -- recreate missing macros on restore
		checkCount = true,   -- check the item is in the bags before restoring it
		restoreRank = true,  -- restore the highest rank of a spell
		spellSubs = {},      -- linked spells
		sets = {},           -- sets[CLASS][profile] = { [slot] = entry }
	},
	keys = {
		sets = {},           -- sets[profile] = { {command=, key1=, key2=}, ... }
	},
}

local function copyDefaults(src, dst)
	for key, value in pairs(src) do
		if type(value) == "table" then
			if type(dst[key]) ~= "table" then dst[key] = {} end
			copyDefaults(value, dst[key])
		elseif dst[key] == nil then
			dst[key] = value
		end
	end
end

-- Callbacks
local callbacks = {}

function BB:RegisterCallback(event, func)
	callbacks[event] = callbacks[event] or {}
	table.insert(callbacks[event], func)
end

function BB:Fire(event, ...)
	if callbacks[event] then
		for _, func in ipairs(callbacks[event]) do
			func(event, ...)
		end
	end
end

-- Helpers
function BB:Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage(BB.UI.Color("Bars & Binds", BB.UI.C.gold) .. ": " .. msg)
end

-- Profile names are case insensitive
function BB:NormalizeName(name)
	return string.lower(strtrim(name or ""))
end

function BB.SortedKeys(tbl)
	local list = {}
	for key in pairs(tbl) do
		table.insert(list, key)
	end
	table.sort(list)
	return list
end

-- Profile metadata (who saved it, with which class, and when)
-- ids: "bars:<CLASS>:<name>"  /  "keys:<name>"
function BB:ProfileId(kind, class, name)
	if kind == "bars" then
		return "bars:" .. tostring(class) .. ":" .. name
	end
	return "keys:" .. name
end

function BB:NewMeta()
	return {
		char = UnitName("player") .. "-" .. GetRealmName(),
		class = self.playerClass,
		date = time(),
	}
end

function BB:GetMeta(id)
	return self.db.meta[id]
end

function BB:SetMeta(id, meta)
	self.db.meta[id] = meta
end

function BB:MoveMeta(oldId, newId)
	self.db.meta[newId] = self.db.meta[oldId]
	self.db.meta[oldId] = nil
end

-- Class name painted with its class color ("?" when unknown)
function BB:FormatClass(class)
	if not class then
		return BB.UI.Color("?", BB.UI.C.dim)
	end
	local text = L[class]
	local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if color then
		local function byte(v) return math.floor(v * 255 + 0.5) end
		return string.format("|cff%02x%02x%02x%s|r", byte(color.r), byte(color.g), byte(color.b), text)
	end
	return text
end

function BB:FormatDate(timestamp, withTime)
	return date(withTime and "%d/%m/%Y %H:%M" or "%d/%m/%Y", timestamp)
end

-- Init
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, name)
	if name ~= addonName then return end
	self:UnregisterEvent("ADDON_LOADED")

	BarsAndBindsDB = BarsAndBindsDB or {}
	copyDefaults(defaults, BarsAndBindsDB)

	BB.db = BarsAndBindsDB
	BB.playerClass = select(2, UnitClass("player"))
	BB:Fire("LOADED")
end)

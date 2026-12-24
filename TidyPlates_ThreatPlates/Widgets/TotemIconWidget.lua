---------------
-- Totem Icon Widget
---------------

local path = "Interface\\Addons\\TidyPlates_ThreatPlates\\Widgets\\TotemIconWidget\\"

-- Mists of Pandaria totems (no ranks)
TPtotemIDs = {
	-- spell id, key, color of the menu entry
	{8177, "A1", "b8d1ff"}, -- Grounding Totem
	{120668, "A2", "b8d1ff"}, -- Stormlash Totem
	{108273, "A3", "b8d1ff"}, -- Windwalk Totem
	{98008, "A4", "b8d1ff"}, -- Spirit Link Totem
	{108269, "A5", "b8d1ff"}, -- Capacitor Totem
	{2062, "E1", "ffb31f"}, -- Earth Elemental Totem
	{2484, "E2", "ffb31f"}, -- Earthbind Totem
	{51485, "E3", "ffb31f"}, -- Earthgrab Totem
	{108270, "E4", "ffb31f"}, -- Stone Bulwark Totem
	{8143, "E5", "ffb31f"}, -- Tremor Totem
	{2894, "F1", "ff8f8f"}, -- Fire Elemental Totem
	{8190, "F2", "ff8f8f"}, -- Magma Totem
	{3599, "F3", "ff8f8f"}, -- Searing Totem
	{5394, "W1", "2b76ff"}, -- Healing Stream Totem
	{16190, "W2", "2b76ff"}, -- Mana Tide Totem
	{108280, "W3", "2b76ff"} -- Healing Tide Totem
}
TPtotemList = {}
for _, t in ipairs(TPtotemIDs) do
	local name = GetSpellInfo(t[1])
	if name then
		TPtotemList[name] = t[2]
	end
end

local function UpdateTotemIconWidget(self, unit)
	local totem = TPtotemList[unit.name]
	local db = TidyPlatesThreat.db.profile
	if totem and db.totemWidget.ON and db.totemSettings[totem][3] then
		self.Icon:SetTexture(path .. db.totemSettings[totem][7] .. "\\" .. totem)
		self:Show()
	else
		self:Hide()
	end
end

local function CreateTotemIconWidget(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetWidth(64)
	frame:SetHeight(64)
	frame.Icon = frame:CreateTexture(nil, "OVERLAY")
	frame.Icon:SetPoint("CENTER", frame)
	frame.Icon:SetAllPoints(frame)
	frame:Hide()
	frame.Update = UpdateTotemIconWidget
	return frame
end

ThreatPlatesWidgets.CreateTotemIconWidget = CreateTotemIconWidget
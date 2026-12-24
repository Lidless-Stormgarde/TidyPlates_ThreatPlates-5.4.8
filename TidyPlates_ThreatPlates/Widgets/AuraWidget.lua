-----------------------------------------------------------------------------
-- DoTs, crowd control and HoTs on nameplates (aura widget of the Grimfall edition, for 5.4.8)
-- Own copy, so the widget of Tidy Plates stays untouched for its other themes.
-----------------------------------------------------------------------------
ThreatPlatesAuras = {}
local ShortName = ThreatPlatesCompat.ShortName

local GetSpellInfo = GetSpellInfo
local PolledHideIn = TidyPlatesWidgets.PolledHideIn
local AuraMonitor = CreateFrame("Frame")

-- TODO: keep an eye on weak tables.
local WidgetList = setmetatable({}, {__mode = "kv"})
local WidgetGUID = {}

local UpdateWidget
local SetBlinking
local MaximumDisplayableDebuffs = 6

local AURA_TARGET_HOSTILE = 1
local AURA_TARGET_FRIENDLY = 2

local AURA_TYPE_BUFF = 1
local AURA_TYPE_DEBUFF = 6

local AURA_TYPE = {
	["Buff"] = 1,
	["Curse"] = 2,
	["Disease"] = 3,
	["Magic"] = 4,
	["Poison"] = 5,
	["Debuff"] = 6
}

-- Friendly auras (buffs / debuffs on friendly players) are off unless the theme
-- sets ThreatPlatesAuras.AllowFriendlyAuras to a function returning true.
local function FriendlyAurasAllowed()
	local f = ThreatPlatesAuras.AllowFriendlyAuras
	return f and f() and true or false
end

local function GetAuraWidgetByGUID(guid)
	if guid then
		return WidgetGUID[guid]
	end
end

local function IsAuraShown(widget, aura)
	if widget and widget.IsShown then
		for i = 1, 6 do
			if widget.AuraIconFrames[i] and widget.AuraIconFrames[i]:IsShown() then
				return true
			end
		end
	end
end

local RaidIconBit = {
	["STAR"] = 0x00000001,
	["CIRCLE"] = 0x00000002,
	["DIAMOND"] = 0x00000004,
	["TRIANGLE"] = 0x00000008,
	["MOON"] = 0x00000010,
	["SQUARE"] = 0x00000020,
	["CROSS"] = 0x00000040,
	["SKULL"] = 0x00000080
}

local RaidIconIndex = {
	"STAR",
	"CIRCLE",
	"DIAMOND",
	"TRIANGLE",
	"MOON",
	"SQUARE",
	"CROSS",
	"SKULL"
}

-- TODO: keep an eye on weak tables.
local ByRaidIcon = {}
local ByName = {}

-----------------------------------------------------
-- Default Filter
-----------------------------------------------------
local function DefaultFilterFunction(debuff)
	return (debuff.duration < 600)
end

-----------------------------------------------------
-- Update Via Search
-----------------------------------------------------

local function FindWidgetByGUID(guid)
	return WidgetGUID[guid]
end

local function FindWidgetByName(SearchFor)
	for widget in pairs(WidgetList) do
		if ShortName(widget.unit.name) == SearchFor then
			return widget
		end
	end
end

local function FindWidgetByIcon(raidicon)
	for widget in pairs(WidgetList) do
		if widget.unit.isMarked and widget.unit.raidIcon == raidicon then
			return widget
		end
	end
end

local function CallForWidgetUpdate(guid, raidicon, name)
	local widget

	if guid then
		widget = FindWidgetByGUID(guid)
	end

	if not widget and name then
		widget = FindWidgetByName(name)
	end

	if not widget and raidicon then
		widget = FindWidgetByIcon(raidicon)
	end

	if widget then
		UpdateWidget(widget)
	end
end

-----------------------------------------------------
-- Aura Durations
-----------------------------------------------------
local CachedAuraDurations = {}

local function GetSpellDuration(spellid)
	if spellid then
		return CachedAuraDurations[spellid]
	end
end

local function SetSpellDuration(spellid, duration)
	if spellid then
		CachedAuraDurations[spellid] = duration
	end
end

-----------------------------------------------------
-- Aura Instances
-----------------------------------------------------

-- TODO: keep an eye on weak tables.
local Aura_List = {} -- Two Dimensional
local Aura_Spellid = {}
local Aura_Expiration = {}
local Aura_Stacks = {}
local Aura_Caster = {}
local Aura_Duration = {}
local Aura_Texture = {}
local Aura_Type = {}
local Aura_Target = {}

local function SetAuraInstance(guid, spellid, expiration, stacks, caster, duration, texture, auratype, auratarget)
	if guid and spellid and caster and texture then
		local aura_id = spellid .. (tostring(caster or "UNKNOWN_CASTER"))
		local aura_instance_id = guid .. aura_id
		Aura_List[guid] = Aura_List[guid] or {}
		Aura_List[guid][aura_id] = aura_instance_id
		Aura_Spellid[aura_instance_id] = spellid
		Aura_Expiration[aura_instance_id] = expiration
		Aura_Stacks[aura_instance_id] = stacks
		Aura_Caster[aura_instance_id] = caster
		Aura_Duration[aura_instance_id] = duration
		Aura_Texture[aura_instance_id] = texture
		Aura_Type[aura_instance_id] = auratype
		Aura_Target[aura_instance_id] = auratarget
	end
end

local function GetAuraInstance(guid, aura_id)
	if guid and aura_id then
		local aura_instance_id = guid .. aura_id
		local spellid, expiration, stacks, caster, duration, texture, auratype, auratarget
		spellid = Aura_Spellid[aura_instance_id]
		expiration = Aura_Expiration[aura_instance_id]
		stacks = Aura_Stacks[aura_instance_id]
		caster = Aura_Caster[aura_instance_id]
		duration = Aura_Duration[aura_instance_id]
		texture = Aura_Texture[aura_instance_id]
		auratype = Aura_Type[aura_instance_id]
		auratarget = Aura_Target[aura_instance_id]
		return spellid, expiration, stacks, caster, duration, texture, auratype, auratarget
	end
end

local function WipeAuraList(guid)
	if guid and Aura_List[guid] then
		local unit_aura_list = Aura_List[guid]
		for aura_id, aura_instance_id in pairs(unit_aura_list) do
			Aura_Spellid[aura_instance_id] = nil
			Aura_Expiration[aura_instance_id] = nil
			Aura_Stacks[aura_instance_id] = nil
			Aura_Caster[aura_instance_id] = nil
			Aura_Duration[aura_instance_id] = nil
			Aura_Texture[aura_instance_id] = nil
			Aura_Type[aura_instance_id] = nil
			Aura_Target[aura_instance_id] = nil
			unit_aura_list[aura_id] = nil
		end
	end
end

local function GetAuraList(guid)
	if guid and Aura_List[guid] then
		return Aura_List[guid]
	end
end

local function RemoveAuraInstance(guid, spellid, caster)
	if guid and spellid and Aura_List[guid] then
		local aura_instance_id = tostring(guid) .. tostring(spellid) .. (tostring(caster or "UNKNOWN_CASTER"))
		local aura_id = spellid .. (tostring(caster or "UNKNOWN_CASTER"))
		if Aura_List[guid][aura_id] then
			Aura_Spellid[aura_instance_id] = nil
			Aura_Expiration[aura_instance_id] = nil
			Aura_Stacks[aura_instance_id] = nil
			Aura_Caster[aura_instance_id] = nil
			Aura_Duration[aura_instance_id] = nil
			Aura_Texture[aura_instance_id] = nil
			Aura_Type[aura_instance_id] = nil
			Aura_Target[aura_instance_id] = nil
			Aura_List[guid][aura_id] = nil
		end
	end
end

local function CleanAuraLists() -- removes expired auras
	local currentTime = GetTime()
	for guid, instance_list in pairs(Aura_List) do
		local active = 0
		for aura_id, aura_instance_id in pairs(instance_list) do
			local expiration = Aura_Expiration[aura_instance_id]
			if expiration and expiration < currentTime then
				instance_list[aura_id] = nil
				Aura_Spellid[aura_instance_id] = nil
				Aura_Expiration[aura_instance_id] = nil
				Aura_Stacks[aura_instance_id] = nil
				Aura_Caster[aura_instance_id] = nil
				Aura_Duration[aura_instance_id] = nil
				Aura_Texture[aura_instance_id] = nil
				Aura_Type[aura_instance_id] = nil
				Aura_Target[aura_instance_id] = nil
			else
				active = active + 1
			end
		end
		if active == 0 then
			Aura_List[guid] = nil
		end
	end
end

-----------------------------------------------------
-- Aura Updating Via UnitID (Via UnitDebuff API function and UNIT_AURA events)
-----------------------------------------------------

local function UpdateAurasByUnitID(unitid)
	-- Limit to enemies, for now
	local unitType
	if UnitIsFriend("player", unitid) then
		unitType = AURA_TARGET_FRIENDLY
	else
		unitType = AURA_TARGET_HOSTILE
	end
	if unitType == AURA_TARGET_FRIENDLY and not FriendlyAurasAllowed() then
		return
	end -- Filter

	-- Check the UnitIDs Debuffs
	local guid = UnitGUID(unitid)
	-- Reset Auras for a guid
	WipeAuraList(guid)
	-- Debuffs
	for index = 1, 32 do
		local name, _, texture, count, dispelType, duration, expirationTime, unitCaster, _, _, spellid =
			UnitDebuff(unitid, index)
		if not name then
			break
		end
		SetSpellDuration(spellid, duration)
		SetAuraInstance(guid, spellid, expirationTime, count, UnitGUID(unitCaster or "") or "UNKNOWN", duration, texture, AURA_TYPE[dispelType or "Debuff"], unitType)
	end

	-- Buffs (Only for friendly units)
	if unitType == AURA_TARGET_FRIENDLY then
		for index = 1, 32 do
			local name, _, texture, count, dispelType, duration, expirationTime, unitCaster, _, _, spellid =
				UnitBuff(unitid, index)
			if not name then
				break
			end
			SetSpellDuration(spellid, duration)
			SetAuraInstance(guid, spellid, expirationTime, count, UnitGUID(unitCaster or "") or "UNKNOWN", duration, texture, AURA_TYPE_BUFF, AURA_TARGET_FRIENDLY)
		end
	end

	local raidicon, name
	if UnitPlayerControlled(unitid) then
		name = UnitName(unitid)
		if name and guid then
			ByName[name] = guid
		end
	end
	raidicon = RaidIconIndex[GetRaidTargetIndex(unitid) or ""]
	if raidicon then
		ByRaidIcon[raidicon] = guid
	end

	CallForWidgetUpdate(guid, raidicon, name)
end

-- your target is read directly (UNIT_AURA follows the combat log); others come from the combat log
local function UpdateAuraByLookup(guid)
	if guid == UnitGUID("target") then
		UpdateAurasByUnitID("target")
		return true
	end
	return false
end

-----------------------------------------------------
-- Aura Updating Via Combat Log
-----------------------------------------------------

local function CombatLog_ApplyAura(...)
	local timestamp, sourceGUID, destGUID, destName, spellid = ...
	local duration = GetSpellDuration(spellid)
	local _, _, texture = GetSpellInfo(spellid)
	SetAuraInstance(destGUID, spellid, GetTime() + (duration or 0), 1, sourceGUID, duration, texture, AURA_TYPE_DEBUFF, AURA_TARGET_HOSTILE)
end

local function CombatLog_RemoveAura(...)
	local timestamp, sourceGUID, destGUID, destName, spellid = ...
	RemoveAuraInstance(destGUID, spellid, sourceGUID)
end

local function CombatLog_UpdateAuraStacks(...)
	local timestamp, sourceGUID, destGUID, destName, spellid, stackCount = ...
	local duration = GetSpellDuration(spellid)
	local _, _, texture = GetSpellInfo(spellid)
	SetAuraInstance(destGUID, spellid, GetTime() + (duration or 0), stackCount, sourceGUID, duration, texture, AURA_TYPE_DEBUFF, AURA_TARGET_HOSTILE)
end

-----------------------------------------------------
-- General Events
-----------------------------------------------------

local function EventUnitAura(unitid)
	if unitid == "target" then
		UpdateAurasByUnitID("target")
	elseif unitid == "focus" then
		UpdateAurasByUnitID("focus")
	elseif unitid and FriendlyAurasAllowed() and (unitid:match("^party%d$") or unitid:match("^raid%d+$")) then
		-- group members: HoTs / buffs / CC on friendly player nameplates
		UpdateAurasByUnitID(unitid)
	end
end

-----------------------------------------------------
-- Function Reference Lists
-----------------------------------------------------
local CombatLogEvents = {
	-- Refresh Expire Time
	["SPELL_AURA_APPLIED"] = CombatLog_ApplyAura,
	["SPELL_AURA_REFRESH"] = CombatLog_ApplyAura,
	-- Add a stack
	["SPELL_AURA_APPLIED_DOSE"] = CombatLog_UpdateAuraStacks,
	-- Remove a stack
	["SPELL_AURA_REMOVED_DOSE"] = CombatLog_UpdateAuraStacks,
	-- Expires Aura
	["SPELL_AURA_BROKEN"] = CombatLog_RemoveAura,
	["SPELL_AURA_BROKEN_SPELL"] = CombatLog_RemoveAura,
	["SPELL_AURA_REMOVED"] = CombatLog_RemoveAura
}

local GeneralEvents = {
	["UNIT_AURA"] = EventUnitAura,
	["PLAYER_ENTERING_WORLD"] = CleanAuraLists,
	["PLAYER_REGEN_ENABLED"] = CleanAuraLists
}

local function GetCombatEventResults(...)
	-- 5.x: hideCaster and the two raid flags are new since 3.3.5
	local timestamp, combatevent, _, sourceGUID, _, _, _, destGUID, destName, destFlags, destRaidFlags, spellid, _, _, auraType, stackCount = ...
	return timestamp, combatevent, sourceGUID, destGUID, destName, destFlags, destRaidFlags, auraType, spellid, stackCount
end

local function CombatEventHandler(frame, event, ...)
	-- General Events, Passthrough
	if event ~= "COMBAT_LOG_EVENT_UNFILTERED" then
		if GeneralEvents[event] then
			GeneralEvents[event](...)
		end
		return
	end

	-- Combat Log Unfiltered
	local timestamp, combatevent, sourceGUID, destGUID, destName, destFlags, destRaidFlag, auraType, spellid, stackCount = GetCombatEventResults(...)

	-- Evaluate only for enemy units, for now
	if destFlags and (bit.band(destFlags, COMBATLOG_OBJECT_REACTION_FRIENDLY) == 0) then -- FILTER: ENEMY UNIT
		local CombatLogUpdateFunction = CombatLogEvents[combatevent]
		-- Evaluate only for certain combat log events
		if CombatLogUpdateFunction then
			-- Evaluate only for debuffs
			if auraType == "DEBUFF" then -- FILTER: DEBUFF
				-- Update Auras via API/UnitID Search
				if not UpdateAuraByLookup(destGUID) then
					-- Update Auras via Combat Log
					CombatLogUpdateFunction(timestamp, sourceGUID, destGUID, destName, spellid, stackCount)
				end
				-- To Do: Need to write something to detect when a change was made to the destID
				-- Return values on functions?

				local name, raidicon
				-- Cache Unit Name for alternative lookup strategy
				if destName and bit.band(destFlags, COMBATLOG_OBJECT_CONTROL_PLAYER) > 0 then
					local rawName = strsplit("-", destName) -- Strip server name from players
					ByName[rawName] = destGUID
					name = rawName
				end
				-- Cache Raid Icon Data for alternative lookup strategy
				for iconname, bitmask in pairs(RaidIconBit) do
					if bit.band(destRaidFlag or 0, bitmask) > 0 then
						ByRaidIcon[iconname] = destGUID
						raidicon = iconname
						break
					end
				end

				CallForWidgetUpdate(destGUID, raidicon, name)
			end
		end
	end
end

-------------------------------------------------------------
-- Widget Object Functions
-------------------------------------------------------------
local function UpdateWidgetTime(frame, expiration)
	local timeleft = ceil(expiration - GetTime())
	if timeleft > 60 then
		frame.TimeLeft:SetText(ceil(timeleft / 60) .. "m")
	else
		frame.TimeLeft:SetText(ceil(timeleft))
	end
end

local function UpdateIcon(frame, texture, expiration, stacks)
	if frame and texture and expiration then
		-- Icon
		frame.Icon:SetTexture(texture)

		-- Stacks
		if stacks and stacks > 1 then
			frame.Stacks:SetText(stacks)
		else
			frame.Stacks:SetText("")
		end

		-- Expiration
		UpdateWidgetTime(frame, expiration)
		frame:Show()
		PolledHideIn(frame, expiration)
	else
		PolledHideIn(frame, 0)
	end
end

local AuraSlotspellid = {}
local AuraSlotPriority = {}

local function debuffSort(a, b)
	return a.priority < b.priority
end

local DebuffCache = {}

-- Blinking glows (pulsing alpha)
local Blinking = {}
local BlinkDriver = CreateFrame("Frame")
local blinkTime = 0
BlinkDriver:SetScript("OnUpdate", function(self, elapsed)
	blinkTime = blinkTime + elapsed
	local a = 0.25 + 0.75 * math.abs(math.sin(blinkTime * 5))
	for tex in pairs(Blinking) do
		tex:SetAlpha(a)
	end
end)

SetBlinking = function(tex, on)
	if on then
		Blinking[tex] = true
	else
		Blinking[tex] = nil
		tex:SetAlpha(1)
	end
end

local function UpdateIconGrid(frame, guid)
	local AuraIconFrames = frame.AuraIconFrames
	local AurasOnUnit = GetAuraList(guid)
	local AuraSlotIndex = 1

	wipe(DebuffCache)
	local debuffCount = 0

	-- Cache displayable debuffs
	if AurasOnUnit then
		frame:Show()
		for instanceid in pairs(AurasOnUnit) do
			local aura = {}
			aura.spellid, aura.expiration, aura.stacks, aura.caster, aura.duration, aura.texture, aura.type, aura.target =
				GetAuraInstance(guid, instanceid)

			if tonumber(aura.spellid) then
				aura.name = GetSpellInfo(tonumber(aura.spellid))
				aura.unit = frame.unit

				-- Call Filter Function
				local show, priority, blink = frame.Filter(aura)
				aura.priority = priority or 10
				aura.blink = blink

				-- Get Order/Priority
				if show and aura.expiration > GetTime() then
					debuffCount = debuffCount + 1
					DebuffCache[debuffCount] = aura
				end
			end
		end
	end

	-- Display Auras
	if debuffCount > 0 then
		sort(DebuffCache, debuffSort)
		for index = 1, #DebuffCache do
			local cachedaura = DebuffCache[index]
			if cachedaura.spellid and cachedaura.expiration then
				UpdateIcon(AuraIconFrames[AuraSlotIndex], cachedaura.texture, cachedaura.expiration, cachedaura.stacks)
				-- highlight crowd control; blinking if the theme says so (e.g. dispellable by the player)
				local glow = AuraIconFrames[AuraSlotIndex].Glow
				if cachedaura.blink or (ThreatPlatesAuras.CCSpells and cachedaura.name and ThreatPlatesAuras.CCSpells[cachedaura.name]) then
					glow:Show()
				else
					glow:Hide()
				end
				SetBlinking(glow, cachedaura.blink)
				AuraSlotIndex = AuraSlotIndex + 1
			end
			if AuraSlotIndex > MaximumDisplayableDebuffs then
				break
			end
		end
	end

	-- Clear Extra Slots
	for index = AuraSlotIndex, MaximumDisplayableDebuffs do
		UpdateIcon(AuraIconFrames[index])
		SetBlinking(AuraIconFrames[index].Glow, false)
	end

	wipe(DebuffCache)
end

function UpdateWidget(frame)
	-- Check for ID
	local unit = frame.unit
	if not unit then
		return
	end
	local guid = unit.guid

	if not guid then
		-- Attempt to ID widget via Name or Raid Icon
		if unit.type == "PLAYER" then
			guid = ByName[ShortName(unit.name)]
		elseif unit.isMarked then
			guid = ByRaidIcon[unit.raidIcon]
		end

		if guid then
			unit.guid = guid -- Feed data back into unit table		-- Testing
		else
			frame:Hide()
			return
		end
	end

	UpdateIconGrid(frame, guid)
end

local function UpdateWidgetTarget(frame)
	UpdateIconGrid(frame, UnitGUID("target"))
end

-- Context Update (mouseover, target change)
local function UpdateWidgetContext(frame, unit)
	local guid = unit.guid
	frame.unit = unit
	frame.guidcache = guid

	WidgetList[frame] = true
	if guid then
		WidgetGUID[guid] = frame
	end

	if unit.isTarget then
		UpdateAurasByUnitID("target")
	elseif unit.isMouseover then
		UpdateAurasByUnitID("mouseover")
	end

	local raidicon, name
	if unit.isMarked then
		raidicon = unit.raidIcon
		if guid and raidicon then
			ByRaidIcon[raidicon] = guid
		end
	end
	if unit.type == "PLAYER" and unit.reaction == "HOSTILE" then
		name = ShortName(unit.name)
	elseif unit.type == "PLAYER" and unit.reaction == "FRIENDLY" and FriendlyAurasAllowed() then
		name = ShortName(unit.name)
		local group = TidyPlatesUtility.GroupMembers
		local unitid = group and group.UnitId and group.UnitId[unit.name]
		if unitid then
			UpdateAurasByUnitID(unitid)
		end
	end

	CallForWidgetUpdate(guid, raidicon, name)
end

local function ClearWidgetContext(frame)
	if frame.guidcache then
		WidgetGUID[frame.guidcache] = nil
		frame.unit = nil
	end
	WidgetList[frame] = nil
end

-------------------------------------------------------------
-- Widget Frames
-------------------------------------------------------------
local AuraGlowArt = "Interface\\AddOns\\TidyPlates_ThreatPlates\\Widgets\\AuraWidget\\AuraGlow"
local AuraFont = "Interface\\Addons\\TidyPlates\\Media\\DefaultFont.ttf"

local function Enable()
	AuraMonitor:SetScript("OnEvent", CombatEventHandler)
	AuraMonitor:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	for event in pairs(GeneralEvents) do
		AuraMonitor:RegisterEvent(event)
	end

	TidyPlatesUtility:EnableGroupWatcher()

end

local function Disable()
	AuraMonitor:SetScript("OnEvent", nil)
	AuraMonitor:UnregisterAllEvents()
	--TidyPlatesUtility:DisableGroupWatcher()
end

-- Create an Aura Icon
local function CreateAuraIconFrame(parent)
	local frame = CreateFrame("Frame", nil, parent)
	-- Square icons (Grimfall edition): the whole icon is shown without stretching
	frame:SetWidth(18)
	frame:SetHeight(18)
	-- Thin black border
	frame.Border = frame:CreateTexture(nil, "BACKGROUND")
	frame.Border:SetPoint("TOPLEFT", -1, 1)
	frame.Border:SetPoint("BOTTOMRIGHT", 1, -1)
	frame.Border:SetTexture(0, 0, 0, 1)
	-- Icon (trim the default icon edge)
	frame.Icon = frame:CreateTexture(nil, "ARTWORK")
	frame.Icon:SetAllPoints(frame)
	frame.Icon:SetTexCoord(.07, .93, .07, .93) -- obj:SetTexCoord(left,right,top,bottom)
	-- Glow (crowd control only)
	frame.Glow = frame:CreateTexture(nil, "OVERLAY")
	frame.Glow:SetWidth(30)
	frame.Glow:SetHeight(30)
	frame.Glow:SetPoint("CENTER")
	frame.Glow:SetTexture(AuraGlowArt)
	frame.Glow:Hide() -- only shown on crowd control auras
	--  Time Text (top right corner)
	frame.TimeLeft = frame:CreateFontString(nil, "OVERLAY")
	frame.TimeLeft:SetFont(AuraFont, 9, "OUTLINE")
	frame.TimeLeft:SetShadowOffset(1, -1)
	frame.TimeLeft:SetShadowColor(0, 0, 0, 1)
	frame.TimeLeft:SetPoint("TOPRIGHT", 3, 3)
	frame.TimeLeft:SetWidth(26)
	frame.TimeLeft:SetHeight(10)
	frame.TimeLeft:SetJustifyH("RIGHT")
	--  Stacks (bottom right corner)
	frame.Stacks = frame:CreateFontString(nil, "OVERLAY")
	frame.Stacks:SetFont(AuraFont, 10, "OUTLINE")
	frame.Stacks:SetShadowOffset(1, -1)
	frame.Stacks:SetShadowColor(0, 0, 0, 1)
	frame.Stacks:SetPoint("BOTTOMRIGHT", 3, -3)
	frame.Stacks:SetWidth(26)
	frame.Stacks:SetHeight(10)
	frame.Stacks:SetJustifyH("RIGHT")
	-- Information about the currently displayed aura
	frame.AuraInfo = {Name = "", Icon = "", Stacks = 0, Expiration = 0, Type = ""}
	--frame.Poll = UpdateWidgetTime
	frame.Poll = parent.PollFunction
	frame:Hide()
	return frame
end

-- Create the Main Widget Body and Icon Array
local function CreateAuraWidget(parent)
	-- Create Base frame
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetWidth(128)
	frame:SetHeight(32)
	frame:Show()
	-- Create Icon Array
	frame.PollFunction = UpdateWidgetTime
	frame.AuraIconFrames = {}
	local AuraIconFrames = frame.AuraIconFrames

	for index = 1, MaximumDisplayableDebuffs do
		AuraIconFrames[index] = CreateAuraIconFrame(frame)
	end
	local FirstRowCount = min(MaximumDisplayableDebuffs / 2)
	-- Set Anchors
	AuraIconFrames[1]:SetPoint("LEFT", frame)
	for index = 2, FirstRowCount do
		AuraIconFrames[index]:SetPoint("LEFT", AuraIconFrames[index - 1], "RIGHT", 5, 0)
	end
	AuraIconFrames[FirstRowCount + 1]:SetPoint("BOTTOMLEFT", AuraIconFrames[1], "TOPLEFT", 0, 8)
	for index = (FirstRowCount + 2), MaximumDisplayableDebuffs do
		AuraIconFrames[index]:SetPoint("LEFT", AuraIconFrames[index - 1], "RIGHT", 5, 0)
	end
	-- Functions
	frame._Hide = frame.Hide
	frame.Hide = function()
		ClearWidgetContext(frame)
		for index = 1, MaximumDisplayableDebuffs do
			PolledHideIn(AuraIconFrames[index], 0)
			SetBlinking(AuraIconFrames[index].Glow, false)
		end
		frame:_Hide()
	end
	frame.Filter = DefaultFilterFunction
	frame.UpdateContext = UpdateWidgetContext
	frame.Update = UpdateWidgetContext
	frame.UpdateTarget = UpdateWidgetTarget
	return frame
end

-----------------------------------------------------
-- External
-----------------------------------------------------
ThreatPlatesAuras.GetAuraWidgetByGUID = GetAuraWidgetByGUID
ThreatPlatesAuras.IsAuraShown = IsAuraShown

ThreatPlatesAuras.CreateAuraWidget = CreateAuraWidget
ThreatPlatesAuras.EnableAuraWatcher = Enable
ThreatPlatesAuras.DisableAuraWatcher = Disable

-- crowd control, by spell name (any rank / variant of the same name matches)
do
	local ids = {
		-- Death Knight: Strangulate, Asphyxiate, Gnaw, Monstrous Blow, Remorseless Winter, Chains of Ice
		47476, 108194, 47481, 91797, 115001, 45524,
		-- Druid: Cyclone, Hibernate, Entangling Roots, Mass Entanglement, Mighty Bash, Maim, Pounce, Disorienting Roar, Solar Beam, Bear Hug
		33786, 2637, 339, 102359, 5211, 22570, 9005, 99, 78675, 102795,
		-- Hunter: Freezing Trap, Scatter Shot, Wyvern Sting, Binding Shot, Intimidation, Silencing Shot, Scare Beast, Concussive Shot, Narrow Escape, Entrapment
		3355, 19503, 19386, 117526, 24394, 34490, 1513, 5116, 136634, 64803,
		-- Mage: Polymorph, Ring of Frost, Deep Freeze, Frost Nova, Freeze, Dragon's Breath, Frostjaw, Ice Ward
		118, 82691, 44572, 122, 33395, 31661, 102051, 111340,
		-- Monk: Paralysis, Leg Sweep, Fists of Fury, Charging Ox Wave, Disable, Spear Hand Strike, Grapple Weapon
		115078, 119381, 120086, 119392, 116706, 116709, 117368,
		-- Paladin: Hammer of Justice, Fist of Justice, Repentance, Blinding Light, Holy Wrath, Turn Evil, Avenger's Shield
		853, 105593, 20066, 105421, 119072, 10326, 31935,
		-- Priest: Psychic Scream, Dominate Mind, Shackle Undead, Silence, Psychic Horror, Holy Word: Chastise, Void Tendril's Grasp
		8122, 605, 9484, 15487, 64044, 88625, 114404,
		-- Rogue: Sap, Blind, Cheap Shot, Kidney Shot, Gouge, Garrote - Silence, Dismantle
		6770, 2094, 1833, 408, 1776, 1330, 51722,
		-- Shaman: Hex, Static Charge, Earthgrab, Earthquake, Frost Shock, Earthbind
		51514, 118905, 64695, 77505, 8056, 3600,
		-- Warlock: Fear, Howl of Terror, Shadowfury, Mortal Coil, Banish, Seduction, Spell Lock, Axe Toss, Blood Horror
		118699, 5782, 5484, 30283, 6789, 710, 6358, 24259, 89766, 137143,
		-- Warrior: Storm Bolt, Shockwave, Intimidating Shout, Charge, Staggering Shout, Disarm, Hamstring, Piercing Howl
		132169, 132168, 5246, 7922, 107566, 676, 1715, 12323,
		-- Racials: War Stomp, Arcane Torrent, Quaking Palm
		20549, 28730, 107079
	}
	local CCSpells = {}
	for _, id in ipairs(ids) do
		local name = GetSpellInfo(id)
		if name then
			CCSpells[name] = true
		end
	end
	ThreatPlatesAuras.CCSpells = CCSpells
end

-----------------------------------------------------------------------------
-- 5.4.8 (Mists of Pandaria) layer
-- The theme comes from the 3.3.5 Grimfall edition; the engine here is Tidy Plates 6.14.
-- This file supplies the few helpers that edition took from its own Tidy Plates copy.
-----------------------------------------------------------------------------
local U = TidyPlatesUtility
local LSM = LibStub("LibSharedMedia-3.0")

U.MediaFetch = U.MediaFetch or function(mediatype, key, default)
	return (key and LSM:Fetch(mediatype, key)) or (default and LSM:Fetch(mediatype, default)) or default
end
U.MediaList = U.MediaList or function(mediatype)
	return LSM:HashTable(mediatype)
end
U.MediaRegister = U.MediaRegister or function(mediatype, key, path)
	return LSM:Register(mediatype, key, path)
end

-- "automation" of the Tidy Plates panel: the values it stores
TidyPlates.AutomationModes = TidyPlates.AutomationModes or {
	none = "No Automation",
	show = "Show during Combat, Hide when Combat ends",
	hide = "Hide when Combat starts, Show when Combat ends"
}

ThreatPlatesWidgets = ThreatPlatesWidgets or {}

ThreatPlatesCompat = {}
local C = ThreatPlatesCompat

-- group size, 3.3.5 style: number of raidN units / number of partyN units (without the player)
function C.RaidSize()
	return IsInRaid() and GetNumGroupMembers() or 0
end
function C.PartySize()
	return (not IsInRaid() and IsInGroup()) and math.max(GetNumGroupMembers() - 1, 0) or 0
end

-- "Name-Realm" and "Name (*)" -> "Name"
function C.ShortName(name)
	if not name then
		return
	end
	name = string.gsub(name, " %(%*%)$", "")
	return string.match(name, "^([^%-]+)") or name
end

-- the role of the player's current specialization, or nil (no specialization below level 10)
function C.SpecRole()
	local spec = GetSpecialization and GetSpecialization()
	local role = spec and GetSpecializationRole(spec)
	if role == "DAMAGER" then
		return "DPS"
	elseif role == "TANK" or role == "HEALER" then
		return role
	end
end

-- class of players seen this session (the nameplate itself tells it only for enemy players)
local classByName = {}
local function Learn(unitid)
	if UnitExists(unitid) and UnitIsPlayer(unitid) then
		local name = UnitName(unitid)
		local _, class = UnitClass(unitid)
		if name and class then
			classByName[name] = class
		end
	end
end
function C.PlayerClass(unit)
	if unit.class and unit.class ~= "UNKNOWN" and unit.reaction ~= "FRIENDLY" then
		return unit.class
	end
	local name = C.ShortName(unit.name)
	if not name then
		return
	end
	if not classByName[name] and unit.guid then
		local _, class = GetPlayerInfoByGUID(unit.guid)
		classByName[name] = class
	end
	return classByName[name]
end
local learner = CreateFrame("Frame")
learner:RegisterEvent("PLAYER_TARGET_CHANGED")
learner:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
learner:RegisterEvent("GROUP_ROSTER_UPDATE")
learner:RegisterEvent("PLAYER_ENTERING_WORLD")
learner:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_TARGET_CHANGED" then
		Learn("target")
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		Learn("mouseover")
	else
		for i = 1, C.RaidSize() do Learn("raid" .. i) end
		for i = 1, C.PartySize() do Learn("party" .. i) end
	end
end)

-- debuff list prefixes ("My Rend", "No Hamstring", "CC Fear"...)
C.PrefixList = {ALL = 1, All = 1, all = 1, MY = 2, My = 2, my = 2, NO = 3, No = 3, no = 3, CC = 4, cc = 4, OTHER = 5, Other = 5, other = 5}
C.PlayerGUID = function()
	return UnitGUID("player")
end
C.DebuffPrefixModes = {
	function(debuff) return true end,
	function(debuff) return (debuff.caster == UnitGUID("player")) or nil end,
	function(debuff) return nil end,
	function(debuff) return ThreatPlatesAuras.CCSpells[debuff.name] or nil end,
	function(debuff) return (debuff.caster ~= UnitGUID("player")) end
}

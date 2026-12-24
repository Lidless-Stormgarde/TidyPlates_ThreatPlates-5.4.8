-- Set Global Table
ThreatPlatesWidgets = ThreatPlatesWidgets or {}
local db
local _

TidyPlatesUtility:EnableGroupWatcher()
ThreatPlatesAuras:EnableAuraWatcher()

local DebuffPrefixModes = ThreatPlatesCompat.DebuffPrefixModes
local PrefixList = ThreatPlatesCompat.PrefixList
local PlayerGUID = ThreatPlatesCompat.PlayerGUID

local DebuffFilterModes = {}

-- All
DebuffFilterModes.all = function(debuff, list) return true end

-- All mine
DebuffFilterModes.allMine = function(debuff, list) return (debuff.caster == PlayerGUID()) end

-- Whitelist
DebuffFilterModes.whitelist = function(debuff, list)
	for _, name in ipairs(list) do
		if name == debuff.name or tonumber(name) == debuff.spellid then
			return true
		end
	end
end

-- whitelist mine
DebuffFilterModes.whitelistMine = function(debuff, list)
	local found = DebuffFilterModes.whitelist(debuff, list)
	return (found and debuff.caster == PlayerGUID())
end

-- blacklist
DebuffFilterModes.blacklist = function(debuff, list)
	for _, name in ipairs(list) do
		if name == debuff.name or tonumber(name) == debuff.spellid then
			return false
		end
	end
	return true
end

	-- blacklist mine
DebuffFilterModes.blacklistMine = function(debuff, list)
	local found = DebuffFilterModes.blacklist(debuff, list)
	return (found == true and debuff.caster == PlayerGUID())
end

-- prefix
local ParseDebuffString = nil
DebuffFilterModes.prefix = function(debuff, list)
	-- we generate the func only if used
	if ParseDebuffString == nil then
		ParseDebuffString = function(str)
			local func = nil
			local _, _, prefix, suffix = string.find(str, "(%w+)[%s%p]*(.*)")
			if prefix then
				if PrefixList[prefix] then
					str = suffix
					func = DebuffPrefixModes[PrefixList[prefix]]
				else
					str = prefix
					if suffix and suffix ~= "" then
						str = str .. " " .. suffix
					end
					func = DebuffPrefixModes[1]
				end
			end

			return str, func
		end
	end

	for _, deb in ipairs(list) do
		-- no filter?
		if deb == debuff.name or tonumber(deb) == debuff.spellid then
			return true
		end

		local name, func = ParseDebuffString(deb)
		if (name == debuff.name or tonumber(name) == debuff.spellid) and func then
			return func(debuff)
		end
	end
end

local AURA_TYPE_BUFF = 1
local DISPEL_TYPE_NAME = {[2] = "Curse", [3] = "Disease", [4] = "Magic", [5] = "Poison"}

local function IsCC(debuff)
	local cc = ThreatPlatesAuras.CCSpells
	return cc and debuff.name and cc[debuff.name] and true or false
end

-- Friendly auras are enabled in Nameplate Settings -> Friendly
ThreatPlatesAuras.AllowFriendlyAuras = function()
	local p = TidyPlatesThreat.db and TidyPlatesThreat.db.profile
	local f = p and p.friendlyAuras
	return f and (f.buffs or f.cc) and true or false
end

--DebuffFilterFunction: returns show, priority (lower = shown first)
local function DebuffFilter(debuff)
	db = TidyPlatesThreat.db.profile

	-- Friendly players: my HoTs / short buffs, and crowd control on them
	if debuff.target == 2 then -- AURA_TARGET_FRIENDLY
		local f = db.friendlyAuras
		if not f then
			return false
		end
		if debuff.type == AURA_TYPE_BUFF then
			local dur = debuff.duration or 0
			if f.buffs and debuff.caster == PlayerGUID() and dur > 0 and dur <= (f.maxDuration or 60) then
				return true, 5
			end
			return false
		end
		if f.cc and IsCC(debuff) then
			-- blink if the player marked this dispel type as one they can remove
			local dt = DISPEL_TYPE_NAME[debuff.type]
			local blink = dt and f.dispel and f.dispel[dt] and true or false
			return true, 1, blink
		end
		return false
	end

	-- Enemies
	if not db.debuffWidget.ON then
		return false
	end
	if db.debuffWidget.showCC and IsCC(debuff) then
		return true, 1 -- crowd control first, from anyone
	end
	return DebuffFilterModes[db.debuffWidget.mode](debuff, db.debuffWidget.filter)
end
----------------
-- INITIALIZE --
----------------
local function OnInitialize(plate)
	db = TidyPlatesThreat.db.profile
	local w = plate.widgets
	-- Debuff Widget
	if db.debuffWidget.ON or ThreatPlatesAuras.AllowFriendlyAuras() then
		if not w.WidgetDebuff then
			local widget = ThreatPlatesAuras.CreateAuraWidget(plate)
			widget:SetPoint("CENTER", plate, db.debuffWidget.x, db.debuffWidget.y)
			widget:SetScale(db.debuffWidget.scale)
			widget:SetFrameLevel(plate:GetFrameLevel() + 1)
			widget.Filter = DebuffFilter
			w.WidgetDebuff = widget
		end
	elseif w.WidgetDebuff then
		w.WidgetDebuff:Hide()
		w.WidgetDebuff = nil
	end

	-- Social Widget
	if db.socialWidget.ON then
		if not w.SocialArt then
			local widget = ThreatPlatesWidgets.CreateSocialWidget(plate)
			widget:SetFrameLevel(plate:GetFrameLevel() + 2)
			widget:SetHeight(db.socialWidget.scale)
			widget:SetWidth(db.socialWidget.scale)
			widget:SetPoint("CENTER", plate, db.socialWidget.anchor, db.socialWidget.x, db.socialWidget.y)
			w.SocialArt = widget
		end
	elseif w.SocialArt then
		w.SocialArt:Hide()
		w.SocialArt = nil
	end

	-- Totem Widget
	if db.totemWidget.ON then
		if not w.TotemIconWidget then
			local widget = ThreatPlatesWidgets.CreateTotemIconWidget(plate)
			widget:SetHeight(db.totemWidget.scale)
			widget:SetWidth(db.totemWidget.scale)
			widget:SetFrameLevel(plate:GetFrameLevel() + 1)
			widget:SetPoint(db.totemWidget.anchor, plate, (db.totemWidget.x), (db.totemWidget.y))
			w.TotemIconWidget = widget
		end
	elseif w.TotemIconWidget then
		w.TotemIconWidget:Hide()
		w.TotemIconWidget = nil
	end


	-- Target Widget
	if db.targetWidget.ON then
		if not w.TargetArt then
			local widget = ThreatPlatesWidgets.CreateTargetFrameArt(plate)
			widget:SetPoint("CENTER", plate, "CENTER", 0, 0)
			w.TargetArt = widget
		end
	elseif w.TargetArt then
		w.TargetArt:Hide()
		w.TargetArt = nil
	end

	-- Elite Overlay Widget
	if db.settings.elitehealthborder.show then
		if not w.EliteOverlay then
			local widget = ThreatPlatesWidgets.CreateEliteFrameArtOverlay(plate)
			widget:SetPoint("CENTER", plate, "CENTER", 0, 0)
			w.EliteOverlay = widget
		end
	elseif w.EliteOverlay then
		w.EliteOverlay:Hide()
		w.EliteOverlay = nil
	end

	-- Threat Graphic Widget
	if db.threat.art.ON and db.threat.ON then
		if not w.ThreatArtWidget then
			local widget = ThreatPlatesWidgets.CreateThreatArtWidget(plate)
			widget:SetPoint("CENTER", plate, "CENTER", 0, 0)
			w.ThreatArtWidget = widget
		end
	elseif w.ThreatArtWidget then
		w.ThreatArtWidget:Hide()
		w.ThreatArtWidget = nil
	end

	-- Mob Target Widget (who is the mob attacking)
	if db.targetOfWidget and db.targetOfWidget.ON then
		if not w.TargetOfWidget then
			local widget = ThreatPlatesWidgets.CreateTargetOfWidget(plate)
			widget:SetPoint(db.targetOfWidget.anchor or "CENTER", plate, db.targetOfWidget.x, db.targetOfWidget.y)
			widget:SetFrameLevel(plate:GetFrameLevel() + 3)
			w.TargetOfWidget = widget
		end
	elseif w.TargetOfWidget then
		w.TargetOfWidget:Hide()
		w.TargetOfWidget = nil
	end


	-- Combo Point Widget
	if db.comboWidget.ON then
		if not w.ComboPoints then
			local widget = ThreatPlatesWidgets.CreateComboPointWidget(plate)
			widget:SetPoint("CENTER", plate, (db.comboWidget.x), db.comboWidget.y)
			w.ComboPoints = widget
		end
	elseif w.ComboPoints then
		w.ComboPoints:Hide()
		w.ComboPoints = nil
	end
end
--------------------
-- CONTEXT UPDATE --
--------------------
local function OnContextUpdate(plate, unit)
	db = TidyPlatesThreat.db.profile
	local w = plate.widgets
	-- Debuff Widget
	if db.debuffWidget.ON or ThreatPlatesAuras.AllowFriendlyAuras() then
		if not w.WidgetDebuff then
			OnInitialize(plate)
		end
		w.WidgetDebuff:SetScale(db.debuffWidget.scale)
		w.WidgetDebuff:SetPoint(db.debuffWidget.anchor, plate, db.debuffWidget.x, db.debuffWidget.y)
		w.WidgetDebuff:UpdateContext(unit)
	end

	-- Combo Point Widget
	if db.comboWidget.ON then
		if not w.ComboPoints then
			OnInitialize(plate)
		end
		w.ComboPoints:SetPoint("CENTER", plate, (db.comboWidget.x), db.comboWidget.y)
		w.ComboPoints:UpdateContext(unit)
	end

end
-------------------
-- NORMAL UPDATE --
-------------------
-- Friendly NPCs have their own vertical offset, on top of the general one of the style. The engine
-- anchors the plate only when its style changes, so this sets the full position every time.
local function UpdatePosition(plate, unit)
	local frame = plate.style and plate.style.frame
	if not frame then
		return
	end
	local y = frame.y or 0
	if unit.reaction == "FRIENDLY" and unit.type == "NPC" and not TPtotemList[unit.name] then
		y = y + (db.friendlyNPCOffset or 0)
	end
	local anchor = frame.anchor or "CENTER"
	local _, _, _, _, now = plate:GetPoint()
	if not now or math.abs(now - y) > 0.1 then
		plate:ClearAllPoints()
		plate:SetPoint(anchor, plate:GetParent(), anchor, frame.x or 0, y)
	end
end

local function OnUpdate(plate, unit)
	db = TidyPlatesThreat.db.profile
	local w = plate.widgets
	UpdatePosition(plate, unit)
	-- Target Art
	if db.targetWidget.ON then
		if not w.TargetArt then
			OnInitialize(plate)
		end
		w.TargetArt:Update(unit)
	end

	-- Elite Overlay
	if db.settings.elitehealthborder.show then
		if not w.EliteOverlay then
			OnInitialize(plate)
		end
		w.EliteOverlay:Update(unit)
	end

	-- Social Widget Textures
	if db.socialWidget.ON then
		if not w.SocialArt then
			OnInitialize(plate)
		end
		w.SocialArt:SetHeight(db.socialWidget.scale)
		w.SocialArt:SetWidth(db.socialWidget.scale)
		w.SocialArt:SetPoint("CENTER", plate, db.socialWidget.anchor, db.socialWidget.x, db.socialWidget.y)
		w.SocialArt:Update(unit)
	end
	-- Totem Icons
	if db.totemWidget.ON then
		if not w.TotemIconWidget then
			OnInitialize(plate)
		end
		w.TotemIconWidget:SetHeight(db.totemWidget.scale)
		w.TotemIconWidget:SetWidth(db.totemWidget.scale)
		w.TotemIconWidget:SetPoint(db.totemWidget.anchor, plate, (db.totemWidget.x), (db.totemWidget.y))
		w.TotemIconWidget:Update(unit)
	end
	-- Mob Target Widget
	if db.targetOfWidget and db.targetOfWidget.ON then
		if not w.TargetOfWidget then
			OnInitialize(plate)
		end
		w.TargetOfWidget:ClearAllPoints()
		w.TargetOfWidget:SetPoint(db.targetOfWidget.anchor or "CENTER", plate, db.targetOfWidget.x, db.targetOfWidget.y)
		w.TargetOfWidget:Update(unit)
	elseif w.TargetOfWidget then
		w.TargetOfWidget:Hide()
	end
	-- Threat Widget
	if db.threat.ON and db.threat.art.ON then
		if not w.ThreatArtWidget then
			OnInitialize(plate)
		end
		w.ThreatArtWidget:Update(unit)
	end
end

local f = CreateFrame("Frame")
f:SetScript("OnEvent", function(self, event, ...)
	if event == "ADDON_LOADED" then
		local arg1 = ...
		if arg1 == "TidyPlates_ThreatPlates" then
			TidyPlatesThemeList["Threat Plates"].OnInitialize = OnInitialize
			TidyPlatesThemeList["Threat Plates"].OnUpdate = OnUpdate
			TidyPlatesThemeList["Threat Plates"].OnContextUpdate = OnContextUpdate
		end
	end
end)
f:RegisterEvent("ADDON_LOADED")
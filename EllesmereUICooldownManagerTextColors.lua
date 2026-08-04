-------------------------------------------------------------------------------
-- EllesmereUI Cooldown Manager Text Colors
--
-- Standalone companion for EllesmereUICooldownManager. This file injects a
-- native EllesmereUI color pellet into the three Tracking Bar text popups and
-- applies the saved colors without modifying any EllesmereUI source file.
-------------------------------------------------------------------------------

local ADDON_NAME = ...

local COLOR_STORE_KEY = "_EllesmereUICooldownManagerTextColors"
local DEFAULT_R, DEFAULT_G, DEFAULT_B, DEFAULT_A = 1, 1, 1, 0.9

local TARGET_POPUPS = {
    ["Name Text Settings"] = {
        colorKey = "name",
        fontStringKey = "_nameText",
    },
    ["Duration Text Settings"] = {
        colorKey = "duration",
        fontStringKey = "_timerText",
    },
    ["Stacks Text Settings"] = {
        colorKey = "stacks",
        fontStringKey = "_stacksText",
    },
}

local ELEMENTS = {
    TARGET_POPUPS["Name Text Settings"],
    TARGET_POPUPS["Duration Text Settings"],
    TARGET_POPUPS["Stacks Text Settings"],
}

-- If a future Cooldown Manager version adds a native Text Color row, defer to
-- it for that element instead of competing with the base implementation.
local NATIVE_COLOR_KEYS = {}

local function ClampColor(value)
    value = tonumber(value) or 1
    if value < 0 then return 0 end
    if value > 1 then return 1 end
    return value
end

local function GetStoredColor(cfg, colorKey)
    if type(cfg) ~= "table" then return nil end
    local colors = rawget(cfg, COLOR_STORE_KEY)
    local color = type(colors) == "table" and colors[colorKey]
    if type(color) == "table" then return color end
    return nil
end

local function ReadColor(cfg, colorKey)
    local color = GetStoredColor(cfg, colorKey)
    if not color then return DEFAULT_R, DEFAULT_G, DEFAULT_B end
    return ClampColor(color.r), ClampColor(color.g), ClampColor(color.b)
end

local function HasCustomColors(cfg)
    if type(cfg) ~= "table" then return false end
    local colors = rawget(cfg, COLOR_STORE_KEY)
    if type(colors) ~= "table" then return false end
    return (not NATIVE_COLOR_KEYS.name and type(colors.name) == "table")
        or (not NATIVE_COLOR_KEYS.duration and type(colors.duration) == "table")
        or (not NATIVE_COLOR_KEYS.stacks and type(colors.stacks) == "table")
end

local function WriteColor(cfg, colorKey, r, g, b)
    if type(cfg) ~= "table" then return end

    local colors = rawget(cfg, COLOR_STORE_KEY)
    if type(colors) ~= "table" then
        colors = {}
        cfg[COLOR_STORE_KEY] = colors
    end

    local color = colors[colorKey]
    if type(color) ~= "table" then
        color = {}
        colors[colorKey] = color
    end

    color.r = ClampColor(r)
    color.g = ClampColor(g)
    color.b = ClampColor(b)
end

-- Tracking Bar configurations are stored in EllesmereUI's central per-profile,
-- per-specialization spell store. We only read it here to pair config N with
-- the base addon's globally named ECME_TBBWrapN frame.
local function GetActiveTrackingBars()
    local db = _G.EllesmereUIDB
    if type(db) ~= "table" then return nil end

    local assignments = db.spellAssignments
    local profiles = type(assignments) == "table" and assignments.profiles
    if type(profiles) ~= "table" then return nil end

    local profileName = db.activeProfile or "Default"
    local profile = profiles[profileName]
    local specProfiles = type(profile) == "table" and profile.specProfiles
    if type(specProfiles) ~= "table" then return nil end

    local specIndex = GetSpecialization and GetSpecialization()
    local getSpecInfo = C_SpecializationInfo
        and C_SpecializationInfo.GetSpecializationInfo
    if not specIndex or specIndex == 0 or not getSpecInfo then return nil end

    local specID = getSpecInfo(specIndex)
    if not specID or specID == 0 then return nil end

    local specProfile = specProfiles[tostring(specID)]
    local tracked = type(specProfile) == "table" and specProfile.trackedBuffBars
    local bars = type(tracked) == "table" and tracked.bars
    if type(bars) ~= "table" then return nil end

    return bars
end

local function GetSelectedTrackingBar()
    local preview = _G.ECME_TBBWrapPv1
    local cfg = preview and preview._pvCfg
    if type(cfg) ~= "table" then return nil end

    -- Reject a stale preview left behind during a profile/spec transition.
    local bars = GetActiveTrackingBars()
    if bars then
        for i = 1, #bars do
            if bars[i] == cfg then return cfg end
        end
        return nil
    end

    -- The active store can briefly be unavailable during login, while the
    -- preview itself is still a valid direct reference.
    if type(cfg) == "table" then return cfg end
    return nil
end

local function ApplyFontColor(fontString, r, g, b)
    if not fontString or not fontString.SetTextColor then return end

    -- Avoid continual writes from the low-frequency safety audit.
    if fontString.GetTextColor then
        local oldR, oldG, oldB, oldA = fontString:GetTextColor()
        if oldR and math.abs(oldR - r) < 0.0001
            and math.abs(oldG - g) < 0.0001
            and math.abs(oldB - b) < 0.0001
            and oldA and math.abs(oldA - DEFAULT_A) < 0.0001 then
            return
        end
    end

    fontString:SetTextColor(r, g, b, DEFAULT_A)
end

local function ApplyConfigToFrame(cfg, frame)
    if type(cfg) ~= "table" or not frame then return end

    for i = 1, #ELEMENTS do
        local element = ELEMENTS[i]
        if NATIVE_COLOR_KEYS[element.colorKey] then
            local applied = frame._euiCdmTextColorsApplied
            if type(applied) == "table" then
                applied[element.colorKey] = nil
            end
        else
            local color = GetStoredColor(cfg, element.colorKey)
            local r, g, b = ReadColor(cfg, element.colorKey)
            local applied = frame._euiCdmTextColorsApplied

            if color then
                if type(applied) ~= "table" then
                    applied = {}
                    frame._euiCdmTextColorsApplied = applied
                end
                applied[element.colorKey] = true
                ApplyFontColor(frame[element.fontStringKey], r, g, b)
            elseif type(applied) == "table" and applied[element.colorKey] then
                -- Named TBB frames are pooled. Restore the base white only when
                -- this companion previously colored this element, so we never
                -- overwrite an unrelated addon's color on untouched elements.
                applied[element.colorKey] = nil
                ApplyFontColor(frame[element.fontStringKey],
                    DEFAULT_R, DEFAULT_G, DEFAULT_B)
            end
        end
    end
end

local auditTicker
local EnsureAuditTicker

local function ApplyAllColors()
    local foundCustomColor = false
    local bars = GetActiveTrackingBars()

    if bars then
        for index, cfg in ipairs(bars) do
            if HasCustomColors(cfg) then foundCustomColor = true end
            ApplyConfigToFrame(cfg, _G["ECME_TBBWrap" .. index])
        end
    end

    -- The options preview uses the same runtime bar implementation. In bar
    -- mode Pv1 is the currently edited config; group previews may use Pv2+.
    local previewIndex = 1
    while true do
        local preview = _G["ECME_TBBWrapPv" .. previewIndex]
        if not preview then break end
        local cfg = preview._pvCfg
        if type(cfg) == "table" then
            ApplyConfigToFrame(cfg, preview)
        end
        previewIndex = previewIndex + 1
    end

    if foundCustomColor and EnsureAuditTicker then
        EnsureAuditTicker()
    elseif auditTicker and auditTicker.Cancel then
        auditTicker:Cancel()
        auditTicker = nil
    end
end

-- Most updates are covered by post-hooks below. Once the feature is in use,
-- this inexpensive audit also covers direct internal bar rebuilds performed by
-- future Cooldown Manager updates or by automatic Tracked Bars additions.
EnsureAuditTicker = function()
    if auditTicker or not (C_Timer and C_Timer.NewTicker) then return end
    auditTicker = C_Timer.NewTicker(1, ApplyAllColors)
end

local pendingApply
local function QueueApply(delay)
    if not (C_Timer and C_Timer.NewTimer) then
        ApplyAllColors()
        return
    end

    if pendingApply and pendingApply.Cancel then
        pendingApply:Cancel()
    end

    pendingApply = C_Timer.NewTimer(delay or 0.1, function()
        pendingApply = nil
        ApplyAllColors()
    end)
end

local function HasTextColorRow(rows)
    for i = 1, #rows do
        local row = rows[i]
        if type(row) == "table"
            and row.type == "colorpicker"
            and row.label == "Text Color" then
            return true
        end
    end
    return false
end

local function InstallPopupHook()
    if not EllesmereUI or type(EllesmereUI.BuildCogPopup) ~= "function" then
        return false
    end
    if EllesmereUI._cdmTextColorsPopupHooked then return true end

    local originalBuildCogPopup = EllesmereUI.BuildCogPopup

    EllesmereUI.BuildCogPopup = function(opts, ...)
        local target = type(opts) == "table" and TARGET_POPUPS[opts.title]
        if not target or type(opts.rows) ~= "table"
            or opts._cdmTextColorsInjected then
            return originalBuildCogPopup(opts, ...)
        end

        if HasTextColorRow(opts.rows) then
            NATIVE_COLOR_KEYS[target.colorKey] = true
            QueueApply(0)
            return originalBuildCogPopup(opts, ...)
        end

        opts._cdmTextColorsInjected = true
        local selectedCfg

        table.insert(opts.rows, math.min(2, #opts.rows + 1), {
            type = "colorpicker",
            label = "Text Color",
            hasAlpha = false,
            get = function()
                local cfg = selectedCfg or GetSelectedTrackingBar()
                return ReadColor(cfg, target.colorKey)
            end,
            set = function(r, g, b)
                local cfg = selectedCfg or GetSelectedTrackingBar()
                if not cfg then return end
                WriteColor(cfg, target.colorKey, r, g, b)
                EnsureAuditTicker()
                ApplyAllColors()
            end,
        })

        local popup, showPopup = originalBuildCogPopup(opts, ...)
        if not showPopup then return popup, showPopup end

        -- Capture the selected config when the cog opens. BuildCogPopup's show
        -- callback is a callable table, so mirror that interface for callers.
        local wrappedShow = setmetatable({}, {
            __index = showPopup,
            __call = function(self, anchor, ...)
                selectedCfg = GetSelectedTrackingBar()
                local result = showPopup(anchor, ...)
                self._popupFrame = showPopup._popupFrame
                ApplyAllColors()
                return result
            end,
        })

        return popup, wrappedShow
    end

    EllesmereUI._cdmTextColorsPopupHooked = ADDON_NAME or true
    return true
end

local applyHooked = false
local refreshHooked = false

local function InstallRuntimeHooks()
    if not applyHooked and type(_G._ECME_Apply) == "function"
        and type(hooksecurefunc) == "function" then
        local ok = pcall(hooksecurefunc, "_ECME_Apply", function()
            -- The Tracking Bars options debounce their own rebuild by 0.05s.
            QueueApply(0.1)
        end)
        if ok then applyHooked = true end
    end

    if not refreshHooked and EllesmereUI
        and type(EllesmereUI.RefreshPage) == "function"
        and type(hooksecurefunc) == "function" then
        local ok = pcall(hooksecurefunc, EllesmereUI, "RefreshPage", function()
            QueueApply(0.1)
        end)
        if ok then refreshHooked = true end
    end
end

InstallPopupHook()
InstallRuntimeHooks()

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
eventFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
eventFrame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_SPECIALIZATION_CHANGED" and unit ~= "player" then
        return
    end

    InstallPopupHook()
    InstallRuntimeHooks()
    QueueApply(event == "PLAYER_LOGIN" and 0.5 or 0.25)
end)

-- Covers reloads where the parent's PLAYER_LOGIN work creates frames after our
-- own event callback. Stored colors start the ongoing audit once discovered.
QueueApply(0.75)

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- SettingsPanel: the addon's page in the game options (Settings API, as in UsedIn).
-- Every control is a proxy setting reading and writing through Settings, so the
-- validation and the SETTINGS_CHANGED event stay in one place.

local ADDON, NS = ...
local L = NS.L

local SettingsPanel = NS.Class()
NS.SettingsPanel = SettingsPanel

function SettingsPanel:Init(settings, catalog, capabilities, registry)
    self.settings = settings
    self.catalog = catalog
    self.capabilities = capabilities
    self.registry = registry
end

function SettingsPanel:IsSupported()
    return Settings ~= nil and Settings.RegisterVerticalLayoutCategory ~= nil and Settings.RegisterProxySetting ~= nil
end

-- variable: unique id; getter/setter work on our Settings object.
function SettingsPanel:Checkbox(variable, label, tooltip, getter, setter)
    local setting = Settings.RegisterProxySetting(self.category, string.format("FindMyCrafter_%s", variable),
        Settings.VarType.Boolean, label, getter(), getter, setter)
    Settings.CreateCheckbox(self.category, setting, tooltip)
end

function SettingsPanel:Slider(variable, label, tooltip, min, max, step, getter, setter)
    local setting = Settings.RegisterProxySetting(self.category, string.format("FindMyCrafter_%s", variable),
        Settings.VarType.Number, label, getter(), getter, setter)
    local options = Settings.CreateSliderOptions(min, max, step)
    if options.SetLabelFormatter and MinimalSliderWithSteppersMixin then
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
    end
    Settings.CreateSlider(self.category, setting, options, tooltip)
end

function SettingsPanel:Section(title)
    if self.layout and CreateSettingsListSectionHeaderInitializer then
        self.layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(title))
    end
end

-- Boolean setting stored under `key` in Settings.
function SettingsPanel:Flag(key, label, tooltip)
    local s = self.settings
    self:Checkbox(key, label, tooltip, function() return s:Get(key) == true end, function(v) s:Set(key, v) end)
end

function SettingsPanel:Build()
    local s = self.settings
    self.category, self.layout = Settings.RegisterVerticalLayoutCategory("FindMyCrafter")

    self:Section(L.OPT_SECTION_CRAFTER)
    self:Flag("isAvailable", L.OPT_AVAILABLE, L.OPT_AVAILABLE_DESC)
    for _, id in ipairs(self.catalog:Ids()) do
        self:Checkbox(string.format("show%d", id), string.format(L.OPT_SHOW_PROFESSION, self.catalog:Name(id)),
            L.OPT_SHOW_PROFESSION_DESC,
            function() return not s:IsProfessionHidden(id) end,
            function(v) s:SetProfessionHidden(id, not v) end)
    end
    self:Flag("shareZone", L.OPT_SHARE_ZONE, L.OPT_SHARE_ZONE_DESC)
    self:Slider("announceMinutes", L.OPT_ANNOUNCE, L.OPT_ANNOUNCE_DESC, 5, 30, 1,
        function() return math.floor(s:Get("announceIntervalSec") / 60) end,
        function(v) s:Set("announceIntervalSec", v * 60) end)

    self:Section(L.OPT_SECTION_LANGUAGES)
    for _, code in ipairs(NS.LANGUAGES) do
        self:Checkbox(string.format("lang%s", code), L[string.format("LANG_%s", code)] or code, L.OPT_LANGUAGE_DESC,
            function() return s:SpeaksLanguage(code) end,
            function(v) s:SetLanguage(code, v) end)
    end

    self:Section(L.OPT_SECTION_SOURCES)
    for _, c in ipairs(self.registry:All()) do
        local desc = L[string.format("OPT_SOURCE_%s_DESC", c.key)]
        if not c:IsAvailable() then desc = string.format("%s %s", desc, L.OPT_SOURCE_UNAVAILABLE) end
        self:Flag(c.settingKey, L[string.format("OPT_SOURCE_%s", c.key)], desc)
    end
    self:Slider("cacheRetentionDays", L.OPT_RETENTION, L.OPT_RETENTION_DESC, 1, 60, 1,
        function() return s:Get("cacheRetentionDays") end,
        function(v) s:Set("cacheRetentionDays", v) end)

    self:Section(L.OPT_SECTION_DISPLAY)
    self:Checkbox("minimap", L.OPT_MINIMAP, nil,
        function() return not s:Get("minimap").hide end,
        function(v)
            s:Get("minimap").hide = not v
            s:Set("minimap", s:Get("minimap"))
        end)

    Settings.RegisterAddOnCategory(self.category)
end

function SettingsPanel:Open()
    if not self.category then
        NS.Print(L.OPTIONS_UNAVAILABLE)
        return
    end
    if Settings.OpenToCategory then Settings.OpenToCategory(self.category:GetID()) end
end

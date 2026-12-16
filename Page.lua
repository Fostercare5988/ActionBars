-- The ActionBars page in ClassicAPI's Settings window (AddOn Options, or
-- /ab): the profiles, the extra bars, the look; and a Layout page per bar.
local _, FB = ...

local db = ActionBarsDB
local Bool, Number = Settings.VarType.Boolean, Settings.VarType.Number

local chosen -- the profile picked in the list; nil: the one in use
local category, profile

-- The profile the three buttons act on; "" while there is none.
local function Chosen() return chosen or FB.Current() or FB.Names()[1] or "" end

-- After a load, save or delete, and when the window closes, the list is back on the profile in use.
function FB.Changed()
    chosen = nil
    if profile then profile:NotifyUpdate() end
end
SettingsPanel:HookScript("OnHide", FB.Changed)

function FB.Open()
    FB.Changed()
    Settings.OpenToCategory(category:GetID())
end

StaticPopupDialogs.ACTIONBARS_NEW = {
    text = "Save the buttons on your action bars as:",
    button1 = SAVE, button2 = CANCEL,
    hasEditBox = 1, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnShow = function() _G[this:GetName() .. "EditBox"]:SetFocus() end, -- vanillaforge-ignore: this-global (StaticPopup passes only data)
    -- Returning true keeps the popup open, so an empty name can be typed again.
    OnAccept = function() return not FB.Save(_G[this:GetParent():GetName() .. "EditBox"]:GetText()) end, -- vanillaforge-ignore: this-global (StaticPopup passes only data)
    EditBoxOnEnterPressed = function() if FB.Save(this:GetText()) then this:GetParent():Hide() end end, -- vanillaforge-ignore: this-global (StaticPopup passes only data)
    EditBoxOnEscapePressed = function() this:GetParent():Hide() end, -- vanillaforge-ignore: this-global (StaticPopup passes only data)
}

StaticPopupDialogs.ACTIONBARS_DELETE = {
    text = "Delete the profile \"%s\"?",
    button1 = YES, button2 = NO,
    timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function(name) FB.Delete(name) end,
}

SettingsRegistrar:AddRegistrant(function()
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory("ActionBars")
    -- Not saved: the page only points at a profile. Defaults leaves it.
    profile = Settings.RegisterProxySetting(category, "ActionBars_Profile", Settings.VarType.String,
        "Profile", Chosen, Chosen, function(name) chosen = name end)
    local list = Settings.CreateDropdown(category, profile, function()
        local choices, current = Settings.CreateControlTextContainer(), FB.Current()
        for _, name in ipairs(FB.Names()) do choices:Add(name, name == current and name .. " (in use)" or name) end
        if Chosen() == "" then choices:Add("", "No profiles yet") end
        return choices:GetData()
    end, "The profile the three buttons below act on. It opens on the profile in use: the last one loaded or saved.")
    local function Picked() return Chosen() ~= "" end
    for _, row in ipairs({
        CreateSettingsButtonInitializer("Load", "Load", function() FB.Load(Chosen()) end,
            "Put this profile's buttons on your action bars.", false),
        CreateSettingsButtonInitializer("Save over it", "Save", function() FB.Save(Chosen()) end,
            "Replace this profile with the buttons on your bars now.", false),
        CreateSettingsButtonInitializer("Delete", "Delete",
            function() StaticPopup_Show("ACTIONBARS_DELETE", Chosen(), nil, Chosen()) end,
            "Delete this profile. You are asked first.", false),
    }) do
        row:SetParentInitializer(list, Picked)
        layout:AddInitializer(row)
    end
    layout:AddInitializer(CreateSettingsButtonInitializer("New profile", "Save bars as...",
        function() StaticPopup_Show("ACTIONBARS_NEW") end,
        "Save the buttons on your bars under a new name.", true))
    local minimap = Settings.RegisterAddOnSetting(category, "ActionBars_minimap", "minimap", db, Bool,
        "Minimap button", FB.DEFAULTS.minimap)
    minimap:SetValueChangedCallback(FB.MinimapButton)
    Settings.CreateCheckbox(category, minimap,
        "A button on the minimap: click it to load, save or delete a profile, right-click it for this page.")

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Bars"))
    local function Slider(cat, variable, key, tbl, name, default, low, high, step, tooltip, changed)
        local setting = Settings.RegisterAddOnSetting(cat, variable, key, tbl, Number, name, default)
        local options = Settings.CreateSliderOptions(low, high, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
        setting:SetValueChangedCallback(changed)
        return Settings.CreateSlider(cat, setting, options, tooltip)
    end
    local function Checkbox(cat, variable, key, tbl, name, default, tooltip, changed)
        local setting = Settings.RegisterAddOnSetting(cat, variable, key, tbl, Bool, name, default)
        setting:SetValueChangedCallback(changed)
        return Settings.CreateCheckbox(cat, setting, tooltip)
    end
    Slider(category, "ActionBars_extraBars", "extraBars", db, "Extra bars", FB.DEFAULTS.extraBars,
        1, FB.MAX_EXTRA, 1, "How many extra bars. The first use the action slots your class does not page to; "
        .. "the rest hold spells, items, macros and sets of their own.", FB.LayoutAll)
    layout:AddInitializer(CreateSettingsButtonInitializer("Move bars", "Move bars", FB.Move,
        "Drag the bars where you want them. Press again to lock them.", true))
    for _, switch in ipairs({
        { "hideGryphons", "Hide Gryphons", "No gryphons at the ends of the main bar." },
        { "floating", "Floating Actionbar", "No bar art: buttons with a thin frame, flat XP and reputation bars." },
        { "shortMain", "Reduced Actionbar Size", "No bag and menu buttons; the XP bar as wide as the main bar." },
        { "hideStanceBar", "Hide Stealth / Stance Bar", "No stance, form or stealth bar." },
        { "redRange", "Red Out Of Range", "An icon turns red while your target is out of its range." },
    }) do
        local key = switch[1]
        Checkbox(category, "ActionBars_" .. key, key, db, switch[2], FB.DEFAULTS[key], switch[3], function()
            FB.Look()
            FB.Redraw()
        end)
    end
    Settings.RegisterAddOnCategory(category)

    -- Layout: a section per bar; an extra bar's rows show while the bar exists.
    local sub, rows = Settings.RegisterVerticalLayoutSubcategory(category, "Layout")
    for _, bar in ipairs(FB.bars) do
        local function Exists() return not bar.extra or bar.extra <= db.extraBars end
        local function Changed() FB.Layout(bar) end
        local cfg, prefix = bar.cfg, "ActionBars_" .. bar.key .. "_"
        local header = CreateSettingsListSectionHeaderInitializer(bar.name)
        rows:AddInitializer(header)
        local list = { header,
            Checkbox(sub, prefix .. "shown", "shown", cfg, "Shown", FB.LayoutDefault(bar, "shown"),
                "Show this bar.", Changed),
            Slider(sub, prefix .. "scale", "scale", cfg, "Size", FB.LayoutDefault(bar, "scale"), 0.5, 2, 0.05,
                "The size of the buttons.", Changed),
            Slider(sub, prefix .. "columns", "columns", cfg, "Buttons per row", FB.LayoutDefault(bar, "columns"),
                1, 12, 1, "How many buttons in a row.", Changed),
            Slider(sub, prefix .. "spacing", "spacing", cfg, "Spacing", FB.LayoutDefault(bar, "spacing"), 0, 20, 1,
                "The gap between the buttons.", Changed),
            Checkbox(sub, prefix .. "showEmpty", "showEmpty", cfg, "Show empty", FB.LayoutDefault(bar, "showEmpty"),
                "Show the buttons that hold nothing.", Changed),
        }
        bar.placed = Settings.RegisterProxySetting(sub, prefix .. "placed", Bool, "Placed by hand", false,
            function() return bar.holder:IsUserPlaced() and true or false end,
            function(placed) FB.SetPlaced(bar, placed) end)
        list[#list + 1] = Settings.CreateCheckbox(sub, bar.placed,
            "On after you drag the bar with Move bars. Turn it off to put the bar back in its own spot.")
        for _, row in ipairs(list) do row:AddShownPredicate(Exists) end
    end
end)

-- /ab opens the page; /ab load <name> and /ab save <name> work in a macro.
SLASH_ACTIONBARS1, SLASH_ACTIONBARS2, SLASH_ACTIONBARS3 = "/ab", "/actionbars", "/fbars"
SlashCmdList.ACTIONBARS = function(text)
    local word, name = string.match(text or "", "^%s*(%S*)%s*(.-)%s*$")
    word = string.lower(word)
    if word == "load" then FB.Load(name)
    elseif word == "save" then FB.Save(name)
    elseif word == "" then FB.Open()
    else FB.Print("/ab opens the page. /ab load <name> and /ab save <name> load or save a profile.") end
end

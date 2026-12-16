-- ActionBars: what every button shares, on a slot or past slot 120: the
-- stock button's parts (FrameXML ActionButtonTemplate.xml, no scripts), a
-- native Cooldown that counts down, and the stock colours for usable, range,
-- key and flash (ActionButton.lua). Doc headings are ClassicAPI's docs/api.
local _, FB = ...

local db = ActionBarsDB
FB.buttons = {}
FB.hidden = CreateFrame("Frame") -- the parent of what the addon hides
FB.hidden:Hide()

-- The countdown in F12's look (### CreateFrame("Cooldown"...), SetCountdownFormatter).
local Up = Enum.NumericRuleFormatRounding.Up
local countdown = C_StringUtil.CreateNumericRuleFormatter()
countdown:SetBreakpoints({
    { threshold = 0, step = 0.1, rounding = Up, format = "|cffff4444%.1f|r" },
    { threshold = 5, step = 1, rounding = Up, format = "|cffffff33%d|r" },
    { threshold = 10, step = 1, rounding = Up, format = "|cffffffff%d|r" },
    { threshold = 60, format = "|cffffffff%dm|r", components = { { div = 60, step = 1, rounding = Up } } },
    { threshold = 3600, format = "|cffffffff%dh|r", components = { { div = 3600, step = 1, rounding = Up } } },
    { threshold = 86400, format = "|cffffffff%dd|r", components = { { div = 86400, step = 1, rounding = Up } } },
})
FB.Countdown = countdown

local EDGE = { edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 }

-- The icon's colour: usable, blue without mana, grey unusable (ActionButton_UpdateUsable),
-- and red out of range while the Red Out Of Range switch is on. Written only when it changes.
local TINT = { { 1, 1, 1 }, { 0.5, 0.5, 1 }, { 0.4, 0.4, 0.4 }, { 0.8, 0.1, 0.1 } }
local function Tint(b)
    local tint = db.redRange and b.inRange == false and 4 or b.usable or 1
    if b.tint ~= tint then b.tint = tint; b.icon:SetVertexColor(unpack(TINT[tint])) end
end

-- Floating Actionbar: a thin grey frame round a cropped icon; else the stock quickslot.
function FB.Style(b)
    if db.floating then
        b.edge:Show(); b.normal:SetAlpha(0); b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    else
        b.edge:Hide(); b.normal:SetAlpha(1); b.icon:SetTexCoord(0, 1, 0, 1)
    end
    Tint(b) -- the Red Out Of Range switch, too
end

-- The tooltip of the button under the cursor. The engine tells when it shows
-- a cooldown that counts down (GameTooltip:SetAction and SetSpellByID return
-- 1, ### GameTooltip:SetSpellByID); only then is it filled again each second,
-- and only while the cursor stays. b:Tooltip() fills it and returns that 1.
local hovered, refresh

local function Refill()
    if hovered and GameTooltip:IsOwned(hovered) then FB.Hover(hovered) else FB.Unhover() end
end

function FB.Hover(b)
    hovered = b
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    local counting = b:Tooltip()
    if counting and not refresh then refresh = C_Timer.NewTicker(1, Refill)
    elseif not counting and refresh then refresh:Cancel(); refresh = nil end
end

function FB.Unhover()
    if hovered and GameTooltip:IsOwned(hovered) then GameTooltip:Hide() end
    hovered = nil
    if refresh then refresh:Cancel(); refresh = nil end
end

local function OnEnter(self) FB.Hover(self) end
local function OnLeave() FB.Unhover() end

function FB.NewButton(name, parent)
    local b = CreateFrame("CheckButton", name, parent, "ActionButtonTemplate")
    b.icon, b.count, b.hotkey = _G[name .. "Icon"], _G[name .. "Count"], _G[name .. "HotKey"]
    b.label, b.border, b.flash = _G[name .. "Name"], _G[name .. "Border"], _G[name .. "Flash"]
    b.normal = _G[name .. "NormalTexture"]
    _G[name .. "Cooldown"]:SetParent(FB.hidden) -- the 1.12 Model; the native one counts down
    b.cooldown = CreateFrame("Cooldown", nil, b)
    b.cooldown:SetAllPoints(b)
    b.cooldown:SetCountdownFormatter(countdown)
    b.loss = CreateFrame("Cooldown", nil, b) -- the loss-of-control swipe, over the cooldown
    b.loss:SetAllPoints(b)
    b.loss:SetSwipeColor(1, 0, 0, 0.7)
    b.loss:SetDrawBling(false)
    b.loss:SetHideCountdownNumbers(true)
    b.edge = CreateFrame("Frame", nil, b)
    b.edge:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3)
    b.edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
    b.edge:SetBackdrop(EDGE)
    b.edge:SetBackdropBorderColor(0.7, 0.7, 0.7)
    b:RegisterForDrag("LeftButton", "RightButton")
    b:RegisterForClicks("AnyUp")
    b:SetScript("OnEnter", OnEnter)
    b:SetScript("OnLeave", OnLeave)
    b.key = ""
    FB.Style(b)
    FB.buttons[#FB.buttons + 1] = b
    return b
end

-- An empty button shows while the bar shows empty buttons, or while the
-- cursor holds something to drop on it (CURSOR_CHANGED, in Bars.lua).
function FB.Grid(b)
    if b.has or FB.dragging or b.bar.cfg.showEmpty then b:Show() else b:Hide() end
end

function FB.Icon(b, texture)
    b.has = texture ~= nil
    b.icon:SetTexture(texture)
    if texture then b.icon:Show() else b.icon:Hide(); FB.Cooldown(b, 0, 0, 0); FB.Loss(b) end
    b:SetNormalTexture(texture and "Interface\\Buttons\\UI-Quickslot2" or "Interface\\Buttons\\UI-Quickslot")
    b.normal:SetAlpha(db.floating and 0 or 1)
    FB.Grid(b)
end

function FB.Usable(b, usable, noMana)
    b.usable = usable and 1 or noMana and 2 or 3
    Tint(b)
end

-- The count: written only when it changes (bag and inventory events redraw every button).
function FB.Count(b, text)
    if b.shownCount ~= text then b.shownCount = text; b.count:SetText(text) end
end

-- inRange: false is out of range (a red key, or a red dot without a key);
-- true or nil (no check) is grey.
function FB.Range(b, inRange)
    if b.inRange == inRange and b.painted == b.key then return end
    b.inRange, b.painted = inRange, b.key
    if b.key ~= "" then b.hotkey:SetText(b.key)
    elseif inRange == false then b.hotkey:SetText(RANGE_INDICATOR)
    else b.hotkey:SetText("") end
    if inRange == false then b.hotkey:SetVertexColor(1, 0.1, 0.1) else b.hotkey:SetVertexColor(0.6, 0.6, 0.6) end
    Tint(b)
end

function FB.SetKey(b, key)
    b.key = key and GetBindingText(key, "KEY_", 1) or ""
    FB.Range(b, b.inRange)
end

local function Replace(b) -- the loss swipe stands in for the cooldown sweep when it ends later
    local hide = b.lossDuration > 0 and not (b.cdStart and b.cdStart + b.cdDuration > b.lossStart + b.lossDuration)
    if (b.lossHidden or false) ~= hide then
        b.lossHidden = hide
        b.cooldown:SetAlpha(hide and 0 or 1)
    end
end

function FB.Cooldown(b, start, duration, enable)
    if start > 0 and duration > 0 and enable > 0 then
        if b.cdStart ~= start or b.cdDuration ~= duration then
            b.cdStart, b.cdDuration = start, duration
            b.cooldown:SetCooldown(start, duration)
        end
    elseif b.cdStart then
        b.cdStart, b.cdDuration = nil, nil
        b.cooldown:Clear()
    end
    if b.lossDuration and b.lossDuration > 0 then Replace(b) end -- a cooldown changed during an effect
end

-- Loss of control: while a stun, fear, silence or school lockout blocks the
-- button's spell, a red swipe runs for the effect's time (### C_Spell.GetSpellLossOfControlCooldown:
-- start, duration, no table). When the effect outlasts the button's own cooldown it
-- replaces that sweep (shouldReplaceNormalCooldown). Written only when it changes.
-- UNVERIFIED: the swipe's colour, alpha and layering over the cooldown (not seen in game).
local lossActive = false
function FB.Loss(b, spell)
    local start, duration = 0, 0
    if lossActive and spell and spell > 0 then
        start, duration = C_Spell.GetSpellLossOfControlCooldown(spell)
        if not duration or duration <= 0 then start, duration = 0, 0 end
    end
    if b.lossStart == start and b.lossDuration == duration then return end
    b.lossStart, b.lossDuration = start, duration
    if duration > 0 then
        b.loss:SetCooldown(start, duration)
        Replace(b)
    else
        b.loss:Clear()
        Replace(b)
    end
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("LOSS_OF_CONTROL_UPDATE")
watcher:SetScript("OnEvent", function()
    lossActive = C_LossOfControl.GetActiveLossOfControlDataCount() > 0
    for _, b in ipairs(FB.buttons) do
        if b.has and (lossActive or (b.lossDuration or 0) > 0) then b:Loss() end
    end
end)

-- Auto-attack and auto-shot: the stock blink (ActionButton.lua: ATTACK_BUTTON_FLASH_TIME
-- lit, as long dark), played by the engine (### AnimationGroup): no Lua runs while it blinks.
local function Blink(flash)
    local blink = flash:CreateAnimationGroup()
    blink:SetLooping("REPEAT")
    for order, alpha in ipairs({ 1, 0 }) do
        local step = blink:CreateAnimation("Alpha")
        step:SetFromAlpha(alpha); step:SetToAlpha(alpha)
        step:SetDuration(ATTACK_BUTTON_FLASH_TIME); step:SetOrder(order)
    end
    return blink
end

function FB.Flash(b, on)
    on = on and true or false
    if (b.blinking or false) == on then return end
    b.blinking = on
    if on then
        b.blink = b.blink or Blink(b.flash)
        b.flash:Show(); b.blink:Play()
    else
        b.blink:Stop(); b.flash:Hide()
    end
end

-- A worn item: the stock green border (ActionButton_Update).
function FB.Equipped(b, worn)
    if worn then b.border:SetVertexColor(0, 1, 0, 0.35); b.border:Show() else b.border:Hide() end
end

function FB.Redraw()
    for _, b in ipairs(FB.buttons) do b:Draw() end
end

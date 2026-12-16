-- ActionBars: the minimap button. Click: the profiles menu (load one, save,
-- delete); right-click: the page; drag: round the minimap, the angle saved per
-- character. AutoLazy's tray takes it in like any other minimap button.
local _, FB = ...

local db = ActionBarsDB
local RADIUS, ANGLE = 80, 160 -- UNVERIFIED with a square minimap (Tweaks): there the tray holds it

local button = CreateFrame("Button", "ActionBars_Minimap", Minimap)

local function Place()
    local angle = math.rad(db.minimapAngle or ANGLE)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", RADIUS * math.cos(angle), RADIUS * math.sin(angle))
end

-- While dragged only: the angle from the minimap's centre to the pointer.
local function Drag()
    local x, y = GetCursorPosition()
    local scale, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter()
    db.minimapAngle = math.floor(math.deg(math.atan2(y / scale - cy, x / scale - cx)) + 0.5)
    Place()
end

local function InUse(name) return name == FB.Current() end

-- The menu (XMLUtil.md, Menus and dropdowns): every profile, the one in use ticked and a
-- click loads one; then save as new, save over the one in use, delete (asks first).
local function Menu(_, root)
    local names, current = FB.Names(), FB.Current()
    root:CreateTitle("Action bar profiles")
    for _, name in ipairs(names) do root:CreateRadio(name, InUse, FB.Load, name) end
    if not names[1] then root:CreateTitle("No profiles yet") end
    root:CreateDivider()
    root:CreateButton("Save bars as new...", function() StaticPopup_Show("ACTIONBARS_NEW") end)
    if current then root:CreateButton("Save over \"" .. current .. "\"", function() FB.Save(current) end) end
    if names[1] then
        local delete = root:CreateButton("Delete")
        for _, name in ipairs(names) do
            delete:CreateButton(name, function() StaticPopup_Show("ACTIONBARS_DELETE", name, nil, name) end)
        end
    end
    root:CreateDivider()
    root:CreateButton("Settings", FB.Open)
end

button:SetSize(32, 32)
button:SetFrameStrata("MEDIUM")
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:RegisterForDrag("LeftButton")
local icon = button:CreateTexture(nil, "BACKGROUND")
icon:SetSize(20, 20)
icon:SetPoint("CENTER", button, "CENTER", 0, 1)
icon:SetTexture("Interface\\AddOns\\ActionBars\\media\\ActionBars-Icon") -- three bars, the one in use lit
local border = button:CreateTexture(nil, "OVERLAY")
border:SetSize(54, 54)
border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
button:SetScript("OnClick", function(self, click)
    GameTooltip:Hide()
    if click == "RightButton" then FB.Open() else MenuUtil.CreateContextMenu(self, Menu) end
end)
button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("ActionBars")
    GameTooltip:AddLine("In use: " .. (FB.Current() or "none"), 1, 0.62, 0.22)
    GameTooltip:AddLine("Click: profiles. Right-click: settings. Drag: move.", 1, 1, 1)
    GameTooltip:Show()
end)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)
button:SetScript("OnDragStart", function(self) GameTooltip:Hide(); self:SetScript("OnUpdate", Drag) end)
button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
button:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
Place()

-- The page's switch.
function FB.MinimapButton() button:SetShown(db.minimap) end
FB.MinimapButton()

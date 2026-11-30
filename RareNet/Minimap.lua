-- Minimap button (drag around the edge) and Addon Compartment entry.
local _, ns = ...

local ICON = "Interface\\Icons\\INV_Misc_Spyglass_03"
local atan2 = math.atan2 or math.atan
local button

-- Which quarters of the minimap are round, per GetMinimapShape() (the convention LibDBIcon
-- reads; square-minimap addons define it). Order: bottom-right, bottom-left, top-right, top-left.
local MINIMAP_SHAPES = {
  ["ROUND"] = { true, true, true, true },
  ["SQUARE"] = { false, false, false, false },
  ["CORNER-TOPLEFT"] = { false, false, false, true },
  ["CORNER-TOPRIGHT"] = { false, false, true, false },
  ["CORNER-BOTTOMLEFT"] = { false, true, false, false },
  ["CORNER-BOTTOMRIGHT"] = { true, false, false, false },
  ["SIDE-LEFT"] = { false, true, false, true },
  ["SIDE-RIGHT"] = { true, false, true, false },
  ["SIDE-TOP"] = { false, false, true, true },
  ["SIDE-BOTTOM"] = { true, true, false, false },
  ["TRICORNER-TOPLEFT"] = { false, true, true, true },
  ["TRICORNER-TOPRIGHT"] = { true, false, true, true },
  ["TRICORNER-BOTTOMLEFT"] = { true, true, false, true },
  ["TRICORNER-BOTTOMRIGHT"] = { true, true, true, false },
}

-- On the circle round a round minimap, on the edge of a square one. 5 out from the edge, as
-- LibDBIcon's buttons: in line with every other addon's minimap button.
local function place()
  local angle = math.rad(ns.db.settings.minimapAngle)
  local x, y, q = math.cos(angle), math.sin(angle), 1
  if x < 0 then q = q + 1 end
  if y > 0 then q = q + 2 end
  local w = (Minimap:GetWidth() / 2) + 5
  local h = (Minimap:GetHeight() / 2) + 5
  local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
  local quad = MINIMAP_SHAPES[shape] or MINIMAP_SHAPES.ROUND
  if quad[q] then
    x, y = x * w, y * h
  else
    local dw, dh = math.sqrt(2 * w * w) - 10, math.sqrt(2 * h * h) - 10
    x = math.max(-w, math.min(x * dw, w))
    y = math.max(-h, math.min(y * dh, h))
  end
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

-- Placed again when a minimap addon resizes or reshapes the minimap (a new mask), next frame
-- so that addon's GetMinimapShape already answers for the new shape.
local function placeSoon()
  if button and C_Timer and C_Timer.After then C_Timer.After(0, place) elseif button then place() end
end

-- Right click: a small menu (the game's own context menus when available).
local function openMenu(owner)
  if MenuUtil and MenuUtil.CreateContextMenu then
    MenuUtil.CreateContextMenu(owner, function(_, root)
      root:CreateTitle("RareNet")
      root:CreateButton("Rare database", function() ns.Database.Open() end)
      root:CreateButton("Live rare list", function() ns.UI.Toggle() end)
      root:CreateButton("Settings", function() ns.Options.Toggle() end)
      root:CreateButton("Test alert", function() ns.Alert.Test() end)
    end)
  else
    ns.Options.Toggle()
  end
end

local function onClick(self, mouse)
  if mouse == "RightButton" then openMenu(self) else ns.UI.Toggle() end
end

local function build()
  button = CreateFrame("Button", "RareNetMinimapButton", Minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = button:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture(ICON)
  icon:SetSize(20, 20)
  icon:SetPoint("CENTER", 0, 1)
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  button:SetScript("OnClick", onClick)
  button:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local scale = Minimap:GetEffectiveScale()
      ns.db.settings.minimapAngle = math.deg(atan2(cy / scale - my, cx / scale - mx))
      place()
    end)
  end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("RareNet")
    GameTooltip:AddLine("Left-click: rare list", 1, 1, 1)
    GameTooltip:AddLine("Right-click: rare database, settings and more", 1, 1, 1)
    GameTooltip:AddLine("Drag: move", 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Minimap:HookScript("OnSizeChanged", placeSoon)
  if Minimap.SetMaskTexture then hooksecurefunc(Minimap, "SetMaskTexture", placeSoon) end
  place()
end

local Minimap_ = {}
ns.MinimapButton = Minimap_

function Minimap_.Update()
  if not button then return end
  if ns.db.settings.minimapHide then button:Hide() else button:Show() end
end

table.insert(ns.onLoad, function()
  ns.Safe("minimap", function()
    build()
    Minimap_.Update()
  end)
  -- The Addon Compartment (retail minimap menu) may not exist in every client.
  if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
    ns.Safe("compartment", AddonCompartmentFrame.RegisterAddon, AddonCompartmentFrame, {
      text = "RareNet", icon = ICON, notCheckable = true,
      func = function(_, input) onClick(button, input and input.buttonName) end,
    })
  end
end)

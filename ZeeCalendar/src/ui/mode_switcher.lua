-- Mode switcher
-- Vertical bookmark-style buttons for switching between views

ZeeCalendar.ModeSwitcher = {}

local ModeSwitcher = {
    switcherFrame = nil,
    buttons = {},
    buttonCount = 0
}

-- Texture atlas path and coordinates for side buttons
local TEXTURE_PATH = "Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png"
local BUTTON_TEX_LEFT = 0.625
local BUTTON_TEX_RIGHT = 0.80
-- Each button has its own texture (indexed by button order)
local BUTTON_TEX_COORDS = {
    { top = 0.5,   bottom = 0.625 },  -- Button 1
    { top = 0.625, bottom = 0.75 },   -- Button 2
    { top = 0.75,  bottom = 0.875 },  -- Button 3
}
local SHADOW_TEX_TOP = 0.875
local SHADOW_TEX_BOTTOM = 1.0

-- Button position offsets (how far left from the extended position)
local BUTTON_OFFSET_DEFAULT = -15  -- Sunken in (more hidden)
local BUTTON_OFFSET_HOVER = 0      -- Extended on hover
local BUTTON_OFFSET_ACTIVE = 0     -- Extended when active
local ANIMATION_DURATION = 0.15    -- Animation time in seconds

-- Initialize the mode switcher UI
function ZeeCalendar.ModeSwitcher.Initialize(parentFrame)
    if ModeSwitcher.switcherFrame then return end

    -- Container frame for buttons (positioned outside main window, below it in stacking order)
    local switcherFrame = CreateFrame("Frame", nil, UIParent)
    ModeSwitcher.switcherFrame = switcherFrame
    switcherFrame:SetPoint("TOPLEFT", parentFrame, "TOPRIGHT", -8, -70)  -- 10px overlap with main window, 70px below top
    switcherFrame:SetSize(100, 200)  -- Will adjust height based on buttons
    -- Use BACKGROUND strata so buttons are always below the MEDIUM strata main window
    switcherFrame:SetFrameStrata("BACKGROUND")

    -- Store reference to parent for repositioning
    switcherFrame.parentFrame = parentFrame

    -- Update position when parent moves
    parentFrame:HookScript("OnShow", function()
        ZeeCalendar.ModeSwitcher.UpdatePosition()
    end)
end

-- Add a button for a view mode
function ZeeCalendar.ModeSwitcher.AddButton(viewName, label)
    if not ModeSwitcher.switcherFrame then return end

    ModeSwitcher.buttonCount = ModeSwitcher.buttonCount + 1
    local buttonIndex = ModeSwitcher.buttonCount
    local yOffset = -(buttonIndex - 1) * 50  -- 48px height + 2px gap

    -- Create button frame (starts sunken in)
    local button = CreateFrame("Button", nil, ModeSwitcher.switcherFrame)
    button:SetSize(110, 48)
    button:SetPoint("TOP", ModeSwitcher.switcherFrame, "TOP", BUTTON_OFFSET_DEFAULT, yOffset)
    button:SetFrameLevel(ModeSwitcher.switcherFrame:GetFrameLevel() + 1)
    button:EnableMouse(true)
    button.currentOffset = BUTTON_OFFSET_DEFAULT
    button.targetOffset = BUTTON_OFFSET_DEFAULT
    button.yOffset = yOffset  -- Store for repositioning

    -- Background texture from atlas (each button has its own texture based on index)
    local texCoords = BUTTON_TEX_COORDS[buttonIndex] or BUTTON_TEX_COORDS[1]
    local bgFrame = CreateFrame("Frame", nil, button)
    bgFrame:SetAllPoints()
    bgFrame:SetFrameLevel(button:GetFrameLevel())
    local bg = bgFrame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(TEXTURE_PATH)
    bg:SetTexCoord(BUTTON_TEX_LEFT, BUTTON_TEX_RIGHT, texCoords.top, texCoords.bottom)
    button.bg = bg

    -- Shadow overlay on left side (static, parented to switcherFrame so it doesn't move with button)
    local shadowFrame = CreateFrame("Frame", nil, ModeSwitcher.switcherFrame)
    shadowFrame:SetPoint("TOPLEFT", ModeSwitcher.switcherFrame, "TOPLEFT", 0, yOffset)
    shadowFrame:SetSize(20, 48)  -- Shadow width on left edge, same height as button
    shadowFrame:SetFrameLevel(button:GetFrameLevel() + 1)
    local shadow = shadowFrame:CreateTexture(nil, "OVERLAY")
    shadow:SetAllPoints()
    shadow:SetTexture(TEXTURE_PATH)
    shadow:SetTexCoord(BUTTON_TEX_LEFT, BUTTON_TEX_LEFT + 0.035, SHADOW_TEX_TOP, SHADOW_TEX_BOTTOM)  -- Left portion of shadow
    button.shadowFrame = shadowFrame

    -- Text (on a higher frame level)
    local textFrame = CreateFrame("Frame", nil, button)
    textFrame:SetAllPoints()
    textFrame:SetFrameLevel(button:GetFrameLevel() + 10)
    local text = textFrame:CreateFontString(nil, nil, "GameFontNormal")
    text:SetPoint("CENTER", textFrame, "CENTER", 0, 0)
    text:SetText(label)
    text:SetTextColor(0.8, 0.8, 0.8, 1)
    button.text = text


    -- Animation function
    local function AnimateButton(btn, targetOffset)
        if btn.targetOffset == targetOffset then return end
        btn.targetOffset = targetOffset

        local startOffset = btn.currentOffset
        local startTime = GetTime()

        btn:SetScript("OnUpdate", function(self, elapsed)
            local progress = (GetTime() - startTime) / ANIMATION_DURATION
            if progress >= 1 then
                progress = 1
                self:SetScript("OnUpdate", nil)
            end
            -- Ease out cubic
            local easedProgress = 1 - (1 - progress)^3
            self.currentOffset = startOffset + (targetOffset - startOffset) * easedProgress
            self:ClearAllPoints()
            self:SetPoint("TOP", ModeSwitcher.switcherFrame, "TOP", self.currentOffset, self.yOffset)
        end)
    end
    button.AnimateButton = AnimateButton

    -- Hover handlers
    button:SetScript("OnEnter", function(self)
        if not self.isActive then
            AnimateButton(self, BUTTON_OFFSET_HOVER)
        end
    end)

    button:SetScript("OnLeave", function(self)
        if not self.isActive then
            AnimateButton(self, BUTTON_OFFSET_DEFAULT)
        end
    end)

    -- Click handler
    button:SetScript("OnClick", function(self)
        ZeeCalendar.ViewManager.SwitchToView(viewName)
    end)

    -- Store button data
    button.viewName = viewName
    button.isActive = false
    ModeSwitcher.buttons[viewName] = button

    -- Update switcher frame height
    ModeSwitcher.switcherFrame:SetHeight(buttonIndex * 50)
end

-- Set which button is active
function ZeeCalendar.ModeSwitcher.SetActiveButton(viewName)
    for name, button in pairs(ModeSwitcher.buttons) do
        if name == viewName then
            button.text:SetTextColor(1, 1, 1, 1)
            button.isActive = true
            button.AnimateButton(button, BUTTON_OFFSET_ACTIVE)
        else
            button.text:SetTextColor(0.8, 0.8, 0.8, 1)
            button.isActive = false
            button.AnimateButton(button, BUTTON_OFFSET_DEFAULT)
        end
    end
end

-- Update position relative to parent frame
function ZeeCalendar.ModeSwitcher.UpdatePosition()
    if not ModeSwitcher.switcherFrame or not ModeSwitcher.switcherFrame.parentFrame then return end

    -- Reanchor to parent (in case window moved)
    ModeSwitcher.switcherFrame:ClearAllPoints()
    ModeSwitcher.switcherFrame:SetPoint("TOPLEFT", ModeSwitcher.switcherFrame.parentFrame, "TOPRIGHT", -8, -70)
end

-- Show the mode switcher
function ZeeCalendar.ModeSwitcher.Show()
    if ModeSwitcher.switcherFrame then
        ModeSwitcher.switcherFrame:Show()
    end
end

-- Hide the mode switcher
function ZeeCalendar.ModeSwitcher.Hide()
    if ModeSwitcher.switcherFrame then
        ModeSwitcher.switcherFrame:Hide()
    end
end

-- Settings view controller
-- Implements BaseView interface for addon settings

ZeeCalendar.SettingsView = ZeeCalendar.SettingsView or {}

-- Create settings view instance
local SettingsView = ZeeCalendar.BaseView:New("settings")

-- UI elements
local UI = {
    scrollFrame = nil,
    contentFrame = nil,
    controls = {}  -- Store references to setting controls
}

-- Control builders
local Controls = {}

-- Create a section header
function Controls.CreateSectionHeader(parent, text, yOffset)
    local headerFrame = CreateFrame("Frame", nil, parent)
    headerFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, yOffset)
    headerFrame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, yOffset)
    headerFrame:SetHeight(30)

    local headerBg = headerFrame:CreateTexture(nil, "BACKGROUND")
    headerBg:SetAllPoints()
    headerBg:SetColorTexture(0.15, 0.15, 0.15, 0.8)

    local headerText = headerFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    headerText:SetPoint("LEFT", headerFrame, "LEFT", 10, 0)
    headerText:SetText(text)
    headerText:SetTextColor(0.9, 0.8, 0.5, 1)

    -- Bottom accent line
    local accentLine = headerFrame:CreateTexture(nil, "ARTWORK")
    accentLine:SetPoint("BOTTOMLEFT", headerFrame, "BOTTOMLEFT", 0, 0)
    accentLine:SetPoint("BOTTOMRIGHT", headerFrame, "BOTTOMRIGHT", 0, 0)
    accentLine:SetHeight(1)
    accentLine:SetColorTexture(0.9, 0.8, 0.5, 0.3)

    return headerFrame, yOffset - 35
end

-- Create a checkbox setting
function Controls.CreateCheckbox(parent, label, settingKey, defaultValue, yOffset, onChange)
    local checkFrame = CreateFrame("Frame", nil, parent)
    checkFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 25, yOffset)
    checkFrame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, yOffset)
    checkFrame:SetHeight(26)

    -- Checkbox button
    local checkbox = CreateFrame("CheckButton", nil, checkFrame)
    checkbox:SetSize(20, 20)
    checkbox:SetPoint("LEFT", checkFrame, "LEFT", 0, 0)

    -- Checkbox textures
    local cbBorder = checkbox:CreateTexture(nil, "BACKGROUND", nil, -1)
    cbBorder:SetPoint("TOPLEFT", -1, 1)
    cbBorder:SetPoint("BOTTOMRIGHT", 1, -1)
    cbBorder:SetColorTexture(0.25, 0.25, 0.25, 1)

    local bgTex = checkbox:CreateTexture(nil, "BACKGROUND")
    bgTex:SetAllPoints()
    bgTex:SetColorTexture(0.12, 0.12, 0.12, 1)
    checkbox.bgTex = bgTex

    local checkTex = checkbox:CreateTexture(nil, "OVERLAY")
    checkTex:SetPoint("CENTER")
    checkTex:SetSize(14, 14)
    checkTex:SetColorTexture(0.3, 0.7, 0.3, 1)
    checkbox:SetCheckedTexture(checkTex)

    local hoverTex = checkbox:CreateTexture(nil, "HIGHLIGHT")
    hoverTex:SetAllPoints()
    hoverTex:SetColorTexture(0.4, 0.4, 0.4, 0.5)
    checkbox:SetHighlightTexture(hoverTex)

    -- Label
    local labelText = checkFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    labelText:SetPoint("LEFT", checkbox, "RIGHT", 8, 0)
    labelText:SetText(label)
    labelText:SetTextColor(0.9, 0.9, 0.9, 1)

    -- Initialize value
    local currentValue = ZeeCalendar.Settings.GetSetting(settingKey, defaultValue)
    checkbox:SetChecked(currentValue)

    -- On click handler
    checkbox:SetScript("OnClick", function(self)
        local newValue = self:GetChecked()
        ZeeCalendar.Settings.SetSetting(settingKey, newValue)
        if onChange then
            onChange(newValue)
        end
    end)

    -- Store reference
    UI.controls[settingKey] = checkbox

    return checkFrame, yOffset - 30
end

-- Create a dropdown setting
function Controls.CreateDropdown(parent, label, options, settingKey, defaultValue, yOffset)
    local dropFrame = CreateFrame("Frame", nil, parent)
    dropFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 25, yOffset)
    dropFrame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, yOffset)
    dropFrame:SetHeight(26)

    -- Label
    local labelText = dropFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    labelText:SetPoint("LEFT", dropFrame, "LEFT", 0, 0)
    labelText:SetText(label)
    labelText:SetTextColor(0.9, 0.9, 0.9, 1)

    -- Dropdown button
    local dropdownBtn = CreateFrame("Button", nil, dropFrame)
    dropdownBtn:SetSize(120, 22)
    dropdownBtn:SetPoint("LEFT", labelText, "RIGHT", 10, 0)

    local dropBorder = dropdownBtn:CreateTexture(nil, "BACKGROUND", nil, -1)
    dropBorder:SetPoint("TOPLEFT", -1, 1)
    dropBorder:SetPoint("BOTTOMRIGHT", 1, -1)
    dropBorder:SetColorTexture(0.25, 0.25, 0.25, 1)

    local dropBg = dropdownBtn:CreateTexture(nil, "BACKGROUND")
    dropBg:SetAllPoints()
    dropBg:SetColorTexture(0.12, 0.12, 0.12, 1)

    local dropHighlight = dropdownBtn:CreateTexture(nil, "HIGHLIGHT")
    dropHighlight:SetAllPoints()
    dropHighlight:SetColorTexture(0.3, 0.3, 0.5, 0.3)

    local dropText = dropdownBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    dropText:SetPoint("LEFT", dropdownBtn, "LEFT", 8, 0)
    dropText:SetJustifyH("LEFT")
    dropdownBtn.text = dropText

    local dropArrow = dropdownBtn:CreateTexture(nil, "OVERLAY")
    dropArrow:SetSize(8, 6)
    dropArrow:SetPoint("RIGHT", dropdownBtn, "RIGHT", -6, 0)
    dropArrow:SetColorTexture(0.7, 0.7, 0.7, 1)
    dropArrow:SetVertexOffset(2, 4, 0)   -- lower-left → center
    dropArrow:SetVertexOffset(4, -4, 0)  -- lower-right → center

    -- Current value
    local currentValue = ZeeCalendar.Settings.GetSetting(settingKey, defaultValue)
    for _, opt in ipairs(options) do
        if opt.value == currentValue then
            dropText:SetText(opt.label)
            break
        end
    end

    -- Dropdown menu (hidden by default)
    local dropdownMenu = CreateFrame("Frame", nil, dropdownBtn)
    dropdownMenu:SetPoint("TOPLEFT", dropdownBtn, "BOTTOMLEFT", 0, -2)
    dropdownMenu:SetWidth(120)
    dropdownMenu:SetFrameStrata("DIALOG")
    dropdownMenu:SetFrameLevel(dropdownBtn:GetFrameLevel() + 100)
    dropdownMenu:Hide()

    local menuBg = dropdownMenu:CreateTexture(nil, "BACKGROUND")
    menuBg:SetAllPoints()
    menuBg:SetColorTexture(0.1, 0.1, 0.1, 0.95)

    local menuBorder = dropdownMenu:CreateTexture(nil, "BORDER")
    menuBorder:SetPoint("TOPLEFT", -1, 1)
    menuBorder:SetPoint("BOTTOMRIGHT", 1, -1)
    menuBorder:SetColorTexture(0.25, 0.25, 0.25, 1)

    -- Create option buttons
    local optionHeight = 20
    dropdownMenu:SetHeight(#options * optionHeight + 4)

    for i, opt in ipairs(options) do
        local optBtn = CreateFrame("Button", nil, dropdownMenu)
        optBtn:SetSize(116, optionHeight)
        optBtn:SetPoint("TOPLEFT", dropdownMenu, "TOPLEFT", 2, -2 - (i - 1) * optionHeight)

        local optText = optBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        optText:SetPoint("LEFT", optBtn, "LEFT", 5, 0)
        optText:SetText(opt.label)

        local optHighlight = optBtn:CreateTexture(nil, "HIGHLIGHT")
        optHighlight:SetAllPoints()
        optHighlight:SetColorTexture(0.3, 0.3, 0.5, 0.5)

        optBtn:SetScript("OnClick", function()
            ZeeCalendar.Settings.SetSetting(settingKey, opt.value)
            dropText:SetText(opt.label)
            dropdownMenu:Hide()
        end)
    end

    -- Toggle menu on button click
    dropdownBtn:SetScript("OnClick", function()
        if dropdownMenu:IsShown() then
            dropdownMenu:Hide()
        else
            dropdownMenu:Show()
        end
    end)

    -- Close menu when clicking elsewhere
    dropdownMenu:SetScript("OnShow", function(self)
        self:SetScript("OnUpdate", function(self)
            if not MouseIsOver(self) and not MouseIsOver(dropdownBtn) and IsMouseButtonDown("LeftButton") then
                self:Hide()
            end
        end)
    end)

    dropdownMenu:SetScript("OnHide", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    -- Store reference
    UI.controls[settingKey] = {button = dropdownBtn, text = dropText, options = options}

    return dropFrame, yOffset - 30
end

-- Create a slider setting
function Controls.CreateSlider(parent, label, minVal, maxVal, step, settingKey, defaultValue, yOffset)
    local sliderFrame = CreateFrame("Frame", nil, parent)
    sliderFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 25, yOffset)
    sliderFrame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -25, yOffset)
    sliderFrame:SetHeight(40)

    -- Label
    local labelText = sliderFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    labelText:SetPoint("TOPLEFT", sliderFrame, "TOPLEFT", 0, 0)
    labelText:SetText(label)
    labelText:SetTextColor(0.9, 0.9, 0.9, 1)

    -- Value display
    local valueText = sliderFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    valueText:SetPoint("TOPRIGHT", sliderFrame, "TOPRIGHT", 0, 0)

    -- Custom slider track
    local trackFrame = CreateFrame("Frame", nil, sliderFrame)
    trackFrame:SetPoint("TOPLEFT", sliderFrame, "TOPLEFT", 0, -20)
    trackFrame:SetPoint("TOPRIGHT", sliderFrame, "TOPRIGHT", 0, -20)
    trackFrame:SetHeight(6)

    local trackBorder = trackFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
    trackBorder:SetPoint("TOPLEFT", -1, 1)
    trackBorder:SetPoint("BOTTOMRIGHT", 1, -1)
    trackBorder:SetColorTexture(0.25, 0.25, 0.25, 1)

    local trackBg = trackFrame:CreateTexture(nil, "BACKGROUND")
    trackBg:SetAllPoints()
    trackBg:SetColorTexture(0.12, 0.12, 0.12, 1)

    -- Fill bar (left edge to thumb)
    local fillTex = trackFrame:CreateTexture(nil, "ARTWORK")
    fillTex:SetPoint("TOPLEFT", trackFrame, "TOPLEFT", 0, 0)
    fillTex:SetPoint("BOTTOMLEFT", trackFrame, "BOTTOMLEFT", 0, 0)
    fillTex:SetWidth(1)
    fillTex:SetColorTexture(0.35, 0.55, 0.8, 0.8)

    -- Thumb button
    local thumb = CreateFrame("Button", nil, trackFrame)
    thumb:SetSize(12, 16)
    thumb:SetPoint("CENTER", trackFrame, "LEFT", 0, 0)
    thumb:SetFrameLevel(trackFrame:GetFrameLevel() + 5)

    local thumbTex = thumb:CreateTexture(nil, "ARTWORK")
    thumbTex:SetAllPoints()
    thumbTex:SetColorTexture(0.7, 0.7, 0.7, 1)

    local thumbHighlight = thumb:CreateTexture(nil, "HIGHLIGHT")
    thumbHighlight:SetAllPoints()
    thumbHighlight:SetColorTexture(0.85, 0.85, 0.85, 1)

    -- Slider state
    local isDragging = false
    local currentValue = ZeeCalendar.Settings.GetSetting(settingKey, defaultValue)

    local function UpdateThumbPosition(value)
        local trackWidth = trackFrame:GetWidth()
        if trackWidth <= 0 then trackWidth = 1 end
        local fraction = (value - minVal) / (maxVal - minVal)
        fraction = math.max(0, math.min(1, fraction))
        local xOffset = fraction * trackWidth
        thumb:ClearAllPoints()
        thumb:SetPoint("CENTER", trackFrame, "LEFT", xOffset, 0)
        fillTex:SetWidth(math.max(1, xOffset))
    end

    local function SetSliderValue(value)
        -- Snap to step
        value = math.floor(value / step + 0.5) * step
        value = math.max(minVal, math.min(maxVal, value))
        currentValue = value
        ZeeCalendar.Settings.SetSetting(settingKey, value)
        valueText:SetText(string.format("%g", value))
        UpdateThumbPosition(value)
    end

    -- Initialize
    valueText:SetText(string.format("%g", currentValue))

    -- Defer initial position until frame has width
    trackFrame:SetScript("OnSizeChanged", function()
        UpdateThumbPosition(currentValue)
    end)

    -- Drag logic
    thumb:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then
            isDragging = true
        end
    end)

    thumb:SetScript("OnMouseUp", function(self, button)
        if button == "LeftButton" then
            isDragging = false
        end
    end)

    trackFrame:EnableMouse(true)
    trackFrame:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then
            local cx = select(1, GetCursorPosition()) / self:GetEffectiveScale()
            local left = self:GetLeft()
            local width = self:GetWidth()
            local fraction = (cx - left) / width
            fraction = math.max(0, math.min(1, fraction))
            local newValue = minVal + fraction * (maxVal - minVal)
            SetSliderValue(newValue)
            isDragging = true
        end
    end)

    trackFrame:SetScript("OnMouseUp", function(self, button)
        if button == "LeftButton" then
            isDragging = false
        end
    end)

    trackFrame:SetScript("OnUpdate", function(self)
        if isDragging then
            local cx = select(1, GetCursorPosition()) / self:GetEffectiveScale()
            local left = self:GetLeft()
            local width = self:GetWidth()
            if left and width and width > 0 then
                local fraction = (cx - left) / width
                fraction = math.max(0, math.min(1, fraction))
                local newValue = minVal + fraction * (maxVal - minVal)
                SetSliderValue(newValue)
            end
            if not IsMouseButtonDown("LeftButton") then
                isDragging = false
            end
        end
    end)

    -- Expose SetValue/GetValue for the Update() refresh logic
    local sliderProxy = {
        SetValue = function(self, v) SetSliderValue(v) end,
        GetValue = function(self) return currentValue end,
    }

    -- Store reference
    UI.controls[settingKey] = sliderProxy

    return sliderFrame, yOffset - 45
end

-- Initialize the settings view
function SettingsView:Initialize(containerFrame)
    -- Store container reference
    self.containerFrame = containerFrame

    -- Create scroll frame (no template - no Blizzard scrollbar)
    local scrollFrame = CreateFrame("ScrollFrame", nil, containerFrame)
    UI.scrollFrame = scrollFrame
    scrollFrame:SetPoint("TOPLEFT", containerFrame, "TOPLEFT", 0, 0)
    scrollFrame:SetPoint("BOTTOMRIGHT", containerFrame, "BOTTOMRIGHT", 0, 16)  -- Leave room for resize icon

    -- Create content frame
    local contentFrame = CreateFrame("Frame", nil, scrollFrame)
    UI.contentFrame = contentFrame
    contentFrame:SetWidth(scrollFrame:GetWidth())
    contentFrame:SetHeight(400)  -- Will be adjusted based on content
    scrollFrame:SetScrollChild(contentFrame)

    -- Background
    local bg = contentFrame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.08, 0.08, 0.08, 1)

    -- Build settings UI
    local yOffset = -10

    -- === General section ===
    _, yOffset = Controls.CreateSectionHeader(contentFrame, "General", yOffset)
    _, yOffset = Controls.CreateDropdown(contentFrame, "Week starts on:", {
        {label = "Sunday", value = "sunday"},
        {label = "Monday", value = "monday"}
    }, "weekStartDay", "sunday", yOffset)
    _, yOffset = Controls.CreateDropdown(contentFrame, "Default view on open:", {
        {label = "Last Used", value = "lastUsed"},
        {label = "Timeline", value = "timeline"},
        {label = "Month", value = "month"}
    }, "defaultView", "lastUsed", yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Remember window position", "rememberWindowPosition", true, yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Show minimap button", "showMinimapButton", true, yOffset, function(newValue)
        ZeeCalendar.MinimapButton.SetVisibility(newValue)
    end)

    yOffset = yOffset - 12  -- Extra spacing between sections

    -- === Event Filters section ===
    _, yOffset = Controls.CreateSectionHeader(contentFrame, "Event Filters", yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Holidays", "filterHolidays", true, yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "PvP", "filterPvP", true, yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Dungeons & Raids", "filterDungeons", true, yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Bonus Events", "filterBonusEvents", true, yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Micro-Holidays", "filterMicroHolidays", true, yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Player & Guild Events", "filterPlayerGuild", true, yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Other", "filterOther", true, yOffset)

    yOffset = yOffset - 12

    -- === Appearance section ===
    _, yOffset = Controls.CreateSectionHeader(contentFrame, "Appearance", yOffset)
    _, yOffset = Controls.CreateSlider(contentFrame, "Event bar brightness:", 0.3, 1.0, 0.1, "eventBarBrightness", 0.5, yOffset)

    yOffset = yOffset - 12

    -- === Timeline section ===
    _, yOffset = Controls.CreateSectionHeader(contentFrame, "Timeline", yOffset)
    _, yOffset = Controls.CreateCheckbox(contentFrame, "Show current time indicator", "showCurrentTimeIndicator", true, yOffset)
    _, yOffset = Controls.CreateDropdown(contentFrame, "Default zoom:", {
        {label = "1 Week", value = "1week"},
        {label = "2 Weeks", value = "2weeks"},
        {label = "1 Month", value = "1month"},
        {label = "3 Months", value = "3months"}
    }, "timelineDefaultZoom", "2weeks", yOffset)
    _, yOffset = Controls.CreateSlider(contentFrame, "Zoom sensitivity:", 1.05, 1.30, 0.05, "zoomSensitivity", 1.10, yOffset)

    yOffset = yOffset - 12

    -- === Month View section ===
    _, yOffset = Controls.CreateSectionHeader(contentFrame, "Month View", yOffset)
    _, yOffset = Controls.CreateSlider(contentFrame, "Event bar height:", 18, 40, 2, "eventBarHeight", 30, yOffset)

    -- Update content frame height
    contentFrame:SetHeight(math.abs(yOffset) + 20)

    -- Mouse wheel scrolling
    contentFrame:EnableMouseWheel(true)
    contentFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = scrollFrame:GetVerticalScroll()
        local maxScroll = scrollFrame:GetVerticalScrollRange()
        local newScroll = current - (delta * 30)
        newScroll = math.max(0, math.min(newScroll, maxScroll))
        scrollFrame:SetVerticalScroll(newScroll)
    end)

    self.isInitialized = true
end

-- Show and activate the settings view
function SettingsView:Show()
    if not self.isInitialized then
        error("SettingsView not initialized")
    end

    UI.scrollFrame:Show()
    self:Update()
end

-- Hide and deactivate the settings view
function SettingsView:Hide()
    if not self.isInitialized then return end

    UI.scrollFrame:Hide()
end

-- Update the settings display
function SettingsView:Update()
    if not self.isInitialized then return end

    -- Refresh control values from settings
    for settingKey, control in pairs(UI.controls) do
        if control.SetChecked then
            -- Checkbox
            local value = ZeeCalendar.Settings.GetSetting(settingKey, control:GetChecked())
            control:SetChecked(value)
        elseif control.SetValue then
            -- Slider
            local value = ZeeCalendar.Settings.GetSetting(settingKey, control:GetValue())
            control:SetValue(value)
        elseif control.button then
            -- Dropdown
            local value = ZeeCalendar.Settings.GetSetting(settingKey, nil)
            if value and control.options then
                for _, opt in ipairs(control.options) do
                    if opt.value == value then
                        control.text:SetText(opt.label)
                        break
                    end
                end
            end
        end
    end
end

-- Save settings-specific state
function SettingsView:SaveState()
    local scrollPos = UI.scrollFrame and UI.scrollFrame:GetVerticalScroll() or 0

    ZeeCalendar.Settings.SaveViewState("settings", {
        scrollPosition = scrollPos
    })
end

-- Load settings-specific state
function SettingsView:LoadState()
    local state = ZeeCalendar.Settings.LoadViewState("settings")

    if state and state.scrollPosition and UI.scrollFrame then
        UI.scrollFrame:SetVerticalScroll(state.scrollPosition)
    end
end

-- Handle window resize
function SettingsView:OnResize(width, height)
    if not self.isInitialized then return end

    -- Update content frame width to match scroll frame
    UI.contentFrame:SetWidth(UI.scrollFrame:GetWidth())
end

-- Register the settings view
ZeeCalendar.SettingsViewInstance = SettingsView

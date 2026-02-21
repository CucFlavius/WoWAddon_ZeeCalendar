-- Month navigation
-- Handles month switching controls (Prev/Next/Today buttons)

ZeeCalendar.MonthView.Navigation = {}

local Navigation = {
    navFrame = nil,
    prevButton = nil,
    nextButton = nil,
    todayButton = nil,
    monthYearText = nil,
    currentMonth = 0,
    currentYear = 0,
    onMonthChanged = nil  -- Callback when month changes
}

local MONTH_NAMES = {"January", "February", "March", "April", "May", "June",
                     "July", "August", "September", "October", "November", "December"}

-- Create navigation UI
function ZeeCalendar.MonthView.Navigation.CreateNavigation(parent)
    -- Navigation bar frame
    local navFrame = CreateFrame("Frame", nil, parent)
    Navigation.navFrame = navFrame
    navFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    navFrame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    navFrame:SetHeight(30)

    -- Tiled background (matches ruler theming)
    local navBg = navFrame:CreateTexture(nil, "BACKGROUND")
    navBg:SetAllPoints()
    navBg:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\background.png", "REPEAT", "REPEAT")
    navBg:SetHorizTile(true)
    navBg:SetTexCoord(0, 1, 0.1, 0.18)

    -- Vignette overlay (darken edges, like ruler)
    local vignetteFrame = CreateFrame("Frame", nil, navFrame)
    vignetteFrame:SetAllPoints()
    vignetteFrame:SetFrameLevel(navFrame:GetFrameLevel() + 50)
    local vignette = vignetteFrame:CreateTexture(nil, "OVERLAY")
    vignette:SetAllPoints()
    vignette:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\vignette.png")
    vignette:SetTexCoord(0.0, 0.5, 0.5, 1.0)  -- Bottom-left quadrant
    vignette:SetVertexColor(1, 1, 1, 0.5)
    vignette:SetBlendMode("MOD")

    -- Secondary texture overlay (ruler accent pattern)
    local secondaryOverlay = navFrame:CreateTexture(nil, "ARTWORK")
    secondaryOverlay:SetAllPoints()
    secondaryOverlay:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    secondaryOverlay:SetTexCoord(0.502, 0.623, 0.51, 0.624)
    secondaryOverlay:SetVertexColor(1, 1, 1, 0.7)

    -- Edge glow below nav bar (yellowish, like ruler)
    local edgeGlow = CreateFrame("Frame", nil, navFrame)
    edgeGlow:SetPoint("BOTTOMLEFT", navFrame, "BOTTOMLEFT", 0, -2)
    edgeGlow:SetPoint("BOTTOMRIGHT", navFrame, "BOTTOMRIGHT", 0, -2)
    edgeGlow:SetHeight(navFrame:GetHeight())
    edgeGlow:SetFrameLevel(navFrame:GetFrameLevel() + 4)
    local edgeGlowTex = edgeGlow:CreateTexture(nil, "OVERLAY")
    edgeGlowTex:SetAllPoints()
    edgeGlowTex:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    edgeGlowTex:SetTexCoord(0.26, 0.373, 0.51, 0.624)
    edgeGlowTex:SetVertexColor(1, 1, 0.7, 0.8)

    -- Prev button
    local prevButton = CreateFrame("Button", nil, navFrame)
    Navigation.prevButton = prevButton
    prevButton:SetSize(60, 24)
    prevButton:SetPoint("LEFT", navFrame, "LEFT", 10, 0)
    prevButton:SetFrameLevel(navFrame:GetFrameLevel() + 1)

    local prevBgFrame = CreateFrame("Frame", nil, prevButton)
    prevBgFrame:SetAllPoints()
    prevBgFrame:SetFrameLevel(prevButton:GetFrameLevel())
    local prevBg = prevBgFrame:CreateTexture()
    prevBg:SetAllPoints()
    prevBg:SetColorTexture(0.2, 0.2, 0.2, 1)

    local prevTextFrame = CreateFrame("Frame", nil, prevButton)
    prevTextFrame:SetAllPoints()
    prevTextFrame:SetFrameLevel(prevButton:GetFrameLevel() + 10)
    local prevText = prevTextFrame:CreateFontString(nil, nil, "GameFontNormal")
    prevText:SetPoint("CENTER")
    prevText:SetText("< Prev")

    prevButton:SetScript("OnClick", function()
        ZeeCalendar.MonthView.Navigation.GoToPreviousMonth()
    end)

    -- Next button
    local nextButton = CreateFrame("Button", nil, navFrame)
    Navigation.nextButton = nextButton
    nextButton:SetSize(60, 24)
    nextButton:SetPoint("RIGHT", navFrame, "RIGHT", -10, 0)
    nextButton:SetFrameLevel(navFrame:GetFrameLevel() + 1)

    local nextBgFrame = CreateFrame("Frame", nil, nextButton)
    nextBgFrame:SetAllPoints()
    nextBgFrame:SetFrameLevel(nextButton:GetFrameLevel())
    local nextBg = nextBgFrame:CreateTexture()
    nextBg:SetAllPoints()
    nextBg:SetColorTexture(0.2, 0.2, 0.2, 1)

    local nextTextFrame = CreateFrame("Frame", nil, nextButton)
    nextTextFrame:SetAllPoints()
    nextTextFrame:SetFrameLevel(nextButton:GetFrameLevel() + 10)
    local nextText = nextTextFrame:CreateFontString(nil, nil, "GameFontNormal")
    nextText:SetPoint("CENTER")
    nextText:SetText("Next >")

    nextButton:SetScript("OnClick", function()
        ZeeCalendar.MonthView.Navigation.GoToNextMonth()
    end)

    -- Today button
    local todayButton = CreateFrame("Button", nil, navFrame)
    Navigation.todayButton = todayButton
    todayButton:SetSize(60, 24)
    todayButton:SetPoint("RIGHT", nextButton, "LEFT", -5, 0)
    todayButton:SetFrameLevel(navFrame:GetFrameLevel() + 1)

    local todayBgFrame = CreateFrame("Frame", nil, todayButton)
    todayBgFrame:SetAllPoints()
    todayBgFrame:SetFrameLevel(todayButton:GetFrameLevel())
    local todayBg = todayBgFrame:CreateTexture()
    todayBg:SetAllPoints()
    todayBg:SetColorTexture(0.2, 0.3, 0.4, 1)

    local todayTextFrame = CreateFrame("Frame", nil, todayButton)
    todayTextFrame:SetAllPoints()
    todayTextFrame:SetFrameLevel(todayButton:GetFrameLevel() + 10)
    local todayText = todayTextFrame:CreateFontString(nil, nil, "GameFontNormal")
    todayText:SetPoint("CENTER")
    todayText:SetText("Today")

    todayButton:SetScript("OnClick", function()
        ZeeCalendar.MonthView.Navigation.GoToToday()
    end)

    -- Month/Year text (centered, on a higher frame level, yellowish like ruler text)
    local monthYearTextFrame = CreateFrame("Frame", nil, navFrame)
    monthYearTextFrame:SetAllPoints()
    monthYearTextFrame:SetFrameLevel(navFrame:GetFrameLevel() + 60)
    local monthYearText = monthYearTextFrame:CreateFontString(nil, nil, "GameFontNormalLarge")
    Navigation.monthYearText = monthYearText
    monthYearText:SetPoint("CENTER", monthYearTextFrame, "CENTER", 0, 0)
    monthYearText:SetTextColor(1, 1, 0.8, 1)  -- Yellowish-white like ruler text

    -- Initialize to current month
    local now = time()
    local nowTable = date("*t", now)
    Navigation.currentMonth = nowTable.month
    Navigation.currentYear = nowTable.year

    ZeeCalendar.MonthView.Navigation.UpdateNavText()
end

-- Go to previous month
function ZeeCalendar.MonthView.Navigation.GoToPreviousMonth()
    Navigation.currentMonth = Navigation.currentMonth - 1
    if Navigation.currentMonth < 1 then
        Navigation.currentMonth = 12
        Navigation.currentYear = Navigation.currentYear - 1
    end

    ZeeCalendar.MonthView.Navigation.UpdateNavText()
    ZeeCalendar.MonthView.Navigation.UpdateButtonStates()

    if Navigation.onMonthChanged then
        Navigation.onMonthChanged(Navigation.currentYear, Navigation.currentMonth)
    end
end

-- Go to next month
function ZeeCalendar.MonthView.Navigation.GoToNextMonth()
    Navigation.currentMonth = Navigation.currentMonth + 1
    if Navigation.currentMonth > 12 then
        Navigation.currentMonth = 1
        Navigation.currentYear = Navigation.currentYear + 1
    end

    ZeeCalendar.MonthView.Navigation.UpdateNavText()
    ZeeCalendar.MonthView.Navigation.UpdateButtonStates()

    if Navigation.onMonthChanged then
        Navigation.onMonthChanged(Navigation.currentYear, Navigation.currentMonth)
    end
end

-- Go to today's month
function ZeeCalendar.MonthView.Navigation.GoToToday()
    local now = time()
    local nowTable = date("*t", now)
    Navigation.currentMonth = nowTable.month
    Navigation.currentYear = nowTable.year

    ZeeCalendar.MonthView.Navigation.UpdateNavText()
    ZeeCalendar.MonthView.Navigation.UpdateButtonStates()

    if Navigation.onMonthChanged then
        Navigation.onMonthChanged(Navigation.currentYear, Navigation.currentMonth)
    end
end

-- Update month/year text
function ZeeCalendar.MonthView.Navigation.UpdateNavText()
    local text = MONTH_NAMES[Navigation.currentMonth] .. " " .. Navigation.currentYear
    Navigation.monthYearText:SetText(text)
end

-- Update button enabled/disabled states based on loaded data range
function ZeeCalendar.MonthView.Navigation.UpdateButtonStates()
    local now = time()
    local nowTable = date("*t", now)
    local currentMonth = nowTable.month
    local currentYear = nowTable.year

    -- Calculate month offset from current month
    local monthOffset = (Navigation.currentYear - currentYear) * 12 + (Navigation.currentMonth - currentMonth)

    -- Disable if outside loaded range (current month + 11 months forward)
    if monthOffset < 0 then
        Navigation.prevButton:Disable()
        Navigation.prevButton:SetAlpha(0.5)
    else
        Navigation.prevButton:Enable()
        Navigation.prevButton:SetAlpha(1.0)
    end

    if monthOffset >= 11 then
        Navigation.nextButton:Disable()
        Navigation.nextButton:SetAlpha(0.5)
    else
        Navigation.nextButton:Enable()
        Navigation.nextButton:SetAlpha(1.0)
    end
end

-- Set callback for month changes
function ZeeCalendar.MonthView.Navigation.SetMonthChangedCallback(callback)
    Navigation.onMonthChanged = callback
end

-- Get current month/year
function ZeeCalendar.MonthView.Navigation.GetCurrentMonth()
    return Navigation.currentYear, Navigation.currentMonth
end

-- Set current month/year
function ZeeCalendar.MonthView.Navigation.SetCurrentMonth(year, month)
    Navigation.currentYear = year
    Navigation.currentMonth = month
    ZeeCalendar.MonthView.Navigation.UpdateNavText()
    ZeeCalendar.MonthView.Navigation.UpdateButtonStates()
end

-- Get navigation frame
function ZeeCalendar.MonthView.Navigation.GetNavFrame()
    return Navigation.navFrame
end

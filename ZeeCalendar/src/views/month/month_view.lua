-- Month view controller
-- Implements BaseView interface and coordinates month grid modules

ZeeCalendar.MonthView = ZeeCalendar.MonthView or {}

-- Create month view instance
local MonthView = ZeeCalendar.BaseView:New("month")

-- UI elements
local UI = {
    navFrame = nil,
    headerFrame = nil,  -- Fixed header for day names
    scrollFrame = nil,
    contentFrame = nil
}

-- Drag state for click-and-drag scrolling
local DragState = {
    isDragging = false,
    dragStartY = 0,
    dragStartScroll = 0
}

-- Initialize the month view
function MonthView:Initialize(containerFrame)
    -- Store container reference
    self.containerFrame = containerFrame

    -- Create navigation bar
    ZeeCalendar.MonthView.Navigation.CreateNavigation(containerFrame)
    UI.navFrame = ZeeCalendar.MonthView.Navigation.GetNavFrame()

    -- Create fixed header frame for day names (below navigation, above scroll)
    local headerFrame = CreateFrame("Frame", nil, containerFrame)
    UI.headerFrame = headerFrame
    headerFrame:SetPoint("TOPLEFT", UI.navFrame, "BOTTOMLEFT", 0, 0)
    headerFrame:SetPoint("TOPRIGHT", UI.navFrame, "BOTTOMRIGHT", -20, 0)  -- Match scroll frame width
    headerFrame:SetHeight(20)

    -- Tiled background (matches ruler/nav theming)
    local headerBg = headerFrame:CreateTexture(nil, "BACKGROUND")
    headerBg:SetAllPoints()
    headerBg:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\background.png", "REPEAT", "REPEAT")
    headerBg:SetHorizTile(true)
    headerBg:SetTexCoord(0, 1, 0.1, 0.18)

    -- Vignette overlay (darken edges)
    local headerVignetteFrame = CreateFrame("Frame", nil, headerFrame)
    headerVignetteFrame:SetAllPoints()
    headerVignetteFrame:SetFrameLevel(headerFrame:GetFrameLevel() + 50)
    local headerVignette = headerVignetteFrame:CreateTexture(nil, "OVERLAY")
    headerVignette:SetAllPoints()
    headerVignette:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\vignette.png")
    headerVignette:SetTexCoord(0.0, 0.5, 0.5, 1.0)  -- Bottom-left quadrant
    headerVignette:SetVertexColor(1, 1, 1, 0.5)
    headerVignette:SetBlendMode("MOD")

    -- Secondary texture overlay (ruler accent pattern)
    local headerSecondary = headerFrame:CreateTexture(nil, "ARTWORK")
    headerSecondary:SetAllPoints()
    headerSecondary:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    headerSecondary:SetTexCoord(0.502, 0.623, 0.51, 0.624)
    headerSecondary:SetVertexColor(1, 1, 1, 0.7)

    -- Edge glow below header (yellowish, like ruler)
    local headerEdgeGlow = CreateFrame("Frame", nil, headerFrame)
    headerEdgeGlow:SetPoint("BOTTOMLEFT", headerFrame, "BOTTOMLEFT", 0, -2)
    headerEdgeGlow:SetPoint("BOTTOMRIGHT", headerFrame, "BOTTOMRIGHT", 0, -2)
    headerEdgeGlow:SetHeight(headerFrame:GetHeight())
    headerEdgeGlow:SetFrameLevel(headerFrame:GetFrameLevel() + 4)
    local headerEdgeGlowTex = headerEdgeGlow:CreateTexture(nil, "OVERLAY")
    headerEdgeGlowTex:SetAllPoints()
    headerEdgeGlowTex:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    headerEdgeGlowTex:SetTexCoord(0.26, 0.373, 0.51, 0.624)
    headerEdgeGlowTex:SetVertexColor(1, 1, 0.7, 0.8)

    -- Set header frame for grid to use
    ZeeCalendar.MonthView.Grid.SetHeaderFrame(headerFrame)

    -- Create scroll frame (below header)
    local scrollFrame = CreateFrame("ScrollFrame", nil, containerFrame, "UIPanelScrollFrameTemplate")
    UI.scrollFrame = scrollFrame
    scrollFrame:SetPoint("TOPLEFT", headerFrame, "BOTTOMLEFT", 0, 0)
    scrollFrame:SetPoint("BOTTOMRIGHT", containerFrame, "BOTTOMRIGHT", -20, 0)  -- Leave room for scrollbar and resize icon

    -- Style the scrollbar
    local scrollBar = scrollFrame.ScrollBar
    if scrollBar then
        scrollBar:ClearAllPoints()
        scrollBar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 2, 0)
        scrollBar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", 2, 32)
    end

    -- Create content frame inside scroll frame
    local contentFrame = CreateFrame("Frame", nil, scrollFrame)
    UI.contentFrame = contentFrame
    contentFrame:SetWidth(scrollFrame:GetWidth())
    contentFrame:SetHeight(500)  -- Initial height, will be adjusted
    scrollFrame:SetScrollChild(contentFrame)

    -- Tiled background texture (matches timeline background)
    local contentBg = contentFrame:CreateTexture(nil, "BACKGROUND")
    contentBg:SetAllPoints()
    contentBg:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\background.png", "REPEAT", "REPEAT")
    contentBg:SetHorizTile(true)
    contentBg:SetVertTile(true)

    -- Vignette overlay (darkening effect at edges)
    local vignetteFrame = CreateFrame("Frame", nil, scrollFrame)
    vignetteFrame:SetAllPoints(scrollFrame)
    vignetteFrame:SetFrameLevel(scrollFrame:GetFrameLevel() + 90)
    local vignette = vignetteFrame:CreateTexture(nil, "OVERLAY")
    vignette:SetAllPoints()
    vignette:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\vignette.png")
    vignette:SetTexCoord(0.01, 0.49, 0.01, 0.49)  -- Top-left quadrant
    vignette:SetBlendMode("MOD")

    -- Set content frame for grid to use
    ZeeCalendar.MonthView.Grid.SetContentFrame(contentFrame)

    -- Create grid structure
    ZeeCalendar.MonthView.Grid.CreateGrid(scrollFrame)

    -- Handle mouse wheel scrolling on the content
    contentFrame:EnableMouseWheel(true)
    contentFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = scrollFrame:GetVerticalScroll()
        local maxScroll = scrollFrame:GetVerticalScrollRange()
        local newScroll = current - (delta * 40)  -- 40 pixels per scroll
        newScroll = math.max(0, math.min(newScroll, maxScroll))
        scrollFrame:SetVerticalScroll(newScroll)
    end)

    -- Shared drag handlers for content frame and cells
    local function onMouseDown(button)
        if button == "LeftButton" then
            local _, y = GetCursorPosition()
            DragState.isDragging = true
            DragState.dragStartY = y
            DragState.dragStartScroll = scrollFrame:GetVerticalScroll()
        end
    end

    local function onMouseUp(button)
        if button == "LeftButton" then
            DragState.isDragging = false
        end
    end

    -- Handle click-and-drag scrolling on content frame
    contentFrame:EnableMouse(true)
    contentFrame:SetScript("OnMouseDown", function(self, button)
        onMouseDown(button)
    end)

    contentFrame:SetScript("OnMouseUp", function(self, button)
        onMouseUp(button)
    end)

    contentFrame:SetScript("OnUpdate", function(self, elapsed)
        if not DragState.isDragging then return end

        local _, y = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        local deltaY = (y - DragState.dragStartY) / scale

        -- Dragging up (positive deltaY) should scroll up (decrease scroll value)
        local newScroll = DragState.dragStartScroll + deltaY
        local maxScroll = scrollFrame:GetVerticalScrollRange()

        -- Clamp to valid range
        newScroll = math.max(0, math.min(newScroll, maxScroll))
        scrollFrame:SetVerticalScroll(newScroll)
    end)

    -- Set up mouse callbacks for grid cells to enable drag scrolling from cells
    ZeeCalendar.MonthView.Grid.SetMouseCallbacks(onMouseDown, onMouseUp)

    -- Set up callback for month changes
    ZeeCalendar.MonthView.Navigation.SetMonthChangedCallback(function(year, month)
        MonthView:OnMonthChanged(year, month)
    end)

    self.isInitialized = true
end

-- Show and activate the month view
function MonthView:Show()
    if not self.isInitialized then
        error("MonthView not initialized")
    end

    -- Make visible
    UI.navFrame:Show()
    UI.headerFrame:Show()
    UI.scrollFrame:Show()

    -- Update display
    local year, month = ZeeCalendar.MonthView.Navigation.GetCurrentMonth()
    ZeeCalendar.MonthView.Grid.UpdateGrid(year, month)
    ZeeCalendar.MonthView.Renderer.RenderMonthEvents(year, month)

    -- Update grid heights based on rendered events
    MonthView:UpdateGridHeights()
end

-- Hide and deactivate the month view
function MonthView:Hide()
    if not self.isInitialized then return end

    -- Hide all UI elements
    UI.navFrame:Hide()
    UI.headerFrame:Hide()
    UI.scrollFrame:Hide()
end

-- Update the month display
function MonthView:Update()
    if not self.isInitialized then return end

    local year, month = ZeeCalendar.MonthView.Navigation.GetCurrentMonth()
    ZeeCalendar.MonthView.Grid.UpdateGrid(year, month)
    ZeeCalendar.MonthView.Renderer.RenderMonthEvents(year, month)

    -- Update grid heights based on rendered events
    MonthView:UpdateGridHeights()
end

-- Update grid cell heights based on the maximum number of events
function MonthView:UpdateGridHeights()
    -- Get required cell height from renderer (based on max event rows)
    local cellHeight = ZeeCalendar.MonthView.Renderer.GetRequiredCellHeight()

    -- Set uniform cell height and resize grid
    ZeeCalendar.MonthView.Grid.SetCellHeight(cellHeight)
    ZeeCalendar.MonthView.Grid.ResizeGrid()

    -- Update content frame height
    local totalHeight = ZeeCalendar.MonthView.Grid.GetTotalContentHeight()
    UI.contentFrame:SetHeight(totalHeight)
end

-- Save month-specific state
function MonthView:SaveState()
    local year, month = ZeeCalendar.MonthView.Navigation.GetCurrentMonth()

    ZeeCalendar.Settings.SaveViewState("month", {
        currentMonth = month,
        currentYear = year
    })
end

-- Load month-specific state
function MonthView:LoadState()
    local state = ZeeCalendar.Settings.LoadViewState("month")

    if state and state.currentMonth and state.currentYear then
        ZeeCalendar.MonthView.Navigation.SetCurrentMonth(state.currentYear, state.currentMonth)
    else
        -- Initialize to current month
        local now = time()
        local nowTable = date("*t", now)
        ZeeCalendar.MonthView.Navigation.SetCurrentMonth(nowTable.year, nowTable.month)
    end
end

-- Handle window resize
function MonthView:OnResize(width, height)
    if not self.isInitialized then return end

    -- Update content frame width to match scroll frame
    UI.contentFrame:SetWidth(UI.scrollFrame:GetWidth())

    -- Resize existing grid cells
    ZeeCalendar.MonthView.Grid.ResizeGrid()

    -- Refresh display
    self:Update()
end

-- Called when month is changed via navigation
function MonthView:OnMonthChanged(year, month)
    ZeeCalendar.MonthView.Grid.UpdateGrid(year, month)
    ZeeCalendar.MonthView.Renderer.RenderMonthEvents(year, month)

    -- Update grid heights based on rendered events
    MonthView:UpdateGridHeights()

    -- Reset scroll position to top when changing months
    UI.scrollFrame:SetVerticalScroll(0)
end

-- Register the month view (don't overwrite the namespace, add to it)
ZeeCalendar.MonthViewInstance = MonthView

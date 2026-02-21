-- Timeline view controller
-- Implements BaseView interface and coordinates timeline modules

ZeeCalendar.Timeline = ZeeCalendar.Timeline or {}

-- Create timeline view instance
local TimelineView = ZeeCalendar.BaseView:New("timeline")

-- UI elements
local UI = {
    rulerFrame = nil,
    scrollFrame = nil,
    contentFrame = nil,
    currentTimeLine = nil,
    mainFrame = nil
}

-- Initialize the timeline view
function TimelineView:Initialize(containerFrame)
    -- Store container reference
    self.containerFrame = containerFrame

    -- Create ruler frame at the top
    local rulerFrame = CreateFrame("Frame", nil, containerFrame)
    UI.rulerFrame = rulerFrame
    rulerFrame:SetPoint("TOPLEFT", containerFrame, "TOPLEFT", 0, 0)
    rulerFrame:SetPoint("TOPRIGHT", containerFrame, "TOPRIGHT", 0, 0)
    rulerFrame:SetHeight(40)
    rulerFrame:SetClipsChildren(true)

    local rulerFrameBg = rulerFrame:CreateTexture(nil, "BACKGROUND")
    rulerFrameBg:SetAllPoints()
    local texturePath = "Interface\\AddOns\\ZeeCalendar\\res\\textures\\background.png"
    rulerFrameBg:SetHorizTile(true)
    rulerFrameBg:SetTexCoord(0, 1, 0.1, 0.18)
    rulerFrameBg:SetTexture(texturePath, "REPEAT", "REPEAT")

    local rulerVignetteFrame = CreateFrame("Frame", nil, rulerFrame)
    rulerVignetteFrame:SetAllPoints(rulerFrame)

    local rulerVignette = rulerVignetteFrame:CreateTexture(nil, "OVERLAY")
    rulerVignette:SetAllPoints()
    rulerVignette:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\vignette.png")
    --- bottom left quadrant
    rulerVignette:SetTexCoord(0.0, 0.5, 0.5, 1.0)
    rulerVignette:SetVertexColor(1, 1, 1, 0.5)
    rulerVignette:SetBlendMode("MOD")
    rulerVignetteFrame:SetFrameLevel(rulerFrame:GetFrameLevel() + 100)

    local rulerSecondaryVignette = rulerFrame:CreateTexture(nil, "OVERLAY")
    rulerSecondaryVignette:SetAllPoints(rulerFrame)
    rulerSecondaryVignette:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    rulerSecondaryVignette:SetTexCoord(0.502, 0.623, 0.51, 0.624)
    rulerSecondaryVignette:SetVertexColor(1, 1, 1, 0.7)

    local rulerEdgeGlow = CreateFrame("Frame", nil, rulerFrame)
    rulerEdgeGlow:SetAllPoints(rulerFrame)
    rulerEdgeGlow:SetFrameLevel(rulerFrame:GetFrameLevel() + 4)  -- Above vignette (+2)
    local rulerEdgeGlowTexture = rulerEdgeGlow:CreateTexture(nil, "OVERLAY")
    rulerEdgeGlowTexture:SetPoint("BOTTOMLEFT", rulerFrame, "BOTTOMLEFT", 0, -2)
    rulerEdgeGlowTexture:SetPoint("BOTTOMRIGHT", rulerFrame, "BOTTOMRIGHT", 0, -2)
    rulerEdgeGlowTexture:SetHeight(rulerFrame:GetHeight())
    rulerEdgeGlowTexture:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    rulerEdgeGlowTexture:SetTexCoord(0.26, 0.373, 0.51, 0.624)
    rulerEdgeGlowTexture:SetVertexColor(1, 1, 0.7, 0.8)

    rulerFrame.markers = {}

    -- Create scroll frame for timeline content
    local scrollFrame = CreateFrame("ScrollFrame", nil, containerFrame)
    UI.scrollFrame = scrollFrame
    scrollFrame:SetPoint("TOPLEFT", rulerFrame, "BOTTOMLEFT", 0, 0)
    scrollFrame:SetPoint("BOTTOMRIGHT", containerFrame, "BOTTOMRIGHT", 0, 0)

    -- Content frame (child of scroll frame)
    local contentFrame = CreateFrame("Frame", nil, scrollFrame)
    UI.contentFrame = contentFrame
    scrollFrame:SetScrollChild(contentFrame)
    contentFrame:SetSize(scrollFrame:GetWidth(), scrollFrame:GetHeight())

    -- Textured background for timeline content area
    local timelineBg = contentFrame:CreateTexture(nil, "BACKGROUND")
    timelineBg:SetAllPoints()
    local texturePath = "Interface\\AddOns\\ZeeCalendar\\res\\textures\\background.png"
    timelineBg:SetHorizTile(true)
    timelineBg:SetVertTile(true)
    timelineBg:SetTexture(texturePath, "REPEAT", "REPEAT")

    -- Background vignette (top-right quadrant) - over background but below shadows and event bars
    local bgVignetteFrame = CreateFrame("Frame", nil, contentFrame)
    bgVignetteFrame:SetAllPoints(contentFrame)
    bgVignetteFrame:SetFrameLevel(contentFrame:GetFrameLevel() + 2)  -- Above background (+0), below shadow layer (+50)
    local bgVignette = bgVignetteFrame:CreateTexture(nil, "OVERLAY")
    bgVignette:SetAllPoints()
    bgVignette:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\vignette.png")
    bgVignette:SetTexCoord(0.51, 0.99, 0.01, 0.49)  -- Top-right quadrant
    bgVignette:SetBlendMode("MOD")

    -- Top vignette overlay (top-left quadrant) - frame parented to scrollFrame to cover entire viewport on top of timeline content
    local vignetteFrame = CreateFrame("Frame", nil, scrollFrame)
    vignetteFrame:SetAllPoints(scrollFrame)
    vignetteFrame:SetFrameLevel(scrollFrame:GetFrameLevel() + 90)  -- Above timeline content but below UI controls
    vignetteFrame:EnableMouse(false)  -- Don't block mouse events
    local timelineVignette = vignetteFrame:CreateTexture(nil, "OVERLAY")
    timelineVignette:SetAllPoints()
    timelineVignette:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\vignette.png")
    timelineVignette:SetTexCoord(0.01, 0.49, 0.01, 0.49)  -- Top-left quadrant
    timelineVignette:SetBlendMode("MOD")

    -- Current time indicator line
    local currentTimeFrame = CreateFrame("Frame", nil, contentFrame)
    UI.currentTimeLine = currentTimeFrame
    currentTimeFrame:SetSize(64, contentFrame:GetHeight())
    currentTimeFrame:SetPoint("CENTER", contentFrame, "TOPLEFT", 0, 0)  -- Will be repositioned by renderer
    currentTimeFrame:SetFrameLevel(contentFrame:GetFrameLevel() + 1000)
    local currentTimeFrameTexture = currentTimeFrame:CreateTexture(nil, "OVERLAY")
    currentTimeFrameTexture:SetAllPoints()
    currentTimeFrameTexture:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    currentTimeFrameTexture:SetTexCoord(0.01, 0.124, 0.51, 0.624)

    local currentTimeFrameGlow = currentTimeFrame:CreateTexture(nil, "OVERLAY")
    currentTimeFrameGlow:SetPoint("TOPLEFT", currentTimeFrame, "TOPLEFT", -16, 0)
    currentTimeFrameGlow:SetPoint("TOPRIGHT", currentTimeFrame, "TOPRIGHT", 16, 0)
    currentTimeFrameGlow:SetHeight(currentTimeFrame:GetHeight())
    currentTimeFrameGlow:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    currentTimeFrameGlow:SetTexCoord(0.135, 0.248, 0.51, 0.624)
    currentTimeFrameGlow:SetVertexColor(1, 1, 0, 0.5)
    currentTimeFrameGlow:SetBlendMode("ADD")

    local currentTimeSecondGlow = currentTimeFrame:CreateTexture(nil, "OVERLAY")
    currentTimeSecondGlow:SetPoint("TOPLEFT", currentTimeFrame, "TOPLEFT", -32, 0)
    currentTimeSecondGlow:SetPoint("TOPRIGHT", currentTimeFrame, "TOPRIGHT", 32, 0)
    currentTimeSecondGlow:SetHeight(currentTimeFrame:GetHeight() * 0.25)
    currentTimeSecondGlow:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    currentTimeSecondGlow:SetTexCoord(0.135, 0.248, 0.51, 0.624)
    currentTimeSecondGlow:SetVertexColor(1, 1, 0, 0.5)
    currentTimeSecondGlow:SetBlendMode("ADD")

    -- Get main frame for mouse events
    UI.mainFrame = containerFrame:GetParent()

    -- Initialize modules
    ZeeCalendar.Timeline.Viewport.Initialize(scrollFrame)
    ZeeCalendar.Timeline.Renderer.Initialize(rulerFrame, contentFrame, scrollFrame, currentTimeFrame)
    ZeeCalendar.Timeline.Interactions.Initialize(scrollFrame)

    self.isInitialized = true
end

-- Set timeline-specific scripts on the shared main frame
local function SetTimelineScripts()
    if not UI.mainFrame then return end

    UI.mainFrame:EnableMouseWheel(true)
    UI.mainFrame:SetScript("OnMouseWheel", function(self, delta)
        ZeeCalendar.Timeline.Interactions.OnMouseWheel(delta)
    end)

    UI.mainFrame:SetScript("OnMouseDown", function(self, button)
        ZeeCalendar.Timeline.Interactions.OnMouseDown(button)
    end)

    UI.mainFrame:SetScript("OnMouseUp", function(self, button)
        ZeeCalendar.Timeline.Interactions.OnMouseUp(button)
    end)

    UI.mainFrame:SetScript("OnUpdate", function(self, elapsed)
        ZeeCalendar.Timeline.Interactions.OnUpdate(elapsed)
    end)
end

-- Clear timeline-specific scripts from the shared main frame
local function ClearTimelineScripts()
    if not UI.mainFrame then return end

    UI.mainFrame:EnableMouseWheel(false)
    UI.mainFrame:SetScript("OnMouseWheel", nil)
    UI.mainFrame:SetScript("OnMouseDown", nil)
    UI.mainFrame:SetScript("OnMouseUp", nil)
    UI.mainFrame:SetScript("OnUpdate", nil)
end

-- Show and activate the timeline view
function TimelineView:Show()
    if not self.isInitialized then
        error("TimelineView not initialized")
    end

    -- Make visible
    UI.rulerFrame:Show()
    UI.scrollFrame:Show()

    -- Set timeline scripts on shared main frame
    SetTimelineScripts()

    -- Recalculate zoom from current bounds (don't reset viewport)
    ZeeCalendar.Timeline.Viewport.UpdateZoomLevel()

    -- Update all visuals
    ZeeCalendar.Timeline.Renderer.UpdateRuler()
    ZeeCalendar.Timeline.Renderer.UpdateEventBars()
    ZeeCalendar.Timeline.Renderer.UpdateCurrentTimeLine()
end

-- Hide and deactivate the timeline view
function TimelineView:Hide()
    if not self.isInitialized then return end

    -- Clear timeline scripts from shared main frame
    ClearTimelineScripts()

    -- Hide all UI elements
    UI.rulerFrame:Hide()
    UI.scrollFrame:Hide()
end

-- Update the timeline display
function TimelineView:Update()
    if not self.isInitialized then return end

    ZeeCalendar.Timeline.Renderer.UpdateRuler()
    ZeeCalendar.Timeline.Renderer.UpdateEventBars()
    ZeeCalendar.Timeline.Renderer.UpdateCurrentTimeLine()
end

-- Save timeline-specific state
function TimelineView:SaveState()
    local viewportStart, viewportEnd = ZeeCalendar.Timeline.Viewport.GetBounds()
    local pixelsPerSecond = ZeeCalendar.Timeline.Viewport.GetPixelsPerSecond()

    ZeeCalendar.Settings.SaveViewState("timeline", {
        viewportStart = viewportStart,
        viewportEnd = viewportEnd,
        pixelsPerSecond = pixelsPerSecond
    })
end

-- Load timeline-specific state
function TimelineView:LoadState()
    local state = ZeeCalendar.Settings.LoadViewState("timeline")

    if state and state.viewportStart and state.viewportEnd then
        ZeeCalendar.Timeline.Viewport.SetBounds(state.viewportStart, state.viewportEnd)
        if state.pixelsPerSecond then
            ZeeCalendar.Timeline.Viewport.SetPixelsPerSecond(state.pixelsPerSecond)
        end
    else
        -- Initialize with default viewport
        ZeeCalendar.Timeline.Viewport.Initialize(UI.scrollFrame)
    end
end

-- Handle window resize
function TimelineView:OnResize(width, height)
    if not self.isInitialized then return end

    -- Update content frame size
    UI.contentFrame:SetSize(UI.scrollFrame:GetWidth(), math.max(UI.scrollFrame:GetHeight(), UI.contentFrame:GetHeight()))

    -- Update zoom level and redraw
    ZeeCalendar.Timeline.Viewport.UpdateZoomLevel()
    self:Update()
end

-- Register the timeline view
ZeeCalendar.TimelineView = TimelineView

-- Timeline interactions
-- Handles mouse and keyboard input for the timeline view

ZeeCalendar.Timeline.Interactions = {}

local Interactions = {
    isDragging = false,
    dragStartX = 0,
    dragStartY = 0,
    dragStartViewportStart = 0,
    dragStartScrollOffsetV = 0,
    isLeftMouseDown = false,
    isRightMouseDown = false,
    scrollFrame = nil
}

-- Initialize interactions with frame reference
function ZeeCalendar.Timeline.Interactions.Initialize(scrollFrame)
    Interactions.scrollFrame = scrollFrame
end

-- Mouse wheel handler (zoom)
function ZeeCalendar.Timeline.Interactions.OnMouseWheel(delta)
    local zoomFactor = ZeeCalendar.Settings.GetSetting("zoomSensitivity", 1.10)

    -- Get mouse position relative to scroll frame
    local scale = UIParent:GetEffectiveScale()
    local cursorX, cursorY = GetCursorPosition()
    cursorX = cursorX / scale
    cursorY = cursorY / scale

    local scrollFrameLeft = Interactions.scrollFrame:GetLeft()
    local scrollFrameBottom = Interactions.scrollFrame:GetBottom()
    local mouseX = cursorX - scrollFrameLeft

    -- Get current viewport and calculate the timestamp at mouse position
    local viewportStart, viewportEnd = ZeeCalendar.Timeline.Viewport.GetBounds()
    local oldPixelsPerSecond = ZeeCalendar.Timeline.Viewport.GetPixelsPerSecond()
    local mouseTimestamp = ZeeCalendar.Timeline.Viewport.XToTimestamp(mouseX)

    -- Calculate new zoom level
    local pixelsPerSecond = oldPixelsPerSecond
    if delta > 0 then
        pixelsPerSecond = pixelsPerSecond * zoomFactor
    else
        pixelsPerSecond = pixelsPerSecond / zoomFactor
    end

    -- Apply zoom limits
    local viewportWidth = Interactions.scrollFrame:GetWidth()
    local maxPixelsPerSecond = viewportWidth / 86400
    local minPixelsPerSecond = viewportWidth / (365 * 86400)

    if pixelsPerSecond > maxPixelsPerSecond then
        pixelsPerSecond = maxPixelsPerSecond
    elseif pixelsPerSecond < minPixelsPerSecond then
        pixelsPerSecond = minPixelsPerSecond
    end

    ZeeCalendar.Timeline.Viewport.SetPixelsPerSecond(pixelsPerSecond)

    -- Recalculate viewport to keep mouse position over the same timestamp
    local timeSpan = viewportWidth / pixelsPerSecond
    viewportStart = mouseTimestamp - (mouseX / pixelsPerSecond)
    viewportEnd = viewportStart + timeSpan

    ZeeCalendar.Timeline.Viewport.SetBounds(viewportStart, viewportEnd)

    -- Apply scroll/zoom limits
    ZeeCalendar.Timeline.Viewport.ApplyLimits()

    -- Redraw
    ZeeCalendar.Timeline.Renderer.UpdateRuler()
    ZeeCalendar.Timeline.Renderer.UpdateEventBars()
    ZeeCalendar.Timeline.Renderer.UpdateCurrentTimeLine()
end

-- Mouse down handler
function ZeeCalendar.Timeline.Interactions.OnMouseDown(button)
    if button == "LeftButton" then
        Interactions.isLeftMouseDown = true
        local x, y = GetCursorPosition()
        Interactions.dragStartX = x
        Interactions.dragStartY = y
        local viewportStart, _ = ZeeCalendar.Timeline.Viewport.GetBounds()
        Interactions.dragStartViewportStart = viewportStart
        Interactions.dragStartScrollOffsetV = Interactions.scrollFrame:GetVerticalScroll()
        Interactions.isDragging = true
    elseif button == "RightButton" then
        Interactions.isRightMouseDown = true
        local x, y = GetCursorPosition()
        Interactions.dragStartX = x
        Interactions.dragStartY = y
        local viewportStart, _ = ZeeCalendar.Timeline.Viewport.GetBounds()
        Interactions.dragStartViewportStart = viewportStart
        Interactions.dragStartScrollOffsetV = Interactions.scrollFrame:GetVerticalScroll()
        Interactions.isDragging = true
    end
end

-- Mouse up handler
function ZeeCalendar.Timeline.Interactions.OnMouseUp(button)
    if button == "LeftButton" then
        Interactions.isLeftMouseDown = false
        if not Interactions.isRightMouseDown then
            Interactions.isDragging = false
        end
    elseif button == "RightButton" then
        Interactions.isRightMouseDown = false
        if not Interactions.isLeftMouseDown then
            Interactions.isDragging = false
        end
    end
end

-- OnUpdate for smooth dragging
function ZeeCalendar.Timeline.Interactions.OnUpdate(elapsed)
    if not Interactions.isDragging then return end

    local x, y = GetCursorPosition()
    local deltaX = x - Interactions.dragStartX
    local deltaY = y - Interactions.dragStartY

    -- Convert pixel delta to time delta
    local scale = UIParent:GetEffectiveScale()
    deltaX = deltaX / scale
    deltaY = deltaY / scale

    -- Horizontal panning
    local pixelsPerSecond = ZeeCalendar.Timeline.Viewport.GetPixelsPerSecond()
    local timeDelta = deltaX / pixelsPerSecond
    local viewportStart, viewportEnd = ZeeCalendar.Timeline.Viewport.GetBounds()
    local duration = viewportEnd - viewportStart
    viewportStart = Interactions.dragStartViewportStart - timeDelta
    viewportEnd = viewportStart + duration

    ZeeCalendar.Timeline.Viewport.SetBounds(viewportStart, viewportEnd)

    -- Apply scroll limits
    ZeeCalendar.Timeline.Viewport.ApplyLimits()

    -- Vertical scrolling (invert deltaY so dragging down scrolls down)
    local newScrollY = Interactions.dragStartScrollOffsetV + deltaY

    -- Clamp vertical scroll to valid range
    local contentFrame = ZeeCalendar.Timeline.Viewport.GetScrollFrame():GetScrollChild()
    local maxScroll = contentFrame:GetHeight() - Interactions.scrollFrame:GetHeight()
    if maxScroll < 0 then maxScroll = 0 end
    if newScrollY < 0 then newScrollY = 0 end
    if newScrollY > maxScroll then newScrollY = maxScroll end

    Interactions.scrollFrame:SetVerticalScroll(newScrollY)

    -- Redraw
    ZeeCalendar.Timeline.Renderer.UpdateRuler()
    ZeeCalendar.Timeline.Renderer.UpdateEventBars()
    ZeeCalendar.Timeline.Renderer.UpdateCurrentTimeLine()
    ZeeCalendar.Timeline.Renderer.UpdateEventBarTextPositions()
end

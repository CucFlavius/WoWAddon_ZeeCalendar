-- Timeline viewport management
-- Handles viewport state, zoom, and coordinate transformations

ZeeCalendar.Timeline = ZeeCalendar.Timeline or {}
ZeeCalendar.Timeline.Viewport = {}

local Viewport = {
    viewportStart = 0,  -- Starting timestamp in seconds
    viewportEnd = 0,    -- Ending timestamp in seconds
    pixelsPerSecond = 0.001,  -- Zoom level (how many pixels per second)
    scrollFrame = nil
}

-- Initialize the viewport based on current time
function ZeeCalendar.Timeline.Viewport.Initialize(scrollFrame)
    Viewport.scrollFrame = scrollFrame

    local now = time()

    -- Determine half-span from default zoom setting
    local zoomSetting = ZeeCalendar.Settings.GetSetting("timelineDefaultZoom", "2weeks")
    local zoomMap = {
        ["1week"] = 7 * 24 * 60 * 60,
        ["2weeks"] = 14 * 24 * 60 * 60,
        ["1month"] = 30 * 24 * 60 * 60,
        ["3months"] = 90 * 24 * 60 * 60,
    }
    local halfSpan = zoomMap[zoomSetting] or (14 * 24 * 60 * 60)

    -- Default: center on current time with halfSpan on each side
    Viewport.viewportStart = now - halfSpan
    Viewport.viewportEnd = now + halfSpan

    -- Update zoom level based on viewport
    ZeeCalendar.Timeline.Viewport.UpdateZoomLevel()
end

-- Update zoom level to fit viewport in the available width
function ZeeCalendar.Timeline.Viewport.UpdateZoomLevel()
    if not Viewport.scrollFrame then return end

    local viewportWidth = Viewport.scrollFrame:GetWidth()
    local timeSpan = Viewport.viewportEnd - Viewport.viewportStart

    if timeSpan > 0 and viewportWidth > 0 then
        Viewport.pixelsPerSecond = viewportWidth / timeSpan
    end
end

-- Convert timestamp to X position in pixels
function ZeeCalendar.Timeline.Viewport.TimestampToX(timestamp)
    return (timestamp - Viewport.viewportStart) * Viewport.pixelsPerSecond
end

-- Convert X position to timestamp
function ZeeCalendar.Timeline.Viewport.XToTimestamp(x)
    return Viewport.viewportStart + (x / Viewport.pixelsPerSecond)
end

-- Get viewport bounds
function ZeeCalendar.Timeline.Viewport.GetBounds()
    return Viewport.viewportStart, Viewport.viewportEnd
end

-- Set viewport bounds
function ZeeCalendar.Timeline.Viewport.SetBounds(startTime, endTime)
    Viewport.viewportStart = startTime
    Viewport.viewportEnd = endTime
    ZeeCalendar.Timeline.Viewport.UpdateZoomLevel()
end

-- Get pixels per second (zoom level)
function ZeeCalendar.Timeline.Viewport.GetPixelsPerSecond()
    return Viewport.pixelsPerSecond
end

-- Set pixels per second (zoom level)
function ZeeCalendar.Timeline.Viewport.SetPixelsPerSecond(pps)
    Viewport.pixelsPerSecond = pps
end

-- Get scroll frame reference
function ZeeCalendar.Timeline.Viewport.GetScrollFrame()
    return Viewport.scrollFrame
end

-- Apply scroll/zoom limits (±1 year from current time)
function ZeeCalendar.Timeline.Viewport.ApplyLimits()
    local now = time()
    local oneYear = 365 * 24 * 60 * 60
    local minTime = now - oneYear
    local maxTime = now + oneYear

    local timeSpan = Viewport.viewportEnd - Viewport.viewportStart

    -- Clamp viewport to stay within bounds
    if Viewport.viewportStart < minTime then
        Viewport.viewportStart = minTime
        Viewport.viewportEnd = Viewport.viewportStart + timeSpan
    end
    if Viewport.viewportEnd > maxTime then
        Viewport.viewportEnd = maxTime
        Viewport.viewportStart = Viewport.viewportEnd - timeSpan
    end
end

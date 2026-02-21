-- Timeline renderer
-- Handles all visual rendering (ruler, event bars, current time line)

ZeeCalendar.Timeline.Renderer = {}

-- Color transformation settings for event bars
local COLOR_SETTINGS = {
    brightness = 0.5,      -- Overall brightness multiplier (1.0 = original, <1.0 = darker)
    saturation = 1.0,      -- Saturation multiplier (1.0 = original, <1.0 = less saturated)
    topBarBrightness = 1.6,   -- Top bar brightness multiplier
    bottomBarBrightness = 0.6 -- Bottom bar brightness multiplier
}

local Renderer = {
    rulerFrame = nil,
    contentFrame = nil,
    scrollFrame = nil,
    currentTimeLine = nil,
    shadowLayer = nil,  -- Dedicated layer for all shadows
    eventBars = {},
    gridLines = {},
    -- Frame pools for reuse
    eventBarPool = {},
    tickFramePool = {},
    markerTextPool = {},
    gridLinePool = {}
}

-- Apply color transformation (brightness and saturation adjustments)
local function TransformColor(r, g, b)
    -- Desaturate: lerp between grayscale and original color
    local gray = r * 0.299 + g * 0.587 + b * 0.114
    r = gray + (r - gray) * COLOR_SETTINGS.saturation
    g = gray + (g - gray) * COLOR_SETTINGS.saturation
    b = gray + (b - gray) * COLOR_SETTINGS.saturation

    -- Adjust brightness
    r = r * COLOR_SETTINGS.brightness
    g = g * COLOR_SETTINGS.brightness
    b = b * COLOR_SETTINGS.brightness

    -- Clamp to valid range
    r = math.max(0, math.min(1, r))
    g = math.max(0, math.min(1, g))
    b = math.max(0, math.min(1, b))

    return r, g, b
end

-- Event series prefixes that should be grouped on the same row
local RECURRING_EVENT_PREFIXES = {
    "PvP Brawl:",
    "Timewalking Dungeon Event",
    "Arena Skirmish Bonus Event",
    "Battleground Bonus Event",
    "Pet Battle Bonus Event",
    "World Quest Bonus Event",
    "Apexis Bonus Event",
}

-- Check if an event matches any recurring event prefix
local function IsRecurringEvent(eventTitle)
    if not eventTitle then return false end

    for _, prefix in ipairs(RECURRING_EVENT_PREFIXES) do
        if eventTitle:find("^" .. prefix) then
            return prefix
        end
    end
    return nil
end

-- Group consecutive events that share the same recurring prefix or follow each other in time
local function GroupRecurringEvents(events)
    local grouped = {}
    local used = {}

    for i, event in ipairs(events) do
        if not used[i] then
            local prefix = IsRecurringEvent(event.title)

            if prefix then
                -- This is a recurring event, check for consecutive events with same prefix
                local group = {event}
                used[i] = true

                local currentEndTime = ZeeCalendar.Utilities.CalendarTimeToTimestamp(event.endTime)

                -- Look for consecutive events
                for j = i + 1, #events do
                    if not used[j] then
                        local nextEvent = events[j]
                        local nextPrefix = IsRecurringEvent(nextEvent.title)
                        local nextStartTime = ZeeCalendar.Utilities.CalendarTimeToTimestamp(nextEvent.startTime)

                        -- Check if next event starts within 1 hour of current end and shares prefix
                        if nextPrefix == prefix and math.abs(nextStartTime - currentEndTime) <= 3600 then
                            table.insert(group, nextEvent)
                            used[j] = true
                            currentEndTime = ZeeCalendar.Utilities.CalendarTimeToTimestamp(nextEvent.endTime)
                        end
                    end
                end

                table.insert(grouped, {events = group, isGroup = true})
            else
                -- Not a recurring event, check if it can be grouped with consecutive events
                local group = {event}
                used[i] = true

                local currentEndTime = ZeeCalendar.Utilities.CalendarTimeToTimestamp(event.endTime)

                -- Look for events that immediately follow this one
                for j = i + 1, #events do
                    if not used[j] then
                        local nextEvent = events[j]
                        local nextStartTime = ZeeCalendar.Utilities.CalendarTimeToTimestamp(nextEvent.startTime)

                        -- Check if next event starts within 1 hour of current end
                        -- and is not a recurring event (recurring events are handled separately)
                        if not IsRecurringEvent(nextEvent.title) and math.abs(nextStartTime - currentEndTime) <= 3600 then
                            table.insert(group, nextEvent)
                            used[j] = true
                            currentEndTime = ZeeCalendar.Utilities.CalendarTimeToTimestamp(nextEvent.endTime)
                        end
                    end
                end

                -- Add as group if we found consecutive events, otherwise add as single event
                if #group > 1 then
                    table.insert(grouped, {events = group, isGroup = true})
                else
                    table.insert(grouped, {events = group, isGroup = false})
                end
            end
        end
    end

    return grouped
end

-- Frame pool helper: Get or create a tick frame
local function GetTickFrame(parent)
    for i = #Renderer.tickFramePool, 1, -1 do
        local frame = Renderer.tickFramePool[i]
        if not frame:IsShown() then
            table.remove(Renderer.tickFramePool, i)
            frame:Show()
            return frame
        end
    end

    -- No available frame, create new one
    local tickFrame = CreateFrame("Frame", nil, parent)
    local tickTexture = tickFrame:CreateTexture(nil, "OVERLAY")
    tickTexture:SetAllPoints()
    tickTexture:SetHeight(tickFrame:GetHeight())
    tickTexture:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    tickTexture:SetTexCoord(0.385, 0.498, 0.51, 0.624)
    tickTexture:SetVertexColor(1, 1, 0.7, 0.8)

    return tickFrame
end

-- Frame pool helper: Get or create a marker text
local function GetMarkerText(parent)
    for i = #Renderer.markerTextPool, 1, -1 do
        local text = Renderer.markerTextPool[i]
        if not text:IsShown() then
            table.remove(Renderer.markerTextPool, i)
            text:Show()
            return text
        end
    end

    -- No available text, create new one
    local markerText = parent:CreateFontString(nil, "OVERLAY", "NumberFont_Shadow_Med")
    markerText:SetTextColor(1, 1, 0.8, 1)
    return markerText
end

-- Frame pool helper: Get or create a grid line
local function GetGridLine(parent)
    for i = #Renderer.gridLinePool, 1, -1 do
        local frame = Renderer.gridLinePool[i]
        if not frame:IsShown() then
            table.remove(Renderer.gridLinePool, i)
            frame:Show()
            return frame
        end
    end

    -- No available frame, create new one
    local gridLine = CreateFrame("Frame", nil, parent)
    local gridTexture = gridLine:CreateTexture()
    gridTexture:SetAllPoints()
    gridTexture:SetColorTexture(0, 0, 0, 0.2)
    gridLine.texture = gridTexture
    return gridLine
end

-- Frame pool helper: Return frames to pool
local function ReturnToPool(pool, frame)
    frame:Hide()
    frame:ClearAllPoints()
    table.insert(pool, frame)
end

-- Frame pool helper: Get or create an event bar (complex composite frame)
local function GetEventBar(parent, shadowParent)
    for i = #Renderer.eventBarPool, 1, -1 do
        local barData = Renderer.eventBarPool[i]
        if not barData.frame:IsShown() then
            table.remove(Renderer.eventBarPool, i)
            barData.frame:Show()
            barData.shadowMidFrame:Show()
            return barData
        end
    end

    -- No available bar, create new composite structure
    local bar = CreateFrame("Frame", nil, parent)
    bar:EnableMouse(true)

    -- Drop shadow (3rd 8th of timeline.png, 3-slice with MOD blend)
    -- Parented to shadowParent (dedicated shadow layer) instead of bar
    local edgePixelWidth = 12  -- Fixed pixel width for shadow edge textures
    local shadowOffsetW = -4  -- How many pixels the shadow extends beyond the bar
    local shadowOffsetH = 10

    -- Shadow middle (tiled) - parented to shadow layer
    local shadowMidFrame = CreateFrame("Frame", nil, shadowParent)
    local shadowMid = shadowMidFrame:CreateTexture()
    shadowMid:SetAllPoints()
    shadowMid:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png", "REPEAT", "CLAMP")
    shadowMid:SetTexCoord(0.5, 0.95, 0.251, 0.374)  -- Third 8th of the texture
    shadowMid:SetHorizTile(true)

    -- Shadow left edge (parented to shadowMidFrame, positioned at far left)
    local shadowLeftFrame = CreateFrame("Frame", nil, shadowMidFrame)
    shadowLeftFrame:SetPoint("TOPRIGHT", shadowMidFrame, "TOPLEFT", 0, 0)
    shadowLeftFrame:SetPoint("BOTTOMRIGHT", shadowMidFrame, "BOTTOMLEFT", 0, 0)
    shadowLeftFrame:SetWidth(edgePixelWidth)
    local shadowLeft = shadowLeftFrame:CreateTexture()
    shadowLeft:SetAllPoints()
    shadowLeft:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    shadowLeft:SetTexCoord(0, 0.05, 0.251, 0.374)  -- Leftmost 5% of third 8th

    -- Shadow right edge (parented to shadowMidFrame, positioned at far right)
    local shadowRightFrame = CreateFrame("Frame", nil, shadowMidFrame)
    shadowRightFrame:SetPoint("TOPLEFT", shadowMidFrame, "TOPRIGHT", 0, 0)
    shadowRightFrame:SetPoint("BOTTOMLEFT", shadowMidFrame, "BOTTOMRIGHT", 0, 0)
    shadowRightFrame:SetWidth(edgePixelWidth)
    local shadowRight = shadowRightFrame:CreateTexture()
    shadowRight:SetAllPoints()
    shadowRight:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png")
    shadowRight:SetTexCoord(0.95, 1, 0.251, 0.374)  -- Rightmost 5% of third 8th

    -- Store shadow offset values for positioning later
    bar.shadowOffsetW = shadowOffsetW
    bar.shadowOffsetH = shadowOffsetH

    -- Background texture (tiled, second 8th of timeline.png atlas)
    local bgFrame = CreateFrame("Frame", nil, bar)
    bgFrame:SetAllPoints()
    local bg = bgFrame:CreateTexture()
    bg:SetAllPoints()
    bg:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png", "REPEAT", "CLAMP")
    bg:SetTexCoord(0, 1, 0.125, 0.25)  -- Second 8th of the texture
    bg:SetHorizTile(true)

    -- Noise overlay (top 1/8th of timeline.png atlas, horizontally tileable)
    local noiseFrame = CreateFrame("Frame", nil, bar)
    noiseFrame:SetAllPoints()
    local noise = noiseFrame:CreateTexture()
    noise:SetAllPoints()
    noise:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png", "REPEAT", "REPEAT")
    noise:SetTexCoord(0, 1, 0, 0.125)  -- Top 8th of the texture
    noise:SetHorizTile(true)
    noise:SetVertTile(true)
    noise:SetBlendMode("MOD")

    -- Color overlay (4th 8th of timeline.png atlas, horizontally tileable)
    local colorOverlayFrame = CreateFrame("Frame", nil, bar)
    colorOverlayFrame:SetAllPoints()
    local colorOverlay = colorOverlayFrame:CreateTexture()
    colorOverlay:SetAllPoints()
    colorOverlay:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png", "REPEAT", "CLAMP")
    local offsetY = math.random();
    colorOverlay:SetTexCoord(0 + offsetY, 0.5 + offsetY, 0.375, 0.5)  -- Fourth 8th of the texture
    --colorOverlay:SetHorizTile(true)
    colorOverlay:SetBlendMode("ADD")

    -- Left edge
    local leftEdgeFrame = CreateFrame("Frame", nil, bar)
    leftEdgeFrame:SetWidth(1.5)
    local leftEdge = leftEdgeFrame:CreateTexture()
    leftEdge:SetAllPoints()
    leftEdge:SetColorTexture(0, 0, 0, 0.5)

    -- Right edge
    local rightEdgeFrame = CreateFrame("Frame", nil, bar)
    rightEdgeFrame:SetWidth(1.5)
    local rightEdge = rightEdgeFrame:CreateTexture()
    rightEdge:SetAllPoints()
    rightEdge:SetColorTexture(0, 0, 0, 0.5)

    -- Bottom bar
    local bottomBarFrame = CreateFrame("Frame", nil, bar)
    bottomBarFrame:SetHeight(3)
    local bottomBar = bottomBarFrame:CreateTexture()
    bottomBar:SetAllPoints()

    -- Top bar
    local topBarFrame = CreateFrame("Frame", nil, bar)
    topBarFrame:SetHeight(3)
    local topBar = topBarFrame:CreateTexture()
    topBar:SetAllPoints()

    -- Text
    local textFrame = CreateFrame("Frame", nil, bar)
    textFrame:SetAllPoints()
    local text = textFrame:CreateFontString(nil, nil, "GameFontNormal")
    --text:SetFont("fonts/arheiuhk_bd.ttf", 12)
    text:SetPoint("LEFT", textFrame, "LEFT", 5, 0)
    text:SetTextColor(1, 1, 1, 1)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)

    -- Store all components for reuse
    local barData = {
        frame = bar,
        shadowMidFrame = shadowMidFrame,
        shadowMid = shadowMid,
        shadowLeftFrame = shadowLeftFrame,
        shadowLeft = shadowLeft,
        shadowRightFrame = shadowRightFrame,
        shadowRight = shadowRight,
        bgFrame = bgFrame,
        bg = bg,
        noiseFrame = noiseFrame,
        noise = noise,
        colorOverlayFrame = colorOverlayFrame,
        colorOverlay = colorOverlay,
        leftEdgeFrame = leftEdgeFrame,
        leftEdge = leftEdge,
        rightEdgeFrame = rightEdgeFrame,
        rightEdge = rightEdge,
        bottomBarFrame = bottomBarFrame,
        bottomBar = bottomBar,
        topBarFrame = topBarFrame,
        topBar = topBar,
        textFrame = textFrame,
        text = text
    }

    return barData
end

-- Frame pool helper: Return event bar to pool
local function ReturnEventBarToPool(barData)
    barData.frame:Hide()
    barData.frame:ClearAllPoints()
    barData.frame:SetScript("OnEnter", nil)
    barData.frame:SetScript("OnLeave", nil)
    -- Hide shadow frames (parented to shadowLayer, not bar, so won't auto-hide)
    barData.shadowMidFrame:Hide()
    barData.shadowMidFrame:ClearAllPoints()
    table.insert(Renderer.eventBarPool, barData)
end

-- Initialize renderer with frame references
function ZeeCalendar.Timeline.Renderer.Initialize(rulerFrame, contentFrame, scrollFrame, currentTimeLine)
    Renderer.rulerFrame = rulerFrame
    Renderer.contentFrame = contentFrame
    Renderer.scrollFrame = scrollFrame
    Renderer.currentTimeLine = currentTimeLine

    -- Create dedicated shadow layer that sits behind all event bars
    if not Renderer.shadowLayer then
        Renderer.shadowLayer = CreateFrame("Frame", nil, contentFrame)
        Renderer.shadowLayer:SetAllPoints(contentFrame)
        Renderer.shadowLayer:SetFrameLevel(contentFrame:GetFrameLevel() + 50)  -- Below event bars (which start at +100)
    end
end

-- Update the ruler with time markers
function ZeeCalendar.Timeline.Renderer.UpdateRuler()
    if not Renderer.rulerFrame or not Renderer.scrollFrame then return end

    -- Return existing markers to pool
    if Renderer.rulerFrame.markers then
        for _, marker in ipairs(Renderer.rulerFrame.markers) do
            if marker.text then
                ReturnToPool(Renderer.markerTextPool, marker.text)
            end
            if marker.tick then
                ReturnToPool(Renderer.tickFramePool, marker.tick)
            end
        end
    end
    Renderer.rulerFrame.markers = {}

    -- Return existing gridlines to pool
    if Renderer.gridLines then
        for _, gridLine in ipairs(Renderer.gridLines) do
            ReturnToPool(Renderer.gridLinePool, gridLine)
        end
    end
    Renderer.gridLines = {}

    local viewportWidth = Renderer.scrollFrame:GetWidth()
    local viewportStart, viewportEnd = ZeeCalendar.Timeline.Viewport.GetBounds()
    local timeSpan = viewportEnd - viewportStart

    -- Determine appropriate time interval for markers
    local secondsPerPixel = timeSpan / viewportWidth
    local pixelsPerHour = 3600 / secondsPerPixel
    local pixelsPer6Hours = 21600 / secondsPerPixel
    local pixelsPer12Hours = 43200 / secondsPerPixel
    local pixelsPerDay = 86400 / secondsPerPixel
    local pixelsPerWeek = 604800 / secondsPerPixel

    local interval, numSubdivisions, useMondays, formatFunc

    if pixelsPerHour > 150 then
        interval = 3600
        numSubdivisions = 4  -- 15 minute subticks
        formatFunc = function(ts) return date("%b %d %H:%M", ts) end
    elseif pixelsPer6Hours > 150 then
        interval = 21600
        numSubdivisions = 6  -- 1 hour subticks
        formatFunc = function(ts) return date("%b %d %H:%M", ts) end
    elseif pixelsPer12Hours > 150 then
        interval = 43200
        numSubdivisions = 4  -- 3 hour subticks
        formatFunc = function(ts) return date("%b %d %H:%M", ts) end
    elseif pixelsPerDay > 100 then
        interval = 86400
        numSubdivisions = 4  -- 6 hour subticks
        formatFunc = function(ts) return date("%a %b %d", ts) end
    elseif pixelsPerWeek > 400 then
        interval = 86400
        numSubdivisions = 4  -- 6 hour subticks
        formatFunc = function(ts) return date("%a %d", ts) end
    elseif pixelsPerWeek > 200 then
        interval = 86400
        numSubdivisions = 2  -- 12 hour subticks
        formatFunc = function(ts) return date("%d", ts) end
    elseif pixelsPerWeek > 30 then
        interval = 2592000
        useMondays = true  -- Show Mondays as subticks
        formatFunc = function(ts) return date("%B %Y", ts) end
    else
        interval = 2592000
        useMondays = true  -- Show Mondays as subticks
        formatFunc = function(ts) return date("%b %Y", ts) end
    end

    -- Calculate pixels per interval to determine if we should show subticks
    local pixelsPerInterval = interval / secondsPerPixel
    local showSubticks = pixelsPerInterval > 50

    -- Helper function to find the first Monday on or after a given timestamp
    local function getNextMonday(ts)
        local d = date("*t", ts)
        local dayOfWeek = d.wday  -- 1 = Sunday, 2 = Monday, ..., 7 = Saturday
        local daysUntilMonday = (9 - dayOfWeek) % 7  -- Days until next Monday
        if daysUntilMonday == 0 then daysUntilMonday = 7 end  -- If today is Monday, get next Monday
        return ts + (daysUntilMonday * 86400)
    end

    -- Create markers
    local startMarker = math.floor(viewportStart / interval) * interval
    local currentTime = startMarker

    while currentTime <= viewportEnd do
        local x = ZeeCalendar.Timeline.Viewport.TimestampToX(currentTime)

        if x >= 0 and x <= viewportWidth then
            -- Get or create tick mark from pool (main ticks are taller)
            local tickFrame = GetTickFrame(Renderer.rulerFrame)
            tickFrame:SetSize(40, 9)
            tickFrame:SetPoint("BOTTOM", Renderer.rulerFrame, "BOTTOMLEFT", x, 0)
            tickFrame:SetFrameLevel(Renderer.rulerFrame:GetFrameLevel() + 4)  -- Above vignette (+2)

            -- Get or create marker text from pool
            local markerText = GetMarkerText(Renderer.rulerFrame)
            markerText:SetPoint("BOTTOM", Renderer.rulerFrame, "BOTTOMLEFT", x, 14)
            markerText:SetText(formatFunc(currentTime))

            table.insert(Renderer.rulerFrame.markers, {text = markerText, tick = tickFrame})
        end

        -- Add subticks between this main tick and the next
        if showSubticks then
            if useMondays then
                -- Find Mondays between this month marker and the next
                local nextInterval = currentTime + interval
                local monday = getNextMonday(currentTime)
                while monday < nextInterval do
                    local subX = ZeeCalendar.Timeline.Viewport.TimestampToX(monday)
                    if subX >= 0 and subX <= viewportWidth then
                        local subTickFrame = GetTickFrame(Renderer.rulerFrame)
                        subTickFrame:SetSize(40, 4)
                        subTickFrame:SetPoint("BOTTOM", Renderer.rulerFrame, "BOTTOMLEFT", subX, 0)
                        subTickFrame:SetFrameLevel(Renderer.rulerFrame:GetFrameLevel() + 4)

                        table.insert(Renderer.rulerFrame.markers, {tick = subTickFrame})
                    end
                    monday = monday + 604800  -- Next Monday (7 days)
                end
            elseif numSubdivisions and numSubdivisions > 1 then
                -- Evenly spaced subdivisions
                for i = 1, numSubdivisions - 1 do
                    local subTime = currentTime + (interval * i / numSubdivisions)
                    local subX = ZeeCalendar.Timeline.Viewport.TimestampToX(subTime)
                    if subX >= 0 and subX <= viewportWidth then
                        local subTickFrame = GetTickFrame(Renderer.rulerFrame)
                        subTickFrame:SetSize(40, 4)
                        subTickFrame:SetPoint("BOTTOM", Renderer.rulerFrame, "BOTTOMLEFT", subX, 0)
                        subTickFrame:SetFrameLevel(Renderer.rulerFrame:GetFrameLevel() + 4)

                        table.insert(Renderer.rulerFrame.markers, {tick = subTickFrame})
                    end
                end
            end
        end

        currentTime = currentTime + interval
    end
end

-- Update current time indicator line
function ZeeCalendar.Timeline.Renderer.UpdateCurrentTimeLine()
    if not Renderer.currentTimeLine or not Renderer.contentFrame or not Renderer.scrollFrame then return end

    if not ZeeCalendar.Settings.GetSetting("showCurrentTimeIndicator", true) then
        Renderer.currentTimeLine:Hide()
        return
    end

    local currentTime = time()
    local x = ZeeCalendar.Timeline.Viewport.TimestampToX(currentTime)

    -- Update position (center the frame horizontally at x position)
    Renderer.currentTimeLine:ClearAllPoints()
    local height = Renderer.contentFrame:GetHeight()
    Renderer.currentTimeLine:SetHeight(height)
    Renderer.currentTimeLine:SetPoint("CENTER", Renderer.contentFrame, "TOPLEFT", x, -(height / 2))

    -- Show/hide based on whether it's in viewport
    local viewportWidth = Renderer.scrollFrame:GetWidth()
    if x >= 0 and x <= viewportWidth then
        Renderer.currentTimeLine:Show()
    else
        Renderer.currentTimeLine:Hide()
    end
end

-- Update event bars
function ZeeCalendar.Timeline.Renderer.UpdateEventBars()
    if not Renderer.contentFrame then return end

    -- Return existing bars to pool
    for _, barData in ipairs(Renderer.eventBars) do
        ReturnEventBarToPool(barData)
    end
    Renderer.eventBars = {}

    if not ZeeCalendar.Events then return end

    -- Read brightness setting
    COLOR_SETTINGS.brightness = ZeeCalendar.Settings.GetSetting("eventBarBrightness", 0.5)

    local barHeight = ZeeCalendar.Settings.GetSetting("eventBarHeight", 30)
    local barSpacing = 1
    local yOffset = 10

    -- Filter events by visibility
    local visibleEvents = {}
    for _, event in ipairs(ZeeCalendar.Events) do
        if ZeeCalendar.EventColors.IsEventVisible(event) then
            table.insert(visibleEvents, event)
        end
    end

    -- Group recurring events
    local groupedEvents = GroupRecurringEvents(visibleEvents)

    for i, eventGroup in ipairs(groupedEvents) do
        -- Sort events within group by start time for proper gap handling
        local sortedEvents = {}
        for _, event in ipairs(eventGroup.events) do
            table.insert(sortedEvents, event)
        end
        table.sort(sortedEvents, function(a, b)
            local aStart = ZeeCalendar.Utilities.CalendarTimeToTimestamp(a.startTime)
            local bStart = ZeeCalendar.Utilities.CalendarTimeToTimestamp(b.startTime)
            return aStart < bStart
        end)

        -- Track previous bar end time for gap detection
        local prevEndTime = nil

        -- For grouped events, create multiple bars on the same row
        for j, event in ipairs(sortedEvents) do
            local startTime = ZeeCalendar.Utilities.CalendarTimeToTimestamp(event.startTime)
            local endTime = ZeeCalendar.Utilities.CalendarTimeToTimestamp(event.endTime)

            local startX = ZeeCalendar.Timeline.Viewport.TimestampToX(startTime)
            local endX = ZeeCalendar.Timeline.Viewport.TimestampToX(endTime)

            -- Add 1 pixel gap if this bar starts exactly when the previous one ended
            if prevEndTime and startTime == prevEndTime then
                startX = startX + 1
            end

            local width = endX - startX

            if width < 2 then width = 2 end

            prevEndTime = endTime

            -- Get or create bar from pool
            local barData = GetEventBar(Renderer.contentFrame, Renderer.shadowLayer)
            local bar = barData.frame

            bar:SetSize(width, barHeight)
            bar:SetPoint("TOPLEFT", Renderer.contentFrame, "TOPLEFT", startX, -yOffset)
            bar:SetFrameLevel(Renderer.contentFrame:GetFrameLevel() + 100 + i * 10 + j)

            -- Position shadow to match bar (with offsets)
            barData.shadowMidFrame:ClearAllPoints()
            barData.shadowMidFrame:SetSize(width + (bar.shadowOffsetW * 2), barHeight + (bar.shadowOffsetH * 2))
            barData.shadowMidFrame:SetPoint("TOPLEFT", Renderer.contentFrame, "TOPLEFT", startX - bar.shadowOffsetW, -yOffset + bar.shadowOffsetH)

            -- Get event color from event_colors.lua
            local r, g, b = ZeeCalendar.EventColors.GetEventColor(event.title)

            -- Apply color transformation
            r, g, b = TransformColor(r, g, b)

            -- Set frame levels (shadow in shadow layer, then bg, noise, color overlay, edges, decorations, text on top)
            barData.shadowMidFrame:SetFrameLevel(Renderer.shadowLayer:GetFrameLevel())
            barData.shadowLeftFrame:SetFrameLevel(Renderer.shadowLayer:GetFrameLevel())
            barData.shadowRightFrame:SetFrameLevel(Renderer.shadowLayer:GetFrameLevel())
            barData.bgFrame:SetFrameLevel(bar:GetFrameLevel())
            barData.colorOverlayFrame:SetFrameLevel(bar:GetFrameLevel() + 5)
            barData.noiseFrame:SetFrameLevel(bar:GetFrameLevel() + 4)
            barData.leftEdgeFrame:SetFrameLevel(bar:GetFrameLevel() + 3)
            barData.rightEdgeFrame:SetFrameLevel(bar:GetFrameLevel() + 3)
            barData.bottomBarFrame:SetFrameLevel(bar:GetFrameLevel() + 3)
            barData.topBarFrame:SetFrameLevel(bar:GetFrameLevel() + 3)
            barData.textFrame:SetFrameLevel(bar:GetFrameLevel() + 10)

            -- Set background texture color tint
            barData.bg:SetVertexColor(r, g, b, 1)

            -- Set color overlay (deterministic offset based on event index to avoid flicker on redraw)
            local overlayOffset = ((i * 7 + j * 13) % 100) / 100
            barData.colorOverlay:SetTexCoord(0 + overlayOffset, 0.5 + overlayOffset, 0.375, 0.5)
            barData.colorOverlay:SetVertexColor(r, g, b, 1)

            -- Set top bar color (brighter)
            local topR = math.min(1, r * COLOR_SETTINGS.topBarBrightness)
            local topG = math.min(1, g * COLOR_SETTINGS.topBarBrightness)
            local topB = math.min(1, b * COLOR_SETTINGS.topBarBrightness)
            barData.topBar:SetColorTexture(topR, topG, topB, 1)

            -- Set bottom bar color (darker)
            local bottomR = r * COLOR_SETTINGS.bottomBarBrightness
            local bottomG = g * COLOR_SETTINGS.bottomBarBrightness
            local bottomB = b * COLOR_SETTINGS.bottomBarBrightness
            barData.bottomBar:SetColorTexture(bottomR, bottomG, bottomB, 1)

            -- Position edge frames
            barData.leftEdgeFrame:ClearAllPoints()
            barData.leftEdgeFrame:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
            barData.leftEdgeFrame:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)

            barData.rightEdgeFrame:ClearAllPoints()
            barData.rightEdgeFrame:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
            barData.rightEdgeFrame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)

            barData.bottomBarFrame:ClearAllPoints()
            barData.bottomBarFrame:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
            barData.bottomBarFrame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)

            barData.topBarFrame:ClearAllPoints()
            barData.topBarFrame:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
            barData.topBarFrame:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)

            -- Set text
            barData.text:SetText(event.title or "Unknown Event")
            barData.text:SetWidth(width - 10)

            -- Tooltip handlers
            bar:SetScript("OnEnter", function(self)
                ZeeCalendar.Timeline.Renderer.ShowEventTooltip(self, event)
            end)

            bar:SetScript("OnLeave", function(self)
                ZeeCalendar.Timeline.Renderer.HideEventTooltip()
            end)

            -- Store bar data with event info
            barData.startTime = startTime
            barData.endTime = endTime
            table.insert(Renderer.eventBars, barData)
        end

        -- Increment yOffset once per group
        yOffset = yOffset + barHeight + barSpacing
    end

    -- Update content frame height
    Renderer.contentFrame:SetHeight(math.max(yOffset, Renderer.scrollFrame:GetHeight()))

    -- Update text positions
    ZeeCalendar.Timeline.Renderer.UpdateEventBarTextPositions()
end

-- Update event bar text positions based on viewport
function ZeeCalendar.Timeline.Renderer.UpdateEventBarTextPositions()
    if not Renderer.eventBars or not Renderer.scrollFrame then return end

    local viewportStart, viewportEnd = ZeeCalendar.Timeline.Viewport.GetBounds()

    for _, barData in ipairs(Renderer.eventBars) do
        local bar = barData.frame
        local text = barData.text
        local eventStartTime = barData.startTime
        local eventEndTime = barData.endTime

        local startX = ZeeCalendar.Timeline.Viewport.TimestampToX(eventStartTime)
        local endX = ZeeCalendar.Timeline.Viewport.TimestampToX(eventEndTime)
        local barWidth = endX - startX

        -- Calculate visible portion of the bar
        local visibleStartX = math.max(0, startX)
        local visibleEndX = math.min(Renderer.scrollFrame:GetWidth(), endX)
        local visibleWidth = visibleEndX - visibleStartX

        -- Hide text if visible width is too small
        if visibleWidth < 15 then
            text:Hide()
        else
            text:Show()

            -- Calculate offset from bar start to visible start
            local textOffset = visibleStartX - startX

            -- Ensure text stays within the bar
            if textOffset < 0 then textOffset = 0 end
            if textOffset > barWidth - 50 then textOffset = math.max(0, barWidth - 50) end

            -- Update text position
            text:ClearAllPoints()
            text:SetPoint("LEFT", bar, "LEFT", textOffset + 5, 0)

            -- Update text width to fit visible area
            local availableWidth = math.min(barWidth - textOffset - 10, visibleEndX - visibleStartX - 10)
            if availableWidth > 0 then
                text:SetWidth(availableWidth)
            end
        end
    end
end

-- Show event tooltip
function ZeeCalendar.Timeline.Renderer.ShowEventTooltip(frame, event)
    GameTooltip:SetOwner(frame, "ANCHOR_CURSOR")
    GameTooltip:ClearLines()

    GameTooltip:AddLine(event.title or "Unknown Event", 1, 1, 1, true)

    local now = time()
    local startTimestamp = ZeeCalendar.Utilities.CalendarTimeToTimestamp(event.startTime)
    local endTimestamp = ZeeCalendar.Utilities.CalendarTimeToTimestamp(event.endTime)
    local isOngoing = (now >= startTimestamp and now <= endTimestamp)

    if event.startTime then
        local st = event.startTime
        local startStr = string.format("%04d-%02d-%02d %02d:%02d",
            st.year or 0, st.month or 0, st.monthDay or 0, st.hour or 0, st.minute or 0)
        GameTooltip:AddDoubleLine("Start:", startStr, 0.7, 0.7, 0.7, 1, 1, 1)
    end

    if event.endTime then
        local et = event.endTime
        local endStr = string.format("%04d-%02d-%02d %02d:%02d",
            et.year or 0, et.month or 0, et.monthDay or 0, et.hour or 0, et.minute or 0)
        GameTooltip:AddDoubleLine("End:", endStr, 0.7, 0.7, 0.7, 1, 1, 1)
    end

    if event.startTime and event.endTime then
        local function toMinutes(t)
            return (((((t.year * 12 + t.month) * 31 + t.monthDay) * 24 + t.hour) * 60) + t.minute)
        end
        local startMins = toMinutes(event.startTime)
        local endMins = toMinutes(event.endTime)
        local dur = endMins - startMins
        if dur < 0 then dur = 0 end

        local days = math.floor(dur / (60*24))
        local h = math.floor((dur % (60*24)) / 60)
        local m = dur % 60

        local durationStr
        if days > 0 then
            durationStr = string.format("%dd %dh %dm", days, h, m)
        else
            durationStr = string.format("%dh %dm", h, m)
        end
        GameTooltip:AddDoubleLine("Duration:", durationStr, 0.7, 0.7, 0.7, 0.5, 1, 0.5)
    end

    if isOngoing then
        local timeLeft = endTimestamp - now
        local days = math.floor(timeLeft / 86400)
        local hours = math.floor((timeLeft % 86400) / 3600)
        local minutes = math.floor((timeLeft % 3600) / 60)

        local timeLeftStr
        if days > 0 then
            timeLeftStr = string.format("%dd %dh %dm", days, hours, minutes)
        elseif hours > 0 then
            timeLeftStr = string.format("%dh %dm", hours, minutes)
        else
            timeLeftStr = string.format("%dm", minutes)
        end
        GameTooltip:AddDoubleLine("Time Left:", timeLeftStr, 0.7, 0.7, 0.7, 0.2, 1, 0.2)
    elseif now < startTimestamp then
        -- Event hasn't started yet - show time until start
        local timeUntilStart = startTimestamp - now
        local days = math.floor(timeUntilStart / 86400)
        local hours = math.floor((timeUntilStart % 86400) / 3600)
        local minutes = math.floor((timeUntilStart % 3600) / 60)

        local timeUntilStr
        if days > 0 then
            timeUntilStr = string.format("%dd %dh %dm", days, hours, minutes)
        elseif hours > 0 then
            timeUntilStr = string.format("%dh %dm", hours, minutes)
        else
            timeUntilStr = string.format("%dm", minutes)
        end
        GameTooltip:AddDoubleLine("Starts in:", timeUntilStr, 0.7, 0.7, 0.7, 1, 1, 0.2)
    elseif now > endTimestamp then
        -- Event has ended - show time since end
        local timeSinceEnd = now - endTimestamp
        local days = math.floor(timeSinceEnd / 86400)
        local hours = math.floor((timeSinceEnd % 86400) / 3600)
        local minutes = math.floor((timeSinceEnd % 3600) / 60)

        local timeSinceStr
        if days > 0 then
            timeSinceStr = string.format("%dd %dh %dm ago", days, hours, minutes)
        elseif hours > 0 then
            timeSinceStr = string.format("%dh %dm ago", hours, minutes)
        else
            timeSinceStr = string.format("%dm ago", minutes)
        end
        GameTooltip:AddDoubleLine("Ended:", timeSinceStr, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7)
    end

    if event.calendarType then
        GameTooltip:AddDoubleLine("Type:", event.calendarType, 0.7, 0.7, 0.7, 1, 0.8, 0.2)
    end

    if event.location and event.location ~= "" then
        GameTooltip:AddDoubleLine("Location:", event.location, 0.7, 0.7, 0.7, 0.8, 0.8, 1)
    end

    if event.eventType and event.eventType == "HOLIDAY" and event.startTime then
        local monthOffset = 0
        local monthDay = event.startTime.monthDay or 1
        local eventIndex = 1

        local holidayInfo = C_Calendar.GetHolidayInfo(monthOffset, monthDay, eventIndex)
        if holidayInfo and holidayInfo.name then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Holiday: " .. holidayInfo.name, 1, 0.8, 0.2, true)

            if holidayInfo.description and holidayInfo.description ~= "" then
                GameTooltip:AddLine(holidayInfo.description, 0.8, 0.8, 0.8, true)
            end
        end
    end

    if event.description and event.description ~= "" then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(event.description, 0.8, 0.8, 0.8, true)
    end

    if event.modStatus and event.modStatus ~= "" then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Moderator:", event.modStatus, 0.7, 0.7, 0.7, 1, 0.7, 0.3)
    end

    GameTooltip:Show()

    -- Async-fetch description if we don't have it yet
    ZeeCalendar.DescriptionFetcher.Request(frame, event)
end

-- Hide event tooltip
function ZeeCalendar.Timeline.Renderer.HideEventTooltip()
    GameTooltip:Hide()
    -- Don't cancel the fetch - let it complete and cache the description
end

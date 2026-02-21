-- Month renderer
-- Handles event bar rendering and layout for the month grid

ZeeCalendar.MonthView.Renderer = {}

local Renderer = {
    eventBarHeight = 16,
    dayNumberHeight = 20,  -- Height reserved for day number at top of cell
    -- Tracks time ranges occupied for each day/row: rowOccupancy[day][rowIndex] = {{startFrac, endFrac}, ...}
    -- Time fractions are 0.0 to 1.0 representing position within the day
    rowOccupancy = {},
    -- Tracks the maximum row index used across all events
    maxRowIndex = 0,
    -- Frame pool for event bars to prevent memory leaks
    framePool = {},
    -- Active frames currently in use
    activeFrames = {}
}

-- Helper to check if week starts on Monday
local function WeekStartsOnMonday()
    return ZeeCalendar.Settings.GetSetting("weekStartDay", "sunday") == "monday"
end

-- Adjust day of week based on week start setting
-- GetDayOfWeek returns 1=Sun, 2=Mon, ..., 7=Sat
-- If Monday start: Sun(1)->6, Mon(2)->0, Tue(3)->1, ..., Sat(7)->5
local function AdjustDayOfWeek(dayOfWeek)
    if WeekStartsOnMonday() then
        return (dayOfWeek - 2 + 7) % 7
    else
        return dayOfWeek - 1
    end
end

-- Acquire a frame from the pool or create a new one
local function AcquireEventBarFrame(parent)
    local bar = table.remove(Renderer.framePool)
    if bar then
        -- Reuse existing frame
        bar:SetParent(parent)
        bar:ClearAllPoints()
        bar:Show()
    else
        -- Create new frame with all its children
        bar = CreateFrame("Frame", nil, parent)
        bar:EnableMouse(true)

        -- Background frame and texture
        local bgFrame = CreateFrame("Frame", nil, bar)
        bgFrame:SetAllPoints()
        local bg = bgFrame:CreateTexture()
        bg:SetAllPoints()
        bg:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png", "REPEAT", "CLAMP")
        bg:SetTexCoord(0, 1, 0.125, 0.25)
        bg:SetHorizTile(true)
        bar.bgFrame = bgFrame
        bar.bg = bg

        -- Noise overlay frame and texture
        local noiseFrame = CreateFrame("Frame", nil, bar)
        noiseFrame:SetAllPoints()
        local noise = noiseFrame:CreateTexture()
        noise:SetAllPoints()
        noise:SetTexture("Interface\\AddOns\\ZeeCalendar\\res\\textures\\timeline.png", "REPEAT", "REPEAT")
        noise:SetTexCoord(0, 1, 0, 0.125)
        noise:SetHorizTile(true)
        noise:SetVertTile(true)
        noise:SetBlendMode("MOD")
        bar.noiseFrame = noiseFrame

        -- Top highlight bar
        local topBarFrame = CreateFrame("Frame", nil, bar)
        topBarFrame:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
        topBarFrame:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
        topBarFrame:SetHeight(2)
        local topBar = topBarFrame:CreateTexture()
        topBar:SetAllPoints()
        bar.topBarFrame = topBarFrame
        bar.topBar = topBar

        -- Bottom shadow bar
        local bottomBarFrame = CreateFrame("Frame", nil, bar)
        bottomBarFrame:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
        bottomBarFrame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
        bottomBarFrame:SetHeight(2)
        local bottomBar = bottomBarFrame:CreateTexture()
        bottomBar:SetAllPoints()
        bar.bottomBarFrame = bottomBarFrame
        bar.bottomBar = bottomBar

        -- Left edge
        local leftEdge = bar:CreateTexture(nil, "ARTWORK")
        leftEdge:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
        leftEdge:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
        leftEdge:SetWidth(1)
        leftEdge:SetColorTexture(0, 0, 0, 0.5)
        bar.leftEdge = leftEdge

        -- Right edge
        local rightEdge = bar:CreateTexture(nil, "ARTWORK")
        rightEdge:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
        rightEdge:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
        rightEdge:SetWidth(1)
        rightEdge:SetColorTexture(0, 0, 0, 0.5)
        bar.rightEdge = rightEdge

        -- Underline below event bar
        local underline = bar:CreateTexture(nil, "BACKGROUND")
        underline:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, -1)
        underline:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, -1)
        underline:SetHeight(1)
        underline:SetColorTexture(1, 1, 0.7, 0.2)
        bar.underline = underline

        -- Text frame and font string
        local textFrame = CreateFrame("Frame", nil, bar)
        textFrame:SetAllPoints()
        local text = textFrame:CreateFontString(nil, nil, "GameFontNormalSmall")
        text:SetPoint("LEFT", textFrame, "LEFT", 3, 0)
        text:SetTextColor(1, 1, 1, 1)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        bar.textFrame = textFrame
        bar.text = text
    end

    table.insert(Renderer.activeFrames, bar)
    return bar
end

-- Release all active frames back to the pool
local function ReleaseAllEventBarFrames()
    for _, bar in ipairs(Renderer.activeFrames) do
        bar:Hide()
        bar:ClearAllPoints()
        bar:SetScript("OnEnter", nil)
        bar:SetScript("OnLeave", nil)
        table.insert(Renderer.framePool, bar)
    end
    Renderer.activeFrames = {}
end

-- Render events for the current month
function ZeeCalendar.MonthView.Renderer.RenderMonthEvents(year, month)
    -- Get events for this month
    local events = ZeeCalendar.EventManager.GetEventsForMonth(year, month)

    -- Release all event bar frames back to pool
    ReleaseAllEventBarFrames()

    -- Clear cell event bar references
    local cells = ZeeCalendar.MonthView.Grid.GetAllCells()
    for _, cell in ipairs(cells) do
        cell.eventBars = {}
    end

    -- Reset row occupancy tracking
    Renderer.rowOccupancy = {}
    Renderer.maxRowIndex = 0

    -- Filter events by visibility
    local visibleEvents = {}
    for _, event in ipairs(events) do
        if ZeeCalendar.EventColors.IsEventVisible(event) then
            table.insert(visibleEvents, event)
        end
    end

    -- Sort events by start time
    table.sort(visibleEvents, function(a, b)
        local aStart = ZeeCalendar.Utilities.CalendarTimeToTimestamp(a.startTime)
        local bStart = ZeeCalendar.Utilities.CalendarTimeToTimestamp(b.startTime)
        return aStart < bStart
    end)

    -- Lay out each event
    for _, event in ipairs(visibleEvents) do
        Renderer.LayoutEvent(event, year, month)
    end
end

-- Layout a single event
function Renderer.LayoutEvent(event, currentYear, currentMonth)
    local startTime = event.startTime
    local endTime = event.endTime

    -- Determine if event spans multiple days
    local startDay = startTime.monthDay
    local endDay = endTime.monthDay
    local isSameDay = (startTime.year == endTime.year and
                       startTime.month == endTime.month and
                       startTime.monthDay == endTime.monthDay)

    if isSameDay then
        -- Single day event
        Renderer.CreateEventBar(event, currentYear, currentMonth, startDay, startDay, 1)
    else
        -- Multi-day event - create segments
        local rawFirstDayOfWeek = ZeeCalendar.Utilities.GetDayOfWeek(currentYear, currentMonth, 1)
        local firstDayOfWeek = AdjustDayOfWeek(rawFirstDayOfWeek)
        local daysInMonth = ZeeCalendar.Utilities.GetDaysInMonth(currentYear, currentMonth)

        -- Clamp to current month
        local eventStartDay = (startTime.month == currentMonth and startTime.year == currentYear) and startDay or 1
        local eventEndDay = (endTime.month == currentMonth and endTime.year == currentYear) and endDay or daysInMonth

        -- Create segments for each week
        local currentDay = eventStartDay
        local segmentNum = 1

        while currentDay <= eventEndDay do
            -- Calculate which week row this day is in
            local cellIndex = firstDayOfWeek + currentDay
            local weekRow = math.floor((cellIndex - 1) / 7)
            local dayOfWeek = (cellIndex - 1) % 7

            -- Find end of week or end of event
            local weekEndDay = currentDay + (6 - dayOfWeek)
            local segmentEndDay = math.min(weekEndDay, eventEndDay)

            -- Create segment for this week
            Renderer.CreateEventBar(event, currentYear, currentMonth, currentDay, segmentEndDay, segmentNum)

            -- Move to next week
            currentDay = segmentEndDay + 1
            segmentNum = segmentNum + 1
        end
    end
end

-- Create an event bar in a cell or spanning multiple cells
function Renderer.CreateEventBar(event, year, month, startDay, endDay, segmentNum)
    -- Get first cell
    local startCell = ZeeCalendar.MonthView.Grid.GetCellForDate(year, month, startDay)
    if not startCell then return end

    -- Calculate bar width and offset based on precise start/end times
    -- Use the grid cell spacing (cell width + gap) for multi-day calculations
    -- Cell is (gridCellWidth - 2) with 1px gap on each side, so spacing = cell:GetWidth() + 2
    local cellSpacing = startCell:GetWidth() + 2
    local eventContainerWidth = startCell.eventContainer:GetWidth()
    local startTime = event.startTime
    local endTime = event.endTime

    -- Calculate start offset within first day (0.0 to 1.0 representing position in day)
    local startOffset = 0
    if startTime.monthDay == startDay and startTime.month == month and startTime.year == year then
        -- Event starts mid-day on this segment's first day
        startOffset = (startTime.hour * 60 + startTime.minute) / (24 * 60)
    end

    -- Calculate end offset within last day (0.0 to 1.0 representing position in day)
    local endOffset = 1.0
    if endTime.monthDay == endDay and endTime.month == month and endTime.year == year then
        -- Event ends mid-day on this segment's last day
        endOffset = (endTime.hour * 60 + endTime.minute) / (24 * 60)
    end

    -- Find available Y position (row) for this event, considering time ranges
    local yOffset = Renderer.FindAvailableRow(year, month, startDay, endDay, startOffset, endOffset)

    -- Calculate bar positioning
    -- For single day: use eventContainer width
    -- For multi-day: span across cells using cellSpacing, but account for eventContainer insets
    local numDays = endDay - startDay + 1
    local startPixel = startOffset * eventContainerWidth
    local barWidth
    if numDays == 1 then
        -- Single day: width is just the portion of this day
        barWidth = (endOffset - startOffset) * eventContainerWidth
    else
        -- Multi-day: first partial day + middle full days + last partial day
        -- First day: from startOffset to end of eventContainer
        local firstDayWidth = (1.0 - startOffset) * eventContainerWidth
        -- Middle days: full cell spacing (crosses gaps between cells)
        local middleDaysWidth = (numDays - 2) * cellSpacing
        -- Last day: from start of eventContainer to endOffset
        local lastDayWidth = endOffset * eventContainerWidth
        barWidth = firstDayWidth + middleDaysWidth + lastDayWidth
    end
    local xOffset = startPixel

    -- Acquire event bar from pool (reuses existing frame or creates new one)
    local bar = AcquireEventBarFrame(startCell.eventContainer)
    bar:SetSize(barWidth, Renderer.eventBarHeight - 2)
    bar:SetPoint("BOTTOMLEFT", startCell.eventContainer, "BOTTOMLEFT", xOffset, yOffset)
    bar:SetFrameLevel(startCell.eventContainer:GetFrameLevel() + 10)

    -- Get event color from event_colors.lua
    local r, g, b = ZeeCalendar.EventColors.GetEventColor(event.title)

    -- Apply brightness reduction from settings
    local brightness = ZeeCalendar.Settings.GetSetting("eventBarBrightness", 0.5)
    r, g, b = r * brightness, g * brightness, b * brightness

    -- Update frame levels for child frames
    bar.bgFrame:SetFrameLevel(bar:GetFrameLevel())
    bar.noiseFrame:SetFrameLevel(bar:GetFrameLevel() + 1)
    bar.topBarFrame:SetFrameLevel(bar:GetFrameLevel() + 2)
    bar.bottomBarFrame:SetFrameLevel(bar:GetFrameLevel() + 2)
    bar.textFrame:SetFrameLevel(bar:GetFrameLevel() + 10)

    -- Update colors
    bar.bg:SetVertexColor(r, g, b, 1)
    bar.topBar:SetColorTexture(r * 1.6, g * 1.6, b * 1.6, 1)
    bar.bottomBar:SetColorTexture(r * 0.6, g * 0.6, b * 0.6, 1)

    -- Update text
    bar.text:SetText(event.title or "Unknown")
    bar.text:SetWidth(barWidth - 6)

    -- Tooltip
    bar:SetScript("OnEnter", function(self)
        ZeeCalendar.Timeline.Renderer.ShowEventTooltip(self, event)
    end)

    bar:SetScript("OnLeave", function(self)
        ZeeCalendar.Timeline.Renderer.HideEventTooltip()
    end)

    -- Store bar in start cell
    table.insert(startCell.eventBars, bar)
end

-- Check if two time ranges overlap
-- Ranges are {startFrac, endFrac} where fractions are 0.0 to 1.0
local function rangesOverlap(start1, end1, start2, end2)
    -- Two ranges overlap if one starts before the other ends
    return start1 < end2 and start2 < end1
end

-- Find available Y position for event bars spanning multiple days (from bottom up)
-- Also marks the row as occupied for all days in the span with their time ranges
-- startOffset/endOffset are fractions 0.0-1.0 representing time within start/end days
function Renderer.FindAvailableRow(year, month, startDay, endDay, startOffset, endOffset)
    -- Calculate which week rows this event spans (for tracking max rows per week)
    local firstDayOfWeek = ZeeCalendar.Utilities.GetDayOfWeek(year, month, 1)
    -- Check each row index from 0 upward to find one where all days are free
    local MAX_ROWS = 20
    local rowIndex = 0
    while rowIndex < MAX_ROWS do
        local rowIsFree = true

        -- Check each day in the span to see if this row has an overlapping time range
        for day = startDay, endDay do
            -- Initialize occupancy table for this day/row if needed
            if not Renderer.rowOccupancy[day] then
                Renderer.rowOccupancy[day] = {}
            end
            if not Renderer.rowOccupancy[day][rowIndex] then
                Renderer.rowOccupancy[day][rowIndex] = {}
            end

            -- Determine the time range for this day
            local dayStart, dayEnd
            if day == startDay and day == endDay then
                -- Single day event or segment
                dayStart = startOffset
                dayEnd = endOffset
            elseif day == startDay then
                -- First day of multi-day: from start time to end of day
                dayStart = startOffset
                dayEnd = 1.0
            elseif day == endDay then
                -- Last day of multi-day: from start of day to end time
                dayStart = 0.0
                dayEnd = endOffset
            else
                -- Middle day: entire day is occupied
                dayStart = 0.0
                dayEnd = 1.0
            end

            -- Check if this time range overlaps with any existing range on this row
            for _, existingRange in ipairs(Renderer.rowOccupancy[day][rowIndex]) do
                if rangesOverlap(dayStart, dayEnd, existingRange[1], existingRange[2]) then
                    rowIsFree = false
                    break
                end
            end

            if not rowIsFree then break end
        end

        if rowIsFree then
            -- Mark this row as occupied for all days in the span with their time ranges
            for day = startDay, endDay do
                if not Renderer.rowOccupancy[day] then
                    Renderer.rowOccupancy[day] = {}
                end
                if not Renderer.rowOccupancy[day][rowIndex] then
                    Renderer.rowOccupancy[day][rowIndex] = {}
                end

                -- Determine the time range for this day
                local dayStart, dayEnd
                if day == startDay and day == endDay then
                    dayStart = startOffset
                    dayEnd = endOffset
                elseif day == startDay then
                    dayStart = startOffset
                    dayEnd = 1.0
                elseif day == endDay then
                    dayStart = 0.0
                    dayEnd = endOffset
                else
                    dayStart = 0.0
                    dayEnd = 1.0
                end

                -- Add this time range to the occupancy list
                table.insert(Renderer.rowOccupancy[day][rowIndex], {dayStart, dayEnd})
            end

            -- Track max row index across all events
            if rowIndex > Renderer.maxRowIndex then
                Renderer.maxRowIndex = rowIndex
            end

            -- Return the Y offset (row index * bar height)
            return rowIndex * Renderer.eventBarHeight
        end

        -- Move to next row
        rowIndex = rowIndex + 1
    end

    -- Fallback: all rows full, use the last row
    return (MAX_ROWS - 1) * Renderer.eventBarHeight
end

-- Get the maximum number of event rows needed across all cells
function ZeeCalendar.MonthView.Renderer.GetMaxEventRows()
    -- maxRowIndex is 0-based, so add 1 for count
    return Renderer.maxRowIndex + 1
end

-- Get the required cell height based on max event rows
function ZeeCalendar.MonthView.Renderer.GetRequiredCellHeight()
    local numEventRows = Renderer.maxRowIndex + 1
    -- Day number area (20px) + event rows + padding (20px)
    return Renderer.dayNumberHeight + (numEventRows * Renderer.eventBarHeight) + 20
end


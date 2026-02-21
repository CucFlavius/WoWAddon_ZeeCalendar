-- Month grid
-- Manages the 7×6 grid layout for the month view

ZeeCalendar.MonthView = ZeeCalendar.MonthView or {}
ZeeCalendar.MonthView.Grid = {}

local Grid = {
    gridFrame = nil,
    contentFrame = nil,  -- The actual content frame inside scroll frame
    headerFrame = nil,   -- Fixed header frame for day names (not scrolled)
    cellFrames = {},  -- 42 cells (6 rows × 7 cols max)
    headerTexts = {},  -- Day of week header texts
    cellHeight = 80,  -- Uniform height for all cells
    onMouseDown = nil,  -- Callback for mouse down events
    onMouseUp = nil     -- Callback for mouse up events
}

local HEADER_HEIGHT = 20

local DAY_NAMES_SUNDAY_START = {"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"}
local DAY_NAMES_MONDAY_START = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"}

-- Helper to check if week starts on Monday
local function WeekStartsOnMonday()
    return ZeeCalendar.Settings.GetSetting("weekStartDay", "sunday") == "monday"
end

-- Get the day names array based on week start setting
local function GetDayNames()
    if WeekStartsOnMonday() then
        return DAY_NAMES_MONDAY_START
    else
        return DAY_NAMES_SUNDAY_START
    end
end

-- Adjust day of week based on week start setting
-- GetDayOfWeek returns 1=Sun, 2=Mon, ..., 7=Sat (0-indexed for cell position)
-- If Monday start: Sun(1)->6, Mon(2)->0, Tue(3)->1, ..., Sat(7)->5
local function AdjustDayOfWeek(dayOfWeek)
    if WeekStartsOnMonday() then
        -- dayOfWeek is 1-7 where 1=Sunday
        -- We want Monday=0, Tuesday=1, ..., Sunday=6
        return (dayOfWeek - 2 + 7) % 7
    else
        -- Sunday start: Sunday=0, Monday=1, ..., Saturday=6
        return dayOfWeek - 1
    end
end

-- Create the grid structure
function ZeeCalendar.MonthView.Grid.CreateGrid(parent)
    -- Clear existing
    Grid.cellFrames = {}
    Grid.headerTexts = {}
    Grid.cellHeight = 80  -- Default height, will be adjusted after rendering

    -- Use content frame if set, otherwise use parent
    local contentFrame = Grid.contentFrame or parent

    -- Calculate cell dimensions
    local parentWidth = parent:GetWidth()
    local cellWidth = parentWidth / 7

    -- Create day of week headers on the fixed header frame (not scrollable)
    if Grid.headerFrame then
        local dayNames = GetDayNames()
        for col = 0, 6 do
            -- Create a frame to hold the text at a higher level (above vignette overlays)
            local headerTextFrame = CreateFrame("Frame", nil, Grid.headerFrame)
            headerTextFrame:SetPoint("TOPLEFT", Grid.headerFrame, "TOPLEFT", col * cellWidth, 0)
            headerTextFrame:SetSize(cellWidth, Grid.headerFrame:GetHeight())
            headerTextFrame:SetFrameLevel(Grid.headerFrame:GetFrameLevel() + 60)

            local header = headerTextFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            header:SetPoint("CENTER", headerTextFrame, "CENTER", 0, 0)
            header:SetText(dayNames[col + 1])
            header:SetTextColor(1, 1, 0.8, 1)  -- Yellowish-white like ruler text
            table.insert(Grid.headerTexts, header)
        end
    end

    -- Create 6 rows × 7 columns of cells (no header offset needed, content starts at top)
    for row = 0, 5 do
        local rowYOffset = row * Grid.cellHeight
        for col = 0, 6 do
            local cellIndex = row * 7 + col + 1

            -- Create cell frame
            local cell = CreateFrame("Frame", nil, contentFrame)
            cell:SetSize(cellWidth - 2, Grid.cellHeight - 2)  -- 2px gap
            cell:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", col * cellWidth + 1, -(rowYOffset + 1))
            cell:SetFrameLevel(contentFrame:GetFrameLevel() + 1)

            -- Transparent background for hover/today overlay (hidden by default)
            local bgFrame = CreateFrame("Frame", nil, cell)
            bgFrame:SetAllPoints()
            bgFrame:SetFrameLevel(cell:GetFrameLevel())
            local bg = bgFrame:CreateTexture()
            bg:SetAllPoints()
            bg:SetColorTexture(0, 0, 0, 0)  -- Fully transparent by default
            cell.bg = bg

            -- Grid lines (yellowish, matching ruler ticks)
            -- Right border
            local rightBorder = cell:CreateTexture(nil, "BORDER")
            rightBorder:SetPoint("TOPRIGHT", cell, "TOPRIGHT", 0, 0)
            rightBorder:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", 0, 0)
            rightBorder:SetWidth(1)
            rightBorder:SetColorTexture(1, 1, 0.7, 0.3)

            -- Bottom border
            local bottomBorder = cell:CreateTexture(nil, "BORDER")
            bottomBorder:SetPoint("BOTTOMLEFT", cell, "BOTTOMLEFT", 0, 0)
            bottomBorder:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", 0, 0)
            bottomBorder:SetHeight(1)
            bottomBorder:SetColorTexture(1, 1, 0.7, 0.3)

            -- Store borders for potential styling changes
            cell.rightBorder = rightBorder
            cell.bottomBorder = bottomBorder

            -- Day number text (top-left corner, on a higher frame level)
            local dayTextFrame = CreateFrame("Frame", nil, cell)
            dayTextFrame:SetAllPoints()
            dayTextFrame:SetFrameLevel(cell:GetFrameLevel() + 100)
            local dayText = dayTextFrame:CreateFontString(nil, nil, "GameFontNormal")
            dayText:SetPoint("TOPLEFT", dayTextFrame, "TOPLEFT", 3, -3)
            dayText:SetTextColor(0.9, 0.9, 0.9, 1)
            cell.dayText = dayText

            -- Event container (below day number)
            local eventContainer = CreateFrame("Frame", nil, cell)
            eventContainer:SetPoint("TOPLEFT", cell, "TOPLEFT", 2, -18)
            eventContainer:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 2)
            cell.eventContainer = eventContainer
            cell.eventBars = {}

            -- Current time indicator line (will be shown/hidden as needed)
            local currentTimeLine = CreateFrame("Frame", nil, cell)
            currentTimeLine:SetWidth(2)
            currentTimeLine:SetFrameLevel(cell:GetFrameLevel() + 1000)
            currentTimeLine:Hide()  -- Hidden by default
            cell.currentTimeLine = currentTimeLine

            local currentTimeTex = currentTimeLine:CreateTexture()
            currentTimeTex:SetAllPoints()
            currentTimeTex:SetColorTexture(1, 0.2, 0.2, 0.9)

            -- Hover effect and drag support
            cell:EnableMouse(true)
            cell:SetScript("OnEnter", function(self)
                if not self.isToday then
                    self.bg:SetColorTexture(1, 1, 1, 0.05)  -- Subtle white overlay on hover
                end
            end)
            cell:SetScript("OnLeave", function(self)
                if not self.isToday then
                    self.bg:SetColorTexture(0, 0, 0, 0)  -- Back to transparent
                end
            end)
            cell:SetScript("OnMouseDown", function(self, button)
                if Grid.onMouseDown then
                    Grid.onMouseDown(button)
                end
            end)
            cell:SetScript("OnMouseUp", function(self, button)
                if Grid.onMouseUp then
                    Grid.onMouseUp(button)
                end
            end)

            cell.isToday = false
            cell.day = 0
            cell.month = 0
            cell.year = 0

            Grid.cellFrames[cellIndex] = cell
        end
    end

    Grid.gridFrame = parent
end

-- Update grid for a specific month/year
function ZeeCalendar.MonthView.Grid.UpdateGrid(year, month)
    if not Grid.gridFrame then return end

    local daysInMonth = ZeeCalendar.Utilities.GetDaysInMonth(year, month)
    local rawFirstDayOfWeek = ZeeCalendar.Utilities.GetDayOfWeek(year, month, 1)
    local firstDayOfWeek = AdjustDayOfWeek(rawFirstDayOfWeek)

    -- Update header texts in case setting changed
    local dayNames = GetDayNames()
    for col = 0, 6 do
        local header = Grid.headerTexts[col + 1]
        if header then
            header:SetText(dayNames[col + 1])
        end
    end

    -- Get current date for highlighting
    local now = time()
    local nowTable = date("*t", now)
    local todayYear = nowTable.year
    local todayMonth = nowTable.month
    local todayDay = nowTable.day

    -- Clear all cells first
    for _, cell in ipairs(Grid.cellFrames) do
        cell.dayText:SetText("")
        cell.day = 0
        cell.month = 0
        cell.year = 0
        cell.isToday = false
        cell.bg:SetColorTexture(0, 0, 0, 0)  -- Transparent background
        -- Reset grid lines to default color
        if cell.rightBorder then
            cell.rightBorder:SetColorTexture(1, 1, 0.7, 0.3)
        end
        if cell.bottomBorder then
            cell.bottomBorder:SetColorTexture(1, 1, 0.7, 0.3)
        end

        -- Clear event bars
        for _, bar in ipairs(cell.eventBars) do
            bar:Hide()
        end
        cell.eventBars = {}

        -- Hide current time indicator
        if cell.currentTimeLine then
            cell.currentTimeLine:Hide()
        end
    end

    -- Fill in days for this month
    for day = 1, daysInMonth do
        -- cellIndex is 1-based: firstDayOfWeek (0-6) + day gives 1-based cell index
        local cellIndex = firstDayOfWeek + day
        local cell = Grid.cellFrames[cellIndex]

        if cell then
            cell.dayText:SetText(tostring(day))
            cell.day = day
            cell.month = month
            cell.year = year

            -- Highlight today
            if year == todayYear and month == todayMonth and day == todayDay then
                cell.isToday = true
                cell.bg:SetColorTexture(0.2, 0.4, 0.7, 0.3)  -- Semi-transparent blue overlay
                -- Highlight grid lines for today's cell
                if cell.rightBorder then
                    cell.rightBorder:SetColorTexture(0.4, 0.6, 1, 0.6)
                end
                if cell.bottomBorder then
                    cell.bottomBorder:SetColorTexture(0.4, 0.6, 1, 0.6)
                end

                -- Show and position current time indicator
                if cell.currentTimeLine and ZeeCalendar.Settings.GetSetting("showCurrentTimeIndicator", true) then
                    -- Calculate X position based on current time (0-24 hours)
                    local currentHour = nowTable.hour
                    local currentMinute = nowTable.min
                    local timeOfDay = (currentHour * 60 + currentMinute) / (24 * 60)  -- 0.0 to 1.0
                    local cellWidth = cell:GetWidth()
                    local xPos = timeOfDay * cellWidth

                    cell.currentTimeLine:ClearAllPoints()
                    cell.currentTimeLine:SetPoint("TOP", cell, "TOPLEFT", xPos, 0)
                    cell.currentTimeLine:SetPoint("BOTTOM", cell, "BOTTOMLEFT", xPos, 0)
                    cell.currentTimeLine:Show()
                end
            end
        end
    end
end

-- Get cell for a specific date
function ZeeCalendar.MonthView.Grid.GetCellForDate(year, month, day)
    for _, cell in ipairs(Grid.cellFrames) do
        if cell.year == year and cell.month == month and cell.day == day then
            return cell
        end
    end
    return nil
end

-- Get all cells for current month
function ZeeCalendar.MonthView.Grid.GetAllCells()
    return Grid.cellFrames
end

-- Resize existing grid cells (width adjusts to parent, height is uniform based on max events)
function ZeeCalendar.MonthView.Grid.ResizeGrid()
    if not Grid.gridFrame then return end

    local contentFrame = Grid.contentFrame or Grid.gridFrame
    local parentWidth = Grid.gridFrame:GetWidth()
    local cellWidth = parentWidth / 7

    -- Reposition headers on fixed header frame
    if Grid.headerFrame then
        for col = 0, 6 do
            local header = Grid.headerTexts[col + 1]
            if header then
                -- The header's parent frame needs to be repositioned
                local parentFrame = header:GetParent()
                if parentFrame then
                    parentFrame:ClearAllPoints()
                    parentFrame:SetPoint("TOPLEFT", Grid.headerFrame, "TOPLEFT", col * cellWidth, 0)
                    parentFrame:SetSize(cellWidth, Grid.headerFrame:GetHeight())
                end
            end
        end
    end

    -- Resize and reposition existing cells with uniform height (no header offset)
    for row = 0, 5 do
        local rowYOffset = row * Grid.cellHeight
        for col = 0, 6 do
            local cellIndex = row * 7 + col + 1
            local cell = Grid.cellFrames[cellIndex]

            if cell then
                cell:SetSize(cellWidth - 2, Grid.cellHeight - 2)
                cell:ClearAllPoints()
                cell:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", col * cellWidth + 1, -(rowYOffset + 1))
            end
        end
    end
end

-- Set the uniform cell height for all cells
function ZeeCalendar.MonthView.Grid.SetCellHeight(height)
    Grid.cellHeight = height
end

-- Get the total required height for the grid content (no header, it's separate)
function ZeeCalendar.MonthView.Grid.GetTotalContentHeight()
    return 6 * Grid.cellHeight
end

-- Set the fixed header frame (for day names, not scrolled)
function ZeeCalendar.MonthView.Grid.SetHeaderFrame(headerFrame)
    Grid.headerFrame = headerFrame
end

-- Set the content frame (used when grid is inside a scroll frame)
function ZeeCalendar.MonthView.Grid.SetContentFrame(contentFrame)
    Grid.contentFrame = contentFrame
end

-- Get the content frame
function ZeeCalendar.MonthView.Grid.GetContentFrame()
    return Grid.contentFrame
end

-- Set mouse event callbacks for drag scrolling
function ZeeCalendar.MonthView.Grid.SetMouseCallbacks(onMouseDown, onMouseUp)
    Grid.onMouseDown = onMouseDown
    Grid.onMouseUp = onMouseUp
end

-- Event loading and management

ZeeCalendar.Events = {}
ZeeCalendar.EventManager = {}

-- Configuration
ZeeCalendar.EventManager.monthsToLoad = 12
ZeeCalendar.EventManager.currentLoadingMonth = 0
ZeeCalendar.EventManager.isLoadingMonths = false
ZeeCalendar.EventManager.eventsSeen = {}

-- Start the process of loading months sequentially
function ZeeCalendar.EventManager.StartLoadingMonths()
    ZeeCalendar.EventManager.isLoadingMonths = true
    ZeeCalendar.EventManager.currentLoadingMonth = 0
    ZeeCalendar.Events = {}

    -- Navigate to current month (month 0)
    C_Calendar.SetAbsMonth(C_DateAndTime.GetCurrentCalendarTime().month, C_DateAndTime.GetCurrentCalendarTime().year)
end

-- Load events from the current month offset
function ZeeCalendar.EventManager.LoadEventsFromCurrentMonth()
    local seen = ZeeCalendar.EventManager.eventsSeen or {}

    -- monthOffset 0 now refers to the currently selected month
    local monthInfo = C_Calendar.GetMonthInfo(0)
    if monthInfo then
        local year = monthInfo.year
        local month = monthInfo.month
        local daysInMonth = ZeeCalendar.Utilities.GetDaysInMonth(year, month)

        -- Iterate through all days in this month
        for day = 1, daysInMonth do
            local numEvents = C_Calendar.GetNumDayEvents(0, day)
            for i = 1, numEvents do
                local event = C_Calendar.GetDayEvent(0, day, i)
                if event then
                    -- Store calendar location so we can fetch description later via async OpenEvent
                    event._calMonth = month
                    event._calYear = year
                    event._calDay = day
                    event._calIndex = i

                    -- Non-holiday events (player/guild) often have no real end time; default to 4 hours
                    if event.calendarType ~= "HOLIDAY" and event.startTime then
                        local st = event.startTime
                        event.endTime = {
                            year = st.year, month = st.month, monthDay = st.monthDay,
                            weekday = st.weekday, hour = st.hour + 4, minute = st.minute,
                        }
                    end

                    local key
                    if event.eventID then
                        key = event.eventID
                    elseif event.title and event.startTime then
                        key = event.title .. "_" .. tostring(event.startTime.year or "") .. "_" .. tostring(event.startTime.month or "") .. "_" .. tostring(event.startTime.monthDay or "") .. "_" .. tostring(event.startTime.hour or "") .. "_" .. tostring(event.startTime.minute or "")
                    else
                        key = "event_" .. tostring(i) .. "_" .. tostring(day)
                    end
                    if not seen[key] then
                        table.insert(ZeeCalendar.Events, event)
                        seen[key] = true
                    end
                end
            end
        end
    end

    ZeeCalendar.EventManager.eventsSeen = seen
end

-- Called when CALENDAR_UPDATE_EVENT_LIST fires
function ZeeCalendar.EventManager.UpdateEventList()
    if not ZeeCalendar.EventManager.isLoadingMonths then return end

    -- Load events from the current month
    ZeeCalendar.EventManager.LoadEventsFromCurrentMonth()

    -- Move to next month
    ZeeCalendar.EventManager.currentLoadingMonth = ZeeCalendar.EventManager.currentLoadingMonth + 1

    if ZeeCalendar.EventManager.currentLoadingMonth <= ZeeCalendar.EventManager.monthsToLoad then
        -- Calculate the target month/year
        local currentTime = C_DateAndTime.GetCurrentCalendarTime()
        local targetMonth = currentTime.month + ZeeCalendar.EventManager.currentLoadingMonth
        local targetYear = currentTime.year

        -- Handle year overflow
        while targetMonth > 12 do
            targetMonth = targetMonth - 12
            targetYear = targetYear + 1
        end

        -- Navigate to next month (this will trigger CALENDAR_UPDATE_EVENT_LIST again)
        C_Calendar.SetAbsMonth(targetMonth, targetYear)
    else
        -- Finished loading all months
        ZeeCalendar.EventManager.isLoadingMonths = false
        ZeeCalendar.EventManager.eventsSeen = nil  -- Clear the seen table

        -- Reset calendar to current month
        local currentTime = C_DateAndTime.GetCurrentCalendarTime()
        C_Calendar.SetAbsMonth(currentTime.month, currentTime.year)

        -- Notify that loading is complete
        if ZeeCalendar.EventManager.OnLoadingComplete then
            ZeeCalendar.EventManager.OnLoadingComplete()
        end

    end
end

-- Get events within a specific time range
function ZeeCalendar.EventManager.GetEventsInRange(startTime, endTime)
    local eventsInRange = {}

    for _, event in ipairs(ZeeCalendar.Events) do
        local eventStart = ZeeCalendar.Utilities.CalendarTimeToTimestamp(event.startTime)
        local eventEnd = ZeeCalendar.Utilities.CalendarTimeToTimestamp(event.endTime)

        -- Include event if it overlaps with the requested range
        if eventEnd >= startTime and eventStart <= endTime then
            table.insert(eventsInRange, event)
        end
    end

    return eventsInRange
end

-- Get events for a specific month
function ZeeCalendar.EventManager.GetEventsForMonth(year, month)
    local monthStart = ZeeCalendar.Utilities.GetMonthStart(year, month)
    local monthEnd = ZeeCalendar.Utilities.GetMonthEnd(year, month)

    return ZeeCalendar.EventManager.GetEventsInRange(monthStart, monthEnd)
end

-- Sort all events by start time
function ZeeCalendar.EventManager.SortEventsByTime()
    table.sort(ZeeCalendar.Events, function(a, b)
        local aStart = ZeeCalendar.Utilities.CalendarTimeToTimestamp(a.startTime)
        local bStart = ZeeCalendar.Utilities.CalendarTimeToTimestamp(b.startTime)
        return aStart < bStart
    end)
end

-- DescriptionFetcher: async lazy-loading of event descriptions on hover
-- Uses OpenEvent(monthOffset, day, eventIndex) directly - no SetAbsMonth needed.
ZeeCalendar.DescriptionFetcher = {}

local fetcherFrame = CreateFrame("Frame")
local fetcherState = {
    event = nil,      -- event object we're fetching for
    frame = nil,      -- tooltip anchor frame (for refresh)
    timer = nil,      -- C_Timer handle for timeout
}

local function CalcMonthOffset(targetMonth, targetYear)
    local displayed = C_Calendar.GetMonthInfo(0)
    if not displayed then return 0 end
    return (targetYear - displayed.year) * 12 + (targetMonth - displayed.month)
end

function ZeeCalendar.DescriptionFetcher.Request(tooltipFrame, event)
    if event._descriptionFetched then return end
    if not event._calDay then return end
    if ZeeCalendar.EventManager.isLoadingMonths then return end

    local monthOffset = CalcMonthOffset(event._calMonth, event._calYear)

    -- HOLIDAY events use a separate synchronous API - no async needed
    if event.calendarType == "HOLIDAY" then
        local holidayInfo = C_Calendar.GetHolidayInfo(monthOffset, event._calDay, event._calIndex)
        event._descriptionFetched = true
        if holidayInfo and holidayInfo.description and holidayInfo.description ~= "" then
            event.description = holidayInfo.description
        end
        -- Refresh tooltip immediately since this is synchronous
        if event.description and tooltipFrame and GameTooltip:IsShown() then
            if GameTooltip:GetOwner() == tooltipFrame then
                ZeeCalendar.Timeline.Renderer.ShowEventTooltip(tooltipFrame, event)
            end
        end
        return
    end

    -- Non-holiday events: async OpenEvent flow
    if fetcherState.event == event then return end  -- already fetching this one

    ZeeCalendar.DescriptionFetcher.Cancel()

    fetcherState.event = event
    fetcherState.frame = tooltipFrame
    fetcherFrame:RegisterEvent("CALENDAR_OPEN_EVENT")

    C_Calendar.OpenEvent(monthOffset, event._calDay, event._calIndex)

    fetcherState.timer = C_Timer.NewTimer(5, function()
        if fetcherState.event == event then
            ZeeCalendar.DescriptionFetcher.Cancel()
        end
    end)
end

function ZeeCalendar.DescriptionFetcher.Cancel()
    if fetcherState.event then
        C_Calendar.CloseEvent()
    end
    fetcherState.event = nil
    fetcherState.frame = nil
    if fetcherState.timer then
        fetcherState.timer:Cancel()
        fetcherState.timer = nil
    end
    fetcherFrame:UnregisterEvent("CALENDAR_OPEN_EVENT")
end

fetcherFrame:SetScript("OnEvent", function(self, ev, ...)
    if ev ~= "CALENDAR_OPEN_EVENT" or not fetcherState.event then return end

    if ZeeCalendar.EventManager.isLoadingMonths then
        ZeeCalendar.DescriptionFetcher.Cancel()
        return
    end

    local eventInfo = C_Calendar.GetEventInfo()

    -- Guard against stale responses: verify title matches
    if eventInfo and eventInfo.title and fetcherState.event.title then
        if eventInfo.title ~= fetcherState.event.title then
            return  -- wrong event, wait for the correct one (or timeout)
        end
    end

    local event = fetcherState.event
    local tooltipFrame = fetcherState.frame

    event._descriptionFetched = true
    if eventInfo and eventInfo.description and eventInfo.description ~= "" then
        event.description = eventInfo.description
    end

    C_Calendar.CloseEvent()
    fetcherState.event = nil
    fetcherState.frame = nil
    if fetcherState.timer then
        fetcherState.timer:Cancel()
        fetcherState.timer = nil
    end
    fetcherFrame:UnregisterEvent("CALENDAR_OPEN_EVENT")

    -- Refresh tooltip if still shown and anchored to the same bar frame
    if event.description and tooltipFrame and GameTooltip:IsShown() then
        if GameTooltip:GetOwner() == tooltipFrame then
            ZeeCalendar.Timeline.Renderer.ShowEventTooltip(tooltipFrame, event)
        end
    end
end)

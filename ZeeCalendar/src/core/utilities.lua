-- Core utility functions shared across all views

ZeeCalendar.Utilities = {}

-- Convert calendar time table to Unix timestamp
function ZeeCalendar.Utilities.CalendarTimeToTimestamp(calTime)
    if not calTime then return 0 end

    local year = calTime.year or 0
    local month = calTime.month or 1
    local day = calTime.monthDay or 1
    local hour = calTime.hour or 0
    local minute = calTime.minute or 0

    -- Use Lua's time() function with a proper date table
    local timestamp = time({
        year = year,
        month = month,
        day = day,
        hour = hour,
        min = minute,
        sec = 0
    })

    return timestamp
end

-- Convert Unix timestamp to calendar time table
function ZeeCalendar.Utilities.TimestampToCalendarTime(timestamp)
    if not timestamp then return nil end

    local dateTable = date("*t", timestamp)

    return {
        year = dateTable.year,
        month = dateTable.month,
        monthDay = dateTable.day,
        hour = dateTable.hour,
        minute = dateTable.min
    }
end

-- Get number of days in a given month
function ZeeCalendar.Utilities.GetDaysInMonth(year, month)
    local days = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}

    if month == 2 then
        -- Leap year check
        if (year % 4 == 0 and year % 100 ~= 0) or (year % 400 == 0) then
            return 29
        end
    end

    return days[month]
end

-- Format a timestamp as a date/time string
function ZeeCalendar.Utilities.FormatDateTime(timestamp, format)
    if not timestamp then return "" end
    format = format or "%Y-%m-%d %H:%M"
    return date(format, timestamp)
end

-- Get the first day of a month as a timestamp
function ZeeCalendar.Utilities.GetMonthStart(year, month)
    return time({
        year = year,
        month = month,
        day = 1,
        hour = 0,
        min = 0,
        sec = 0
    })
end

-- Get the last day of a month as a timestamp
function ZeeCalendar.Utilities.GetMonthEnd(year, month)
    local daysInMonth = ZeeCalendar.Utilities.GetDaysInMonth(year, month)
    return time({
        year = year,
        month = month,
        day = daysInMonth,
        hour = 23,
        min = 59,
        sec = 59
    })
end

-- Get day of week for a given date (0 = Sunday, 6 = Saturday)
function ZeeCalendar.Utilities.GetDayOfWeek(year, month, day)
    local timestamp = time({
        year = year,
        month = month,
        day = day,
        hour = 12,
        min = 0,
        sec = 0
    })

    local dateTable = date("*t", timestamp)
    return dateTable.wday - 1  -- Lua uses 1-7, we want 0-6
end

-- Settings persistence manager
-- Handles saving/loading of window position and view-specific state

ZeeCalendar.Settings = {}

-- Initialize settings structure if it doesn't exist
local function EnsureSettingsStructure()
    if not zeecalendar_settings then
        zeecalendar_settings = {}
    end
    if not zeecalendar_settings.window then
        zeecalendar_settings.window = {}
    end
end

-- Save window position and size
function ZeeCalendar.Settings.SaveWindowPosition(frame)
    if not frame then return end

    EnsureSettingsStructure()

    local point, relativeTo, relativePoint, xOfs, yOfs = frame:GetPoint()
    local width, height = frame:GetSize()

    zeecalendar_settings.window = {
        point = point,
        relativePoint = relativePoint,
        xOfs = xOfs,
        yOfs = yOfs,
        width = width,
        height = height
    }
end

-- Load window position and size
function ZeeCalendar.Settings.LoadWindowPosition(frame)
    if not frame then return end

    EnsureSettingsStructure()

    local settings = zeecalendar_settings.window

    if settings.width and settings.height then
        frame:SetSize(settings.width, settings.height)
    end

    if settings.point and settings.relativePoint and settings.xOfs and settings.yOfs then
        frame:ClearAllPoints()
        frame:SetPoint(settings.point, UIParent, settings.relativePoint, settings.xOfs, settings.yOfs)
    end
end

-- Save view-specific state
function ZeeCalendar.Settings.SaveViewState(viewName, state)
    if not viewName or not state then return end

    EnsureSettingsStructure()

    zeecalendar_settings[viewName] = state
end

-- Load view-specific state
function ZeeCalendar.Settings.LoadViewState(viewName)
    if not viewName then return nil end

    EnsureSettingsStructure()

    return zeecalendar_settings[viewName]
end

-- Set the current active view
function ZeeCalendar.Settings.SetCurrentView(viewName)
    if not viewName then return end

    EnsureSettingsStructure()

    zeecalendar_settings.currentView = viewName
end

-- Get the current active view
function ZeeCalendar.Settings.GetCurrentView()
    EnsureSettingsStructure()

    return zeecalendar_settings.currentView or "timeline"  -- Default to timeline
end

-- Get a specific setting value
function ZeeCalendar.Settings.GetSetting(key, defaultValue)
    EnsureSettingsStructure()

    if not zeecalendar_settings.userSettings then
        zeecalendar_settings.userSettings = {}
    end

    local value = zeecalendar_settings.userSettings[key]
    if value == nil then
        return defaultValue
    end
    return value
end

-- Set a specific setting value
function ZeeCalendar.Settings.SetSetting(key, value)
    EnsureSettingsStructure()

    if not zeecalendar_settings.userSettings then
        zeecalendar_settings.userSettings = {}
    end

    zeecalendar_settings.userSettings[key] = value
end

-- Migrate old settings format to new format
function ZeeCalendar.Settings.MigrateOldSettings()
    EnsureSettingsStructure()

    -- If old timeline settings exist but no new window settings, migrate
    if zeecalendar_settings.timeline and zeecalendar_settings.timeline.point and not zeecalendar_settings.window.point then
        zeecalendar_settings.window = {
            point = zeecalendar_settings.timeline.point,
            relativePoint = zeecalendar_settings.timeline.relativePoint,
            xOfs = zeecalendar_settings.timeline.xOfs,
            yOfs = zeecalendar_settings.timeline.yOfs,
            width = zeecalendar_settings.timeline.width,
            height = zeecalendar_settings.timeline.height
        }

        -- Remove position data from timeline settings, keep only view-specific data
        zeecalendar_settings.timeline.point = nil
        zeecalendar_settings.timeline.relativePoint = nil
        zeecalendar_settings.timeline.xOfs = nil
        zeecalendar_settings.timeline.yOfs = nil
        zeecalendar_settings.timeline.width = nil
        zeecalendar_settings.timeline.height = nil
    end
end

-- Base view interface
-- All views must implement these methods

ZeeCalendar.BaseView = {}

-- Create a new view instance
function ZeeCalendar.BaseView:New(viewName)
    local view = {}
    setmetatable(view, {__index = self})

    view.viewName = viewName
    view.isInitialized = false
    view.containerFrame = nil

    return view
end

-- Initialize the view (create UI elements)
-- Must be implemented by subclass
function ZeeCalendar.BaseView:Initialize(containerFrame)
    error("BaseView:Initialize() must be implemented by subclass")
end

-- Show and activate the view
-- Must be implemented by subclass
function ZeeCalendar.BaseView:Show()
    error("BaseView:Show() must be implemented by subclass")
end

-- Hide and deactivate the view
-- Must be implemented by subclass
function ZeeCalendar.BaseView:Hide()
    error("BaseView:Hide() must be implemented by subclass")
end

-- Update the view display with current event data
-- Must be implemented by subclass
function ZeeCalendar.BaseView:Update()
    error("BaseView:Update() must be implemented by subclass")
end

-- Save view-specific state to settings
-- Must be implemented by subclass
function ZeeCalendar.BaseView:SaveState()
    error("BaseView:SaveState() must be implemented by subclass")
end

-- Load view-specific state from settings
-- Must be implemented by subclass
function ZeeCalendar.BaseView:LoadState()
    error("BaseView:LoadState() must be implemented by subclass")
end

-- Handle window resize events
-- Optional - can be overridden by subclass if needed
function ZeeCalendar.BaseView:OnResize(width, height)
    -- Default: do nothing
    -- Subclasses can override to handle resize
end

-- Cleanup resources when view is destroyed
-- Optional - can be overridden by subclass if needed
function ZeeCalendar.BaseView:Cleanup()
    -- Default: do nothing
    -- Subclasses can override to cleanup
end

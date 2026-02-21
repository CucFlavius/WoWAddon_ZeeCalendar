-- View manager
-- Manages the main window and handles view switching

ZeeCalendar.ViewManager = {}

local ViewManager = {
    mainFrame = nil,
    titleBar = nil,
    titleText = nil,
    contentArea = nil,
    resizeButton = nil,
    currentView = nil,
    views = {}
}

-- Initialize the main window structure
function ZeeCalendar.ViewManager.Initialize()
    if ViewManager.mainFrame then return end

    -- Create main frame using Blizzard's BasicFrameTemplate
    local mainFrame = CreateFrame("Frame", "ZeeCalendarMainFrame", UIParent, "BasicFrameTemplate")
    ViewManager.mainFrame = mainFrame
    mainFrame:SetSize(800, 560)
    mainFrame:SetPoint("CENTER")
    mainFrame:SetFrameStrata("MEDIUM")
    mainFrame:SetClampedToScreen(true)

    -- Allow Escape to close the window
    table.insert(UISpecialFrames, "ZeeCalendarMainFrame")

    -- Set title text (BasicFrameTemplate provides TitleText)
    mainFrame.TitleText:SetText("ZeeCalendar")
    ViewManager.titleText = mainFrame.TitleText

    -- Make the frame movable by dragging the title bar area
    mainFrame:SetMovable(true)

    -- Create an invisible frame over the title bar for dragging
    local titleBarDragFrame = CreateFrame("Frame", nil, mainFrame)
    titleBarDragFrame:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 0, 0)
    titleBarDragFrame:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -24, 0)  -- Leave room for close button
    titleBarDragFrame:SetHeight(24)
    titleBarDragFrame:EnableMouse(true)
    titleBarDragFrame:RegisterForDrag("LeftButton")
    titleBarDragFrame:SetScript("OnDragStart", function(self)
        mainFrame:StartMoving()
    end)
    titleBarDragFrame:SetScript("OnDragStop", function(self)
        mainFrame:StopMovingOrSizing()
        if ZeeCalendar.Settings.GetSetting("rememberWindowPosition", true) then
            ZeeCalendar.Settings.SaveWindowPosition(mainFrame)
        end
    end)
    ViewManager.titleBar = titleBarDragFrame

    -- Setup close button click handler (BasicFrameTemplate provides CloseButton)
    mainFrame.CloseButton:SetScript("OnClick", function()
        ZeeCalendar.ViewManager.Hide()
    end)

    -- Make the frame resizable
    mainFrame:SetResizable(true)
    mainFrame:SetResizeBounds(400, 300, UIParent:GetWidth(), UIParent:GetHeight())

    -- Add resize button in bottom-right corner
    local resizeButton = CreateFrame("Button", nil, mainFrame, "PanelResizeButtonTemplate")
    ViewManager.resizeButton = resizeButton
    resizeButton:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -4, 4)
    resizeButton:SetFrameLevel(mainFrame:GetFrameLevel() + 100)
    resizeButton:Init(mainFrame, 400, 300)

    -- Hook into resize to notify views
    resizeButton:SetScript("OnMouseUp", function(self, button)
        self:GetParent():StopMovingOrSizing()

        -- Notify current view of resize
        local width, height = mainFrame:GetSize()
        if ViewManager.currentView then
            ViewManager.currentView:OnResize(width, height)
        end

        -- Save position and size
        if ZeeCalendar.Settings.GetSetting("rememberWindowPosition", true) then
            ZeeCalendar.Settings.SaveWindowPosition(mainFrame)
        end
    end)

    -- Content area (inside the frame, below title bar, no padding)
    local contentArea = CreateFrame("Frame", nil, mainFrame)
    ViewManager.contentArea = contentArea
    contentArea:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 3, -25)
    contentArea:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -3, 3)

    -- Notify views during resize (not just on mouse up)
    mainFrame:SetScript("OnSizeChanged", function(self, width, height)
        if ViewManager.currentView then
            ViewManager.currentView:OnResize(width, height)
        end
    end)

    mainFrame:Hide()

    -- Initialize mode switcher
    ZeeCalendar.ModeSwitcher.Initialize(mainFrame)
end

-- Register a view
function ZeeCalendar.ViewManager.RegisterView(viewName, viewObject)
    ViewManager.views[viewName] = viewObject
end

-- Switch to a specific view
function ZeeCalendar.ViewManager.SwitchToView(viewName)
    local newView = ViewManager.views[viewName]
    if not newView then
        print("ZeeCalendar: Unknown view '" .. viewName .. "'")
        return
    end

    -- Save state of current view
    if ViewManager.currentView then
        ViewManager.currentView:SaveState()
        ViewManager.currentView:Hide()
    end

    -- Initialize new view if needed
    if not newView.isInitialized then
        newView:Initialize(ViewManager.contentArea)
        newView.isInitialized = true
    end

    -- Load state and show new view
    newView:LoadState()
    newView:Show()

    -- Update current view reference
    ViewManager.currentView = newView

    -- Update title bar
    ViewManager.titleText:SetText("ZeeCalendar - " .. viewName:sub(1,1):upper() .. viewName:sub(2))

    -- Save current view to settings
    ZeeCalendar.Settings.SetCurrentView(viewName)

    -- Update mode switcher button states
    ZeeCalendar.ModeSwitcher.SetActiveButton(viewName)
end

-- Get the current view
function ZeeCalendar.ViewManager.GetCurrentView()
    return ViewManager.currentView
end

-- Show the window
function ZeeCalendar.ViewManager.Show()
    if not ViewManager.mainFrame then
        ZeeCalendar.ViewManager.Initialize()
    end

    -- Migrate old settings if needed
    ZeeCalendar.Settings.MigrateOldSettings()

    -- Load window position (or center if remember is disabled)
    if ZeeCalendar.Settings.GetSetting("rememberWindowPosition", true) then
        ZeeCalendar.Settings.LoadWindowPosition(ViewManager.mainFrame)
    else
        ViewManager.mainFrame:ClearAllPoints()
        ViewManager.mainFrame:SetSize(800, 560)
        ViewManager.mainFrame:SetPoint("CENTER")
    end

    -- Determine which view to show
    local defaultViewSetting = ZeeCalendar.Settings.GetSetting("defaultView", "lastUsed")
    local targetView
    if defaultViewSetting == "lastUsed" then
        targetView = ZeeCalendar.Settings.GetCurrentView()
    else
        targetView = defaultViewSetting
    end

    if ViewManager.views[targetView] then
        ZeeCalendar.ViewManager.SwitchToView(targetView)
    else
        ZeeCalendar.ViewManager.SwitchToView("timeline")
    end

    ViewManager.mainFrame:Show()
    -- Show mode switcher as well
    ZeeCalendar.ModeSwitcher.Show()

    zeecalendar_settings.windowOpen = true
end

-- Hide the window (state saving handled by OnHide script)
function ZeeCalendar.ViewManager.Hide()
    if ViewManager.mainFrame then
        ViewManager.mainFrame:Hide()
    end
end

-- Hide without saving state, then install OnHide handler (used during initial setup)
function ZeeCalendar.ViewManager.HideNoSave()
    if ViewManager.mainFrame then
        ViewManager.mainFrame:Hide()
        -- Install OnHide handler now that the initial hide is done
        ViewManager.mainFrame:SetScript("OnHide", function()
            if ViewManager.currentView then
                ViewManager.currentView:SaveState()
            end
            ZeeCalendar.ModeSwitcher.Hide()
            zeecalendar_settings.windowOpen = false
        end)
    end
    ZeeCalendar.ModeSwitcher.Hide()
end

-- Toggle the window
function ZeeCalendar.ViewManager.Toggle()
    if ViewManager.mainFrame and ViewManager.mainFrame:IsShown() then
        ZeeCalendar.ViewManager.Hide()
    else
        ZeeCalendar.ViewManager.Show()
    end
end

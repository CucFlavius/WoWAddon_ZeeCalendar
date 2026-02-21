----------------------
--- Event Handlers ---
----------------------

ZeeCalendar.prefix = "zeecalendar123";

local f = CreateFrame("Frame");

local function onevent(self, event, ...)
    local addonName = ...;
    if(event == "ADDON_LOADED" and addonName == "ZeeCalendar") then
        f:UnregisterEvent("ADDON_LOADED");
        C_ChatInfo.RegisterAddonMessagePrefix(ZeeCalendar.prefix);
        ZeeCalendar.Start();
    elseif (event == "PLAYER_LOGIN") then
        f:UnregisterEvent("PLAYER_LOGIN");
        ZeeCalendar.LateStart();
    elseif (event == "ADDONS_UNLOADING") then
        f:UnregisterEvent("ADDONS_UNLOADING");
        ZeeCalendar.End();
    elseif(event == "CALENDAR_UPDATE_EVENT_LIST") then
        ZeeCalendar.EventManager.UpdateEventList();
    end
end

f:RegisterEvent("ADDON_LOADED");
f:RegisterEvent("ADDONS_UNLOADING");
f:RegisterEvent("PLAYER_LOGIN");
f:RegisterEvent("CALENDAR_UPDATE_EVENT_LIST");
f:SetScript("OnEvent", onevent);

function ZeeCalendar.Start()
    -- Initialize minimap button (needs SavedVariables loaded)
    ZeeCalendar.MinimapButton.Initialize()

    -- Register slash command
    SLASH_ZEECALENDAR1 = "/zeecal"
    SLASH_ZEECALENDAR2 = "/zeecalendar"
    SlashCmdList["ZEECALENDAR"] = function(msg)
        msg = msg:lower():trim()
        if msg == "show" or msg == "" then
            ZeeCalendar.ViewManager.Show()
        elseif msg == "hide" then
            ZeeCalendar.ViewManager.Hide()
        elseif msg == "toggle" then
            ZeeCalendar.ViewManager.Toggle()
        elseif msg == "timeline" then
            ZeeCalendar.ViewManager.Show()
            ZeeCalendar.ViewManager.SwitchToView("timeline")
        elseif msg == "month" then
            ZeeCalendar.ViewManager.Show()
            ZeeCalendar.ViewManager.SwitchToView("month")
        else
            print("ZeeCalendar commands:")
            print("  /zeecal show - Show the calendar")
            print("  /zeecal hide - Hide the calendar")
            print("  /zeecal toggle - Toggle the calendar")
            print("  /zeecal timeline - Switch to timeline view")
            print("  /zeecal month - Switch to month view")
        end
    end
end

function ZeeCalendar.LateStart()
    C_Calendar.OpenCalendar()
    ToggleCalendar()

    -- Initialize ViewManager
    ZeeCalendar.ViewManager.Initialize()

    -- Register views
    ZeeCalendar.ViewManager.RegisterView("timeline", ZeeCalendar.TimelineView)
    ZeeCalendar.ViewManager.RegisterView("month", ZeeCalendar.MonthViewInstance)
    ZeeCalendar.ViewManager.RegisterView("settings", ZeeCalendar.SettingsViewInstance)

    -- Add mode switcher buttons
    ZeeCalendar.ModeSwitcher.AddButton("timeline", "Timeline")
    ZeeCalendar.ModeSwitcher.AddButton("month", "Month")
    ZeeCalendar.ModeSwitcher.AddButton("settings", "Settings")

    -- Start hidden - OnLoadingComplete will show if last session was open
    ZeeCalendar.ViewManager.HideNoSave()

    -- Set up callback for when event loading is complete
    ZeeCalendar.EventManager.OnLoadingComplete = function()
        -- Only show if it was open last session (default: closed)
        if zeecalendar_settings and zeecalendar_settings.windowOpen then
            -- Defer show to next frame - Blizzard UI panel close pass hides UISpecialFrames during loading
            C_Timer.After(0, function()
                ZeeCalendar.ViewManager.Show()
            end)
        end

        -- Unregister calendar event now that loading is done
        f:UnregisterEvent("CALENDAR_UPDATE_EVENT_LIST")

        --print("ZeeCalendar: Loaded " .. #ZeeCalendar.Events .. " events from " .. (ZeeCalendar.EventManager.monthsToLoad + 1) .. " months")
    end

    -- Start loading months sequentially
    ZeeCalendar.EventManager.StartLoadingMonths()
end

function ZeeCalendar.End()

end

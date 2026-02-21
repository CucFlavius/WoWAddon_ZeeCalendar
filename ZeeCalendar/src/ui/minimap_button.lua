-- Minimap button using LibDBIcon-1.0

ZeeCalendar.MinimapButton = {}

local LDB = LibStub("LibDataBroker-1.1")
local LDBIcon = LibStub("LibDBIcon-1.0")

local ZeeCalendarLDB = LDB:NewDataObject("ZeeCalendar", {
    type = "launcher",
    icon = "Interface\\AddOns\\ZeeCalendar\\res\\textures\\Icon64.png",

    OnClick = function(self, button)
        if button == "LeftButton" then
            ZeeCalendar.ViewManager.Toggle()
        end
    end,

    OnTooltipShow = function(tooltip)
        tooltip:AddLine("ZeeCalendar")
        tooltip:AddLine("|cffffffffLeft-click|r to toggle calendar", 0.8, 0.8, 0.8)
    end,
})

function ZeeCalendar.MinimapButton.Initialize()
    if not zeecalendar_settings then
        zeecalendar_settings = {}
    end
    if not zeecalendar_settings.minimap then
        zeecalendar_settings.minimap = {}
    end

    -- Sync minimap.hide with the showMinimapButton setting
    local showButton = ZeeCalendar.Settings.GetSetting("showMinimapButton", true)
    zeecalendar_settings.minimap.hide = not showButton

    LDBIcon:Register("ZeeCalendar", ZeeCalendarLDB, zeecalendar_settings.minimap)
end

function ZeeCalendar.MinimapButton.SetVisibility(show)
    if not zeecalendar_settings or not zeecalendar_settings.minimap then return end

    zeecalendar_settings.minimap.hide = not show
    if show then
        LDBIcon:Show("ZeeCalendar")
    else
        LDBIcon:Hide("ZeeCalendar")
    end
end

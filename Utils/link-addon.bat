@echo off
REM Create symlink for ZeeCalendar addon

set "TARGET=E:\Personal\wowAddon_zeeCalendar\ZeeCalendar"
set "LINK=D:\Games\World of Warcraft\_retail_\Interface\AddOns\ZeeCalendar"

echo Linking "%LINK%" -> "%TARGET%"

REM Remove old link/folder if it exists
if exist "%LINK%" (
    echo Removing existing folder or link...
    rmdir "%LINK%"
)

mklink /D "%LINK%" "%TARGET%"

pause
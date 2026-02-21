-- Event color mapping
-- Colors for different event types

ZeeCalendar.EventColors = {}

-- Define color categories
local Colors = {
    -- Seasonal Holidays (warm, vibrant colors)
    Holiday = {0.95, 0.35, 0.25},       -- Bright red-orange
    WinterHoliday = {0.4, 0.75, 0.95},  -- Bright ice blue
    SpringHoliday = {0.5, 0.9, 0.5},    -- Vibrant spring green
    SummerHoliday = {1.0, 0.8, 0.2},    -- Bright sunny yellow
    FallHoliday = {0.95, 0.6, 0.25},    -- Warm autumn orange

    -- PvP Events (distinct reds)
    CallToArms = {0.9, 0.2, 0.2},       -- Deep red
    PvPBrawl = {0.95, 0.45, 0.35},      -- Coral red
    Battleground = {0.85, 0.15, 0.25},  -- Dark crimson
    Arena = {1.0, 0.35, 0.3},           -- Bright red-orange

    -- PvE Events (warmer blues/teals)
    Dungeon = {0.3, 0.65, 0.95},        -- Bright blue
    Raid = {0.45, 0.55, 0.9},           -- Royal blue
    Timewalking = {1.0, 0.9, 0.6},      -- Light sand (sands of time)
    BonusEvent = {0.5, 0.75, 0.95},     -- Sky blue

    -- Special Events (vibrant)
    Anniversary = {1.0, 0.8, 0.35},     -- Bright gold
    Promotion = {1.0, 0.6, 0.3},        -- Vibrant orange
    MicroHoliday = {0.8, 0.65, 0.95},   -- Bright lavender
    Remix = {0.95, 0.4, 0.95},          -- Hot magenta

    -- Valentine
    ValentineHoliday = {1.0, 0.45, 0.7},  -- Hot pink

    -- Default
    Default = {0.6, 0.6, 0.9}           -- Brighter neutral
}

-- Map event names to colors
local EventColorMap = {
    -- Winter Holidays
    ["Feast of Winter Veil"] = Colors.WinterHoliday,
    ["Day of the Dead"] = Colors.Holiday,
    ["Pilgrim's Bounty"] = Colors.FallHoliday,
    ["WoW's Anniversary"] = Colors.Anniversary,

    -- Spring Holidays
    ["Noblegarden"] = Colors.SpringHoliday,
    ["Children's Week"] = Colors.SpringHoliday,
    ["Spring Balloon Festival"] = Colors.SpringHoliday,

    -- Summer Holidays
    ["Midsummer Fire Festival"] = Colors.SummerHoliday,
    ["Fireworks Spectacular"] = Colors.SummerHoliday,
    ["Fireworks Celebration"] = Colors.SummerHoliday,

    -- Fall Holidays
    ["Hallow's End"] = Colors.FallHoliday,
    ["Harvest Festival"] = Colors.FallHoliday,
    ["Brewfest"] = Colors.FallHoliday,

    -- Love/Romance (pink)
    ["Love is in the Air"] = Colors.ValentineHoliday,

    -- Lunar/Asian
    ["Lunar Festival"] = Colors.SpringHoliday,

    -- Special Fairs
    ["Darkmoon Faire"] = Colors.MicroHoliday,

    -- Pirates
    ["Pirates' Day"] = Colors.Holiday,

    -- Fishing
    ["Stranglethorn Fishing Extravaganza"] = Colors.MicroHoliday,
    ["Kalu'ak Fishing Derby"] = Colors.MicroHoliday,

    -- Dungeon Events
    ["Draenor Dungeon Event"] = Colors.Dungeon,
    ["Legion Dungeon Event"] = Colors.Dungeon,
    ["Battle for Azeroth Dungeon Event"] = Colors.Dungeon,
    ["Shadowlands Dungeon Event"] = Colors.Dungeon,
    ["Dragonflight Dungeon Event"] = Colors.Dungeon,
    ["The War Within Dungeon Event"] = Colors.Dungeon,

    -- Timewalking
    ["Timewalking Dungeon Event"] = Colors.Timewalking,
    ["Turbulent Timeways"] = Colors.Timewalking,

    -- Raids
    ["Tomb of Sargeras"] = Colors.Raid,
    ["Antorus, the Burning Throne"] = Colors.Raid,
    ["Uldir"] = Colors.Raid,
    ["Battle of Dazar'alor"] = Colors.Raid,
    ["Crucible of Storms"] = Colors.Raid,
    ["The Eternal Palace"] = Colors.Raid,
    ["Ny'alotha, the Waking City"] = Colors.Raid,
    ["Castle Nathria"] = Colors.Raid,
    ["Sanctum of Domination"] = Colors.Raid,
    ["Sepulcher of the First Ones"] = Colors.Raid,
    ["Vault of the Incarnates"] = Colors.Raid,
    ["Aberrus, the Shadowed Crucible"] = Colors.Raid,
    ["Amirdrassil, the Dream's Hope"] = Colors.Raid,
    ["Nerub-ar Palace"] = Colors.Raid,

    -- Fated Raids
    ["Fated Raids: Castle Nathria"] = Colors.Raid,
    ["Fated Raids: Sepulcher of the First Ones"] = Colors.Raid,
    ["Fated Raids: Sanctum of Domination"] = Colors.Raid,

    -- PvP Call to Arms
    ["Call to Arms: Alterac Valley"] = Colors.CallToArms,
    ["Call to Arms: Arathi Basin"] = Colors.CallToArms,
    ["Call to Arms: Eye of the Storm"] = Colors.CallToArms,
    ["Call to Arms: Warsong Gulch"] = Colors.CallToArms,
    ["Call to Arms: Strand of the Ancients"] = Colors.CallToArms,
    ["Call to Arms: Isle of Conquest"] = Colors.CallToArms,
    ["Call to Arms: The Battle for Gilneas"] = Colors.CallToArms,
    ["Call to Arms: Twin Peaks"] = Colors.CallToArms,
    ["Call to Arms: Silvershard Mines"] = Colors.CallToArms,
    ["Call to Arms: Temple of Kotmogu"] = Colors.CallToArms,
    ["Call to Arms: Deepwind Gorge"] = Colors.CallToArms,

    -- PvP Brawls
    ["PvP Brawl: Gravity Lapse"] = Colors.PvPBrawl,
    ["PvP Brawl: Southshore vs. Tarren Mill"] = Colors.PvPBrawl,
    ["PvP Brawl: Warsong Scramble"] = Colors.PvPBrawl,
    ["PvP Brawl: Arathi Blizzard"] = Colors.PvPBrawl,
    ["PvP Brawl: Deepwind Dunk"] = Colors.PvPBrawl,
    ["PvP Brawl: Temple of Hotmogu"] = Colors.PvPBrawl,
    ["PvP Brawl: Packed House"] = Colors.PvPBrawl,
    ["PvP Brawl: Deep Six"] = Colors.PvPBrawl,
    ["PvP Brawl: Shado-Pan Showdown"] = Colors.PvPBrawl,
    ["PvP Brawl: Stocked House"] = Colors.PvPBrawl,
    ["PvP Brawl: Cooking Impossible"] = Colors.PvPBrawl,
    ["PvP Brawl: Comp Stomp"] = Colors.PvPBrawl,
    ["PvP Brawl: Classic Ashran"] = Colors.PvPBrawl,
    ["PvP Brawl: Teeming Islands"] = Colors.PvPBrawl,
    ["PvP Brawl: Solo Shuffle"] = Colors.PvPBrawl,
    ["PvP Brawl: Battleground Blitz"] = Colors.PvPBrawl,

    -- Battleground Events
    ["Battleground Bonus Event"] = Colors.Battleground,

    -- Arena
    ["Arena Skirmish Bonus Event"] = Colors.Arena,

    -- Rated BGs
    ["Rated BG: 10v10"] = Colors.Battleground,
    ["Rated BG: 15v15"] = Colors.Battleground,
    ["Rated BG: 25v25"] = Colors.Battleground,

    -- Pet Battles
    ["Pet Battle Bonus Event"] = Colors.BonusEvent,

    -- World Quests
    ["World Quest Bonus Event"] = Colors.BonusEvent,

    -- Apexis
    ["Apexis Bonus Event"] = Colors.BonusEvent,

    -- Micro Holidays
    ["Hatching of the Hippogryphs"] = Colors.MicroHoliday,
    ["Volunteer Guard Day"] = Colors.MicroHoliday,
    ["Call of the Scarab"] = Colors.MicroHoliday,
    ["Thousand Boat Bash"] = Colors.MicroHoliday,
    ["Un'Goro Madness"] = Colors.MicroHoliday,
    ["Kirin Tor Tavern Crawl"] = Colors.MicroHoliday,
    ["March of the Tadpoles"] = Colors.MicroHoliday,
    ["Glowcap Festival"] = Colors.MicroHoliday,
    ["Trial of Style"] = Colors.MicroHoliday,
    ["Auction House Dance Party"] = Colors.MicroHoliday,
    ["Moonkin Festival"] = Colors.MicroHoliday,
    ["The Great Gnomeregan Run"] = Colors.MicroHoliday,
    ["Wanderer's Festival"] = Colors.MicroHoliday,
    ["Free T-Shirt Day"] = Colors.MicroHoliday,
    ["Luminous Luminaries"] = Colors.MicroHoliday,

    -- Anniversaries (with year numbers)
    ["WoW's 7th Anniversary"] = Colors.Anniversary,
    ["WoW's 8th Anniversary"] = Colors.Anniversary,
    ["WoW's 9th Anniversary"] = Colors.Anniversary,
    ["WoW's 10th Anniversary"] = Colors.Anniversary,
    ["WoW's 11th Anniversary"] = Colors.Anniversary,
    ["WoW's 12th Anniversary"] = Colors.Anniversary,
    ["WoW's 13th Anniversary"] = Colors.Anniversary,
    ["WoW's 14th Anniversary"] = Colors.Anniversary,
    ["WoW's 15th Anniversary"] = Colors.Anniversary,
    ["WoW's 16th Anniversary"] = Colors.Anniversary,
    ["WoW's 17th Anniversary"] = Colors.Anniversary,
    ["WoW's 18th Anniversary"] = Colors.Anniversary,
    ["WoW's 19th Anniversary"] = Colors.Anniversary,
    ["WoW's 20th Anniversary"] = Colors.Anniversary,
    ["WoW's 21st Anniversary"] = Colors.Anniversary,

    -- Promotions
    ["Mohawk Promotion"] = Colors.Promotion,
    ["Diablo 20th Anniversary"] = Colors.Anniversary,
    ["Hearthstone's 10th Anniversary"] = Colors.Anniversary,

    -- Launch Events
    ["Wrath of the Lich King Launch"] = Colors.Promotion,
    ["Dragonflight"] = Colors.Promotion,

    -- Special Content
    ["Battle for Stromgarde"] = Colors.BonusEvent,
    ["War of the Thorns"] = Colors.BonusEvent,
    ["The Battle for Lordaeron"] = Colors.BonusEvent,
    ["Torghast: Beasts of Prodigum"] = Colors.Dungeon,
    ["Torghast: Unbridled Darkness"] = Colors.Dungeon,
    ["Torghast: Chorus of Dead Souls"] = Colors.Dungeon,

    -- Secrets of Azeroth
    ["A Greedy Emissary"] = Colors.BonusEvent,
    ["Secrets of Azeroth"] = Colors.BonusEvent,

    -- Cups
    ["Kalimdor Cup"] = Colors.BonusEvent,
    ["Eastern Kingdoms Cup"] = Colors.BonusEvent,
    ["Outland Cup"] = Colors.BonusEvent,
    ["Northrend Cup"] = Colors.BonusEvent,
    ["Pandaria Cup"] = Colors.BonusEvent,
    ["Broken Isles Cup"] = Colors.BonusEvent,

    -- Delves
    ["Delves Bonus Event"] = Colors.BonusEvent,
    ["Overcharged Delves"] = Colors.BonusEvent,

    -- Remix Events
    ["WoW Remix: Mists of Pandaria"] = Colors.Remix,
    ["WoW Remix: Legion"] = Colors.Remix,

    -- Other Special Events
    ["Plunderstorm"] = Colors.BonusEvent,
    ["Liberation of Undermine"] = Colors.BonusEvent,
    ["Horrific Visions Revisited"] = Colors.Dungeon,
    ["Manaforge Omega"] = Colors.Dungeon,
    ["Winds of Mysterious Fortune"] = Colors.BonusEvent,
    ["Dastardly Duos"] = Colors.BonusEvent,
    ["Collector's Bounty"] = Colors.BonusEvent,
    ["The Voidspire"] = Colors.Dungeon,
    ["March on Quel'Danas"] = Colors.BonusEvent,
    ["The Dreamrift"] = Colors.Dungeon,
    ["Welcome to Sanctuary"] = Colors.BonusEvent,
}

-- Reverse map: color table reference → filter category
local colorToCategory = {
    [Colors.Holiday] = "holidays",
    [Colors.WinterHoliday] = "holidays",
    [Colors.SpringHoliday] = "holidays",
    [Colors.SummerHoliday] = "holidays",
    [Colors.FallHoliday] = "holidays",
    [Colors.Anniversary] = "holidays",
    [Colors.ValentineHoliday] = "holidays",
    [Colors.CallToArms] = "pvp",
    [Colors.PvPBrawl] = "pvp",
    [Colors.Battleground] = "pvp",
    [Colors.Arena] = "pvp",
    [Colors.Dungeon] = "dungeons",
    [Colors.Raid] = "dungeons",
    [Colors.Timewalking] = "dungeons",
    [Colors.BonusEvent] = "bonusEvents",
    [Colors.MicroHoliday] = "microHolidays",
    [Colors.Promotion] = "other",
    [Colors.Remix] = "other",
    [Colors.Default] = "other",
}

-- Category → settings key mapping
local categoryToSettingKey = {
    holidays = "filterHolidays",
    pvp = "filterPvP",
    dungeons = "filterDungeons",
    bonusEvents = "filterBonusEvents",
    microHolidays = "filterMicroHolidays",
    playerGuild = "filterPlayerGuild",
    other = "filterOther",
}

-- Get the filter category for an event
function ZeeCalendar.EventColors.GetEventCategory(event)
    if not event then return "other" end

    -- Check calendarType for player/guild events
    local calType = event.calendarType
    if calType == "PLAYER" or calType == "GUILD_EVENT" or calType == "GUILD_ANNOUNCEMENT" then
        return "playerGuild"
    end

    -- Look up by exact title match in EventColorMap
    local colorRef = EventColorMap[event.title]
    if colorRef then
        return colorToCategory[colorRef] or "other"
    end

    -- Fallback: partial match patterns (same order as GetEventColor)
    local title = event.title or ""
    if title:find("Timewalking") then return "dungeons"
    elseif title:find("PvP Brawl") then return "pvp"
    elseif title:find("Call to Arms") then return "pvp"
    elseif title:find("Dungeon Event") then return "dungeons"
    elseif title:find("Anniversary") then return "holidays"
    elseif title:find("Bonus Event") then return "bonusEvents"
    elseif title:find("Remix") then return "other"
    end

    return "other"
end

-- Check if an event should be visible based on filter settings
function ZeeCalendar.EventColors.IsEventVisible(event)
    local category = ZeeCalendar.EventColors.GetEventCategory(event)
    local settingKey = categoryToSettingKey[category]
    if settingKey then
        return ZeeCalendar.Settings.GetSetting(settingKey, true)
    end
    return true
end

-- Get color for an event by title
function ZeeCalendar.EventColors.GetEventColor(eventTitle)
    if not eventTitle then
        return Colors.Default[1], Colors.Default[2], Colors.Default[3]
    end

    local color = EventColorMap[eventTitle]
    if color then
        return color[1], color[2], color[3]
    end

    -- Fallback: check for partial matches
    if eventTitle:find("Timewalking") then
        return Colors.Timewalking[1], Colors.Timewalking[2], Colors.Timewalking[3]
    elseif eventTitle:find("PvP Brawl") then
        return Colors.PvPBrawl[1], Colors.PvPBrawl[2], Colors.PvPBrawl[3]
    elseif eventTitle:find("Call to Arms") then
        return Colors.CallToArms[1], Colors.CallToArms[2], Colors.CallToArms[3]
    elseif eventTitle:find("Dungeon Event") then
        return Colors.Dungeon[1], Colors.Dungeon[2], Colors.Dungeon[3]
    elseif eventTitle:find("Anniversary") then
        return Colors.Anniversary[1], Colors.Anniversary[2], Colors.Anniversary[3]
    elseif eventTitle:find("Bonus Event") then
        return Colors.BonusEvent[1], Colors.BonusEvent[2], Colors.BonusEvent[3]
    elseif eventTitle:find("Remix") then
        return Colors.Remix[1], Colors.Remix[2], Colors.Remix[3]
    end

    -- Default color
    return Colors.Default[1], Colors.Default[2], Colors.Default[3]
end

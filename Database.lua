-- AbstractMail | Storage.lua
-- Database defaults and initialization

AbstractMailData_Defaults = {
    -- Global data (shared across all characters)
    global = {
        -- Character list: "Name|Realm|Faction|Level|Class"
        characters = {},
        
        -- Window position
        windowPos = { anchor = "TOP", x = -180, y = -120 },
    },
    
    -- Per-character profile data
    profile = {
        -- Recent mail recipients: "Name|Realm|Faction"
        recentList = {},
        
        -- Feature toggles
        displayCharacters   = true,
        displayGuild        = true,
        displayRecent       = true,
        guildFilterOnline   = false,
        enableAutocomplete  = true,
        maxRecentCount      = 10,
        themeEnabled        = true,
        useModernUI         = true,
        uiScale             = 1.0,
        
        -- Font configuration
        fontFamily          = "Fonts\\FRIZQT__.TTF",
        fontScale           = 1.0,
        
        -- Attachment icon size in letters view (18-36)
        attachIconSize      = 30,
        
        -- Theme colors
        themeColor = { r = 0.0, g = 0.8, b = 1.0 },  -- Cyan/blue theme
    },
}

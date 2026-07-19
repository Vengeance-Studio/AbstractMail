-- AbstractMail | English Locale (default)
AbstractMailLocale = AbstractMailLocale or {}

local defaults = {
    ADDON_TITLE         = "AbstractMail",
    ADDRESSBOOK         = "Address Book",
    MY_CHARACTERS       = "My Characters",
    GUILD_ROSTER        = "Guild",
    RECENT_MAIL         = "Recent",
    NO_CHARACTERS       = "No other characters found yet",
    NO_GUILD_MEMBERSHIP = "You are not in a guild",
    NO_GUILD_ONLINE     = "No guild members available",
    NO_RECENT_HISTORY   = "No recent mail history",
    NO_SEARCH_RESULTS   = "No results found",
    NO_MAIL             = "No mail",
    MAIL_COUNT          = "%d messages",
    UNREAD_COUNT        = "%d unread",
    OPEN_ALL            = "Open All",
    SEND_ALL_ALTS       = "Mail to all characters",
    SEND_ALL_CONFIRM    = "Send this mail to all your characters?",
    SEND_TO_NAME        = "Send to %s",
    CLOSE_BUTTON        = "Close",
    
    -- Settings sections
    CONFIG_DISPLAY      = "DISPLAY",
    CONFIG_BEHAVIOR     = "BEHAVIOR",
    CONFIG_APPEARANCE   = "APPEARANCE",
    
    SETTINGS_TITLE      = "AbstractMail - Settings",
    SHOW_CHARACTERS     = "My characters",
    SHOW_CHARACTERS_TT  = "Display your other characters in the dropdown.",
    SHOW_CHARACTERS_SUB = "Same realm & faction",
    SHOW_GUILD          = "Guild members",
    SHOW_GUILD_TT       = "Display guild members in the dropdown.",
    SHOW_GUILD_SUB      = "Alphabetical directory",
    SHOW_RECENT         = "Recent recipients",
    SHOW_RECENT_TT      = "Display last 10 mail recipients.",
    MAX_RECENT          = "Recent history size",
    MAX_RECENT_TT       = "Maximum recent recipients to remember.",
    GUILD_FILTER_ONLINE = "Online only",
    GUILD_FILTER_TT     = "Show only online guild members.",
    ENABLE_AUTOCOMPLETE = "Autocomplete",
    AUTOCOMPLETE_TT     = "Enable name suggestions in recipient field.",
    AUTOCOMPLETE_SUB    = "Smart suggestions",
    THEME_ENABLED       = "Dark theme",
    THEME_ENABLED_SUB   = "Apply custom UI theme",
    THEME_RELOAD_NOTE   = "Requires UI reload (/reload).",
    UI_SCALE            = "Interface scale",
    CLEAR_RECENT        = "Recent",
    CLEAR_CHARACTERS    = "Characters",
    RECENT_CLEARED      = "Recent mail history cleared.",
    CHARS_CLEARED       = "Character list cleared.",
    
    MAIL_SENT_TO        = "Mail sent to %s!",
    
    -- Interface labels
    TAB_LETTERS         = "Inbox",
    TAB_WRITE           = "Send",
    SEARCH_PLACEHOLDER  = "Search...",
    FONT_LABEL          = "Font",
    FONT_SIZE           = "Text size",
    ICON_SIZE           = "Icon size",
    RESET_POSITION      = "Reset window position",
    SETTINGS            = "Settings",
    
    -- Mail categories
    CATEGORY_ALL        = "All",
    CATEGORY_PLAYERS    = "Players",
    CATEGORY_AUCTIONS   = "Auctions",
    CATEGORY_SYSTEM     = "System",
    
    -- Time labels
    DAYS_SHORT          = "d",
    HOURS_SHORT         = "h",
    
    -- Actions
    ACTION_TAKE         = "Take",
    ACTION_DELETE       = "Delete",
    ACTION_REPLY        = "Reply",
    ACTION_RETURN       = "Return",
    
    -- Money
    GOLD                = "g",
    SILVER              = "s",
    COPPER              = "c",
    COD_LABEL           = "C.O.D.",
}

for key, value in pairs(defaults) do
    if not AbstractMailLocale[key] then
        AbstractMailLocale[key] = value
    end
end

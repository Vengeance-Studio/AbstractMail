-- AbstractMail | English Locale
AbstractMailLocale = AbstractMailLocale or {}

local defaults = {
    MY_CHARACTERS       = "My Chars",
    GUILD_ROSTER        = "Guild",
    RECENT_MAIL         = "Recent",
    NO_CHARACTERS       = "No other characters found",
    NO_GUILD            = "No guild members",
    NO_RECENT           = "No recent mail",
    SEARCH_PLACEHOLDER  = "Search...",
    SETTINGS            = "Settings",
}

for key, value in pairs(defaults) do
    if not AbstractMailLocale[key] then
        AbstractMailLocale[key] = value
    end
end

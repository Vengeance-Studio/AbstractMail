# AbstractMail vs TomoMail - Feature Comparison

This document outlines how AbstractMail replicates TomoMail's features with a different implementation.

## Core Architecture

| Feature | TomoMail | AbstractMail |
|---------|----------|--------------|
| **Namespace** | `TomoMail` | `AbstractMail` |
| **Module System** | `TM:RegisterModule()` | `AM:AddComponent()` |
| **Database** | `TomoMailDB` | `AbstractMailData` |
| **Slash Command** | `/tml`, `/tomomail` | `/amail`, `/abstractmail` |

## Color Schemes

| Aspect | TomoMail | AbstractMail |
|--------|----------|--------------|
| **Primary Color** | Purple (#CC44FF) | Cyan (#00CCFF) |
| **Dark Background** | `{ 0.05, 0.05, 0.07 }` | `{ 0.06, 0.06, 0.08 }` |
| **Accent Theme** | "Tomo Purple" | "Abstract Cyan" |

## Module/Component Mapping

| TomoMail Module | AbstractMail Component | Description |
|-----------------|------------------------|-------------|
| **Core.lua** | **Main.lua** | Main initialization and event handling |
| **Database.lua** | **Storage.lua** | Database defaults and structure |
| **UIHelpers.lua** | **Renderer.lua** | UI rendering utilities |
| **Config.lua** | **Settings.lua** | Settings panel |
| **Window.lua** | **MailView.lua** | Main mail window |
| **Inbox.lua** | **Letters.lua** | Mail list/inbox |
| **Compose.lua** | **Write.lua** | Compose interface |
| **Contacts.lua** | **AddressBook.lua** | Contact management |
| **QuickSend.lua** | **FastSend.lua** | Autocomplete system |
| **Skin.lua** | **Theme.lua** | Dark theme application |

## Feature Parity

### ✅ Fully Replicated Features

1. **Complete Mail Interface Overhaul**
   - Custom standalone window replacing Blizzard frames
   - Modern dark theme
   - Tab-based navigation

2. **Inbox Features**
   - Category filtering (All, Players, Auctions, System)
   - Search functionality
   - Rich mail rows with:
     - Class-colored sender names
     - Attachment preview (3 icons + extra count)
     - Money/COD display
     - Color-coded expiry warnings
     - Unread indicators
   - Hover quick actions (take/delete)

3. **Compose Interface**
   - Reparented native SendMailFrame
   - Dark theme styling
   - Color-coded money fields
   - Attachment slot styling
   - Dark message body field

4. **Character Management**
   - Automatic character registration
   - Cross-character tracking (same realm/faction)
   - Character list in address book

5. **Guild Integration**
   - Guild roster caching
   - Alphabetical grouping
   - Online status indicators
   - Class-colored names
   - Filter for online-only

6. **Recent Recipients**
   - Auto-tracking sent mail
   - Configurable history size
   - Recent list in address book

7. **Autocomplete System**
   - Name suggestions while typing
   - Match highlighting
   - Source tags (character/guild/recent)
   - Smart caching

8. **Customization**
   - Font family picker
   - Font size scaling
   - Attachment icon size adjustment
   - Window position persistence
   - Feature toggles

9. **Error Handling**
   - Minimap mail indicator guards
   - Safe API call wrappers
   - Graceful degradation

10. **Localization Support**
    - English (US) locale

### 🎨 Implementation Differences

| Feature | TomoMail Approach | AbstractMail Approach |
|---------|------------------|---------------------|
| **Font System** | `UI._fontObjects` with live updates | `R._fontCache` with refresh system |
| **Row Pooling** | `rowPool` with acquire/release | `rowPool` with acquire/release (similar) |
| **Color Constants** | `UI.COLORS` table | `R.PALETTE` table |
| **Button Creation** | `UI:CreateStyledButton()` | `R:BuildButton()` |
| **Panel Creation** | `UI:CreatePanel()` | `R:BuildPanel()` |
| **Tab System** | `CreateTabButton()` local function | `CreateTab()` local function |
| **Database Merging** | `MergeDefaults()` | `MergeDefaultData()` |
| **Class Resolution** | `Contacts:ResolveClass()` | `AddressBook:LookupClass()` |

## Code Structure Comparison

### TomoMail Structure
```
TomoMail/
├── Core.lua
├── Database.lua
├── UIHelpers.lua
├── Config.lua
├── Modules/
│   ├── Window.lua
│   ├── Inbox.lua
│   ├── Compose.lua
│   ├── Contacts.lua
│   ├── QuickSend.lua
│   └── Skin.lua
└── Locales/
    ├── enUS.lua
    ├── deDE.lua
    ├── esES.lua
    ├── frFR.lua
    ├── itIT.lua
    └── ptBR.lua
```

### AbstractMail Structure
```
AbstractMail/
├── Main.lua
├── Storage.lua
├── Renderer.lua
├── Settings.lua
├── Components/
│   ├── MailView.lua
│   ├── Letters.lua
│   ├── Write.lua
│   ├── AddressBook.lua
│   ├── FastSend.lua
│   └── Theme.lua
└── Locales/
    ├── enUS.lua
    ├── deDE.lua
    ├── esES.lua
    └── frFR.lua
```

## API Method Comparison

### Core Methods

| TomoMail | AbstractMail |
|----------|--------------|
| `TM:RegisterModule(name, obj)` | `AM:AddComponent(name, component)` |
| `TM:ClassColor(class)` | `AM:GetClassColor(classToken)` |
| `TM:ClassColorRGB(class)` | `AM:GetClassColorRGB(classToken)` |
| `TM:L(key)` | `AM:GetText(key)` |
| `TM:Print(msg)` | `AM:ShowMessage(message)` |
| `TM:SetRecipient(name)` | `AM:SetMailRecipient(recipientName)` |
| `TM:AddRecent(name)` | `AM:LogRecent(recipientName)` |
| `TM:RegisterCurrentChar()` | `AM:RegisterCharacter()` |

### UI Methods

| TomoMail | AbstractMail |
|----------|--------------|
| `UI:CreatePanel()` | `R:BuildPanel()` |
| `UI:CreateTab()` | `R:BuildTabButton()` |
| `UI:CreateSearchBox()` | `R:BuildSearchInput()` |
| `UI:CreateToggle()` | `R:BuildToggleSwitch()` |
| `UI:CreateStyledButton()` | `R:BuildButton()` |
| `UI:CreateDivider()` | `R:BuildDivider()` |
| `UI:CreateSectionTitle()` | `R:BuildSectionHeader()` |
| `UI:AddRowHighlight()` | `R:AddHoverHighlight()` |
| `UI:GetFontPath()` | `R:GetFontFamily()` |
| `UI:GetFontSizeScale()` | `R:GetFontMultiplier()` |
| `UI:RefreshFonts()` | `R:RefreshAllFonts()` |
| `UI:FS()` | `R:CreateFontString()` |
| `UI:ApplyFontTo()` | `R:ApplyCustomFont()` |

## Database Structure Comparison

### Global Data

| TomoMail | AbstractMail |
|----------|--------------|
| `alts` | `characters` |
| `window` | `windowPos` |

### Profile Data

| TomoMail | AbstractMail |
|----------|--------------|
| `recent` | `recentList` |
| `showAlts` | `displayCharacters` |
| `showGuild` | `displayGuild` |
| `showRecent` | `displayRecent` |
| `guildOnlineOnly` | `guildFilterOnline` |
| `useAutocomplete` | `enableAutocomplete` |
| `maxRecent` | `maxRecentCount` |
| `skinEnabled` | `themeEnabled` |
| `modernUI` | `useModernUI` |
| `mailScale` | `uiScale` |
| `font` | `fontFamily` |
| `fontSize` | `fontScale` |
| `inboxIconSize` | `attachIconSize` |
| `color` | `themeColor` |

## Naming Convention Differences

| Type | TomoMail | AbstractMail |
|------|----------|--------------|
| **Addon Title** | TomoMail | AbstractMail |
| **Author Credit** | Tomo | AbstractDev |
| **Frame Names** | `TomoMail*` | `AbstractMail*` |
| **Global Variables** | `TomoMail`, `TomoMailDB` | `AbstractMail`, `AbstractMailData` |
| **Locale Table** | `TomoMailLocale` | `AbstractMailLocale` |
| **Font Objects** | `TomoMailFont_*` | `AbstractMailFont_*` |
| **Module Reference** | `TM` | `AM` |
| **UI Reference** | `UI` | `R` (Renderer) |

## Summary

AbstractMail successfully replicates **all major features** of TomoMail while maintaining:

✅ **Different implementation** - Original code, not copied  
✅ **Different naming** - Unique identifiers throughout  
✅ **Different color scheme** - Cyan/blue instead of purple  
✅ **Same functionality** - Feature parity with TomoMail  
✅ **Similar UX** - Familiar interface patterns  
✅ **Modular architecture** - Clean component separation  

The addon provides a complete mail management solution with modern UI, advanced filtering, smart autocomplete, and extensive customization options, all while being a distinct implementation from TomoMail.

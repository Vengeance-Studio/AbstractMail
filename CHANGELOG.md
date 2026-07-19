# AbstractMail Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - Initial Release

### Core Framework
- ✅ Created main addon structure with modular component architecture
- ✅ Implemented `AbstractMail` global namespace
- ✅ Built component registration system (`AddComponent`)
- ✅ Set up event handling framework
- ✅ Created database management with global and profile scopes
- ✅ Implemented character registration and tracking

### UI Rendering System
- ✅ Built `Renderer` (R) namespace for all UI creation
- ✅ Designed cyan/blue color palette (Primary: #00CCFF)
- ✅ Created reusable UI components:
  - Panel creation with dark theme
  - Tab buttons with underline indicators
  - Search input fields
  - Toggle switches
  - Styled buttons
  - Dividers and section headers
  - Row hover highlights
- ✅ Implemented font management system:
  - Font family selection
  - Font size scaling
  - Live font refresh
  - Multiple size variants (tiny, small, normal, large, title)

### MailView Component
- ✅ Built standalone mail window frame
- ✅ Implemented draggable title bar
- ✅ Created tab system (Letters/Write)
- ✅ Added settings button with dropdown panel
- ✅ Built font picker with scrollable list
- ✅ Added position persistence
- ✅ Implemented dynamic height adjustment
- ✅ Hide native Blizzard mail frame functionality
- ✅ Proper SendMail flag management for right-click attachments

### Letters Component (Inbox)
- ✅ Built modern mail list with scrolling
- ✅ Implemented category filtering:
  - All mail
  - Player mail (with class colors)
  - Auction mail
  - System mail
- ✅ Created search functionality
- ✅ Built rich mail rows:
  - Sender avatar with initial
  - Class-colored sender names
  - Subject display
  - Attachment preview (up to 3 icons)
  - Extra attachment counter
  - Money display
  - COD display
  - Color-coded expiry warnings
  - Unread indicators
  - Category accent bars
- ✅ Implemented hover quick actions:
  - Take items button
  - Delete mail button
- ✅ Added row pooling for performance
- ✅ Configurable attachment icon size
- ✅ Minimap mail indicator synchronization
- ✅ Error guards for API calls

### Write Component (Compose)
- ✅ Reparented native SendMailFrame into custom window
- ✅ Applied dark theme to all compose elements:
  - Input fields (recipient, subject)
  - Money fields (gold, silver, copper)
  - COD fields
  - Attachment slots
  - Message body
- ✅ Added color-coded money field indicators
- ✅ Styled native buttons (Send, Cancel)
- ✅ Created dark message body container
- ✅ Maintained native functionality for:
  - Sending mail
  - Attaching items
  - Adding money/COD
  - Character counting

### AddressBook Component
- ✅ Built contact management system
- ✅ Implemented three-tab interface:
  - My Characters tab
  - Guild tab with alphabetical grouping
  - Recent recipients tab
- ✅ Created guild roster caching (10s TTL)
- ✅ Built class resolution system:
  - Check account characters
  - Check guild roster
  - Return class token for coloring
- ✅ Implemented row pooling
- ✅ Added online status indicators
- ✅ Created filter for online-only guild members
- ✅ Built data providers for each tab

### FastSend Component (Autocomplete)
- ✅ Implemented smart name autocomplete
- ✅ Built name database from:
  - Account characters
  - Guild members
  - Recent recipients
- ✅ Created suggestion panel (max 8 suggestions)
- ✅ Added match highlighting
- ✅ Implemented source tags:
  - "char" for characters
  - "guild" for guild members  
  - "recent" for recent recipients
- ✅ Built sorting (prefix matches first)
- ✅ Added database caching (5s TTL)
- ✅ Proper focus handling

### Theme Component
- ✅ Built dark theme application system
- ✅ Created styling utilities:
  - Texture removal
  - Backdrop application
  - Button styling
  - EditBox styling
  - Item slot styling
- ✅ Applied theme to native frames:
  - MailFrame
  - InboxFrame
  - SendMailFrame
  - OpenMailFrame
- ✅ Styled all native UI elements:
  - Buttons
  - Input fields
  - Attachment slots
  - Money fields
- ✅ Maintained visual consistency with modern UI

### Settings Panel
- ✅ Built configuration interface
- ✅ Organized settings by sections:
  - Display options
  - Appearance options
- ✅ Implemented toggle switches for:
  - Show characters
  - Show guild
  - Show recent
  - Online only filter
  - Autocomplete
  - Dark theme
- ✅ Created sliders for:
  - Recent history size (5-20)
  - UI scale (0.8-1.2)
- ✅ Added font customization:
  - Font family dropdown
  - Font size slider
  - Icon size slider
- ✅ Built reset position button
- ✅ Added reload requirement notice

### Localization
- ✅ Created localization framework
- ✅ Built English (US) locale
- ✅ Implemented all text strings:
  - UI labels
  - Settings descriptions
  - Category names
  - Action buttons
  - Time formats

### Database
- ✅ Designed two-tier storage:
  - Global (account-wide): Characters, window position
  - Profile (per-character): All settings, recent list
- ✅ Implemented default values
- ✅ Created merge system for upgrades
- ✅ Built character tracking:
  - Name, realm, faction
  - Level, class
  - Automatic registration on login
- ✅ Recent recipient management:
  - Auto-add on send
  - Configurable size
  - Duplicate prevention

### Quality of Life
- ✅ Slash commands (`/amail`, `/abstractmail`)
- ✅ Automatic mailbox detection
- ✅ Window position memory
- ✅ Smart caching systems
- ✅ Performance optimizations:
  - Row pooling
  - Guild roster caching
  - Name database caching
- ✅ Error handling:
  - Minimap indicator guards
  - API call wrappers
  - Graceful degradation

### Documentation
- ✅ Created comprehensive README
- ✅ Built feature comparison document
- ✅ Documented all components
- ✅ Added usage instructions
- ✅ Created changelog

## Technical Implementation

### Files Created (14 total)
1. `AbstractMail.toc` - Addon table of contents
2. `Main.lua` - Core initialization
3. `Storage.lua` - Database defaults
4. `Renderer.lua` - UI utilities
5. `Settings.lua` - Configuration panel
6. `Components/MailView.lua` - Main window
7. `Components/Letters.lua` - Inbox list
8. `Components/Write.lua` - Compose interface
9. `Components/AddressBook.lua` - Contact management
10. `Components/FastSend.lua` - Autocomplete
11. `Components/Theme.lua` - Dark theme
12. `Locales/enUS.lua` - English locale
13. `README.md` - User documentation
14. `FEATURES.md` - Feature comparison

### Code Statistics
- **Total Lines**: ~3,500+ lines of Lua code
- **Components**: 6 major components
- **Locale Keys**: 50+ translation strings
- **UI Elements**: 20+ reusable components
- **Color Palette**: 13 theme colors
- **Font Sizes**: 5 size variants

## Differences from TomoMail

### Intentional Changes
- **Color Scheme**: Cyan/blue (#00CCFF) instead of purple (#CC44FF)
- **Naming**: All AbstractMail naming (frames, variables, functions)
- **Implementation**: Original code, different structure
- **Component Names**: Different module naming convention
- **API Methods**: Different function naming patterns

### Feature Parity
- ✅ All TomoMail features replicated
- ✅ Same user experience
- ✅ Similar UI layout
- ✅ Equivalent functionality
- ✅ Modern interface design

## Known Limitations
- Theme changes require UI reload
- Some settings need `/reload` to apply
- Initial setup requires mailbox open

## Future Considerations
- Extended filtering options
- Bulk mail operations
- Mail templates
- Advanced search operators
- Export/import settings

---

**Version**: 1.0.0  
**Release Date**: 2026-07-19  
**WoW Version**: 11.0.7+ (Retail)  
**Interface**: 120007, 120005  
**Author**: AbstractDev

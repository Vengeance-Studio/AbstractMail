# AbstractMail

A comprehensive mail addon for World of Warcraft that completely replaces the default mail interface with a modern, feature-rich system.

## Features

### Core Features
- **Complete Mail Interface Overhaul**: Modern dark-themed UI replacing Blizzard's default mail frame
- **Smart Mail Management**: Advanced inbox with filtering, search, and category organization
- **Character Tracking**: Automatic tracking of all your characters across the same realm and faction
- **Guild Integration**: Quick access to guild member names with online status
- **Recent Recipients**: Automatically tracks your recent mail recipients
- **Autocomplete**: Smart name suggestions while typing recipient names with match highlighting

### Inbox Features
- **Category Filters**: Filter mail by All, Players, Auctions, or System messages
- **Search Functionality**: Quickly find mail by sender or subject
- **Visual Mail List**: 
  - Class-colored sender names
  - Attachment preview icons (up to 3 shown per mail)
  - Money and C.O.D. amount display
  - Color-coded expiry warnings (green > 7 days, amber > 3 days, red < 3 days)
  - Unread indicators
- **Quick Actions**: Hover over mail for quick take/delete buttons
- **Attachment Icons**: Customizable icon size (18-36 pixels)

### Compose Features
- **Native Integration**: Seamlessly integrates with WoW's native send mail system
- **Dark Theme**: Consistent dark styling matching the inbox
- **Visual Enhancements**: Color-coded money fields with indicator dots
- **Right-Click Attachment**: Properly supports right-clicking items to attach

### Customization
- **Font Selection**: Choose from multiple font options
- **Font Size**: Adjustable text size scaling (0.8x - 1.4x)
- **Icon Size**: Configurable attachment icon size in inbox
- **Toggleable Features**: Enable/disable individual features as needed
- **Window Position**: Remembers your window position between sessions

### Address Book
- **Three Tabs**:
  - **My Characters**: All your alts on the same realm and faction
  - **Guild**: Guild roster with alphabetical grouping and online status
  - **Recent**: Your most recent mail recipients
- **Smart Filtering**: Option to show only online guild members
- **Class Colors**: Character and guild member names displayed in class colors

### Quality of Life
- **Modern UI**: Clean, distraction-free interface
- **Intuitive Navigation**: Tab-based navigation between inbox and compose
- **Performance**: Efficient caching systems for guild roster and name lookups
- **Error Handling**: Robust error guards to prevent UI breaks

## Installation

1. Download AbstractMail
2. Extract the AbstractMail folder to your `World of Warcraft\_retail_\Interface\AddOns\` directory
3. Restart World of Warcraft or reload your UI (`/reload`)
4. The addon will automatically activate when you open a mailbox

## Usage

### Opening Settings
- Type `/amail` or `/abstractmail` in chat to open the settings panel

### Basic Operation
1. Open any mailbox to see the AbstractMail interface
2. Use the **Letters** tab to view and manage your mail
3. Use the **Write** tab to compose new mail
4. Click the settings gear icon in the window for customization options

### Keyboard Shortcuts
- **Escape**: Close the mail window
- **Tab**: Cycle through input fields when composing mail

## Configuration Options

### Display Settings
- **My Characters**: Show/hide character list in address book
- **Guild Members**: Show/hide guild roster in address book  
- **Recent Recipients**: Show/hide recent mail history
- **Online Only**: Filter guild roster to show only online members
- **Autocomplete**: Enable/disable name suggestions
- **Recent History Size**: Number of recent recipients to remember (5-20)

### Appearance Settings
- **Dark Theme**: Enable/disable the custom dark theme
- **Font**: Choose your preferred font family
- **Text Size**: Adjust overall text size
- **Icon Size**: Set attachment icon size in inbox list
- **Interface Scale**: Adjust overall window scaling

## Technical Details

### Architecture
AbstractMail uses a modular component-based architecture:
- **Main.lua**: Core addon initialization and event handling
- **Storage.lua**: Database defaults and settings
- **Renderer.lua**: UI rendering utilities and theme system
- **Components**:
  - **MailView**: Main window frame and tab management
  - **Letters**: Inbox mail list and filtering
  - **Write**: Compose interface with native frame integration
  - **AddressBook**: Character/guild/recent contact management
  - **FastSend**: Autocomplete suggestion system
  - **Theme**: Dark theme application to native frames

### Data Storage
AbstractMail uses two data scopes:
- **Global Data** (account-wide): Character list, window position
- **Profile Data** (per-character): Recent recipients, all settings

### Compatibility
- **Supported Clients**: Retail (11.0.7+)
- **Language Support**: English (US)
- **Interface Version**: 120007, 120005

## Color Scheme
AbstractMail uses a modern cyan/blue theme:
- Primary: `#00CCFF` (Cyan)
- Dark Background: `#0F0F14`
- Panel Background: `#17171F`
- Accent Color: Adjustable in settings

## Commands
- `/amail` or `/abstractmail` - Open settings panel
- `/reload` - Reload UI (required after enabling/disabling theme)

## Known Issues
- Theme changes require a UI reload to fully take effect
- Some legacy mail frame hooks may need a reload to activate

## Credits
AbstractMail was created as a modern alternative to traditional mail addons, inspired by the need for a clean, efficient mail management system in World of Warcraft.

## Version
Version: 1.0.0

## License
This addon is provided as-is for World of Warcraft players. Feel free to modify for personal use.

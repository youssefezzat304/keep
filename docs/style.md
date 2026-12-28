# Keep — Visual style guide

**Nordic Calm** is the design direction for the native macOS app. The approved Focus and Dashboard Timesheet mockups establish the hierarchy, palette and treatment of wallpaper. Use the same visual language across the app. The current SwiftUI views and color assets still reflect earlier designs. This guide describes the target, and the source defines available actions and behavior.

## 1. Window and navigation

Use an edge-to-edge porcelain workspace with near-black type, pine green actions and a landscape that fades into the workspace. Keep the area behind reading and editing tasks quiet. Remove the inset peach frame, decorative slogans and large blocks of saturated color. Use alignment, spacing and fine rules to separate regions.

- Keep native window controls at the leading edge, followed by the pine leaf and lowercase **keep** wordmark.
- Center **Focus**, **Dashboard**, **Habits** and **Stats** in a single top bar. Mark the current destination with a short pine underline along the bottom rule and expose its selected state to accessibility.
- Put Settings and the expand control at the trailing edge. Give icon buttons accessible names, help and visible keyboard focus. Preserve the native title bar drag area.
- Keep the toolbar and content bounds stable across destinations. Align page titles to the leading margin and page actions to the trailing margin. On Focus the active task serves as the heading.

## 2. Color and identity

Use named asset colors through shared design-system tokens. The light values below approximate the supplied images. The dark values are proposed counterparts for review. These are implementation targets, not a catalog of shipped assets. Some roles will need new or remapped tokens. Keep color literals out of feature views.

| Role | Light | Dark | Use |
| --- | --- | --- | --- |
| Background | `#F3F5F4` | `#111815` | Wallpaper fallback |
| Paper | `#FAFAF9` | `#171D1A` | Main canvas, task pane and opaque panel fallback |
| Surface | `#FFFFFF` | `#222B26` | Sheets, fields and raised selections |
| Ink | `#121513` | `#F3F6F4` | Titles, numbers and primary text |
| Secondary ink | `#434A46` | `#CDD6D0` | Supporting labels and controls |
| Muted ink | `#606963` | `#A7B5AC` | Dates, hints and metadata |
| Pine accent | `#075333` | `#94DCB3` | Primary fill, links, selection marks and progress |
| On accent | `#FFFFFF` | `#0B2518` | Text and symbols on solid accent fills |
| Selection | `#E5F0E8` | `#243D30` | Active task and current day |
| Border | `#D1D6D3` | `#39453E` | Decorative separators |
| Control border | `#747E77` | `#909F96` | Essential outlines and unchecked controls |
| Focus ring | `#08623D` | `#A2EAC3` | Keyboard focus on neutral surfaces |
| Danger | `#A52B31` | `#FFACA9` | Destructive actions and errors |

Keep pine for app actions and state. Preserve each project's saved hue through `FocusProjectStyle` across the picker, active target, Timesheet, Calendar and Projects. Use a colored folder outline beside a readable name. Adjust lightness for contrast. In the color picker, name each color, distinguish selection from keyboard focus and mark assigned colors with the used-color ring. Respect the catalog's uniqueness rules.

Keep habit accents consistent across the icon, selected row, check-ins, goal bar and monthly history. Use soft tints sparingly for metrics. Pair color with text, shape or symbols throughout.

## 3. Typography and controls

Use the native system sans serif and SF Symbols. Reserve bold type for page titles and important totals. Use medium weight for the active task, regular for lists and controls, and light tabular digits for the timer and week total. Keep digit widths stable as time changes. Increase weight if thin strokes lose contrast.

Start with 30–34 pt page titles, 22–28 pt task headings, 15–17 pt body text and 12–13 pt metadata. Scale timer digits to the available width, including hours. Keep units and labels readable. Use sentence case and direct action labels.

Work on an 8 pt spacing rhythm with 16–24 pt panel padding and 24–32 pt between major regions. Use modest 8–12 pt corners for controls and about 20 pt for the main frosted panel. Keep primary actions solid pine with a symbol and label. Use quiet icon buttons for adjacent actions. Limit shadows to raised selections and transient surfaces. Avoid enclosing each value, row or timer in a separate card.

## 4. Wallpaper and legibility

The reference landscape has misty ridges above dark evergreens. Preserve the user's chosen image or video. Position detail toward the bottom and fade the upper edge into the canvas. Maintain a solid reading surface when artwork is absent or loading.

- **Focus** confines artwork to the timer pane. Fade it into the canvas above the player. Add a dark readability layer behind white playback controls even on bright artwork. Keep the task pane opaque.
- **Dashboard and Habits** use a full-width landscape behind one inset frosted surface. Apply strong background blur and a substantial light or dark neutral tint to the entire data region, including its controls and footer. Use a fine rim. Leave some clear landscape visible around the panel when space allows. Prioritize content height in short windows.
- Blur only the backdrop. Keep text, checkmarks, dividers and focus rings sharp. Use shared native material with a controlled tint. Increase opacity when the backdrop compromises contrast. With Reduce Transparency use opaque paper and a solid dark player backing.
- Check bright, dark, busy and changing wallpapers. Wallpaper changes must preserve layout, selection, input and keyboard focus. Decorative layers never capture clicks.

## 5. Focus

On a wide window give the timer about two thirds of the width and **Today** the remaining third. Separate them with a fine vertical rule.

1. Center the project folder, name and picker chevron above the active task. Allow long names to wrap. Keep selection available when no task is active.
2. Make the active timer the largest element. For Pomodoro use a horizontal scale of fine ticks below the digits, pine for elapsed time and a taller position marker. Show the interval and cycle count below it. Flow shows elapsed time without a countdown scale.
3. Center the primary timer action between secondary controls. In the reference Pomodoro is primary and Flow sits in a compact row with its own time and action. Preserve independent visibility, concurrent operation, shared controls and break actions. Give a lone visible timer the available space.
4. Anchor Audius track information and playback controls along the landscape's lower edge. Keep existing music and Zen actions reachable.
5. Align the Today heading with Add, then show date navigation and a simple task list. Use outlined completion circles, checked circles and struck-through text for completed tasks, and a pale active row with a distinct status symbol. Keep inline task entry and editing accessible.

## 6. Dashboard and Habits

### Dashboard

Pair the title with a segmented **Timesheet / Calendar / Projects** switch. Give the selected segment a raised surface and pine symbol. Timesheet and Calendar share week navigation and Today at the left of the panel, with Week total and large light digits at the right. Align seven weekday and date headings. Highlight today with a soft vertical tint and a filled date circle.

- **Timesheet** uses project rows, aligned tabular durations, quiet dashes for empty cells, fine horizontal rules, emphasized row and daily totals and a pine grand total. Place Add project below the rows. Provide hover and focus feedback for opening the day's recorded blocks.
- **Calendar** uses a time gutter, fine hourly rules and seven day columns. Position recorded sessions by start time and size them by duration. Pair a lightly tinted block with a stronger project-colored leading edge, name and time range. Offer compact labels and accessible details for short sessions. Preserve time editing and deletion.
- **Projects** retains project identity, creation, editing, removal, goals and optional rates. Keep destructive controls distinct from ordinary actions.

### Habits

Pair the title with Add habit. Preserve the full tracker inside the frosted panel.

- Place the annual activity heatmap first, with year, month labels, daily goals met and a low-to-high intensity legend. Make individual dates and counts accessible.
- Below a divider, place weekly progress on the left and selected habit details on the right. Include week navigation, dates, daily total rings, habit names, goal types and check-in controls. Distinguish the selected habit from completed days.
- Show the selected habit's schedule, Edit and Delete actions, weekly progress against its goal, month and all-time totals, success rate, current and best streaks, and a navigable monthly completion calendar. Keep deletion confirmation and empty states available.

## 7. Adaptation, accessibility and verification

Keep Light, Dark and System appearances consistent across windows, sheets and popovers. Apply the same type, colors and controls to Stats, Settings and menu-bar surfaces. Keep dense charts and forms readable. Preserve Zen's white overlay with adequate contrast.

- Check 1000 × 900, 680 × 650 and 1710 × 1080 windows. Reflow title actions and stack split layouts when needed. Preserve readable table widths with horizontal scrolling. Let lists scroll within their regions. Keep controls reachable with long names, empty states and errors.
- Target at least 4.5:1 for ordinary text and 3:1 for large text, essential symbols, control boundaries and focus indicators. Verify composited colors over actual backgrounds in both appearances and with Increase Contrast.
- Use native keyboard navigation, shortcuts, accessible labels and selection states. Keep focus visible independently of selection. Preserve text selection where useful. Avoid announcing every timer tick.
- Use brief 120–200 ms transitions for meaningful state changes. Respect Reduce Motion. Avoid bouncing digits, continuous decorative motion and moving layout during playback.

## 8. Product website

The independent website retains its existing light cream and terracotta branding, self-hosted Outfit typography and 7:1 body text contrast. Keep its screenshot tour grounded in actual native captures. Show Focus, Dashboard, goals, exports, Habits, Stats, Zen and the menu bar. Preserve inline screenshots on mobile, with reduced motion and without JavaScript. Describe all features as free without implying unverified release availability. Use redesigned screenshots only when the corresponding UI ships.

# Keep — Decisions

Only the ten most recent decisions are retained, oldest first. See `AGENTS.md` for documentation ownership and retention rules.

### D097 — Audius is the sole music source (2026-10-16)

- [USER] Remove all Apple Music integration code and keep Audius as the only music source, with no future provider integrations planned.
- [CODE] Removed the native Music controller, library/browser/cache, provider types/preferences/switches, access polling, native artwork-byte pipeline and permission UI. Focus, Zen, the menu bar and macOS media controls use the shared Audius player directly. Shutdown and backup restore stop local playback synchronously; saved channels, volume, artwork URLs, track-based wallpaper rotation and remote/output-device handling remain app-owned. Removed Apple Events usage text and Automation/scripting entitlements from both app configurations; retained existing network, file and update capabilities.
- [CODE] Older local settings and portable backups ignore the retired selection field through normal Codable decoding and omit it when saved again. Updated runtime and test fixtures and removed the website's obsolete Music-library claim. The read-only architecture baseline and README still describe the retired integration; source and this decision supersede those descriptions without editing protected documentation.
- [TOOL] Ad hoc Xcode build and 453 checks passed across Audius preferences/source selection, legacy settings/backups, system media keys/output changes, native mute shortcuts, wallpaper rotation, backup restore and remaining caches. Sixty native layouts rendered; inspected Focus, Zen, Settings and menu-bar controls at default/narrow sizes in light/dark. Website typecheck passed. Verified the signed app omits Apple Events usage text and Automation/scripting entitlements while retaining sandbox/network access. Playback used silent fixtures; live Audius streaming, macOS 15 execution and distribution signing were not exercised. Interactive desktop inspection was unavailable because the computer-use service failed to start.

### D098 — Remember the last folder wallpaper (2026-10-18)

- [USER] Remember the last wallpaper in the music player.
- [CODE] Local preferences retain the filename only after an image or video loads successfully, including manual, timed and song changes. Folder loads restore that file in sequential or shuffle mode; missing/unreadable selections fall back through readable files and save the result. Folder changes/removal clear the selection, while refreshed access bookmarks and source switches preserve it. Older preferences default to no selection. This device-local filename stays outside portable backups alongside folder permissions.
- [TOOL] Ad hoc Xcode build and 244 checks passed across wallpaper controls/restoration, native video playback, music preferences and backups. Six native music layouts rendered; inspected the narrow light layout. Verification used local media fixtures; live Audius playback, interactive relaunch and macOS 15 execution were not exercised.

### D099 — Confirmed habit deletion (2026-10-19)

- [USER] Add a habit delete button and a warning before deletion.
- [CODE] The selected habit overview exposes Delete beside Edit with a responsive action row. A themed confirmation names the habit, warns that its check-ins/streaks and recurring task rows are removed permanently, and offers Cancel/Escape. Recorded focus time remains in Timesheet/Calendar. WorkspaceModel settles recording before deleting; an active habit becomes an unlinked task with its displayed name preserved, and timers continue. HabitStore removes the definition, manual logs and consumed completion markers, invalidates progress/activity caches and persists through the existing protected store.
- [TOOL] Ad hoc Xcode build and 188 deletion, habit and task-integration checks passed, including persistence, protected corrupt archives, cache invalidation, concurrent timers and preserved historical recording. Ten native layouts rendered across default/narrow/wide and light/dark. Inspected default/narrow tracker layouts and both warning appearances; an isolated app verified the Delete route and Escape cancellation without touching live data. macOS 15 execution and distribution signing were not exercised.

### D100 — Shared Calendar block editing and remembered Dashboard view (2026-10-22)

- [USER] Thin the menu-bar scrollbar, tint Quit reddish, edit Timesheet time through Calendar blocks instead of daily duration entry, remove the duration-format helper, and persist the last Dashboard view. Preserve older untimed adjustments separately.
- [CODE] Timesheet cells now open the day's project runs, grouped from the whole day using Calendar's rules before filtering by project. Blocks share Calendar's individual session editor/delete action; new entries preselect the cell's project/date. Older untimed positive/negative corrections remain visible separately and retain the existing delta semantics. No timestamps are inferred or saved time discarded.
- [CODE] Dashboard page is an optional validated local preference shared across windows and reloads; older settings default to Timesheet. Navigation remains device-local through portable backup restore. Menu-bar lists use a three-point indicator over native SwiftUI scrolling, with a wider drag target and accessibility adjustment; the Quit icon uses the existing warm red accent.
- [TOOL] Ad hoc Xcode build and 308 focused/regression checks passed across shared day blocks, session edits/deletion/addition, preserved positive/negative adjustments, reload, navigation migration/new-process persistence, corrected goals, Calendar grouping and menu-bar sizing/preferences. Forty-four native layouts rendered, including default/narrow and light/dark. Native input verified Timesheet-to-session editing and saved totals, plus Calendar selection after Dashboard recreation. Inspected the slim indicator and its exposed accessibility actions. Drag scrolling, macOS 15 execution and distribution signing were not exercised.

### D101 — Complete data exports and protected imports (2026-10-23)

- [USER] Add Export all and date-range/all-information imports, merge records with explicit conflict review, include habits/goals and saved Audius channels, and save a verified local recovery file before replacing information. App configuration stays local; current timers stop before application while music continues.
- [CODE] Versioned, checksummed `.keepdata` files explicitly allow tracked workspace data, tasks, habit definitions/manual history/tracking markers, goals and saved channels. Timer configuration/presets, wallpaper access, appearance, navigation, playback and other settings are excluded. Existing `.keepbackup` files convert to the same data-only import format without changing backup compatibility.
- [CODE] An app-owned coordinator reviews identities, names, dated records, signed time corrections and overlapping sessions; missing source records do not delete unrelated local data. Date imports include supporting definitions and missing linked tasks while preserving existing out-of-range task state. Definition/goal changes disclose their wider effect. Partial Pomodoro imports expose known completion counts without extending continuous history coverage.
- [CODE] Confirmation settles/stops timers, rechecks fresh data under the shared gate, writes and reopens a complete recovery archive in `Backups/ImportRecovery`, then commits through the existing journal. Failures protect original data and interrupted writes recover at startup. Recovery files stay outside cloud upload/pruning and can be revealed in Finder; reimporting one merges original values rather than removing later additions. Imports install all owners before publishing derived state and suppress historical completion cues. Native pickers validate archive extensions/content after selection so files still cached by macOS as plain text remain importable.
- [TOOL] Ad hoc Xcode build, 103 new archive/import safety checks and 805 export, backup, recording, habit, task, goal, Stats and cache regression checks passed. Fourteen presentation checks rendered twelve native layouts across default/narrow/wide and light/dark, including conflict, rename and error states. Inspected the narrow panels and long review summaries. Live isolated UI verified native file selection, both scopes, identity linking, Escape cancellation, confirmed import, Export all saving and Finder recovery selection; separately validated both output checksums and original recovery contents. macOS 15 execution and distribution signing remain unverified.

### D102 — Unique project colors, protected Habits and optional hourly costs (2026-10-24)

- [USER] Make Projects’ removal marks red, Set goals blue and Goals green; prevent selecting assigned colors, limit ordinary projects to 30, protect Habits from deletion and reserve a separate color. Add optional money per hour with an Apple-provided currency list and integrate it into Stats.
- [CODE] The catalog and editor enforce unique colors across 30 ordinary projects, plus one protected Habits project. Existing Habits identities retain their history and receive a reserved teal accent outside the palette; its color cannot be changed. Available colors are preselected for creation, deletion frees a slot, and imports cannot increase the catalog beyond the cap. This user request supersedes style.md’s earlier selectable-used-color policy without editing that read-only guide.
- [ASSUMPTION] Legacy duplicate colors are reassigned deterministically from free colors while preserving unique choices, identities and recorded time. Legacy catalogs already above 30 are preserved rather than deleting saved projects; creation stays blocked until slots are freed.
- [CODE] Optional validated Decimal rates and ISO currencies persist with project metadata and portable data/backups. The searchable currency picker uses Foundation’s common ISO currency list and localized names with shared keyboard-accessible menu controls. Stats estimates selected recorded sessions at current project rates, honors date/project/task filters and totals currencies separately without conversion. Deleted history retains its last rate; clearing a rate excludes the project. Stats ZIP exports include project_costs.csv with rates and estimates.
- [TOOL] Ad hoc Xcode build and 799 checks passed across project editing, migration/caps, rates, Stats/cache, timer attribution, goals, imports, backups and exports. Thirty native layouts covered default/narrow/wide sizes and light/dark; inspected actions, editor and cost presentation. Live isolated UI verified disabled colors, no Habits delete action, currency search/selection, invalid-rate errors, Return saving and separate EUR/USD Stats totals. Rebuilt and rerendered the 22 project layouts after improving picker accessibility. macOS 15 execution and distribution signing remain unverified.

### D103 — Nordic Calm native app style (2026-12-28)

- [USER] Adopt the supplied Focus and frosted Timesheet designs in `docs/style.md`. Preserve the existing Habits feature set.
- [CODE] The guide defines the target. Native views and theme assets remain unchanged.
- [ASSUMPTION] Exact color values, dark variants and sizing are starting points for visual and contrast checks.

### D104 — Nordic Calm Focus workspace (2026-12-28)

- [USER] Match the supplied Focus reference while retaining existing functionality.
- [CODE] Focus uses a frameless split layout, a horizontal Pomodoro scale, compact Flow controls and a task timer menu. Narrow windows stack the panes. The timer settings button occupies the reference's skip position.
- [CODE] The bundled wallpaper choice shows a generated forest in Focus only. Folder and Audius artwork still use the shared wallpaper library. Other tabs retain their existing styling.

### D105 — Nordic Calm Dashboard and Calendar (2026-12-28)

- [USER] Match the frosted Timesheet and Calendar references while keeping existing Dashboard features.
- [CODE] Dashboard shares Focus navigation and uses a tinted material panel with an opaque accessibility fallback. Week navigation, project actions, row removal, Undo, entry editing and zoom remain available. Calendar reports session time separately from adjusted Timesheet totals.
- [CODE] The Dashboard landscape uses the forest or a prepared wallpaper image, including a still poster for video. This extends D104 to Dashboard.

### D106 — Forest wallpaper and short Dashboard panels (2026-12-28)

- [USER] Replace Cozy corner with Forest throughout Keep and make the frosted Dashboard visible even with one project.
- [CODE] Forest retains the existing bundled source's stored value for preferences and backups. Dashboard fits the selected wallpaper's pre-blurred image to the panel, preserving the opaque accessibility fallback.

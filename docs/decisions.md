# Keep — Decisions

Only the ten most recent decisions are retained, oldest first. See `AGENTS.md` for documentation ownership and retention rules.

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

### D107 — Fixed Dashboard wallpaper (2026-12-28)

- [USER] Changing the number of Timesheet projects should resize only the frosted panel.
- [CODE] Supersedes D106’s panel-sized backdrop. The Dashboard sizes the wallpaper from the viewport and uses native material over it, retaining the opaque accessibility fallback.

### D108 — Full-height Focus wallpaper (2026-12-28)

- [USER] Keep the wallpaper visible through blur behind the timer, superseding the canvas fade in the Focus style guidance.
- [CODE] The timer pane owns the artwork. A tinted, blurred still fades into the player area, with one live video layer and an opaque fallback for reduced transparency or increased contrast.

### D109 — Frosted Habits and Stats (2026-12-28)

- [USER] Apply the neutral glass widget designs to Habits and Stats.
- [CODE] Both pages share a blurred wallpaper poster and translucent surfaces with opaque accessibility fallbacks. Stats leads with summary metrics and charts, retaining detailed reports below. Weekly goal progress uses the current week across projects and falls back to active days when no goal is set.

### D110 — Stats sections and shared target rings (2026-12-28)

- [USER] Organize Stats into Overview, Goals and Habits with compact glass widgets and updated chart colors.
- [CODE] Sections share one query and reset the scroll position on switching. Goal rings show weekly progress with a minimum marker when it differs from the goal. Charts and rings reuse Calendar accents without changing saved projects.

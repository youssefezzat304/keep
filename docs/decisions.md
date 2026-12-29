# Keep — Decisions

Only the ten most recent decisions are retained, oldest first. See `AGENTS.md` for documentation ownership and retention rules.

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

### D111 — Layer Calendar blocks within a day (2026-12-28)

- [USER] Stack colliding blocks at full day width with subtle depth and gradients in each project’s Calendar color.
- [CODE] Reserve a 24-point title strip for each covered block. Closely spaced starts can shift visually, including backward near midnight. Recorded times, grouping and entry editing are unchanged.

### D112 — Settings in the glass workspace (2026-12-29)

- [USER] Apply the Settings mockup with a translucent sidebar, frosted controls and visual theme choices.
- [CODE] Settings shares the Stats and Habits backdrop. Appearance opens first, with icon navigation below 820 points. Glassiness still adjusts the music player. The data pane stays mounted to preserve export selections.

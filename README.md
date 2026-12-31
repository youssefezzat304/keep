<p align="center">
  <img src="docs/assets/readme/keep-icon.png" width="96" height="96" alt="Keep app icon">
</p>

<h1 align="center">Keep</h1>

<p align="center">
  A native Mac app that turns focus sessions into a weekly timesheet.<br>
  Plan your day, track time by project, and see how your habits are going.
</p>

<p align="center">
  <strong>macOS 15+</strong> · SwiftUI · Free and open source · No account required
</p>

<p align="center">
  <a href="#get-keep">Get Keep</a> ·
  <a href="#focus">Focus</a> ·
  <a href="#dashboard">Dashboard</a> ·
  <a href="#habits">Habits</a> ·
  <a href="#stats">Stats</a> ·
  <a href="#your-data">Your data</a> ·
  <a href="https://github.com/youssefezzat304/keep/issues">Feedback</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/focus-dark.webp">
  <img src="docs/assets/readme/focus-light.webp" alt="A Pomodoro running for Refine the map legend in Atlas Studio, alongside today's tasks, time estimates, and scheduled habits">
</picture>

<p align="center"><sub>All screenshots use sample projects, tasks, and habits from the same workspace.</sub></p>

## Focus

Pick a project and start a timer, or start directly from a task in **Today**. Give a task a time estimate and Keep shows how much time you’ve spent on it alongside the plan.

- **Pomodoro** counts down a focus interval and gives you short and long breaks.
- **Flow** counts up for as long as you want to work.
- **Start both** when you want break reminders and an open-ended record of your time. While Flow runs, it handles recording so the same minute only counts once. Pomodoro breaks add no time of their own.

Use the **menu bar** to switch projects, control either timer, or check off tasks while you work in another app. Swap the main timer in Focus or the menu bar and both views update together.

Choose a light or dark appearance, follow your Mac’s system setting, or personalize Focus with your own images and MP4 wallpapers.

<details>
<summary>See the menu bar controls</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/menu-dark.webp">
    <img src="docs/assets/readme/menu-light.webp" width="340" alt="Keep menu bar panel with the current task, Pomodoro and Flow controls, timer swap button, and today's checklist">
  </picture>
</p>

</details>

## Dashboard

**Timesheet** groups recorded time by project and day. Select a cell to see the individual sessions behind its total, correct a time, or add an entry you missed.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/timesheet-dark.webp">
  <img src="docs/assets/readme/timesheet-light.webp" alt="Weekly timesheet with 18 hours and 16 minutes across Atlas Studio, Field notes, German, and Reading">
</picture>

### Where did Tuesday morning go?

The first Atlas Studio session started at 08:30 and the last ended at 12:45. Only **2 h 50 min** went to Atlas Studio. The timeline shows the three sessions, a 25-minute German session, and the gaps between them. Select a number to edit that entry or the green dot to open German for the same day.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/timeline-dark.webp">
    <img src="docs/assets/readme/timeline-light.webp" width="460" alt="Tuesday's Atlas Studio timeline with Route filters, Map labels, and Legend layout separated by breaks and German practice">
  </picture>
</p>

**Calendar** places the same sessions on a weekly grid. Select a block to review or edit the recorded time. In **Projects**, choose colors, set weekly time goals, and optionally enter hourly rates for cost estimates in Stats.

<details>
<summary>See the week in Calendar</summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/calendar-dark.webp">
  <img src="docs/assets/readme/calendar-light.webp" alt="Weekly calendar with color-coded sessions and a German practice block between Tuesday's Atlas Studio blocks">
</picture>

</details>

## Habits

Choose which days a habit appears in Today. Use a simple check-in, track minutes, or count repetitions. Set a weekly goal and a minimum separately. Here, three morning walks meet the minimum, with two more to reach the goal.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/habits-dark.webp">
  <img src="docs/assets/readme/habits-light.webp" alt="Habit activity over the year, the current week's check-ins, and a monthly calendar and streak for Morning walk">
</picture>

## Stats

Compare focus time with the previous period, see which projects took the most time, and check progress toward weekly goals. Explore a week, month, year, or custom range. Choose a project to narrow the results to specific tasks.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/stats-dark.webp">
  <img src="docs/assets/readme/stats-light.webp" alt="Stats showing 73% of the weekly focus goal, daily project totals, a breakdown by project, and a year of focus activity">
</picture>

## Your data

Keep saves projects, sessions, tasks, habits, and preferences locally on your Mac. Timers and tracking work offline. Release builds use [Sparkle](https://sparkle-project.org/) to check for updates.

Open **Settings → Data & Backups** to export your records.

| Purpose | Format |
| --- | --- |
| Open Calendar sessions, Timesheet totals, or task estimates in a spreadsheet | CSV |
| Review several Stats reports together | ZIP of CSV files |
| Move your records to another Mac | **Export all** creates a `.keepdata` archive. App settings stay on this Mac. |

You can import a `.keepdata` archive or a `.keepbackup` file, select all records or a date range, and review conflicts before applying changes.

<details>
<summary>See the export options</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/exports-dark.webp">
    <img src="docs/assets/readme/exports-light.webp" width="660" alt="Calendar CSV export filtered to December 28–31 for all projects">
  </picture>
</p>

</details>

## Get Keep

Keep runs on **macOS 15 Sequoia or later**. Check [GitHub Releases](https://github.com/youssefezzat304/keep/releases) for packaged builds.

### Build from source

The current Xcode project is version **0.1.0**. Building requires full Xcode and Python 3. The Debug build has been verified with Xcode 27.

```sh
git clone https://github.com/youssefezzat304/keep.git
cd keep
Tools/build.sh --run
```

The script builds and launches a Debug copy with ad hoc signing. No Apple signing certificate is required. **This copy uses your usual Keep data.** To build without launching, run `Tools/build.sh` alone.

### Development

Open `keep.xcodeproj` and select the **keep** scheme to work in Xcode. For an example of running an isolated check from the repository root, use `Tools/build.sh --check MenuBarChecks`. More checks live in [Tests](Tests).

See the [project guidance](AGENTS.md) for contributions and the [website guide](website/README.md) for the separate product site. When [reporting a bug](https://github.com/youssefezzat304/keep/issues), include your macOS and Keep versions and steps to reproduce it. Remove personal details from screenshots and logs.

## License

[MIT](LICENSE.md) · [Sparkle license and notices](Resources/ThirdPartyNotices/Sparkle.txt)

# Flashy Eyes 👁️⚡

A native macOS menu bar productivity tracker crafted with glassmorphic aesthetics, fluid spring animations, and local-first privacy.

## Features

- **Liquid Glass Aesthetic**: Built using native `NSVisualEffectView` HUD materials and layered SwiftUI vibrancy. Adapts dynamically to wallpaper colors and system light/dark mode.
- **Four Dedicated Analytics Surfaces**:
  - **Today**: Live tracking status pill with breathing pulse dot, focus session Pomodoro timer, Swift Charts distribution bar chart with tap-to-filter, Focus Score circular gauge, and consecutive day streak flame.
  - **Week**: 7-day stacked daily totals bar chart, top 5 most used applications with proportional progress indicators, and week-over-week productivity change delta.
  - **Insights**: 7×24 day-by-hour interactive activity heatmap with hover tooltips, 30-day Focus Score trend line with 3-day moving average curve, and highlighted "Best Day" & "Top Distraction" cards.
  - **Settings**: Categorization rule manager (add, change, delete app mappings), per-category daily goal steppers, configurable idle detection threshold (30s–600s), launch-at-login toggle, window title tracking toggle, and one-click CSV export.
- **Local & Private**: Zero network dependencies, zero telemetry, zero accounts. All logs are stored human-readably in `~/.flashyeyes/logs/YYYY-MM-DD.csv`.
- **Lightweight Menu Bar Agent**: Runs cleanly in the macOS menu bar (`LSUIElement = true`) with zero dock footprint.

## Quick Start

### Prerequisites
- macOS 13+ (Ventura or newer)
- Swift 5.9+ / Xcode Command Line Tools

### Build and Run
```bash
# Build the standalone Flashy Eyes.app bundle
make app

# Or run directly
make run
```
The compiled bundle will be located at `dist/Flashy Eyes.app`.

## Project Structure
```
.
├── Package.swift
├── Makefile
├── scripts/
│   └── build_app.sh
├── Sources/
│   └── FlashyEyes/
│       ├── main.swift
│       ├── AppDelegate.swift
│       ├── Models/
│       │   ├── AppCategory.swift
│       │   ├── ActivityEvent.swift
│       │   ├── AppConfig.swift
│       │   └── AnalyticsModels.swift
│       ├── Storage/
│       │   ├── ConfigManager.swift
│       │   └── CSVLogger.swift
│       ├── Tracking/
│       │   ├── ActivityTracker.swift
│       │   ├── FocusScoreCalculator.swift
│       │   └── PomodoroTimer.swift
│       └── UI/
│           ├── Components/
│           │   ├── GlassCard.swift
│           │   ├── PulsingStatusDot.swift
│           │   ├── FocusScoreRing.swift
│           │   ├── InteractiveIconButton.swift
│           │   └── HeatmapGrid.swift
│           ├── Tabs/
│           │   ├── TodayView.swift
│           │   ├── WeekView.swift
│           │   ├── InsightsView.swift
│           │   └── SettingsView.swift
│           └── ContentView.swift
```

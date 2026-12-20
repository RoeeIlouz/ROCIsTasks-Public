---
ontology: true
type: workflow-spec
domain: home-widgets
status: active
tags: [widget, plan]
related: [2026-12-20-full-calendar-week-mode-design]
summary: Implementation plan for FullCalendar week mode.
---

# FullCalendar Week Mode Implementation Plan

**Goal:** week timetable inside the FullCalendar widget, opened from a week number.
**Spec:** docs/superpowers/specs/2026-12-20-full-calendar-week-mode-design.md
**Execution:** inline, in one session.

## Tasks
- [x] `WeekViewRenderer.weekOffset(dateKey, startOfWeek): Int?` with a JVM test (round trip for every day and start of week, across DST).
- [x] Extract `WeekViewPanel.build(...)` from `WeekViewWidgetProvider`; that widget must look and act as before.
- [x] Back button in `widget_week_view_layout`, hidden unless `WeekViewPanel` gets a back intent.
- [x] Week mode in `FullCalendarWidgetProvider`: per-widget pref, open / back / page actions, redraw on resize, cleanup on delete.
- [x] Clickable week numbers in `FullCalendarGridRenderer`.
- [x] Release build on `rocis_shots`: open, page, back, filters, resize.

## Review Focus
- Two FullCalendar widgets: each tap changes only its own widget (unique PendingIntents).
- A widget last drawn yesterday: the tap carries a date, not an offset.
- Weeks across a DST change or year end open the right dates.
- Narrow widgets keep a readable title.
- Free-tier locked widget shows the lock, not the week.

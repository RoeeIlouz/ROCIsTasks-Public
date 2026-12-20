---
ontology: true
type: workflow-spec
domain: home-widgets
status: active
tags: [widget, calendar, kotlin]
summary: Tapping a week number in the FullCalendar widget shows that week's timetable in the same widget, with a button back to the month.
---

# FullCalendar widget: week mode

**Intent:** go from the month to one week's timetable without opening the app, and back again.

## Behavior
- Tapping a week number switches that widget instance to the week timetable. The calendar button in the week header returns to the month that was showing.
- Each placed widget keeps its own mode and week. It stays in week mode until the user goes back.
- In week mode the arrows move by week and Today jumps to this week. Tapping a day opens the app on it.
- The month's Tasks / Google / Schedule filters apply; the chips are hidden in week mode.
- Week numbers outside the agenda data window (offsets -8 to +16 weeks) are not tappable. Tappable ones use the accent color.
- "Show Week Numbers" stays off by default.

## Approaches
1. **Chosen: render the Week View layout inside FullCalendar**, sharing one builder. No duplicate drawing code; works without Dart.
2. A separate week layout for FullCalendar: duplicates the timetable.
3. Switch the standalone Week View widget: it may not be on the home screen.

## Constraints
Native change, so it needs a full release, verified on the emulator first.

# Project Errors & Changes Summary

This file summarizes errors encountered and changes made to the codebase, ensuring new sessions can quickly align on the project's state.

Entries are in order, newest first. Each one says what the user saw, what changed, and what was or wasn't tested; file and function names are on the "Technical" line. Lines starting with "Story:" are open questions for the devlog, to be answered by the developer. Entries before 2026-07-17 were written afterwards from git history and the CHANGELOG; see "Before July 17, 2026: How These Entries Were Written" near the end.

## New Category Icons And Colors, Steadier Widgets - 2026-12-22 (1.0.1+129, Internal Testing)

#### Problems & User Requirements
* Categories had 21 icons and 14 colors. Request: add more, and give ROCIs Schedule the same ones.
* Widgets misbehaved after a tap: they flashed a sample layout, stuck on "Loading...", listed another day's tasks (Month & Agenda) or opened on the wrong month or week. Completing a task from a widget flashed the screen white.
* Widgets followed the phone's light or dark mode only after the app was opened, and a new theme chosen in Widget Customization didn't show until the next redraw.
* "Today" typed in quick add meant 10:00, while the full screen used 18:00.
* The app showed black frames while starting.

#### Solutions Applied
* **Icons and colors:** 23 new category icons (now 44) and 10 new colors (now 24). The shared color picker offers 40 presets. ROCIs Schedule courses have matching ones.
* **No more widget resets:** background widget work made Android think the app had changed, so it reset every widget after a tap. One permanent placeholder job now prevents that. Each day's tasks also arrive in the same update as their date.
* **The right month and week:** a newly added widget opens on today, and each one stores the date it shows instead of a distance from today, so it no longer drifts.
* **Completing from a widget** happens in the background, without opening the app.
* **Light and dark:** widget colors use Android's own day and night colors, so they switch at once, even when the app is not running.
* **One set of default times:** today 18:00 (23:59 in the evening), later days 9:00, this weekend 10:00, on every screen and in typed dates.
* **Clean start:** the first screen matches the splash, and translations that are already loaded are reused, so no empty frame is drawn.
* **Technical:** `WidgetWorkGuard` and `WidgetThemeWatcher` (`RocisApplication.kt`), `WidgetActionActivity`, `WidgetStyle` day/night colors, `DueDateDefaults`, `appLocalizationsDelegate`. Full release: native code and new icon glyphs.

#### Errors Encountered
* Dark mode first made widget text unreadable: tints in the layout files painted the dark colors over shapes that stayed light. Adding `tintMode="src_in"` to those tints fixed it.
* The first version of the color change replaced 16 of the 20 shared picker presets while reporting that all were kept; a comparison with the original file caught it and they were restored. One new icon looked identical to the existing fork and knife, so it was removed.
* Known limit: right after a force-stop, Android ignores widget taps for a few seconds until it redraws them.
* Checked on the rocis_shots emulator: the category editor and the Full Calendar widget in dark mode with a release build, and all 8 widgets in light and dark with an earlier build of the same widget code. All 524 Flutter tests and the Android unit tests pass.

## Full Calendar Widget: More Event Pills On Taller Widgets - 2026-12-21 (1.0.1+128, Internal Testing)

#### Problems & User Requirements
* The Full Calendar widget showed at most two event pills per day, however tall the widget was; a third event turned the whole day into dots.
* Request: let the number of pills grow with the widget's size.

#### Solutions Applied
* **Up to four pills:** each day cell in `widget_full_calendar_row.xml` now has four pill slots instead of two.
* **Sized to fit:** `FullCalendarGridRenderer.pillCapacity()` works out how many pills fit in a cell from the widget's height, the number of weeks the month shows (4 to 6) and the phone's font size, between two and four. At the default size the widget looks exactly as before; at about 500 dp tall it shows three pills, from about 600 dp four (one fewer in six-week months). Days with more events than fit still show dots and "+N".
* **Live resize:** the month view now redraws when the widget is resized (before, only week mode did).

#### Errors Encountered
* None in the build. Verified on the rocis_shots emulator: the larger layout inflates on the launcher, two-pill days and dot days render as before. A day with three events could not be set up on the emulator (it kept losing the app to low memory), so the third and fourth pills were checked by `PillCapacityTest` (5 JVM unit tests) rather than on screen.

## Quick-Add: Drag The Handle To Open The Full Task Screen - 2026-12-21 (Patch 1 on 1.0.1+127)

#### Problems & User Requirements
* From the quick-add sheet, users wanted to drag the handle at the top up to reach the full New Task screen.

#### Solutions Applied
* **Drag to expand:** the handle in `QuickAddTaskBottomSheet` follows the finger; past 72 dp, or with a quick flick up, it opens `AddTaskScreen`. Dragging down closes the sheet and tapping the handle also opens the full screen.
* **Nothing lost:** the full screen opens with the title typed so far, plus the chosen date, priority and category. The existing "open in full" button now carries the title over too (it used to drop it).

#### Errors Encountered
* None. Covered by three widget tests (expand with title, snap back, dismiss); not tried on a device before the patch.

## In-App PDF Viewer - 2026-12-21 (1.0.1+127, Internal Testing)

#### Problems & User Requirements
* PDFs attached to tasks or ROCIs Schedule assignments could only be opened in another app.
* Request: view them inside ROCIs Tasks.

#### Solutions Applied
* **PDF viewer:** a full-screen viewer (`PdfViewerScreen`, built on `pdfrx` 2.4.8 / PDFium) opens PDFs from the device, from a link, or downloaded from the cloud. It shows a "Page X of Y" counter, an open-in-another-app button, and a clear message if a file can't be read. Strings in all 8 languages. Needs a full release (native code).
* **Opening files in another app now works on Android:** local attachments are handed over through the share sheet. Before, the app passed `file://` paths, which Android 7 and later refuses, so PDFs, documents and images saved on the phone never opened externally.

#### Errors Encountered
* PDF detection first treated a file named just `pdf` (no extension) as a PDF; it now requires `.pdf`.
* Verified on the rocis_shots emulator with a release build: pages render, the counter updates, a broken file shows the error view, and the share sheet opens. Cloud assignment PDFs and the web app were not tested on a device.
## Calendar Widget Week Mode And Widget Fixes - 2026-12-20 (1.0.1+126, Internal Testing)

#### Problems & User Requirements
* On the Full Calendar widget, the week numbers did nothing when tapped. The request: tap a week number to see that week inside the widget, with a way back to the month.
* Follow-ups the user approved: each widget should page through months on its own, removing a widget on the free plan should unlock the next one, a short hint in Settings, and the same handling of tasks without a due date everywhere.

#### Solutions Applied
* Tapping a week number now shows that week as a timetable inside the widget, with a back button to the month. Week numbers can only be tapped for weeks the widget has data for (8 weeks back to 16 weeks ahead).
* Each Full Calendar and Week View widget now remembers its own month or week, so paging one no longer moves the others.
* On the free plan, removing a widget frees its slot and redraws the remaining widgets, so none of them stays stuck on the "Free 1-Widget Limit" message.
* Both week timetables now skip tasks that have no due date, like the in-app calendar; the Month & Agenda widget still lists them.
* Settings shows a hint under "Show Week Numbers" (8 languages). Week titles that cross New Year now fit the header.
* **Technical:** `WeekViewPanel` (extracted from `WeekViewWidgetProvider`), prefs `full_calendar_week_mode_<id>`, `full_calendar_offset_<id>`, `week_view_offset_<id>`; `WidgetLimitHelper.onWidgetsRemoved` from every provider's `onDeleted`; `undated` flag in `today_agenda_data`; ARB key `showWeekNumbersHint`.

#### Testing
* Tested: Kotlin `WeekOffsetTest`, the widget Dart tests, and the full `flutter analyze` and `flutter test` run.
* Tested on the rocis_shots emulator with a release build: week mode, back button, the week limits, filters, per-widget paging, the Settings hint, and the Week View widget unlocking right after the Calendar widget was removed.

#### Errors Encountered
* The release script's build step failed: Shorebird picked Flutter 3.50.2, which needs Gradle 9.3.1 while the project had 9.1.0. Rebuilt with Flutter 3.44.9 (the version used for 1.0.1+125) and then ran the Play upload by hand.

## Counter Ring: Assignment Colors By Course - 2026-12-17 (Patch 1 on 1.0.1+125)

#### Problems & User Requirements
* The inner ring of the task counter showed every ROCIs Schedule assignment in the same blue. The request: color each assignment by its category.

#### Solutions Applied
* "Category" here means the ROCIs Schedule course, because the widget already labels assignments by course. Each course gets one arc of the inner ring, in that course's color, largest course first.
* The outer ring (tasks by priority), the number in the middle and the notification text did not change.
* Known limit: if one assignment in a course has its own color, the whole arc uses the color of that course's first assignment.
* **Technical:** `TaskWidgetService.assignmentChartSlices`; `CircularTaskChart` takes `assignmentSlices`; the chart cache key includes the slices; colors from `ScheduleAssignment.color`.

#### Testing
* Tested: `flutter analyze` (no issues) and `flutter test` (512 passing, including 3 new tests in `test/features/tasks/services/task_widget_chart_test.dart`).
* Not tested on the emulator: it needs a ROCIs Schedule account with assignments.

## Counter Notification: Assignments And Ring - 2026-12-17 (1.0.1+125, Internal Testing)

#### Problems & User Requirements
* The task counter notification showed the wrong number of remaining tasks, and the colored ring had disappeared from its icon (since commit `e74aebb`).
* Request: also count ROCIs Schedule assignments, give them their own color in the ring, and list them separately from tasks in the notification.

Story: How did you notice the counter was off and the ring was gone? What did you think it was at first? How long did it take to find the three causes?

#### Solutions Applied
* Why it broke: the status-bar icon used the plain number picture, so the ring (passed only as the large icon) never appeared there. After a sync or a data change the app refreshed the widgets but not the notification, so the number went stale until the next local action. And the count included private tasks that the list hides while private mode is locked.
* The ring now has two parts: the outer ring is tasks by priority (red, orange, green), the inner ring is assignments by priority in shades of blue. The number in the middle counts both.
* The notification text has a tasks section and an "Assignments (N)" section, for example "High • Course: Title".
* Syncs, data changes and private-mode changes now refresh the notification, and the count hides private tasks the same way the list does.
* Limits: the assignment blue is fixed (it doesn't follow the Assignment Color setting), and private mode doesn't hide assignments (they have no private flag).
* **Technical:** `circular_task_chart.dart`, `task_widget_service.dart`, new `task_counter_notification.dart` (`TaskCounterNotificationText.build`, also used by `background_handler.dart`), `NotificationHelper.kt` and `MainActivity.kt` (ring as status icon, `summary` as content text), `updateHomeWidgetWithNotification()`. No new translation keys.

#### Testing
* Tested: `flutter analyze` (no issues) and `flutter test` (509 passing, including 6 new tests in `task_counter_notification_test.dart`).
* Tested on the rocis_shots emulator with a release build: a high-priority task shows a red ring, and the notification reads "1 Tasks" and "High • Test Task".
* Not tested on a device: the assignment part of the ring and the assignments section (needs a ROCIs Schedule account).

## Assignments Placement, Filters, Drawer Memory - 2026-12-11 (Patch 2 on 1.0.1+124)

#### Problems & User Requirements
* ROCIs Schedule assignments always appeared in a drawer above the tasks. The request: a way to hide them from the task filters, a choice of where the drawer sits, plus some smaller fixes.

#### Solutions Applied
* Sort & Filter has a "Show ROCIs Schedule assignments" switch and a choice of Above, Below or Mixed in. "Mixed in" places assignments among your tasks by the current sort (date, date and time, or priority; after the tasks when sorting by title or creation date). The board view keeps the drawer on top.
* Assignments now follow the date filter and the search.
* Drawers remember whether they were open, and the assignments header shows a red overdue count.
* The "due today" chip in the Today strip opens the assignments screen, and the filter button shows a dot when filters are on.
* The template snackbar is translated; new strings in all 8 languages. Shipped as a Shorebird patch (Dart only).
* **Technical:** `ScheduleAssignmentsPlacement`, prefs `show_schedule_assignments` and `schedule_assignments_placement`, `mixScheduleAssignments`, `visibleScheduleAssignments`, `DrawerStateStore`, `hasActiveTaskFilters`.

#### Testing
* Not recorded.

## Student Question In Setup, Countdown Link - 2026-12-02 (Patch 1 on 1.0.1+124)

#### Problems & User Requirements
* The goal was to point students to ROCIs Schedule without turning ROCIs Tasks into a student-only app. Also, shared countdown images didn't say which app made them.

#### Solutions Applied
* Setup now asks "Are you a student?". Yes picks the Student template (if no template was chosen) and shows a "Get ROCIs Schedule" tile, which opens the app if it is installed, otherwise the Play testing sign-up page (the web app on web).
* Countdown images print `rocisapps.com/tasks` under the app name, and the link is added to the share text.
* Not part of the patch (web only): an offline service worker and a web app manifest with screenshots, for PWA stores.
* New strings in all 8 languages. Shipped as a Shorebird patch (Dart only).
* **Technical:** `onboarding_setup_page.dart`, `CountdownLabels.link`, `web/rocis_sw.js` with a custom `flutter_bootstrap.js`.

#### Testing
* Not recorded.

## List Sharing, Countdown Images, Invites, Schedule Integration - 2026-12-01 (1.0.1+124, Internal Testing)

#### Problems & User Requirements
* The aim was growth for every user, not only students: sharing that brings in new people in a way that can be measured, and a referral reward that can't be abused.
* Links to ROCIs Schedule lectures did nothing, and a course sent over from ROCIs Schedule ignored its name and could create a duplicate of an assignment that was already listed.

#### Solutions Applied
* Share a whole list by link. The friend sees a preview and adds a copy to their list with the same name. Shared links expire after 7 days and carry a tagged Play Store link, so installs from shares can be counted.
* Share a countdown image (a tall 9:16 picture) from a task's details.
* Invite friends: when a new account (under 7 days old) signs up with your code and both email addresses are verified, you both get Pro. One claim per mailbox (Gmail aliases count as one), up to 12 friends. The reward is kept separate from paid Pro and expires on its own; only the server can write it.
* ROCIs Schedule: a strip with today's class and assignments, working lecture links, and the course name used as the category.
* New strings in all 8 languages. Shipped as a full internal release because the new icons need a full build.
* **Technical:** `TaskShareService.uploadCloudList` (`shared_lists/{id}`, 7-day TTL), `ImportListPreviewSheet`, `utm_source=list_share`, `countdown_share_card.dart`, Cloud Function `invite` (`invite_claims`, `referral_pro_until`), `TodayScheduleStrip`, `rocisschedule://event?id=&date=`.

#### Testing
* Contract tests were added in both the ROCIs Tasks and ROCIs Schedule repos. Other testing not recorded.

## Assignment Task Cards, Recurring Drawer Filter - 2026-11-19 (Patch 1 on 1.0.0+123)

#### Problems & User Requirements
* Assignments sat in their own drawer but looked different from tasks. The request: keep the drawer, but make assignments look like normal tasks. Also: let the task filters hide the Upcoming Recurring drawer, and remove the assignments icon from the calendar header.

#### Solutions Applied
* Assignments in the drawer (and above the board view) now look like task cards, soonest due first. Swiping right only marks one done; there is no delete or pin.
* The task filters can hide the Upcoming Recurring drawer. The choice is saved, counts as an active filter, and "Reset All" turns it back on.
* The assignments button is gone from the calendar header; the assignments screen still opens from an assignment.
* Shipped as a Shorebird patch (Dart only).
* **Technical:** `ScheduleAssignmentTaskTile` in `schedule_assignments_section.dart`; `showUpcomingRecurring` (pref `show_upcoming_recurring`) in `task_provider.dart` and `task_sort_filter_sheet.dart`; `calendar_screen.dart`.

#### Testing
* Not recorded.

## Assignments In The Task List And Calendar - 2026-11-06 (Patch 1 on 1.0.0+122)

#### Problems & User Requirements
* ROCIs Schedule assignments were only on a separate screen. The request: show them with the tasks and in the calendar, keep them until they are done, and let them be marked done from ROCIs Tasks.

#### Solutions Applied
* A collapsible section above the tasks lists unfinished assignments, overdue first. They can't be swiped away or deleted; ticking the checkbox is the only way to clear one.
* Pending assignments show on their due day in the calendar (in the list and as markers).
* Ticking an assignment marks it done in ROCIs Schedule too. The app shows the change right away and undoes it if the update fails.
* Not covered yet: home screen widgets, the board view and Google Tasks sync. Shipped as a Shorebird patch (Dart only).
* **Technical:** `schedule_assignments_section.dart`, `calendar_screen.dart`, `calendar_item_order.dart` (fourth item type), `setAssignmentCompleted` in `schedule_firestore_service.dart` (PATCHes only `isCompleted` as 1/0 with the ROCIs Schedule sign-in token).

#### Testing
* Not recorded.

## ROCIs Schedule Assignments With Lectures & Files - 2026-11-05 (Patch 4 on 1.0.0+121)

#### Problems & User Requirements
* Assignments created in ROCIs Schedule didn't appear in ROCIs Tasks at all, had no files, and weren't linked to the lecture they were given in.

#### Solutions Applied
* A new assignments screen with Overdue, Upcoming and Completed sections, the lecture each assignment belongs to, and file chips: images open in a preview, other files go to the share sheet. It opens from the calendar header.
* Files (compressed by ROCIs Schedule to 700 KB or less) download only when opened.
* The list refreshes quietly on every launch and when the signed-in user changes. It is read-only; editing happens in ROCIs Schedule.
* Shipped as a Shorebird patch (Dart only, no new packages or icons).
* **Technical:** `schedule_firestore_service.dart` and `schedule_assignment.dart` read `users/{uid}/assignments` and the `attachments` subcollection over REST (the REST decoder now handles arrays of maps and bytes); `schedule_assignments_screen.dart`; `schedule_assignments_provider.dart`.

#### Testing
* Not recorded.

## Google Calendar Event Full Details & Meeting Link Actions - 2026-10-12 (Patch 1 on 1.0.0+120)

#### Problems & User Requirements
* Google Calendar events in the day agenda showed only a title and a time, while ROCIs Schedule classes showed the instructor, place, type and actions.
* There was no way to see an event's description, location or guests, or to join its video meeting from the calendar.
* It had to be Dart-only so it could ship as a Shorebird patch.

#### Solutions Applied
* Tapping a Google Calendar event opens a details sheet with:
  - the description, cleaned of HTML;
  - a "Join Meeting" button when it finds a Google Meet, Zoom, Microsoft Teams or Webex link;
  - the location, with "Open in Maps" and copy;
  - the guest list, with the organizer marked and each guest's reply;
  - "Open in Google Calendar" and "Copy to ROCIs Tasks", which opens a new task filled in with the title, notes and date.
* The agenda shows the location under the event.
* Location and link are saved with the cached events, so they work offline and in widgets.
* 11 new strings in all 8 languages.
* **Technical:** `calendar_service.dart` parses `location`, `htmlLink`/`hangoutLink` and `attendees` and caches them (`_cacheEvents`/`_getCachedEvents`); `google_calendar_event_detail_sheet.dart` (`cleanHtmlDescription()`, `_detectMeetingLink()`); `calendar_screen.dart`.

#### Testing
* Tested: new tests in `test/features/calendar/presentation/google_calendar_event_detail_sheet_test.dart`; `flutter analyze` (0 issues); all 26 calendar tests passing.
* Not tested on a device: not recorded.

## Uniform Default Due Time - 2026-10-07 (Patch 2 on 1.0.0+118)

#### Problems & User Requirements
* Tasks created without a time got different default times depending on how they were added. "Today" typed in quick add meant midnight, so the task counted as overdue on its own day; "this weekend" meant 10:00, "next week" 9:00, and the Today/Tomorrow buttons, the date picker and the board's quick add used 12:00.

Story: Who noticed tasks showing up as overdue on the day they were due, and how?

#### Solutions Applied
* Every date without a time now defaults to 10:00. "Tonight" still means 20:00, and a time you type always wins.
* **Technical:** `NlpService.defaultDueHour = 10`, used by all those call sites.

#### Testing
* Tests pin the default time. Other testing not recorded.

## Counter Notification Priority Ring - 2026-10-07 (Patch 1 on 1.0.0+118)

#### Problems & User Requirements
* The colored priority ring on the task counter notification kept disappearing after task changes.

Story: How did you notice the ring kept vanishing? What did you suspect first?

#### Solutions Applied
* Why it broke: the ring is a picture attached to the notification, and the notification is rebuilt from scratch on each update. One code path re-posted it without the picture on every task change. And when a cloud sync arrived right after a change, its widget refresh cancelled the queued refresh that would have added the ring back.
* Now a cancelled refresh keeps the "show the notification" request, and the path that posted it without the ring is gone.
* **Technical:** `_debouncedWidgetNotification` ORs `showNotification` across debounce cancels; `_updateTaskCounterNotification()` and its 7 call sites removed.

#### Testing
* Not recorded.

## 1.0.0 Production Release Build - 2026-10-01 (1.0.0+118)

#### Problems & User Requirements
* The first production release was planned for 2026-10-10. Changing the app's name spelling to "ROCIs" touches the launcher label, which is native and can't ship in a Shorebird patch.

#### Solutions Applied
* Version 0.3.3+117 became 1.0.0+118 (the first number leaves 0 at the production release). Built with Shorebird and published to the internal testing track first; the same build was to be promoted to production with managed publishing on October 10. It includes both 0.3.3 patches and the ROCIs rename.
* **Technical:** launcher label in `AndroidManifest.xml`; `shorebird release android`.

#### Testing
* Not recorded.

## Quick-Add Controls Overflow - 2026-09-30 (Patch 2 on 0.3.3+117)

#### Problems & User Requirements
* On narrow screens (390 px wide) and in longer languages, the bottom row of the quick-add sheet was too wide, so the send button was cut off. Found while recording the promo video.

#### Solutions Applied
* The date chips and icon buttons now scroll sideways, and the send button stays fixed at the end of the row.
* **Technical:** `QuickAddTaskBottomSheet` row wrapped in `Expanded(SingleChildScrollView(horizontal))`; promo video tooling in `tools/promo-video`.

#### Testing
* Not recorded.

## Instant FAB Speed Dial - 2026-09-30 (Patch 1 on 0.3.3+117)

#### Problems & User Requirements
* The My Tasks "+" button (and the one on Categories) opened about 300 ms late after a tap.

Story: How did you notice the button felt slow? What did you try first (the earlier speed-dial fix didn't help)? How did it feel to find out it was the hidden easter egg?

#### Solutions Applied
* Why: both buttons are wrapped in the easter-egg spinner, which listens for double taps. Flutter waits for the double-tap window after every tap before deciding it was a single tap, so the button's own tap only fired afterwards. The earlier speed-dial drawing fix (Patch 3 on 0.3.2+116) couldn't help with that.
* The spinner now detects double taps itself from raw touch events, which don't hold up the single tap. Long-press to spin still works.
* **Technical:** `EasterEggSpinner` uses `Listener.onPointerUp` (time and distance check) instead of `GestureDetector(onDoubleTap:)`, which held the gesture arena for `kDoubleTapTimeout`.

#### Testing
* Not recorded.

## Recurring Reminders, Required Subtasks, Brand Theme, Web Fixes - 2026-09-29 (Patch 3 on 0.3.2+116)

#### Problems & User Requirements
* Recurring tasks stopped sending reminders after one cycle.
* "Subtasks required" only muted reminders; the main task could still be completed with subtasks open.
* The "+" speed-dial menu animated slowly.
* On the web, some tasks were missing from the list.
* On the web, ROCIs Schedule events were empty after reloading the page.
* Both apps used Material You colors by default, which hid the brand colors on Android 12 and later.

Story: How did you find out recurring reminders stopped after the first time? What did you think it was at first?

Story: Which tasks were missing on the web, and how did you notice?

#### Solutions Applied
* Recurring reminders: the next reminder was only scheduled at the moment a task was completed, and later a full sync or app start wiped it without scheduling it again; completing from a widget never set the next date. Now the next occurrence's reminder is scheduled from every path, and the widget sets the next date.
* Required subtasks: a task can't be completed while required subtasks are open (a message explains why), including from the board's Done column and from widgets.
* Speed dial: each option had its own blur, redrawn on every animation frame. The options now use the glass tint without the blur, with a 160 ms animation.
* Missing web tasks: the web list asked the server only for tasks with the "not completed" and "not deleted" fields set, so older tasks saved without those fields never matched, and they were never re-uploaded. Those tasks are now detected and re-uploaded once, and the web dashboard and calendar use the full task list.
* Empty Schedule events after reload: the ROCIs Schedule sign-in restores itself a moment after the page loads, and requests sent before that went out without a token. The app now waits for it (up to 3 seconds).
* New default brand theme (red with charcoal greys); Material You is now off by default. Wide screens (900 px or more) get a larger calendar with a side agenda. Settings regrouped; the in-app guide rewritten in 8 languages.
* **Technical:** `_scheduleTaskNotifications` (preview task for a completed recurring task), shared `rescheduleAllTaskNotifications`, `BackgroundHandler._completeTaskInBackground` sets `nextRecurrenceDate`; `toggleTaskCompletion` returns `Future<bool>` (snackbar via `appMessengerKey`); `GlassContainer(blur: 0)`; `CloudTaskState.missingQueryFields` and upload watermark `tasks_upload_watermark_v2_<uid>`; `getActiveTasksStream`; `ensureSecondaryAuth` awaits the first `authStateChanges()` on web; `AppTheme.brandScheme`, `use_material_theme` default false.

#### Testing
* Not recorded.

## Store & README Graphics Refresh - 2026-09-29 (assets only, no app change)

#### Problems & User Requirements
* Play Store screenshots 4 and 5 showed the old top bar and "New Task" button, and QR and link sharing (new in 0.3.2) wasn't shown anywhere.
* The README used an older, separate set of screenshots.

#### Solutions Applied
* One set of store images for 8 languages, used by both the store and the README.
* Slides 4 (My Tasks) and 5 (Board and Calendar) refreshed; slide 8 now shows sharing by QR code or link. Widget slides unchanged.
* A script captures the screenshots from the web build with sample data, a fixed clock and an Android status bar; the editor can also build the ROCIs Schedule set.
* **Technical:** `assets/images/play_store/<locale>/{feature.jpg, phone/01-08.jpg}` (JPEG quality 92, no alpha); old `screenshot_0N.png` files removed; `scripts/marketing_bot/` repointed; `tools/store-screenshots/scripts/capture_web.py` (`SCREENSHOT_SEED`), `convert_images.py`, `STORE_PROJECT=schedule`.

#### Testing
* Not applicable (images only).

## Decluttered Mobile Top Bar; Speed-Dial FAB - 2026-09-28 (Patch 2 on 0.3.2+116)

#### Problems & User Requirements
* The My Tasks top bar on phones held up to 7 buttons: board, sync status, search, scan QR, categories, filter and help.

#### Solutions Applied
* The bar now has board and search on one side and filter and help on the other.
* The "+" button opens a small menu: New task, Scan QR (not on web) and Categories. A long press opens the full editor. The Calendar tab keeps quick add.
* The sync badge became a thin progress line under the bar while syncing, and a red dot on the title when sync fails (tap it to retry). The web layout keeps the badge.
* **Technical:** app bar `leading` Row with `leadingWidth: 96`; `showFabSpeedDial` in `widgets/fab_speed_dial.dart` (`showGeneralDialog` anchored to the button via a GlobalKey, RTL-aware); `SyncProgressLine`, `SyncErrorDot` (tap = `processOfflineQueue`); `SyncStatusBadge` removed from the mobile bar.

#### Testing
* Not recorded.

## QR Share Translations; Patch Number in Version - 2026-09-28 (Patch 1 on 0.3.2+116)

#### Problems & User Requirements
* 21 strings for QR sharing and scanning existed only in English and Hebrew, so Arabic, German, Spanish, French, Hindi and Swedish users saw English.
* The app showed only the release version, so there was no way to tell which Shorebird patch a phone was running.

#### Solutions Applied
* The 21 strings were translated into the six missing languages.
* Settings shows the patch number next to the version, for example "0.3.2 P1" (just the version in debug, web and tests). The package that reads it is pure Dart, so it could ship in a patch.
* **Technical:** `AppVersionService.label()` reads `ShorebirdUpdater.readCurrentPatch` from `shorebird_code_push`.

#### Testing
* Not recorded.

## Localized Templates & Widget Previews; Functions Secrets - 2026-09-27 (Patch 3 on 0.3.0+114)

#### Problems & User Requirements
* Task templates added 13 English subtasks, and the widget previews showed English sample tasks with US-style dates and times, whatever the app language (left over from Patch 2).
* Server side: the payment webhook secrets were stored as plain settings, and Lemon Squeezy subscription events could be applied in the wrong order.

#### Solutions Applied
* 27 new strings in all 8 languages; preview dates, weekday letters and times follow the app language (on a fixed sample date, Friday 2026-08-21).
* Server (deployed separately, not part of the patch): the secrets moved to Secret Manager, and subscription events older than the last one applied are ignored.
* **Technical:** ARB keys `tpl*` and `preview*`; `DateFormat` with the app locale; Cloud Functions `runWith({secrets})`, `ls_subscription_updated_at` (server-only in `firestore.rules`); `npm test` runs node:test helper tests.

#### Testing
* The Cloud Functions helpers have node:test tests. Other testing not recorded.

#### Notes
* Planned for the next full release: merge `release/backup-rules` (backups exclude flutter_secure_storage; the home_widget background receiver is no longer exported).

## PIN Lockout, Localization & Accessibility Pass - 2026-09-27 (Patch 2 on 0.3.0+114)

#### Problems & User Requirements
* The private-mode PIN was saved as plain text (inside secure storage) and could be tried any number of times, so all 10,000 four-digit PINs could be tried by hand.
* About 130 strings were hard-coded in English (web dashboard, command palette, sync badge, cookie banner, error screen, snackbars and screen-reader labels), so users in the other seven languages saw English.
* 25 icon-only buttons had no tooltip, and several tap targets (widget color swatches, paywall plans, chip clear buttons) had no label, so screen readers said "button" or nothing.

Story: How did you find out the PIN could be guessed without limit? What did you think when you saw it was stored as plain text?

#### Solutions Applied
* The PIN is now stored as a salted hash; old PINs work once and are converted. After 5 wrong tries the app locks for 30 seconds, doubling up to 15 minutes, and the unlock dialog shows how long is left.
* About 140 new strings in all 8 languages; the error screen falls back to English if it appears before the language is loaded.
* Icon buttons got tooltips, and bare tap areas got screen-reader labels and roles.
* Web hosting sends extra security headers.
* Not translated yet: the sample content in widget previews and the task-template subtasks.
* **Technical:** `PrivateModeService` stores `v2:<salt>:<sha256 x10000>`, lockout persisted in SharedPreferences, `unlockWithPin` returns `PinUnlockResult` (`pinLockedOut`); `crypto` made a direct dependency; `GlobalErrorBoundary`; tooltips from `MaterialLocalizations` or ARB keys; `Semantics(button, selected, label)`; hosting headers HSTS, nosniff, Referrer-Policy, Permissions-Policy (payment allowed for RevenueCat web checkout; no framing headers because the Firebase auth iframe shares the site).

#### Testing
* Not recorded.

#### Notes
* Backup rules that skip flutter_secure_storage (a restored copy can't be decrypted) change the manifest, so they wait for the next full release.

## ROCIs Schedule Classes Shown as Schedule Events, Not Google Events - 2026-09-27 (Patch 1 on 0.3.0+114)

#### Problems & User Requirements
* ROCIs Schedule copies classes into its own "ROCIs Schedule" Google calendar. ROCIs Tasks loaded that calendar like any other, so every class showed up twice: once as a schedule event and once as a plain Google event.
* The Today, Timeline, Up Next and Month agenda widgets never read ROCIs Schedule directly, so they only saw classes through those Google copies.

Story: How did you spot the duplicate classes? Was it in the app or on a widget?

#### Solutions Applied
* The app recognizes the "ROCIs Schedule" Google calendar by name and leaves it out of calendar lists, colors, filters and event loading.
* If the app can't read ROCIs Schedule directly, it turns the Google copies into proper schedule events instead.
* The four agenda widgets now show schedule classes, following the "show schedule" setting.
* **Technical:** `CalendarService` (`summary`/`summaryOverride` match, ids saved in `rocis_schedule_calendar_ids` for background isolates), new `loadScheduleEvents` and `getExportedScheduleEvents` (`SyncedScheduleEvent`), `WidgetDataService` adds `type: 'schedule'` items, `full_calendar_show_schedule`.

#### Testing
* Tested: `flutter analyze` (0 issues) and 398 of 398 tests passing. Shipped as Shorebird Android Patch 1 on 0.3.0+114.
* Not tested on a device: not recorded.


## Open Beta 0.3.0: Widget Fixes on Device, Paywall, Review Prompt, i18n - 2026-09-25 (0.3.0+114, Open Beta)

#### Problems & User Requirements
These were found by testing on an Android 15 emulator:
* Ticking a checkbox on a home screen widget did nothing.
* On Android the paywall was RevenueCat's generic fallback screen (no RevenueCat paywall had been designed), so the Play free trial never showed.
* In the widget picker, widget previews were blank; widgets used the system font instead of the app font; the "free plan" overlay was cut off on one-row widgets.
* Quick add ignored times typed without "at", although its own hint suggested "tomorrow 3pm". In Hebrew, priorities showed in English and times read "PM4:30". The header title was cut off.

Story: How did you find that widget checkboxes did nothing? Had testers reported it, or did you see it yourself on the emulator?

#### Solutions Applied
* Widget checkboxes: a second, hidden copy of the app was started in the background to handle the tap, and it fought the running app over the same storage box. Taps are now handled by the running app, and the widget returns to the home screen afterwards.
* The paywall is now the app's own screen on every platform, showing the feature that led there, and it reads the free trial from Google Play.
* "Add to home screen" buttons for all 8 widgets; widget previews have default colors; widgets use system font families; the free-plan overlay fits one-row widgets.
* An in-app review prompt (after 10 completed tasks and 3 days of use, at most once every 90 days).
* Dates, times and priorities follow the app language; "at" is optional when a time is clear.
* Widget times follow the app's 12h/24h setting, and widgets redraw on light/dark switch while the app is running. The category sheet no longer sits under the navigation bar.
* A Play Store screenshot set (8 slides plus the feature graphic) in 9 store languages, made from real captures with translated demo data and uploaded through the Play Developer API.
* **Technical:** `finishWidgetAction`; `showPaywall` opens `PaywallScreen`, trial from `defaultOption.freePhase`; `requestPinAppWidget`; `in_app_review`; `AppDateFormats` (per-locale cache; the old static `DateFormat` was built with the first locale); `WidgetDataService.clockFormat`, `WidgetStyle.formatTime`, `didChangePlatformBrightness`; `tools/store-screenshots` with `SCREENSHOT_PREMIUM` and `SCREENSHOT_SEED`.

#### Testing
* Tested: `flutter analyze` (0 issues), 392 of 392 tests passing. The widget problems above were found and checked on an Android 15 emulator.
* Released through Shorebird to Play open testing (beta) as 0.3.0+114; web deployed.

#### Known follow-ups
* If the app isn't running when the phone switches between light and dark, widgets only update on their next refresh. A full fix needs day/night colors in the widget layouts (Android 12+).

## Server-Side Premium & Locked Billing Fields - 2026-09-25 (Patch 2 on 0.2.23+113)

#### Problems & User Requirements
* The database rules let users write anything in their own user record, so anyone could mark themselves as Pro and get Pro on the web for free.
* The app copied Pro status from RevenueCat into that record itself, and a Lemon Squeezy (web payment) event could then overwrite it. For example, a web test subscription expiring removed Pro from someone who paid on Android.

Story: How did you discover that anyone could give themselves Pro? Was it a test, a review, or someone actually doing it?

#### Solutions Applied
* Pro status is now decided only on the server: Pro if there is an active web subscription, a lifetime purchase, or Pro in RevenueCat. The server re-reads RevenueCat itself when RevenueCat notifies it or when the app asks it to.
* The app no longer writes Pro status; it asks the server to re-check.
* The database rules now refuse any user change that touches billing fields.
* **Technical:** Cloud Functions `revenueCatWebhook` (checks `REVENUECAT_WEBHOOK_AUTH`) and `syncPremium` (Firebase ID token) read entitlements from RevenueCat API v2 with a read-only key; `applyEntitlements` sets `is_premium = ls_subscription_active || ls_lifetime || rc_premium` in a transaction; the app's `_syncPremiumToServer()` (plain `http`, so it can ship in a patch) replaces `_backSyncToFirestore`; `firestore.rules`.

#### Testing
* Tested: `flutter analyze` (0 issues) and the tests. The functions were checked after deployment: a call without sign-in is refused (401), and the RevenueCat entitlement of a live subscriber was read correctly.
* Shipped as Shorebird Android Patch 2 on 0.2.23+113; web, functions and rules deployed.

## Paywall Funnel, Free Trial & Web Purchase Webhook - 2026-09-25 (Patch 1 on 0.2.23+113)

#### Problems & User Requirements
* Analytics was turned off on the web on purpose, although web had an analytics ID, and there were no events for the paywall at all, so there was no way to see how people moved through it.
* The "Get Pro" links on widgets and Pro overlays only opened the app, not the paywall.
* Buying on the web never gave Pro: the Lemon Squeezy webhook had never been deployed (the Cloud Functions service was turned off). Its logic was wrong too: it looked for a status called "trialing" (Lemon Squeezy sends "on_trial"), removed Pro from cancelled subscriptions before their paid period ended, and let any event (orders, invoices) overwrite Pro status, so lifetime purchases were never granted.
* The Lemon Squeezy notice showed on the Android plan picker.

Story: How did you find out web purchases never gave Pro? Had anyone paid by then?

#### Solutions Applied
* The paywall now logs when it is shown and what happened, per entry point, and "Get Pro" links open it.
* The Android plan picker shows the Play free trial (badge, button and terms). 3 new strings in 8 languages.
* The webhook was rewritten and deployed: a subscription counts while on trial, active, past due, or cancelled but not yet ended; lifetime purchases are recognized; the two are combined safely. The server code is now kept in git (secrets still excluded).
* **Technical:** `PaywallSource` enum, `paywall_shown`/`paywall_result` events, `{{ custom.feature }}` on RevenueCat paywalls, `rocistasks://paywall`; plan picker trial from `defaultOption.freePhase`; `functions/index.js` with `ls_subscription_active` and `ls_lifetime` (`LEMONSQUEEZY_LIFETIME_VARIANT_IDS`), Node 22, runs as the App Engine service account (the default compute account was missing), Blaze plan, artifact cleanup policy.

#### Testing
* Tested: `flutter analyze` (0 issues), 389 of 389 tests passing. The function is live.
* Shipped as Shorebird Android Patch 1 on 0.2.23+113; web deployed.

#### Open
* Users could still write their own Pro flag; fixed the same day in Patch 2.

## Widget Polish from Tester Feedback - 2026-09-25 (0.2.23+113, Internal Testing)

#### Problems & User Requirements
* Testers asked to remove the category color line on the Up Next widget, to make the Month Agenda calendar look like the Full Calendar (colored pills), and to move the Full Calendar pills and dots closer to the day number.
* Changing the app's accent color only redrew the Full Calendar widget.

#### Solutions Applied
* The Up Next color line is gone.
* Month Agenda days show the day number with one or two colored pills (no titles; the columns are only about 20 dp wide), or three dots when there are more.
* Full Calendar pills and dots now sit right under the day number.
* Changing the accent color redraws all 8 widgets.
* **Technical:** layouts generated by `gen_fc_layouts.py`; `MyApp._syncWidgetTheme` updates all 8 providers.

#### Testing
* Tested: `flutter analyze` (0 issues); a debug APK builds. Device testing not recorded.

## Widget Redesign & Widget Data Fixes - 2026-09-24 (0.2.22+112, Internal Testing)

#### Problems & User Requirements
* Every widget had its own fixed dark or light colors, the system font, text-symbol buttons (❮ ❯ ⦿ +), English-only labels and an old red accent. None of them looked like the app or the new Full Calendar.
* Ticking a task on a widget never completed it, and tapping a task row did nothing.
* Widget data was wrong in several ways: all-day events also showed on the next day; items were sorted as if they all started at midnight; month days could shift around daylight saving changes; lists kept old items after the last task was completed; Up Next wrote times like "In 12m" that went stale, and let tasks without a date beat events that were about to start.

Story: How long had widget checkboxes been doing nothing before you found it? How did you notice?

#### Solutions Applied
* All 8 widgets now share one style taken from the app: its colors, the Outfit font, real icons that follow the theme, right-to-left support, priority colors with translated labels, and one translated "Pro" overlay.
* Ticking a task on a widget completes it, and tapping a row opens the task.
* All-day events stay on their day, items are sorted by start time, days are counted by the calendar, lists clear when everything is done, and Up Next stores the start time and lets the widget work out "in N minutes" itself.
* Three data feeds that no widget read but that ran on every task change were removed.
* **Technical:** `WidgetStyle.kt` (palette synced from `GlassContainer`); MainActivity forwards `rocistasks://complete` to the background handler (the `home_screen` route had no `complete` branch) and `task_item` is handled as `task_detail`; `WidgetDataService.eventDays`, `sortMinutes`/`dateOnly`, `up_next_start_millis`; board strike-through uses a text span because `setPaintFlags` doesn't work in RemoteViews; removed `schedule_list`, `month_events_map`, `calendar_list_data`, `MonthAgendaGridService`, `widget_layout_static.xml`, `WidgetLimitHelper.setupProOverlay`.

#### Testing
* Tested: `flutter analyze` (0 issues), 389 of 389 tests passing (including `widget_event_days_test.dart`); a debug APK builds.
* Not tested: not checked visually on a device.

## FullCalendar v2: In-App Calendar Card & Event Parity - 2026-09-24 (0.2.22+112, Internal Testing)

#### Problems & User Requirements
Found by comparing screenshots of the widget and the app side by side:
* Different data: all-day events also showed on the next day; recurring tasks showed on every future date; the widget ignored the app's list filters and the chosen Google calendars; private tasks showed on the home screen while private mode was on.
* Different look: always 6 rows of fixed height, a black background, a red accent saved by older versions without the user ever choosing it, the system font, chip-style header buttons, and markers not lined up.

Story: What made you put the widget and the app side by side? Which difference did you notice first?

#### Solutions Applied
* The widget now uses the same task filters as the app (by due date), shows only the next occurrence of a recurring task (Pro), respects the chosen Google calendars, keeps all-day events on their day, and hides private tasks in private mode.
* It draws only the weeks the month needs, uses the app's card colors and font, has matching icons, lines pills and dots up at the bottom, and uses a custom accent only if the user picked one.
* **Technical:** `TaskFilterService` with saved list filters; Google calendar ids validated like `CalendarProvider`; `FullCalendarGridRenderer` draws into a weighted LinearLayout (no list service); colors synced from MyApp as `app_surface`, `on_surface`, `primary_color_light|dark`; `full_calendar_highlight_custom`; test `full_calendar_parity_test.dart`.

#### Testing
* Tested: `flutter analyze` (0 issues), 384 of 384 tests passing; a debug APK builds.
* Not tested: not checked visually on a device. Released internally as 0.2.22+112 together with the widget redesign above.

## FullCalendar Widget Redesign & v0.2.21+111 Internal Release - 2026-09-24 (0.2.21+111, Internal Testing)

#### Problems & User Requirements
* Make the Full Calendar home screen widget look like the app's Calendar page. Tapping a day should open that date. Show up to 2 event pills per day and colored dots when there are more. Languages and date formats should be right.

#### Solutions Applied
* Look: translated short weekday names, the app's weekend colors, the app's accent color (the widget's built-in default had been red while Settings said indigo), today tinted and bold, the selected day outlined, larger day numbers, week numbers off by default, and three dots plus "+N" when a day has 3 or more events (N is now the real count).
* Tapping a day opens the app's calendar on that date, even in another month.
* Hebrew and Arabic widgets are laid out right to left even when the phone's language is different; arrows are mirrored; the Pro overlay is translated. Hindi is now detected automatically (the language list had left it out). Weekday and month names were checked for all 8 languages.
* **Technical:** `FullCalendarWidgetProvider`, `FullCalendarWidgetService`, `FullCalendarUtils.kt`; weekday names via `EEE` (German trailing period removed); weekend colors #FF5252 and #448AFF; `app_primary_color_light/dark` synced from `MyApp`; Dart summary cap raised from 4 to 30; deep link `rocistasks://calendar?date=yyyy-MM-dd`; `ThemeService` language list; `bump_version.py` writes a single-quoted `appVersion`.

#### Testing
* Tested: `flutter analyze` (0 issues), 381 of 381 tests passing; a debug APK builds; weekday and month labels checked for all 8 languages on the JVM.
* Not tested: not checked visually on a device (none was available).
* Native changes, so this was an internal release (0.2.21+111) built with Shorebird and uploaded to Google Play internal testing; web deployed.

## FullCalendar Widget Stale Data & Filter Fixes - 2026-09-24 (Patch 14 on 0.2.20+110)

#### Problems & User Requirements
* The Full Calendar widget showed events on the wrong dates and extra events, for example classes from October 13 while the app correctly started them on October 25.
* Filter buttons on the widget sometimes switched themselves back.

Story: How did you notice the widget showing classes that the app didn't? What did you suspect first?

#### Solutions Applied
* Why: on every refresh the widget merged all previously saved dates back in, so its data only ever grew. Deleted events, and dates written by older versions, never went away. For the filters, the widget and the app each kept their own copy of each filter and flipped them separately; once the copies disagreed, every tap was undone.
* Old data is now kept only for a source that failed to refresh this time (a Google error, or an empty schedule answer), and only that source's data.
* The app now takes the widget's filter value instead of flipping its own copy.
* Moved to the widget redesign (needs a full release): tapping a day should open that date, and days with 3 or more events showed only dots.
* **Technical:** `updateFullCalendarWidget` and `full_calendar_events_by_date`; `mergeStaleSummaries`; `adoptWidgetFilter` for `full_calendar_show_*`.

#### Testing
* Tested: `flutter analyze` (0 issues), 381 of 381 tests passing (3 new). Shipped as Shorebird Android Patch 14 on 0.2.20+110.

## Authenticated ROCIs Schedule Reads - 2026-09-24 (Patch 13 on 0.2.20+110)

#### Problems & User Requirements
* The ROCIs Schedule database rules let anyone read every user's profile, courses, events, assignments and semesters. ROCIs Tasks relied on that to read schedules. To close it, ROCIs Tasks had to read as the signed-in owner of the data.
* On the web, ROCIs Tasks' second sign-in (to ROCIs Schedule) failed with error 400. The likely cause was that the ROCIs Tasks sign-in clients were not on the ROCIs Schedule allow list; the user was adding all six (1 web and 5 Android).

Story: How did you realize every ROCIs Schedule user's data was readable by anyone? How did that feel?

#### Solutions Applied
* ROCIs Tasks now sends the ROCIs Schedule sign-in token with every schedule read, and prefers the account signed in to ROCIs Schedule. Looking the account up by email stays as a fallback while the data is still public.
* Home screen widgets (which run in a background copy of the app) now load that ROCIs Schedule sign-in too.
* Next: confirm the web sign-in works, then lock ROCIs Schedule to owner-only reads. Schedule accounts that use only email and password won't be readable by ROCIs Tasks after that.
* **Technical:** `schedule_firestore_service.dart` (REST reads with the Schedule-project ID token); `app_initializer.dart` initializes the rocis-schedule Firebase app in the background isolate; web secondary sign-in via `signInWithIdp`.

#### Testing
* Tested: `flutter analyze` (0 issues), 378 of 378 tests passing; debug APK and web builds succeed. Web deployed; Shorebird Android Patch 13 on 0.2.20+110.
* Not tested: whether the web sign-in error was fixed (listed as the next step).

## Permanent-Delete Tombstones & Web Deploy - 2026-09-24 (Patch 12 on 0.2.20+110)

#### Problems & User Requirements
* Tasks deleted forever came back.

Story: How did you notice deleted tasks coming back? How many times did it happen before you went looking?

#### Solutions Applied
* Why: "Delete forever" and "Empty trash" removed the task's record from the cloud completely. Any other device that still had the task then uploaded it again, because to it the task looked "missing from the cloud". A device that was offline during the delete never heard about it and kept the task for good. The offline queue also dropped a create-then-delete pair entirely, but the original create could still reach the cloud.
* Now a deleted task leaves a small marker (a "tombstone") in the cloud instead of disappearing. Every device treats a marked task as gone and deletes its own copy and its reminders, including devices that come back online later. Normal saves can't remove the marker.
* Lesson: in an app that works offline on several devices, removing a record is not a signal anyone else can see; keep a marker.
* Side effect: Android phones still on Patch 11 showed a received marker as a trashed task titled "deleted" until they picked up Patch 12 on their next launch.
* **Technical:** `firestore_service.dart` `deleteTask` writes `isPurged: true`, `isDeleted: true` with a placeholder title (so `firestore.rules` accepts it); `addTask` and `uploadAll` use `SetOptions(merge: true)`; `fetchTaskById` treats purged as missing; `TaskSyncEvent.isPurged`; `TaskSyncManager` listens to `getPurgedTaskIdsStream()`; `fetchTaskStates` reports purge state; `OfflineWriteQueueService` keeps the delete.

#### Testing
* Tested: `flutter analyze` (0 issues), 378 of 378 tests passing (new tests for the marker format, the purge listener, skipping purged tasks on upload, and create-then-delete in the queue).
* Web deployed; Shorebird Android Patch 12 on 0.2.20+110.

#### Notes
* The user installed Basemode (`base` 0.15.2) and set up its workspace folder (`.base/`, local only, not committed).

## Last-Write-Wins Task Sync, Performance & Correctness Pass - 2026-09-24 (Patch 11 on 0.2.20+110)

#### Problems & User Requirements
* Edits made on one device could be undone by another: on every launch or sign-in, each device uploaded all of its tasks over the cloud copies. Tasks had no "last edited" time, so conflicts were decided by guessing, and a local completion always won even if another device un-completed the task later.
* Only 50 tasks were ever shown. The list, calendar, board, web home and command palette quietly dropped the rest.
* The default sort (by due date) was 300 to 700 times slower than the others: 44 ms with 200 tasks and 1.8 seconds with 3000 on desktop.
* Smaller bugs: swiping to delete waited for Google Tasks before removing the row (which caused a Flutter error); opening a task from a notification searched only the filtered list; recurring tasks weren't created on a cold start; startup could hang for about 4 seconds offline; startup uploads went one by one, half a second apart, and delayed live updates.

Story: Which one did you notice first: edits being undone, or tasks missing past 50? How did you find out the limit was exactly 50?

#### Solutions Applied
* Every task now records when it was last edited, and conflicts are settled by the newer edit (each device's own clock, with the server's time only for old records). Un-completing on another device now carries over.
* On startup a device only uploads tasks edited since its last upload, and only if the cloud copy is missing or older. Offline, it uploads nothing.
* All tasks are shown (no 50 limit), lookups are instant, and the due-date sort works out each task's day once instead of on every comparison.
* Swipe-to-delete removes the row first and syncs after; notifications open the right task; recurring tasks are created once Pro status is known; startup no longer waits on the network.
* Lessons: don't create local dates inside a sort; when comparing edit times across devices, use one clock per writer.
* **Technical:** `Task.modifiedAt` (`@HiveField(24)`), `touch()`, `lastModified => modifiedAt ?? completedAt ?? createdAt`; cloud edit time `modifiedAt ?? updatedAt`; upload watermark `tasks_upload_watermark_<uid>`, `fetchTaskEditTimes` (30-id `whereIn` chunks), batched `uploadAll`; `TaskConflictResolver`; `PaginationService` cap `maxTasksPerPage` (50) and the never-called `loadMoreTasks()` removed from the path; precomputed due-day keys; `getTaskById` for deep links; connectivity listener fix (`addListener(...) as StreamSubscription?` had stored null); `getCategoryById` no longer copies the list or logs to Crashlytics on a miss.

#### Testing
* Tested: `flutter analyze` (0 issues), 375 of 375 tests passing (12 new: the list limit, lookups, delete, recurring tasks after Pro, conflict rules, upload filtering, offline, watermark). Debug APK and web builds succeed.
* Not tested: not run on a device (no emulator or device was available). Shipped as Shorebird Android Patch 11 on 0.2.20+110.

## Fix Semester Scope Bounds & Web Token Grace - 2026-09-24 (Patch 10 on 0.2.20+110)

#### Problems & User Requirements
* Recurring ROCIs Schedule classes appeared from September 20, about a month before the semester started.
* On the web, yellow "reconnect Google" banners appeared even while the Google session was still valid.

Story: These schedule-date bugs took four patches in one day (7 to 10). What was that day like? When did you realize the fixes were fighting each other?

#### Solutions Applied
* Why: when a class had no semester start date (for example when it came from an old saved copy), the app used the date the class was created (September 20) as its start. On the web, a token refresh that came back empty was treated as "expired" even while a valid token was still saved.
* Recurring classes now never appear before the semester start (October 25, 2026 for Semester 1 when no date is set). One-time events only appear on their own date. Saved events from before October 25, or on September 20, are deleted.
* The web keeps its Google sign-in in two places (a cookie and the browser's local storage), so it survives reloads, and no longer shows the reconnect banner just because a silent refresh came back empty.
* **Technical:** `SyncedScheduleEvent.occursOnDay` with `startBoundary`; cache purge in `_loadCachedEvents` and `fetchEvents`; `calendar_provider.dart`; `cookie_service_web.dart`; `GoogleOAuthManager` sets `_isGoogleTasksTokenExpired = !kIsWeb` on an empty refresh; removed an early `GoogleTokenExpiredException` in `CalendarService`; fixed the conditional imports for `CookieService` in the web build.

#### Testing
* Tested: 363 of 363 tests passing; `flutter analyze` (0 issues). Web deployed; Shorebird Android Patch 10 on 0.2.20+110.

## Fix Stale Schedule Events Cache & Web Google Token Persistence - 2026-09-24 (Patch 9 on 0.2.20+110)

#### Problems & User Requirements
* After Patch 8, classes still showed from September 20, on phones and on the web.
* On the web, the Google connection kept dropping and wasn't kept between visits.

#### Solutions Applied
* Why the dates: events saved on the phone during Patch 7 had no semester dates, and the saved copy didn't keep which semester an event belonged to. On the web, the hosting server didn't tell browsers to re-check the app code, so browsers kept running the Patch 7 code for up to an hour.
* Why the web sign-in: the app saved the Firebase account ID where Google's own account number was needed, so Google's silent sign-in couldn't match the user. Startup also reported "ready" before the Google sign-in was restored, and the sign-in cookie required HTTPS even when the page wasn't on HTTPS.
* Saved events now keep their semester. Classes without semester dates default to October 25, 2026, and old saved events without dates are deleted.
* The web saves Google's account number, waits for the sign-in to be restored before continuing, and sets the HTTPS-only cookie flag only on HTTPS. Hosting tells browsers not to keep old code.
* **Technical:** `SyncedScheduleEvent.toMap`/`fromMap` with `semesterId`; `_loadCachedEvents()` purge of `cached_schedule_events_json`; `saveGoogleUserIdentity` uses `providerData.uid`; `_initAuth` awaits `_restoreGoogleUser` before completing `_initCompleter`; `cookie_service_web.dart`; `firebase.json` headers `no-cache, no-store, must-revalidate` for JS, HTML and JSON (later replaced; see the web build notes in `CLAUDE.md`).

#### Testing
* Not recorded.

## Strict Semester Boundaries for University Schedule Events - 2026-09-24 (Patch 8 on 0.2.20+110)

#### Problems & User Requirements
* After Patch 7 removed the semester start limit, recurring university classes appeared in the calendar and widget from September 2026, although Semester 1 starts in late October 2026.

#### Solutions Applied
* Recurring classes now never appear before their semester's start date. When the user hasn't set semester dates in ROCIs Schedule, the app uses standard dates: Semester 1 from October 25, 2026 to February 5, 2027; Semester 2 from March 14 to June 30, 2027; summer from August 8 to September 30, 2027.
* The class's creation date (September 20) no longer replaces the semester start.
* **Technical:** `SyncedScheduleEvent.occursOnDay` (`startBoundary`), `SyncedScheduleEvent.fromMap` fallbacks for `semester_1`, `semester_2`, `semester_summer`; tests in `synced_schedule_event_test.dart`.

#### Testing
* Tested: tests check that classes don't appear on September 20, 22 and 24 or October 11 and 20, and appear from October 25, 2026. 363 of 363 tests passing; `flutter analyze` (0 issues).
* Shipped as Shorebird Patch 8 on 0.2.20+110; web deployed.

## Fix Mobile ROCIs Schedule Events Visibility & Decouple Calendar Loading - 2026-09-24 (Patch 7 on 0.2.20+110)

#### Problems & User Requirements
* On the phone, ROCIs Schedule classes didn't show at all in the calendar or the home screen widget.

Story: How did you notice the calendar and widget were empty of classes? Was it right before the semester?

#### Solutions Applied
* Why: when an account had no semesters set up, the app assumed Semester 1 starts on October 25, 2026, but this user's classes started on September 20, so every September day came out empty. Also, schedule loading came after the Google Calendar loading in the same step, so any Google error (for example an expired sign-in on the phone) stopped the schedule from loading at all. On the phone, the slower database connection was tried before the faster direct request.
* The October 25 cutoff was removed; classes run from their own start for about 5 months. (Patch 8 brought a stricter rule back the same day.)
* Google Calendar errors no longer stop the schedule from loading, and the faster direct request is tried first.
* **Technical:** `SyncedScheduleEvent.occursOnDay` (`effectiveStart`), `fromMap` (`semEnd ??= start.add(const Duration(days: 160))`); `CalendarProvider.loadEvents()` split into independent blocks; `ScheduleFirestoreService.fetchEvents()` calls `_fetchViaRest` before the Firestore SDK; `firebase_schedule_options.dart` `_cleanEnv` checks `dotenv.isInitialized` (it threw `NotInitializedError` in tests and widget isolates).

#### Testing
* Tested: a new test in `synced_schedule_event_test.dart` (classes appear on September 20 and 22, not before the class start); `flutter analyze` (0 issues); 363 of 363 tests passing.
* Shipped as Shorebird Patch 7 on 0.2.20+110; web deployed.


## Streamlined Web OAuth, Silent 401 Re-Auth & Dismissible Warnings - 2026-09-23 (Patch 6 on 0.2.20+110)

#### Problems & User Requirements
* On the web, Google asked users to approve the app's permissions again and again. Google sign-in tokens last one hour, and each time the app renewed them it forced the full consent screen.
* The first "not authorized" (401) answer from Google Calendar or Tasks immediately showed big red warning banners, even when a quiet renewal would have worked.
* The Google Tasks and Calendar warning banners couldn't be closed.

Story: How often were you seeing the Google consent screen before this fix? What did you think was going on?

#### Solutions Applied
* Renewing Google access no longer forces the consent screen, and it tells Google which account to use, so Google reuses the earlier approval.
* The web now uses Google's own token renewal (it had been switched off for web).
* On a 401, the app quietly renews the token and retries once; it only reports "disconnected" if the retry fails too.
* The warning banners have a close button (closed for the current session).
* **Technical:** removed `prompt: 'consent'` from `GoogleAuthProvider` in `signInWithGoogle` and `linkGoogleTasks`, added `login_hint` (`auth_service.dart`); removed the `!kIsWeb` guard on `GoogleSignInPlatform.instance.clientAuthorizationTokensForScopes` (`google_oauth_manager.dart`); retry in `getAvailableCalendars` and `getEvents` before `GoogleTokenExpiredException` (`calendar_service.dart`); close buttons in `task_list_screen.dart` and `web_home_screen.dart`.

#### Testing
* Tested: `flutter analyze` on the 5 changed files (0 issues), 362 of 362 tests passing.
* Web deployed; Shorebird Patch 6 on 0.2.20+110.

## Academic Semester Boundaries, Resilient Mobile Schedule Sync & Universal Web Cookie Consent - 2026-09-23 (Patch 4 on 0.2.20+110)

#### Problems & User Requirements
* University classes from ROCIs Schedule appeared on weekdays in September 2026, before the academic year started in late October, because recurring classes had no semester dates.
* On the web, the cookie banner never appeared in windows narrower than 950 px (that layout didn't include it), and there was no way to change cookie choices later.
* On the phone, the schedule kept disconnecting. Signing in to ROCIs Schedule's database from ROCIs Tasks created a different account ID from the one the schedule was saved under, and the app saved that wrong ID, so it never looked the user up by email. 4-second time limits also cut off requests on mobile data.

Story: How did you track down that the phone was using a different account ID from the one your schedule was saved under?

#### Solutions Applied
* Recurring classes now stay inside their semester's dates. The app reads the user's semesters, and falls back to standard Israeli university dates: Semester 1 from October 25, 2026 to February 5, 2027; Semester 2 from March 14 to June 30, 2027; summer from August 8 to September 30, 2027. ROCIs Schedule now uploads its semesters when it loads.
* The cookie banner shows on every web layout and manages itself; Settings has a "Cookie Preferences" item that brings it back.
* The phone finds the schedule account by email first, waits up to 10 seconds instead of 4, no longer saves the wrong ID, and forgets a saved ID that returns no events so it can look again.
* **Technical:** `SyncedScheduleEvent` gains `semesterStartDate`/`semesterEndDate`, `occursOnDay` respects them, `/users/$userId/semesters` read over REST and the SDK (`schedule_firestore_service.dart`); ROCIs Schedule `course_provider.dart` uploads semesters in `loadData()`; `CookieConsentBanner` mounted in `HomeScreen.build()` (duplicate removed from `WebHomeScreen`), Settings tile under Privacy & GDPR; `_resolveScheduleUserId` email-first via REST `runQuery`; `auth_service.dart` no longer writes `secUid` to `cached_schedule_user_id`.

#### Testing
* Tested: `flutter analyze` (0 issues), 362 of 362 tests passing.
* Web deployed; Shorebird Patch 4 on 0.2.20+110; pushed to `main` in both the ROCIs Tasks and ROCIs Schedule repos.

## Fewer Google Sign-In Prompts, Web Cookie Session & Cookie Banner - 2026-09-23 (Patch 3 on 0.2.20+110)

This entry was part of the previous one in the old file; it is its own release, so it now has its own heading.

#### Problems & User Requirements
* Users had to sign in with Google, or reconnect Google Tasks and Calendar, again and again across app launches and browser reloads.
* On Android, background token renewal came back "not authorized" because Google sign-in wasn't linked to the app's server client ID.
* On the web, clearing the browser's local storage (or privacy features doing it) erased the Google session.
* A slow network at startup made the app show a "disconnected" banner even though the saved sign-in was still valid.

Story: How long had users been signing in again on every launch before this fix? Did anyone complain?

#### Solutions Applied
* Android: Google sign-in is now set up with the app's server client ID, so background renewals work.
* Web: the session and Google token are also kept in a cookie (up to a year), so they survive browser restarts even if local storage is cleared.
* If the app is offline or slow at startup but has a saved Google sign-in, it keeps using it instead of reporting "disconnected". Only a real "not authorized" answer from Google counts as disconnected.
* A cookie banner for the web ("Accept All" or "Essential Only", with links to the Privacy Policy and Terms), and the user's choice is remembered.
* The Privacy Policy now covers cookies, local storage and Google tokens, and a full Terms of Service was written.
* **Technical:** `_googleSignIn.initialize(serverClientId: webClientId)` in `google_oauth_manager.dart` (`google_sign_in` 7.2.0 uses `Identity.getAuthorizationClient`); `CookieService` (`cookie_service.dart`, `cookie_service_web.dart` using `web.document.cookie`, `cookie_service_stub.dart`) stores `keyAccessToken`, `keyAccessTokenExpiresAt`, `keyUserEmail` with `SameSite=Lax; Secure`; `hasCachedGoogleCredentials()`, `setGoogleTasksTokenExpired(false)`; `cookie_consent_banner.dart`; `PRIVACY_POLICY.md`, `TERMS_OF_SERVICE.md`.

#### Testing
* Tested: `flutter analyze` (0 issues), 362 of 362 tests passing.
* Shorebird Patch 3 on 0.2.20+110 and Patch 4 on 0.2.19+109; web deployed.

## ROCIs-Schedule Course Name & Code Presentation Enhancement - 2026-09-22 (Patch 2 on 0.2.20+110)

#### Problems & User Requirements
* Classes synced from ROCIs Schedule showed only the session type (for example "Lecture") and the course number (for example 90903) in the calendar and the home screen widget, not the course name (for example "Calculus 1").
* In month view, days showed just "Lecture", so you couldn't tell courses apart.

#### Solutions Applied
* Calendar cards show the course name in bold with the course number as a badge, the session type on a second line (if different), and the time and room below. Screen readers read "ROCIs Schedule Event: course - session".
* Month view and the Full Calendar widget show "Course: Session", and the widget adds the course number and room.
* **Technical:** `calendar_screen.dart` (`item.courseName`, `item.courseCode`, `item.title`); `full_calendar_widget_service.dart` (`displayTitle`, `subtitle` = `courseCode • location`).

#### Testing
* Tested: new tests in `synced_schedule_event_test.dart` (course name kept, title format); `flutter analyze` (0 issues); the calendar unit and widget tests pass.
* Shorebird Patch 2 on 0.2.20+110 and Patch 3 on 0.2.19+109; web deployed.

## ROCIs-Schedule Event Disappearance & Zero-Event Cache Self-Healing Fix - 2026-09-22 (Patch 1 on 0.2.20+110)

#### Problems & User Requirements
* ROCIs Schedule classes disappeared from ROCIs Tasks.

Story: How did you notice the classes had disappeared? What did you think it was at first?

#### Solutions Applied
* Why: the app saved a schedule account ID and trusted it without checking that it had any classes. When that ID was wrong and the database returned nothing, the app saved the empty result, kept showing nothing for 5 minutes, and overwrote the good saved copy. It never tried to find the right account. Classes that repeat on a single weekday, stored as one number instead of a list, also lost their day.
* An empty answer is never saved over good data.
* The app reads the schedule through a direct, faster request (under half a second), which avoids the second sign-in's problems.
* When an ID returns no classes, the app forgets it, looks the account up by the user's email (including the same address without dots), and saves the right ID.
* Days and "repeats" values are read in every format the data uses.
* **Technical:** `ScheduleFirestoreService._resolveScheduleUserId()`, `fetchEvents()` caches only non-empty results, `_fetchViaRest` and `_resolveUserIdViaRest`; `SyncedScheduleEvent.fromMap` accepts `daysOfWeek` as a number, list or comma-separated string, and `recurring` as `1`, `true`, `'1'` or `'true'`; `ensureSecondaryAuth()` and `_signInToSecondaryFirebase()` no longer overwrite `cached_schedule_user_id` (`auth_service.dart`).

#### Testing
* Tested: all 361 tests passing.
* Shorebird Patch 1 on 0.2.20+110 and Patch 2 on 0.2.19+109; web deployed.

## ROCIs-Schedule Ecosystem Firestore Rules & Reconnect Stabilization - 2026-09-22 (Patch 2 on 0.2.18+108)

#### Problems & User Requirements
* ROCIs Tasks couldn't read ROCIs Schedule courses or classes at all ("permission denied"). ROCIs Schedule only let each user read their own data, and ROCIs Tasks, being a different Android app, couldn't sign in to ROCIs Schedule's database.
* The "reconnect" button did nothing: on Android the sign-in call failed quietly, so the "disconnected" banner never went away.

Story: How did it feel when the reconnect button did nothing at all? How did you figure out it was failing silently?

#### Solutions Applied
* ROCIs Schedule's database rules were changed to allow reads across the ROCIs apps, while only the owner can write. (These open reads were closed again later; see "Authenticated ROCIs Schedule Reads", Patch 13.)
* A user signed in to ROCIs Tasks with an email counts as connected, so the false "disconnected" banner is gone; Google sign-in is only started when really needed.
* Reconnecting always forces a fresh schedule load, and the email is kept as a fallback to find the account.
* **Technical:** `ROCIs-Schedule/firestore.rules` (writes still `request.auth.uid == userId`); `isAuthenticatedInSchedule`, `connectRocisSchedule()` (`_scheduleAuth.signInWithProvider` threw a PlatformException on Android); `calendar_filter_sheet.dart` calls `loadEvents(forceRefreshSchedule: true)`; `_resolveScheduleUserId` email fallback.

#### Testing
* Not recorded. Shorebird Patch 2 on 0.2.18+108 and Patch 1 on 0.2.19+109.

## ROCIs-Schedule Mobile Reconnect, Silent Auth Fix & Multi-Month Widget Buffer - 2026-09-22 (0.2.19+109, Internal Testing)

#### Problems & User Requirements
* On the phone, a Google account picker popped up at startup and on every visit to the calendar.
* Reconnecting ROCIs Schedule on the phone failed.
* The Full Calendar widget lost events when moving between months, and a permission check could crash the widget's background work.

Story: How annoying was the account picker popping up? How long did it go on before you fixed it?

#### Solutions Applied
* The quiet Google sign-in that caused the picker now runs only on the web.
* On the phone, reconnecting signs in to ROCIs Schedule directly.
* The widget keeps 18 months of events (6 back, 12 ahead), merges new data with what it already saved instead of replacing it with empty data, and only checks (never asks for) calendar permission in the background.
* **Technical:** `attemptLightweightAuthentication()` limited to `kIsWeb` in `ensureSecondaryAuth()`; `connectRocisSchedule()` uses `_scheduleAuth.signInWithProvider(GoogleAuthProvider())` (`auth_service.dart`); `hasPermissions()` instead of `requestPermissions()` in `getEvents()` (`calendar_service.dart`); `full_calendar_events_by_date` merge in `full_calendar_widget_service.dart`.

#### Testing
* Not recorded.
* Released as 0.2.19+109 (Play internal testing), with a Shorebird patch for 0.2.18+108; web deployed.

## ROCIs-Schedule Pure OAuth Token Synchronization & Web/Mobile Release - 2026-09-21 (0.2.18+108, Internal Testing)

#### Problems & User Requirements
* Signing in to ROCIs Schedule from ROCIs Tasks still failed: the sign-in proof used was made for the ROCIs Tasks project, so ROCIs Schedule rejected it. On the web, the app ignored a good token it already had and used that rejected proof instead.
* After reconnecting from the calendar filter sheet, the schedule stayed empty until the saved copy expired.

#### Solutions Applied
* The app now signs in to ROCIs Schedule with the Google access token, which isn't tied to one project, on both web and phone, with a second attempt if the first fails. The quiet Google sign-in was turned on for the web.
* Reconnecting clears the saved schedule and reloads it.
* **Technical:** `GoogleAuthProvider.credential(accessToken: credential.accessToken)` preferred over the ID token, fallback `_oauthManager.getGoogleAccessToken()` (`auth_service.dart`); `forceRefreshSchedule` in `CalendarProvider.loadEvents()` and `calendar_filter_sheet.dart`.

#### Testing
* Tested: `flutter analyze lib/ test/` (0 errors, 0 warnings), 13 of 13 calendar tests passing.
* Released as 0.2.18+108: Shorebird release (Flutter 3.47.2), uploaded to Play internal testing (70 MB, version code 108) with `scripts/upload_aab_internal.py`; web deployed; CHANGELOG updated.

## ROCIs-Schedule Cross-Project Authentication & Web/Mobile Synchronization Fix - 2026-09-21 (0.2.17+107, Internal Testing)

#### Problems & User Requirements
* On the web, the connection to ROCIs Schedule was never set up at all (the code skipped it on web).
* On phones, signing in to ROCIs Schedule failed with "invalid credential", because the sign-in proof was made for the ROCIs Tasks project.
* When that sign-in failed quietly, ROCIs Schedule refused every request for courses and classes.

#### Solutions Applied
* The ROCIs Schedule connection now runs on the web too.
* If the full sign-in fails, the app tries again with the Google access token, and it tries to sign in quietly at startup.
* A one-tap "reconnect" (a popup on web, the account picker on phones), and a reconnect banner in the calendar filter sheet when the schedule is on but disconnected. The new string is in all 8 languages.
* **Technical:** removed `if (kIsWeb) return;` from `lib/core/services/app_initializer.dart` and `lib/core/services/auth_service.dart`; `[firebase_auth/invalid-credential]` came from the token's audience (`aud`); `connectRocisSchedule()` (`signInWithPopup` on web, `authenticate` on mobile); ARB key `rocisScheduleDisconnected`.

#### Testing
* Tested: `flutter analyze lib/ test/` (0 errors, 0 warnings), 13 of 13 calendar tests and 7 of 7 tests in `synced_schedule_event_test.dart` passing.
* Released as 0.2.17+107: Shorebird release (Flutter 3.47.2), uploaded to Play internal testing (70 MB, version code 107); web deployed; CHANGELOG updated.

## ROCIs-Schedule Cross-App Synergy & Android FullCalendar Widget Optimization - 2026-09-21 (0.2.16+106, Internal Testing)

#### Problems & User Requirements
* ROCIs Schedule classes didn't appear in the app or the widget at all.
* The Full Calendar widget lagged when switching months, and new months came up blank.

Story: What did the widget look like when you switched months, blank and stuttering? How did you work out that it was starting the whole app in the background on every tap?

#### Solutions Applied
* Why the classes were missing: the ROCIs Schedule connection settings were still placeholders, so the app crashed connecting to it ("invalid API key"). There was no sign-in to ROCIs Schedule, so it refused all requests. Classes were cut off before the date they were created, so earlier months were empty. And nothing was saved for offline use.
* Why the widget lagged: it only had data for the current month, so any other month was blank. Every month tap started a full hidden copy of the app in the background, which made the launcher stutter, and fast taps started several at once.
* The real ROCIs Schedule settings were added, the app signs in to ROCIs Schedule and remembers the account, and classes are saved on the phone for offline use.
* Classes are no longer cut off before their creation date; recurring classes are worked out over 5 years; a daylight-saving bug that shifted times by an hour was fixed.
* The widget now keeps several months of events (3 back, 6 ahead) and switches months instantly from that data. Background updates wait 1.2 seconds after the last tap; only months outside the saved range start a background update right away.
* New version numbering from this release on: 0 (production), 2 (open beta), 16 (internal testing), build 106.
* **Technical:** `lib/firebase_schedule_options.dart` (had `YOUR_SCHEDULE_API_KEY`); `AuthService.ensureSecondaryAuth()`, `cached_schedule_user_id`, `cached_schedule_events_json`; `SyncedScheduleEvent.occursOnDay` (removed `isBefore(eventStartDay)`); DST fix `DateTime(cur.year, cur.month, cur.day + 1)` instead of `cur.add(Duration(days: 1))` (`calendar_provider.dart`); `full_calendar_events_by_date` with `TaskRecurrenceService` (`full_calendar_widget_service.dart`); `PREF_EVENTS_BY_DATE` (`FullCalendarWidgetUtils.kt`), `FullCalendarWidgetFactory.onDataSetChanged()`, `scheduleBackgroundNav` (`FullCalendarWidgetProvider.kt`).

#### Testing
* Tested: `flutter analyze lib/ test/` (0 errors, 0 warnings), 7 of 7 tests in `synced_schedule_event_test.dart` passing.
* Released as 0.2.16+106: Shorebird release (Flutter 3.47.2), uploaded to Play internal testing (70 MB, version code 106); version synced in `pubspec.yaml` and `app_config.dart`; CHANGELOG updated.


## Recurring Tasks Immediate Reappearance Fix & Deferred Model Alignment - 2026-09-19

#### Problems & User Requirements
* Completing a recurring task that was overdue or due later the same day made it come straight back into the list, unchanged.
* On the web, the complete button in the task inspector undid itself.

Story: How did you notice completed recurring tasks bouncing back? How many times did you tick the same task before you knew it was a bug?

#### Solutions Applied
* Why: for a daily task due at 18:00 and completed at 13:00, the app looked for the next time after 13:00 today, found 18:00 today, and created that copy right away. On the web, the button completed the task and then flipped the shown state once more, so it went back.
* Completing a recurring task now always moves it to a later day (tomorrow or after). The next copy isn't created at once; it waits in "Upcoming Recurring" until its day, and a task completed today is never re-created the same day.
* The web inspector button flips the state once.
* **Technical:** `TaskRecurrenceService.getNextDueDate` and `_calculateNextDateFallback` use `targetAfter` = the later of the end of the completion day and `currentDueDate`; `startUtc` built with `DateTime.utc(...)` to avoid day shifts across time zones; removed the immediate `_materializeRecurringTask` branch from `TaskProvider.toggleTaskCompletion`; `checkAndMaterializeDueRecurringTasks()`; `web_home_screen.dart`.

#### Testing
* Tested: new tests for completing overdue tasks, early and late completion on the same day, and future-only scheduling without duplicates. `flutter analyze` (0 issues), 357 of 357 tests passing.

## Test Suite Alignment, Kanban Due-Date Preservation, and Web Responsive Polish - 2026-09-18 (Patch 2 on 0.2.15+105)

This entry sat at the very end of the old file; it has been moved to its place by date.

#### Problems & User Requirements
* Dragging a task on the board from "In Focus" to "To Do" snapped it back, and the fix had to keep the task's due date, as the user asked.
* On the web, narrow browser windows (under 768 px) broke the layout.
* Tapping quick date chips quickly made the phone buzz non-stop.
* Old tests still expected recurring tasks to be created immediately.

Story: How did you find the board snap-back? Was it a tester or you?

#### Solutions Applied
* Moving a task to "To Do" on the board no longer deletes its due date. The board remembers which tasks were moved by hand, and unpins a task moved to "To Do".
* The web switches to a single-column layout under 768 px (was 600 px), and the stats row and greeting adapt to the width.
* Haptic feedback is limited to once every 100 to 120 ms in the task editor, quick add and the repeat picker.
* The recurring task tests now expect the "create on its day" behavior.
* **Technical:** `kanban_board_view.dart` (removed `clearDueDate: true`; `_manualTodoTaskIds`, `_manualInFocusTaskIds` saved in SharedPreferences); `web_home_screen.dart` with `LayoutBuilder`; `lib/core/utils/haptic_utils.dart` (`HapticUtils`); `task_provider_test.dart`. Internal bug ids: BUG-02, BUG-03, BUG-05.

#### Testing
* Tested: 350 tests passing; new widget test in `kanban_board_test.dart`; 3 of 3 tests in `test/core/utils/haptic_utils_test.dart`.
* Shipped as Shorebird Patch 2 (stable track) on 0.2.15+105; tag `v0.2.15+105` pushed; a standalone release APK (74.9 MB) built.

## Deferred Recurring Tasks Materialization & Upcoming Projections - 2026-09-17

#### Problems & User Requirements
* Completing a recurring task created the next copy right away, so the list filled up with tasks for tomorrow and later.
* The request: create the next copy only on its date, but still show upcoming copies in the list and calendar without treating them as active or overdue. If days were missed (completed Monday, app opened Thursday), the new copy should be due today at the original time.

#### Solutions Applied
* Completing a recurring task now only records the next date. A reminder is still set for it.
* When that day arrives (checked when the app starts or comes back to the front), the real task is created; missed days catch up to today at the original time.
* Un-completing clears the next date and its reminder.
* A collapsible "Upcoming Recurring" section in the task list, and upcoming copies with a badge in the calendar, in all 8 languages.
* **Technical:** `@HiveField(23) DateTime? nextRecurrenceDate` on `Task`; `TaskRecurrenceService.adjustDueDateForCatchUp`, `createUpcomingPreviewTask` (`preview_${id}`); `TaskProvider.checkAndMaterializeDueRecurringTasks()` from `init()` and `didChangeAppLifecycleState(resumed)`, `upcomingRecurringTasks`, `getUpcomingRecurringTasksForDay`; ARB keys `upcomingRecurringTasksHeader`, `upcomingRecurringBadge`.

#### Testing
* Tested: new tests in `task_recurrence_service_test.dart` and `task_provider_test.dart`; `flutter analyze` (0 issues), 346 of 346 tests passing.

## Recurring Tasks Overhaul & Next Due Date Synchronization - 2026-09-16 (0.2.15+105)

#### Problems & User Requirements
* Completing an overdue recurring task created the next copy still in the past.
* Un-completing a recurring task left the new copy in place, so you got duplicates.
* Tasks without a due date needed a steady repeat time, based on when they were created.

Story: How did you notice the duplicates after un-ticking a recurring task?

#### Solutions Applied
* The next copy is always the next future date when a task is completed late, and keeps the original time of day for daily, weekday, weekly, monthly and yearly repeats.
* Each copy remembers which task created it, so un-completing a task deletes the copy it made, with its reminders.
* **Technical:** `@HiveField(22) String? recurringParentId` on `Task`; `TaskRecurrenceService.getNextDueDate` compares against `targetAfter`; `createNextRecurringTask` sets `recurringParentId`; `toggleTaskCompletion` passes `after: DateTime.now()` for Pro users and deletes children with `deleteTaskPermanently` on un-complete.

#### Testing
* Tested: new tests in `task_recurrence_service_test.dart` and `task_provider_test.dart`; 343 of 343 tests passing; `flutter analyze` (0 issues); the Android Kotlin build (`compileReleaseKotlin`) succeeds.
* Version set to 0.2.15+105 in `pubspec.yaml` and `app_config.dart`; CHANGELOG updated.

## ROCIs Schedule Sync Restored, Free For Everyone - 2026-09-15 (0.2.14+104)

This entry was inside the previous one in the old file. Its date and version come from commit `3341c04`.

#### Problems & User Requirements
* ROCIs Schedule classes still didn't reach ROCIs Tasks, and the schedule filter on the Full Calendar widget was hidden.

Story: Why did you decide to make the ROCIs Schedule connection free? Was it because of this bug, or a business choice?

#### Solutions Applied
* Why: ROCIs Schedule saved new classes only on the phone and never uploaded them, so there was nothing to read. The widget's schedule button was hidden behind a secret 5-tap easter egg and off by default, and its filter buttons never told the app to redraw. The calendar hid classes from free users. Widgets (running in the background without a signed-in user) didn't know the user's email, and Gmail addresses written with and without dots didn't match.
* ROCIs Schedule now uploads classes when they are added, deleted or loaded.
* The widget's schedule button is always visible and on by default, and every filter button tells the app to redraw.
* The ROCIs Schedule connection is now free, in the calendar and in Settings.
* Widgets fall back to the saved email, Gmail addresses match with or without dots, and the found account is remembered.
* **Technical:** ROCIs Schedule `CourseProvider.dart` (`_firestoreService.uploadEvents` on `addEvent()`, `deleteEvent()`, `loadData()`); `FullCalendarWidgetProvider.kt` (`widget_filter_rocis` visible, `PREF_SHOW_SCHEDULE` default true, `onReceive()` sends `HomeWidgetBackgroundIntent` for `ACTION_FILTER_TASKS`, `ACTION_FILTER_GOOGLE`, `ACTION_FILTER_ROCIS`), `FullCalendarWidgetService.kt`; `FullCalendarFilters` default `full_calendar_show_schedule ?? true`; email fallback `GoogleOAuthManager.keyUserEmail` in `FullCalendarWidgetService.fetchScheduleEvents()` and `background_handler.dart`; `ScheduleFirestoreService` (`cached_schedule_user_id`, dot-normalized matching); `CalendarProvider` and `CalendarFilterSheet` without `isPremium`; `SettingsScreen` Pro badge removed.

#### Testing
* Tested: 5 of 5 tests in `synced_schedule_event_test.dart`, 11 of 11 calendar tests, 338 of 338 tests in total; `flutter analyze` (0 errors, 0 warnings).

## Comprehensive 5-Pillar App Speed & Performance Optimization - 2026-09-12 (0.2.14+103, Internal Testing)

#### Problems & User Requirements
* Ticking tasks quickly made the list stutter.
* Ticking one task caused 1 to 3 seconds of background widget work.
* The splash screen stayed up 0.5 to 0.8 seconds longer than needed.

#### Solutions Applied
* Why: the task list built every task at once, replayed its entry animation on every checkbox tap, and repainted the whole list when one row changed. Every glass card rebuilt (and re-blurred) on any theme or subscription change. The 5 widget updates ran one after another, and the counter chart was redrawn to an image every time even when nothing changed. At startup, the app waited for 10+ services before showing its first screen.
* The task list builds only visible rows, plays its entry animation once, and repaints rows on their own.
* Glass cards rebuild only when the glass setting or Pro status changes.
* The widget updates run at the same time, and the chart image is reused when the counts haven't changed.
* Startup shows the first screen after the essential services and loads the rest in the background.
* **Technical:** `task_list_screen.dart` uses `ListView.builder` (was `Column(List.generate(...))`), `_hasInitiallyAnimated` for `flutter_staggered_animations`, `RepaintBoundary` around `TaskTile`; `GlassContainer` uses `context.select` for `isGlassmorphismEnabled` and `isPremium`; `TaskProvider._updateWidgets()` uses `Future.wait`; `TaskWidgetService` caches `_cachedChartPath`/`_cachedChartKey` (`HomeWidget.renderFlutterWidget`); `main.dart` split into a first-frame tier (`ThemeService`, `PrivateModeService`, `TaskSource`, `TaskProvider`, `AuthService.initialized`) and a deferred tier (`TimezoneService`, `CalendarService`, `CalendarColorService`, `SubscriptionService`, `ConnectivityService`, `ScheduleFirestoreService`).

#### Testing
* Tested: `flutter analyze` (0 errors, 0 warnings), 338 of 338 tests passing. The timing figures above come from the original notes; how they were measured was not recorded.

#### Release
* Version 0.2.14+103 (`pubspec.yaml` and `app_config.dart`); CHANGELOG updated.
* Cleared stale build hooks (`.dart_tool\hooks_runner`) so Shorebird's Flutter 3.47.2 matched; Shorebird release (70.6 MB) uploaded to Play internal testing with `scripts/upload_aab_internal.py`.
* A signed release APK (79.2 MB) attached to GitHub Release [v0.2.14+103](https://github.com/RoeeIlouz/ROCIs-Tasks/releases/tag/v0.2.14%2B103); web deployed to https://rocis-todo.web.app.

## FullCalendar Performance & Schedule Visibility & Widget Outline Fixes - 2026-09-12

#### Problems & User Requirements
* The Full Calendar widget was very slow to update after ticking a task.
* ROCIs Schedule classes were missing from the Calendar page.
* The widget's filter buttons had a purple outline instead of the brand red.

#### Solutions Applied
* Why slow: the widget fetched Google events, calendar colors, schedule classes and translations one after another, with no time limits.
* Why missing: the calendar only got the signed-in user once when the screen opened, so if sign-in finished later it never knew the user. Turning the schedule on didn't load it. Single schedule classes showed as an empty box in month view. The widget saved the schedule setting under the wrong name.
* The widget now fetches everything at the same time, keeps results for 5 minutes, and gives Google 5 seconds at most.
* The calendar follows sign-in changes, loads the schedule when it is turned on, shows classes for a year either side, and shows class titles in month view.
* The outline is now brand red (#EF3842).
* **Technical:** `Future.wait` and 5-minute caches in `CalendarService`, `ScheduleFirestoreService`, `FullCalendarWidgetService`; `AuthService` injected into `CalendarProvider` (`authStateChanges`), fallback `FirebaseAuth.instance.currentUser`; `markerBuilder` in `calendar_screen.dart`; `full_calendar_show_rocis` vs `full_calendar_show_schedule`; `#6366F1` replaced in `widget_filter_button_active_bg.xml` and `widget_pill_bg.xml`.

#### Testing
* Tested: `flutter analyze` (0 issues), 338 of 338 tests passing.

## ROCIs Schedule Sync & Calendar Theming Consolidation - 2026-09-12 (0.2.14+102)

#### Problems & User Requirements
* ROCIs Schedule university classes didn't appear in the Calendar page or the Full Calendar widget.
* Google calendar colors could be changed in two different places, which fought each other.

#### Solutions Applied
* Why: ROCIs Tasks and ROCIs Schedule are separate Firebase projects, so the same Google user has a different account ID in each, and looking up the ROCIs Tasks ID in ROCIs Schedule found nothing. The widget never asked for schedule classes and had no schedule filter.
* The app looks the schedule account up by ID first and then by Google email.
* The widget shows schedule classes and has a ROCIs Schedule filter chip (visible only with the beta feature turned on).
* Calendar colors are now changed in one place. The filter sheet shows a color dot that opens the coloring sheet, with a hint (in 8 languages).
* **Technical:** `ScheduleFirestoreService._resolveScheduleUserId()` (`where('email', isEqualTo: ...)`); `FullCalendarWidgetService.dart` merges `SyncedScheduleEvent`s; `FullCalendarWidgetProvider.kt` `widget_filter_rocis` behind `beta_schedule_integration`, `ACTION_FILTER_ROCIS`; `CalendarFilterSheet` and `CalendarColoringSheet`; ARB key `calendarColorThemingHint`.

#### Testing
* Tested: `flutter analyze` (0 issues), 338 of 338 tests passing, including new tests in `synced_schedule_event_test.dart`.

## FullCalendar Home Widget Month Navigation Fix - 2026-09-12

#### Problems & User Requirements
* Tapping the month arrows on the Full Calendar widget changed the month name but kept the old month's dates.

Story: What did you see when the month name changed but the dates didn't? Did you think the widget was frozen?

#### Solutions Applied
* Why: the widget drew its days from the last saved month and never worked them out itself. A month with no tasks or events was never saved, so the old month stayed. And the month change was announced before it was saved.
* The widget now works out each month's 42 days itself and lays saved events onto the right dates.
* Empty months are saved for months other than the current one (the current month keeps its protection against being wiped while offline). The month is saved before the background update starts, and is passed in the update link. Switching months clears the selected day.
* **Technical:** `FullCalendarWidgetFactory.onDataSetChanged()` builds the grid from `PREF_OFFSET` like `MonthAgendaWidgetService`; `full_calendar_grid_data` indexed by `yyyy-MM-dd`; `full_calendar_offset`; `?offset=$newOffset` read by `BackgroundHandler`; `full_calendar_selected_date` cleared; `editor.apply()` before `backgroundIntent.send()`.

#### Testing
* Tested: `flutter analyze` (0 issues), 333 of 333 tests passing.

## ROCIs Schedule Synergy Integration & v0.2.14+101 Release - 2026-09-12 (0.2.14+101)

#### Problems & User Requirements
* Connect ROCIs Tasks with ROCIs Schedule, the sister app for university timetables.

#### Solutions Applied
* A hidden beta: tapping the version 5 times in About unlocks "ROCIs Schedule Synergy (Beta)". A "ROCIs Ecosystem" section in Settings opens ROCIs Schedule and shows sync status.
* University classes show in the calendar next to device calendar events, with a "ROCIs Schedule" filter. Class cards show a school icon, course number, time, room and an "Open in ROCIs Schedule" button.
* ROCIs Schedule can open ROCIs Tasks with a new task filled in (title, notes, due date, priority).
* At first this was Pro only, with Pro badges and the paywall. (It was made free on 2026-09-15.)
* **Technical:** `ScheduleFirestoreService` on the secondary `rocis-schedule` Firebase app; `CalendarProvider`, `CalendarFilterSheet`, `CalendarScreen` (`SyncedScheduleEvent` cards); `rocistasks://add_task` handled in `HomeScreen` and `AddTaskScreen`; `SubscriptionService.isPremium` gating.

#### Testing
* Not recorded. Version 0.2.14+101 in `pubspec.yaml`, `app_config.dart` and the CHANGELOG.

## Version Revert & Glassmorphic Category/Event Hue Tinting - 2026-09-11

#### Problems & User Requirements
* The version had been raised to 0.2.14+100 without need and was set back to 0.2.13+99.
* With the glass theme on, task cards and calendar events used the app's main color instead of their category or calendar color.

#### Solutions Applied
* The version was set back in `pubspec.yaml`, `app_config.dart` and the CHANGELOG.
* With the glass theme on, task cards, board cards and Google Calendar events get a light tint (12 to 18%) of their category or calendar color. With it off, they keep the plain card color.
* **Technical:** new `tintColor` on `GlassContainer`, passed by `TaskTile`, `_MaskedPrivateTaskTile`, `CalendarScreen` and `KanbanCard`.

#### Testing
* Tested: `flutter analyze` (0 issues), 332 of 332 tests passing.

## Non-Glassmorphic Surface Styling & Category Stripe Alignment - 2026-09-11

#### Problems & User Requirements
* With the glass theme off (a choice on phones, always off on the web), calendar events were filled with a strong solid color and board cards with their full category color.
* Custom borders were thrown away in that mode.

#### Solutions Applied
* Calendar events and board cards now sit on the same plain card color as task cards, with a thin border in their calendar or category color.
* Board cards get a thin colored stripe on the left to show the category.
* Custom borders are kept in every mode, and the selected background is softer.
* **Technical:** `GlassContainer` keeps the caller's `border`; selection fallback `primary.withValues(alpha: 0.12)`; `isSelected: false` in [lib/features/calendar/presentation/screens/calendar_screen.dart](../lib/features/calendar/presentation/screens/calendar_screen.dart); `color: categoryColor` removed and a 3.5 px stripe added in [lib/features/tasks/presentation/widgets/kanban/kanban_card.dart](../lib/features/tasks/presentation/widgets/kanban/kanban_card.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 325 of 325 tests passing.

## Version 0.2.14+100 Release & Deployment Pipeline - 2026-09-11 (0.2.14+100, Internal Testing)

#### Problems & User Requirements
* Release the UI/UX overhaul, the board changes and the widget updates.

#### Solutions Applied
* Version 0.2.14+100 in `pubspec.yaml` and `app_config.dart`; CHANGELOG updated.
* The build failed at first because the local Flutter (3.44.9) and Shorebird's Flutter (3.47.2) didn't match; clearing stale build hooks fixed it.
* Shorebird release (70.5 MB) uploaded to Play internal testing; a signed APK (86.1 MB) attached to GitHub Release [v0.2.14+100](https://github.com/RoeeIlouz/ROCIs-Tasks/releases/tag/v0.2.14%2B100).
* The same day the version was set back to 0.2.13+99 (see "Version Revert" above).

#### Testing
* Tested: `flutter analyze` (0 issues), 325 of 325 tests passing.


## Mobbin UI/UX Optimization: Phase 4 (Android Home Screen Widgets Visual Overhaul) - 2026-09-11

#### Problems & User Requirements
* The home screen widgets looked dated next to well-designed apps collected on Mobbin (Amie, Linear): harsh solid backgrounds, sharp corners and flat buttons.
* Rule for the work: widgets can only use the few layout types Android allows in widgets, and every existing ID, view type and tap action had to keep working.

#### Solutions Applied
* Widgets got rounder corners (24 dp, like Android 14/15 launchers), a dark translucent background with a thin light border, floating rounded cards for each row, round see-through navigation buttons, and a translucent pill for buttons that used to be solid grey.
* Task and board rows have a thin rounded category strip, a larger round checkbox and bolder titles. The agenda, timeline, month, Up Next and Full Calendar widgets got the same buttons and dividers.
* Filter buttons switched from coral to the indigo accent. (The next day this was reversed to brand red; see "FullCalendar Performance & Schedule Visibility & Widget Outline Fixes", 2026-09-12.)
* **Technical:** drawables [widget_background.xml](../android/app/src/main/res/drawable/widget_background.xml), [widget_background_glass.xml](../android/app/src/main/res/drawable/widget_background_glass.xml), [widget_background_dark.xml](../android/app/src/main/res/drawable/widget_background_dark.xml), [widget_background_light.xml](../android/app/src/main/res/drawable/widget_background_light.xml), [widget_card_bg.xml](../android/app/src/main/res/drawable/widget_card_bg.xml), [widget_nav_icon_bg.xml](../android/app/src/main/res/drawable/widget_nav_icon_bg.xml), [widget_pill_bg.xml](../android/app/src/main/res/drawable/widget_pill_bg.xml), [widget_filter_button_active_bg.xml](../android/app/src/main/res/drawable/widget_filter_button_active_bg.xml), [widget_button_bg.xml](../android/app/src/main/res/drawable/widget_button_bg.xml); layouts [widget_task_item.xml](../android/app/src/main/res/layout/widget_task_item.xml), [widget_kanban_item.xml](../android/app/src/main/res/layout/widget_kanban_item.xml), `widget_today_agenda_layout.xml`, `widget_today_agenda_item.xml`, [widget_timeline_agenda_layout.xml](../android/app/src/main/res/layout/widget_timeline_agenda_layout.xml), [widget_timeline_event_item.xml](../android/app/src/main/res/layout/widget_timeline_event_item.xml), [widget_month_agenda_layout.xml](../android/app/src/main/res/layout/widget_month_agenda_layout.xml), [widget_up_next_layout.xml](../android/app/src/main/res/layout/widget_up_next_layout.xml), [widget_full_calendar_layout.xml](../android/app/src/main/res/layout/widget_full_calendar_layout.xml).

#### Testing
* Tested: all 12 tests in [test/widget_data_serialization_test.dart](../test/widget_data_serialization_test.dart); `flutter analyze` (0 issues); 325 of 325 tests passing.
* Not recorded: whether the new look was checked on a device.

## Mobbin UI/UX Optimization: Phase 5 (Kanban Board View Evolution) - 2026-09-11

#### Problems & User Requirements
* On the web and desktop, you had to hold the mouse for half a second before a board card would drag, which felt slow next to Linear or Trello.
* Adding a card to a board column meant opening the full task screen.
* While dragging, nothing showed where the card would land.
* Board cards didn't have the new bouncing checkbox or the subtask progress pill.

#### Solutions Applied
* With a mouse (web, Windows, macOS, Linux), cards drag immediately; on touch screens they still need a long press so scrolling keeps working. The dragged card tilts slightly.
* Each column has a "+" button and an inline "new card" box (Enter to add, or expand to the full screen). Works in the Status, Priority and Category boards.
* A glowing slot shows where a dragged card will land.
* Cards use the bouncing checkbox, and the subtask pill shows a small progress bar, or "✓ N/N" in green when all are done.
* **Technical:** `Draggable<Task>` on desktop and web, `LongPressDraggable<Task>` on mobile in [kanban_card.dart](../lib/features/tasks/presentation/widgets/kanban/kanban_card.dart); [bouncy_checkbox.dart](../lib/shared/ui/widgets/bouncy_checkbox.dart); `onInlineAddTask` in [kanban_column.dart](../lib/features/tasks/presentation/widgets/kanban/kanban_column.dart) and [kanban_board_view.dart](../lib/features/tasks/presentation/widgets/kanban/kanban_board_view.dart).

#### Testing
* Tested: [kanban_board_test.dart](../test/features/tasks/presentation/widgets/kanban_board_test.dart) (6 of 6, including inline add and the subtask pill); `flutter analyze` (0 issues); 325 of 325 tests passing.

## Mobbin UI/UX Optimization: Phase 6 (Micro-Interactions, Haptics & Delight) - 2026-09-11

#### Problems & User Requirements
* Ticking a checkbox felt flat: no bounce, no sparkle, no vibration pattern.
* Finishing the last subtask wasn't marked in any way.
* When every task for the day was done, the screen showed the generic "No tasks yet" message instead of celebrating, as apps like Amie and Things 3 do.

#### Solutions Applied
* The checkbox now bounces, vibrates twice (strong then light) and throws a small sparkle burst.
* When all subtasks are done, the progress bar turns green with "✓ All done", and the last tick vibrates twice.
* When you've finished all of today's tasks, the list shows "All done for today! 🎉" with a count of what you completed.
* **Technical:** [celebration_particle_burst.dart](../lib/shared/ui/widgets/celebration_particle_burst.dart) (`CustomPainter`, `CelebrationParticleBurst.triggerAt`); [bouncy_checkbox.dart](../lib/shared/ui/widgets/bouncy_checkbox.dart) (`heavyImpact` then `lightImpact`) used in [task_tile.dart](../lib/features/tasks/presentation/widgets/task_tile.dart); [task_list_screen.dart](../lib/features/tasks/presentation/screens/task_list_screen.dart) with ARB keys `allCaughtUpToday`, `allCaughtUpSubtitle`.

#### Testing
* Tested: [celebration_particle_burst_test.dart](../test/shared/ui/celebration_particle_burst_test.dart) (3 tests); older tests fixed for missing mock stubs; `flutter analyze` (0 issues); 323 of 323 tests passing.

## Mobbin UI/UX Optimization: Phase 3 (Web & Desktop Workspace Evolution) - 2026-09-11

#### Problems & User Requirements
* On the web and desktop, everything needed the mouse; there was no command menu or keyboard shortcuts.
* The workspace had no compact view and no quick way to add a task.
* The task inspector was a form with a "Save Changes" button instead of a panel that saves as you type.

#### Solutions Applied
* A command menu (Ctrl+K or ⌘K) with arrow keys, Enter and Esc, searching actions, tasks and categories.
* Shortcuts: C adds a task, / opens search, 1 to 5 switch tabs, Esc closes or clears.
* Sidebar tabs show live task counts.
* A quick-add bar at the top adds tasks to Today with Enter, and a button switches between comfortable and compact cards.
* The inspector edits the title and notes in place, has clickable rows for status, due date, priority and categories, a subtask checklist with inline add, and saves automatically (0.6 seconds after you stop typing) with a "Saved" label.
* **Technical:** [command_palette_dialog.dart](../lib/features/home/presentation/widgets/command_palette_dialog.dart); shortcuts and inspector in [web_home_screen.dart](../lib/features/home/presentation/screens/web_home_screen.dart) (`_buildSidebarTab`).

#### Testing
* Tested: [command_palette_test.dart](../test/features/home/command_palette_test.dart) (3 tests); `flutter analyze` (0 issues); 320 of 320 tests passing.

## Mobbin UI/UX Optimization: Phase 1 (Tokens & Glassmorphism) & Phase 2 (Mobile Overhaul) - 2026-09-11

#### Problems & User Requirements
* Task cards could only be swiped one way (to delete); completing a task meant tapping a small checkbox off to the side; subtasks were listed in a long column.
* Adding a task opened a full-screen form, which slowed down quick capture.
* Glass card borders needed finer contrast.

#### Solutions Applied
* Swipe a task right to complete (or un-complete) it, with a green background and a vibration; swipe left to delete.
* The check circle is centered and easier to hit; cards use the Outfit font; subtasks show a compact progress bar (like "3/5").
* A new quick-add sheet sits above the keyboard and reads what you type: it turns dates, categories and priorities into chips you can remove with one tap. It has Today, Tomorrow, date, priority and category buttons, and "More Options" opens the full screen. Tap "+" for quick add; long-press it for the full screen. The calendar's empty day opens quick add with that date.
* Glass borders got finer, and tap targets are at least 48 dp.
* **Technical:** [glass_container.dart](../lib/shared/ui/widgets/glass_container.dart) (border opacity 0.12 dark, 0.08 light); `Dismissible` with `DismissDirection.horizontal` in [task_tile.dart](../lib/features/tasks/presentation/widgets/task_tile.dart); [quick_add_task_bottom_sheet.dart](../lib/features/tasks/presentation/widgets/quick_add_task_bottom_sheet.dart); [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart) (`_buildNavItem`); [calendar_screen.dart](../lib/features/calendar/presentation/screens/calendar_screen.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 317 of 317 tests passing.

## Android Widget Idle Persistence, Calendar Color Overhaul & v0.2.13+99 Release - 2026-09-11 (0.2.13+99, Internal Testing)

#### Problems & User Requirements
* Home screen widgets went blank (no tasks, no events) after the phone sat idle overnight.
* Each Google sub-calendar (work, school, personal) couldn't have its own color, and Google's own colors couldn't be kept.
* Color pickers only offered a fixed list.

Story: How many mornings did you wake up to blank widgets before this fix? What did you think was going on?

#### Solutions Applied
* Why the widgets went blank: calendar events lived only in the running app's memory, which the widgets' background process couldn't see; the task storage could stay locked and time out; and the widgets had nothing saved to fall back on.
* Calendar events are now saved on the phone after every sync and read from there when memory is empty. Task reads retry if storage is locked. The widgets fall back to their last saved snapshot.
* Each sub-calendar can have its own color, and the new color picker has preset colors plus a custom picker with hex input and an opacity slider. It's used for calendars, categories and the app accent.
* **Technical:** Hive cache `calendar_events_cache` in [calendar_service.dart](../lib/core/services/calendar_service.dart), read by [full_calendar_widget_service.dart](../lib/features/home/services/full_calendar_widget_service.dart) and [month_widget_service.dart](../lib/features/home/services/month_widget_service.dart); `readTasksSafelyWithRetry` in [local_task_source.dart](../lib/features/tasks/data/datasources/local_task_source.dart) and [task_widget_service.dart](../lib/features/tasks/services/task_widget_service.dart); [calendar_color_service.dart](../lib/core/services/calendar_color_service.dart); [app_color_picker_sheet.dart](../lib/shared/ui/widgets/app_color_picker_sheet.dart); [calendar_coloring_sheet.dart](../lib/features/calendar/presentation/widgets/calendar_coloring_sheet.dart).

#### Testing
* Not recorded.
* Released as 0.2.13+99: Shorebird release uploaded to Play internal testing with release notes; APK on GitHub Release `v0.2.13+99`.

## Landing Page Academic Planner Overhaul, PWA Offline Engine & Google Calendar RFC 5545 Audit - 2026-09-07 (0.2.13+98, Internal Testing)

#### Problems & User Requirements
* The website's text listed features instead of what students get out of it, the preview showed 66% for 2 of 3 tasks done (should be 67%), and there was no way to try the app before signing up.
* The web app (PWA) wasn't set up well for installing and offline use, offline changes could be lost, and nothing showed whether you were offline, syncing or synced.
* Google Calendar all-day events showed on an extra day, the same event could appear twice (from the phone calendar and from Google), and a rejected Google token was reused again and again.

Story: Who noticed all-day events taking two days? How long had it been like that?

#### Solutions Applied
* Website: a new student-focused headline ("Turn academic deadlines into a realistic daily plan"), a 3-step "how it works", and a demo that reads a typed task, suggests subtasks and carries it into web sign-up. The preview shows 67%.
* Web app: a better install manifest; the loading screen hides on Flutter's first-frame event; offline changes wait in a queue that retries with growing delays and merges subtask edits; a sync badge in the top bar.
* Calendar: all-day events end at the right midnight, duplicate events are removed, and a rejected token is thrown away.
* A broken git index (an empty file) was rebuilt during the release.
* **Technical:** site repo `ROCIsApp.github.io`; `web/manifest.json`, removed `web/flutter_bootstrap.js`, `flutter-first-frame` event in `web/index.html`; `OfflineWriteQueueService`, `TaskConflictResolver`, `SyncStatusBadge`; `CalendarProvider` (removed `event.allDay != true` from the day loop), `_deduplicateEvents`; `invalidateToken`, `handleTokenRevokedOrExpired` in `GoogleOAuthManager`, `AuthService`, `CalendarService`.

#### Testing
* Not recorded.
* Released as 0.2.13+98: Shorebird release (70.2 MB) to Play internal testing; signed APK (74.5 MB) on GitHub Release `v0.2.13+98`; both repos synced (private `main`, public `Public` branch).

## Telegram Bot Interactive On-Demand Drafting & RAS (ROCI's AI System) Integration - 2026-09-06

This is about the marketing bot that lived in this repo at the time (`scripts/marketing_bot/`), not the app.

#### Problems & User Requirements
* The marketing bot only posted in batches every 6 hours or when run by hand; there was no way to ask it for a post from Telegram.
* When posting to several networks (Bluesky, X, Mastodon, Threads and others), the user wanted one "approve all" button and per-network buttons, plus regenerate and cancel.
* Posts weren't based on real app numbers. The request: connect to RAS (ROCI's AI System) running locally, and fall back to git history and the version file when it is off.

#### Solutions Applied
* The bot listens in Telegram for commands: `/draft <platform> <topic>`, `/status`, `/analytics`, `/launchkit` (Show HN and Product Hunt cards), `/ras` and `/help`.
* Draft cards have Approve, Regenerate and Cancel buttons; multi-network cards add "Approve & Post All" and one button per network. Only allowed Telegram users can use the bot.
* The bot reads live app numbers (daily and monthly users, crash-free rate, sync speed) from RAS, waiting at most 2 seconds; if RAS is off it uses the version from `pubspec.yaml` and recent commits.
* **Technical:** `ras_client.py` (`http://localhost:3000`, `/api/tasks/telemetry`, `/api/gemini/stream`); `telegram_listener.py` (`/getUpdates` long polling, callbacks `approve`, `reject`, `regen`, `approve_all`, `approve_single`, `reject_all`; `TELEGRAM_ALLOWED_USERS`/`TELEGRAM_CHAT_ID`); `poster.py` `publish_single_post`; `telegram_bot.py` cards.

#### Testing
* Tested: 17 new tests in `scripts/marketing_bot/tests/test_ras_and_listener.py`; 60 of 60 bot tests passing.

## Google Calendar Subcalendar Custom Coloring & Unified Expandable Color Picker - 2026-09-05

#### Problems & User Requirements
* All Google Calendar events had one color, even though they came from different calendars (Personal, Work, School, Family), and there was no way to use Google's own calendar colors.
* Every color choice in the app was a fixed set of swatches: no hex code, no transparency, no full color range.

#### Solutions Applied
* Each Google calendar can have its own color. The app uses your choice first, then the calendar's own color, then Google blue (#4285F4). "Reset" goes back to Google's color. Widgets use the same colors.
* A new color picker with preset swatches and an "expand" option: hue, saturation and brightness sliders, opacity (20% to 100%), hex input, a live preview and an optional reset.
* It's used for calendar colors, categories, the app accent and widget highlights.
* 8 new strings in all 8 languages.
* **Technical:** `CalendarColorService` (`calendar_subcal_color_<calendarId>`, `getEffectiveSubcalendarColor`, `setSubcalendarColor`, `resetSubcalendarColor`, `calendar_subcal_colors` sent to HomeWidget); `CalendarService.getCalendarColors()`; [app_color_picker_sheet.dart](../lib/shared/ui/widgets/app_color_picker_sheet.dart); `calendar_coloring_sheet.dart`, `calendar_filter_sheet.dart`, `calendar_screen.dart`, `categories_screen.dart`, `settings_screen.dart`, `widget_customization_screen.dart`.

#### Testing
* Tested: `test/core/services/calendar_color_service_test.dart` (5 of 5), calendar screen tests (2 of 2), `flutter analyze` (0 issues).


## Android Homescreen Widgets Internationalization, Dynamic Formatting & Localization Architecture - 2026-09-03 (0.2.12+96)

#### Problems & User Requirements
* Home screen widgets stayed partly in English whatever the app language:
  * The month title was saved in English ("August 2026") and the widget preferred that saved text over formatting it itself.
  * Hebrew was never recognized: Android reports Hebrew with the old code "iw", and the widgets only looked for "he".
  * Weekday letters were wrong in Hebrew (six columns of "י" and one "ש") and Arabic (every day "ا"), because the widget took the first letter of each day's full name.
  * Dates were in English order ("Thu, Sep 3" style) even in other languages.
  * The Month Agenda weekday headers were never set, so they stayed "S M T W T F S".
  * Filter buttons, board column titles, task widget buttons, quick action labels and empty messages were all English.
  * When the app followed the phone's language, it never told the widgets which language that was.

Story: Who noticed the widgets showing six "י" columns in Hebrew? What did it look like on your home screen?

#### Solutions Applied
* The widgets treat "iw" as Hebrew, use proper one-letter weekday names for Hebrew, Arabic, Hindi, Spanish, French, German, Swedish and English, and format dates and month titles the way each language writes them.
* All widget labels and empty messages are translated into the 8 app languages, and the Month Agenda weekday headers are filled in.
* The app saves the month title in the chosen language and always tells the widgets the current language, including when following the phone.
* **Technical:** `WidgetLocaleHelper.kt` (`getNormalizedLanguage` maps `iw`→`he`, `in`→`id`, `ji`→`yi`; `getMonthYearTitle`, `getDateTitle` with `DateFormat.getBestDateTimePattern`); providers [FullCalendarWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/FullCalendarWidgetProvider.kt), [MonthAgendaWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/MonthAgendaWidgetProvider.kt) (`widget_day_h0`..`h6`), `TodayAgendaWidgetProvider.kt`, [TimelineAgendaWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/TimelineAgendaWidgetProvider.kt), [TaskWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/TaskWidgetProvider.kt), [KanbanWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/KanbanWidgetProvider.kt), [QuickActionWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/QuickActionWidgetProvider.kt), [UpNextWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/UpNextWidgetProvider.kt); `DateFormat('MMMM yyyy', localeCode)` in [full_calendar_widget_service.dart](../lib/features/home/services/full_calendar_widget_service.dart) and [month_widget_service.dart](../lib/features/home/services/month_widget_service.dart); `_getAppLanguage()` in [widget_data_service.dart](../lib/core/services/widget_data_service.dart); `app_language` saved in [theme_service.dart](../lib/shared/ui/theme/theme_service.dart).

#### Testing
* Tested: the Android Kotlin build (`compileReleaseKotlin`) succeeds; `flutter analyze` (no issues); 296 of 296 tests passing.
* Not recorded: whether the widgets were checked in each language on a device.

## Task Counter Notification Restored - 2026-09-03 (0.2.12+96)

This entry was inside the previous one in the old file; its version comes from commit `e74aebb` ("persistent task counter notification restoration").

#### Problems & User Requirements
* The ongoing "tasks left" notification in the status bar didn't appear, or disappeared, and after a restart it stayed empty until you changed a task.

Story: How long had the counter notification been missing before you noticed? Did you rely on it day to day?

#### Solutions Applied
* Why: the colored chart picture was used as the small status-bar icon, which Android only accepts as a plain one-color shape, so Android rejected the whole notification. The error was swallowed and reported as success, so the app's backup notification never ran. The "add" button used the wrong picture, the notification was cancelled right before being posted (which caused flicker), the channel was set to "high importance" with sound and vibration, and at startup the app deliberately didn't post it.
* The status-bar icon is now a plain number (sized for 1, 2 or 3+ digits) and the chart is the large picture beside it.
* A new quiet channel (low importance, no sound, light or vibration) replaces the old one.
* The app checks the Android 13+ notification permission. If the custom notification fails, a simpler one is shown; if that fails too, the error goes back to the app, which uses its own backup.
* The counter is posted when the app starts and after the phone restarts.
* **Technical:** [NotificationHelper.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/NotificationHelper.kt) (`createCountBitmap`, `setLargeIcon`, fallback to `NotificationCompat.Builder` with `R.mipmap.launcher_icon`, `POST_NOTIFICATIONS` check, channel `rocis_tasks_persistent_v6` replaces `v5`); `MainActivity.kt` returns `result.error(...)`; [notification_service.dart](../lib/core/services/notification_service.dart); `_updateWidgets(showNotification: true)` at startup in [task_provider.dart](../lib/features/tasks/presentation/providers/task_provider.dart).

#### Testing
* Tested: the Android Kotlin build succeeds; `flutter analyze` (no issues); 296 of 296 tests passing.

## Google Sign-In Silent Background Token Refresh & Identity Persistence Architecture - 2026-09-03

#### Problems & User Requirements
* On Android, a Google account picker could pop up on every app launch.
* While the app synced in the background, a Google permission screen could pop up over whatever you were doing.
* After the app was closed, it forgot which Google account was signed in, so Google couldn't renew access quietly and the app wrongly showed it as expired.

Story: Where were you when the Google permission screen popped up in the middle of using the app? How often did it happen?

#### Solutions Applied
* The app saves the Google account email and ID when you sign in or link Google Tasks.
* Tokens are renewed 5 minutes early (at 50 minutes), during normal requests.
* Background renewal never shows any screen. It asks Google Play Services quietly for the saved account; if that fails, the app just shows the "Google Tasks Disconnected — Reconnect" banner.
* Startup on the phone no longer runs the step that opened the picker.
* Signing out clears the saved tokens and account from Google Play Services too.
* **Technical:** `saveGoogleUserIdentity` (`google_user_email`, `google_user_id`) in [google_oauth_manager.dart](../lib/core/services/auth/google_oauth_manager.dart) and [auth_service.dart](../lib/core/services/auth_service.dart); `cacheGoogleAccessToken()` 50-minute expiry; `_performSilentTokenRefresh()` uses `GoogleSignInPlatform.instance.clientAuthorizationTokensForScopes` with `promptIfUnauthorized: false` (removed `authorizeScopes()` and mobile `attemptLightweightAuthentication()`); `signOut()` calls `clearAuthorizationToken()`.

#### Testing
* Tested: new tests in [google_oauth_manager_test.dart](../test/core/services/auth/google_oauth_manager_test.dart) (saving the account, early renewal, sign-out cleanup); `flutter analyze` (no issues); 296 of 296 tests passing.

## Multi-Language Live Screenshot Capture & Play Store Asset Pipeline - 2026-09-03

This entry had a smaller heading inside the previous one in the old file; it is its own piece of work.

#### Problems & User Requirements
* Store screenshots came out with mixed languages: the screenshot account synced its sample tasks to the cloud, so French tasks came back into the English session.
* A false "Google Tasks Disconnected" banner showed in the screenshots, because the web app called Google with no token for an email (non-Google) account.
* Store images existed only in English and Hebrew; the other 6 app languages were missing.

#### Solutions Applied
* The screenshot build turns cloud sync off, so each language keeps its own sample tasks.
* Accounts that didn't sign in with Google no longer call Google Calendar or show the Google banner.
* A script captures 8 real web-app screens in each of the 8 languages, and the store images (8 screenshots plus the feature graphic) were made for all 8 store languages. A second test design ("Variant B", leading with widgets) was also made in all 8.
* A script uploads screenshots and store text to Google Play through its API, retrying when Google is busy.
* **Technical:** `disable_cloud_sync` checked in [task_provider.dart](../lib/features/tasks/presentation/providers/task_provider.dart) and set in [main_marketing.dart](../lib/main_marketing.dart); `_getAccessToken()` returns null for non-Google users in [calendar_service.dart](../lib/core/services/calendar_service.dart), `isGoogleUser` check in [auth_service.dart](../lib/core/services/auth_service.dart); `capture_real_flutter_screens.py` (Playwright), `render_playstore_assets.py`, `locales_experiment_b.json`, `upload_to_playstore.py` (Play Developer API v3), `docs/marketing/store_listings_metadata.json`.

#### Testing
* Tested: `flutter analyze` (no issues); the English and Hebrew screenshots were checked by eye (no banner, right language); all 72 baseline and 72 Variant B screenshots plus 8 feature graphics were confirmed present; an upload dry run for all 8 languages.
* The 8 English screenshots and the feature graphic were published to the live Play listing, and the listing was checked.

## Dual Distribution Architecture (Google Play + GitHub Releases) & Zero-Flag Secret Management - 2026-09-03 (0.2.12+95)

#### Problems & User Requirements
* Publish the app both on Google Play and as a download on GitHub Releases, with payments and features working in both.
* Stop having to pass the RevenueCat key by hand on every build, without ever putting secrets in the public repo.

#### Solutions Applied
* Secrets live in a local file that git ignores; a public example file shows its shape, and CI creates the real file from a GitHub secret.
* The app checks which store installed it (2-second limit). Play installs pay through Google Play; GitHub installs pay through Lemon Squeezy, linked to the user's account.
* Both builds contain the same app code, so one Shorebird patch updates Play and GitHub users together.
* Pushing a version tag builds the APK and publishes it to GitHub Releases, and builds the Play bundle as a download.
* **Technical:** [app_secrets.dart.example](../lib/core/config/app_secrets.dart.example), [.gitignore](../.gitignore), [subscription_service.dart](../lib/core/services/subscription_service.dart), [setup_ci_configs.py](../scripts/setup_ci_configs.py); `getInstallerPackageName` (`getInstallSourceInfo`) in [MainActivity.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/MainActivity.kt); `initDistributionChannel()` in [app_config.dart](../lib/core/config/app_config.dart), called from [app_initializer.dart](../lib/core/services/app_initializer.dart); [paywall_screen.dart](../lib/features/premium/presentation/screens/paywall_screen.dart); [release.yml](../.github/workflows/release.yml) on `v*` tags.

#### Testing
* Tested: `git check-ignore` confirms the secrets file is ignored; `flutter analyze` (0 issues); 295 of 295 tests passing.

## Autonomous Overnight Chaos QA Audit & Vulnerability Fix Suite - 2026-09-03

#### Problems & User Requirements
* Run an automated overnight test of the app with a separate test account: random user actions, extreme values, odd screen sizes and parallel actions. Fix what it finds.

Story: What was it like to wake up to the overnight report? Which finding surprised you most?

#### Solutions Applied
* Tapping Save twice quickly created the task twice; Save is now locked while saving. (BUG-01)
* Dragging a board card from "In Focus" to "To Do" snapped back. The fix removed the due date on that move and set today at noon when moving into "In Focus". (BUG-02; the removal of the due date was reversed on 2026-09-18 at the user's request.)
* The web layout overflowed on narrow windows; it now uses a slim side rail under 800 px and a full-screen inspector under 600 px. (BUG-03)
* Typing an impossible time (like 25:70) in quick add rolled over to the next day; times are now checked first. (BUG-04)
* A testing toolkit was added: a chaos runner, a screenshot tool for layout glitches at many sizes, 100+ hostile test inputs, and a morning review page.
* **Technical:** `_isSaving` in [add_task_screen.dart](../lib/features/tasks/presentation/screens/add_task_screen.dart); `clearDueDate: true` and `todayNoon` in [kanban_board_view.dart](../lib/features/tasks/presentation/widgets/kanban/kanban_board_view.dart); `LayoutBuilder` in [web_home_screen.dart](../lib/features/home/presentation/screens/web_home_screen.dart); bounds check in [nlp_service.dart](../lib/features/tasks/services/nlp_service.dart); `SKILL.md`, `ruthless-qa-tester.md`, `chaos_runner.py`, `visual_snapper.py`, `payloads.json`, `morning_review.html`.

#### Testing
* Tested: `flutter analyze` (0 issues), 295 of 295 tests passing; both Python scripts ran without errors.

## Google Play Store Visual Assets & Video Production with Live Flutter Web Integration - 2026-09-02 (0.2.12+94)

#### Problems & User Requirements
* Make a Play Store set: 8 tall screenshots (1080 × 1920), a feature graphic (1024 × 500), a 16:9 trailer and a 9:16 short.
* Feedback: the typing in the promo videos looked mechanical.
* App issues found along the way: a cramped Settings card, a long new-task form, category badges that did nothing, and no way to sort by time within a day.

#### Solutions Applied
* Videos: the typing scene now types letter by letter with a blinking cursor, chips pop in, and it ends on "Saved in 0.5s". Rendered as a 30-second trailer and a 15-second short.
* Screenshots: 8 slides (tasks, smart add, widgets, board, timeline, categories, offline and privacy, light and dark) re-rendered with fixed spacing.
* The Quick Action widget's text and icon colors are set properly, and the board widget counts toward the free widget limit.
* Settings uses a full-width card with a clear button.
* The new-task screen puts the main fields first (title, date, priority, category, description) and folds the rest into "More Options", which opens by itself when editing a task that uses them.
* Tapping a category badge on a task filters the list by that category (tap again to clear).
* A new "Date & Time" sort, in all 8 languages.
* **Technical:** `docs/marketing/assets_generator/video_trailer_16_9.html`, `video_shorts_9_16.html`, FFmpeg H.264 output in `docs/marketing/videos/`; screenshots in `docs/marketing/playstore/`; [widget_quick_action_layout.xml](../android/app/src/main/res/layout/widget_quick_action_layout.xml), [QuickActionWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/QuickActionWidgetProvider.kt), [WidgetLimitHelper.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/WidgetLimitHelper.kt); [settings_screen.dart](../lib/features/home/presentation/screens/settings_screen.dart); `selectSingleCategoryFilter` in [task_provider.dart](../lib/features/tasks/presentation/providers/task_provider.dart) and [task_tile.dart](../lib/features/tasks/presentation/widgets/task_tile.dart); `TaskSortOption.dueDateTime` in [task_filter_service.dart](../lib/features/tasks/presentation/providers/helpers/task_filter_service.dart) and [task_sort_filter_sheet.dart](../lib/features/tasks/presentation/widgets/task_sort_filter_sheet.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 294 of 294 tests passing. Version 0.2.12+94.

## Homescreen Widgets Language Synchronization & Mobile Google OAuth Token Refresh - 2026-08-29 (0.2.11+93)

#### Problems & User Requirements
* Changing the app language didn't change the language of the home screen widgets (Full Calendar, Month Agenda, Today Agenda, Timeline).
* On phones, Google Calendar events and Google Tasks disappeared after about 55 minutes.

Story: How did you notice Google events vanishing after about an hour? What did you think was happening?

#### Solutions Applied
* Why: the widgets used the phone's language and fixed English weekday letters, and the app never told them its language. On phones, the app skipped restoring the Google user after a restart, so when the token expired after 55 minutes it couldn't be renewed.
* The widgets now use the app's language for month titles, dates and weekday letters; changing the language redraws them; "All Day", "Today", "Tomorrow" and "No Title" are translated.
* The Google user is restored and tokens are renewed quietly on every platform.
* **Technical:** new [WidgetLocaleHelper.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/WidgetLocaleHelper.kt) (`app_language`, `DateFormatSymbols`) used by [FullCalendarWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/FullCalendarWidgetProvider.kt), [MonthAgendaWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/MonthAgendaWidgetProvider.kt), `TodayAgendaWidgetProvider.kt`; `app_language` saved in [theme_service.dart](../lib/shared/ui/theme/theme_service.dart); `updateAllWidgets()` from [settings_screen.dart](../lib/features/home/presentation/screens/settings_screen.dart); [widget_data_service.dart](../lib/core/services/widget_data_service.dart); removed `if (!kIsWeb) return;` from `_restoreGoogleUser()` in [auth_service.dart](../lib/core/services/auth_service.dart) and [google_oauth_manager.dart](../lib/core/services/auth/google_oauth_manager.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 289 of 289 tests passing. Version 0.2.11+93.

## Automated Marketing Growth Engine & Social Distribution Agent - 2026-08-29

This is about the marketing tools in the repo at the time, not the app.

#### Problems & User Requirements
* Unclear from the code what prompted it; the entry describes building a tool to help promote the app.

#### Solutions Applied
* A command-line tool that drafts posts for Reddit (r/SideProject, r/androidapps, r/productivity, r/androidthemes), X threads and short video scripts from the current features and changelog; posts through a logged-in browser; searches Reddit for people asking for apps like this; and enforces posting limits (a 9:1 ratio of community posts to promotion, and 7 to 14 days between posts in the same subreddit).
* A "growth marketer" agent role and a `/market` workflow.
* **Technical:** `growth_engine.py` (`--generate`, `--post`, `--login`, `--scan-reddit`, `--schedule`), drafts in `docs/marketing/drafts/`, `docs/MARKETING_SCHEDULE.md`, `growth-marketer.md`, `market.md`.

#### Testing
* Not recorded.


## Settings Page Copyable Firebase User ID Integration - 2026-08-29

#### Problems & User Requirements
* Unclear from the code what prompted it. The change shows the user's account ID in Settings so it can be copied (useful for support).

#### Solutions Applied
* Settings shows "UID: ..." under your email. Tapping it copies the ID, with a light vibration and a "Copied" message.
* **Technical:** account `ListTile` in [settings_screen.dart](../lib/features/home/presentation/screens/settings_screen.dart) (`Clipboard.setData`, `HapticFeedback.lightImpact`, `l10n.copiedToClipboard`).

#### Testing
* Tested: [settings_screen_test.dart](../test/features/home/settings_screen_test.dart) (account display, tap to copy, guest mode); `flutter analyze` (0 issues); 289 of 289 tests passing.

## Mobile Calendar Direct Google REST API + Device Calendar Merged Architecture - 2026-08-29

#### Problems & User Requirements
* On phones, Google Calendar events could stop loading when the Google token expired.
* Some users saw no events at all: an earlier session had saved an empty list of chosen calendars, and the app never chose any again.

Story: How did you find the saved empty calendar list? Were you staring at an empty calendar for a while?

#### Solutions Applied
* The phone can renew an expired Google token quietly while loading events, but still never shows an account picker at launch.
* An empty saved choice is ignored; if no calendar is chosen, all available calendars are chosen and saved.
* Phones now load events both from Google directly and from the phone's own calendar, merged without duplicates. A "Sync Device Calendar" button asks for permission and reloads.
* **Technical:** `_performSilentTokenRefresh()` without the `kIsWeb` gate in [google_oauth_manager.dart](../lib/core/services/auth/google_oauth_manager.dart) (startup suppression kept in `_restoreGoogleUser()`); `loadFilters()` and `loadEvents()` with `full_calendar_selected_ids` in [calendar_provider.dart](../lib/features/calendar/presentation/providers/calendar_provider.dart); Google REST plus `DeviceCalendarPlugin` in [calendar_service.dart](../lib/core/services/calendar_service.dart); button in [calendar_screen.dart](../lib/features/calendar/presentation/screens/calendar_screen.dart) and [calendar_filter_sheet.dart](../lib/features/calendar/presentation/widgets/calendar_filter_sheet.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 287 of 287 tests passing.

## Mobile Google Calendar Direct API Integration & Scopes Unification - 2026-08-29

#### Problems & User Requirements
* Phone users who signed in with Google but didn't sync Google Calendar to their Android calendar saw no calendars and no events.

#### Solutions Applied
* Why: on phones the app asked Google only for Tasks access, not Calendar, and it only read Google Calendar directly on the web.
* Phones and web now ask for the same Google access (email, Tasks, Calendar read and events), and phones read Google Calendar directly when signed in, merged with the phone's calendars if allowed.
* **Technical:** `googleTasksScopes` in [google_oauth_manager.dart](../lib/core/services/auth/google_oauth_manager.dart) (`email`, `tasks`, `calendar.readonly`, `calendar.events`); `kIsWeb` gate removed in [calendar_service.dart](../lib/core/services/calendar_service.dart). This reverses part of "Mobile Auth Reprompt Elimination" (2026-08-27), which had limited phones to Tasks access.

#### Testing
* Tested: updated [google_oauth_manager_test.dart](../test/core/services/auth/google_oauth_manager_test.dart) and [calendar_service_test.dart](../test/core/services/calendar_service_test.dart); `flutter analyze` (0 issues); 287 of 287 tests passing.

## Ghost "Unnamed" Google Calendar Sanitization & Display Name Resolution - 2026-08-29

#### Problems & User Requirements
* The calendar filter list showed empty "Unnamed" calendars and duplicates.

#### Solutions Applied
* Empty calendar entries with no name and no account are removed, each calendar gets the best name available (its custom name, its title, the account name or its ID), and duplicates are removed.
* **Technical:** `_sanitizeAndFilterCalendars(...)` in [calendar_service.dart](../lib/core/services/calendar_service.dart) (`summaryOverride`, `summary`, `accountName`, `id`); [calendar_filter_sheet.dart](../lib/features/calendar/presentation/widgets/calendar_filter_sheet.dart).

#### Testing
* Tested: new tests in [calendar_service_test.dart](../test/core/services/calendar_service_test.dart); `flutter analyze` (0 issues); 287 of 287 tests passing.

## App Size & Startup Load Times Optimization Suite - 2026-08-29

#### Problems & User Requirements
* Make the app smaller and faster to open. No specific complaint is recorded.

#### Solutions Applied
* About 880 KB of duplicate fonts and an unused icon were removed; only the four font weights in use are bundled.
* Android builds strip more unused code and leftover license files.
* At startup, the task and category storage open at the same time as settings; the time zone is read once instead of twice; the schedule service and subscription check run in the background; the network check can't start twice.
* **Technical:** removed `assets/fonts/`, `Outfit-VariableFont_wght.ttf`, `Outfit.ttf`, `assets/icons/google.svg`; `android.enableR8.fullMode=true`, `android.nonTransitiveRClass=true` in `android/gradle.properties`; `packaging` excludes in `android/app/build.gradle.kts`; `AppInitializer._initHive()` opens `tasksBox` and `categoriesBox` in parallel, `Hive.isBoxOpen` check in `LocalTaskSource._openBoxes()`; `TimezoneService.init()` reuses `tz.local.name`; `unawaited` for `_scheduleService.initialize()` and `_checkSubscriptionStatus()`; `ConnectivityService._isInitialized`.

#### Testing
* Tested: `flutter analyze` (0 issues), 284 of 284 tests passing, the project audit script (`checklist.py`) passes.
* Not recorded: how much faster startup became.

## 4 Core Productivity Features & Codebase Cleanup - 2026-08-29

#### Problems & User Requirements
* The code had 48 errors from duplicated blocks and missing declarations.
* Four features were added (what prompted them is not recorded).

#### Solutions Applied
* The duplicated code was cleaned up and the 48 errors fixed.
* Smart typing in the task title: "!high" for priority, "#tag" for a category, "tonight", "in N days".
* The local database is compacted every 7 days in the background.
* Web keyboard shortcuts: Ctrl+N new task, / search, 1 to 5 tabs, Esc.
* Widgets can be limited to chosen categories.
* **Technical:** [app_initializer.dart](../lib/core/services/app_initializer.dart), [web_home_screen.dart](../lib/features/home/presentation/screens/web_home_screen.dart) (missing `FocusNode`s); [nlp_service.dart](../lib/features/tasks/services/nlp_service.dart), [add_task_screen.dart](../lib/features/tasks/presentation/screens/add_task_screen.dart); compaction in [local_task_source.dart](../lib/features/tasks/data/datasources/local_task_source.dart); [widget_data_service.dart](../lib/core/services/widget_data_service.dart), [widget_customization_screen.dart](../lib/features/home/presentation/screens/widget_customization_screen.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 284 of 284 tests passing, `checklist.py` passes.

## Mobile App Launch Sign-In Reprompt Elimination - 2026-08-29

#### Problems & User Requirements
* On phones, the app asked the user to choose a Google account on every launch, and sometimes during background sync.

Story: How many launches in a row did you get the account picker before you dug in? Did testers mention it?

#### Solutions Applied
* Why: when the saved Google token had expired (after 55 minutes), startup called a "lightweight sign-in" that, with version 7.2.0 of the Google sign-in package, opens the system account picker on Android. Background sync did the same when the Google user wasn't loaded.
* That call now runs only on the web, where it works silently through browser cookies. On phones the app relies on the saved Firebase session and, when the token has expired, just shows the in-app "Reconnect" banner.
* **Technical:** `attemptLightweightAuthentication()` limited to `kIsWeb` in `AuthService._restoreGoogleUser()` ([auth_service.dart](../lib/core/services/auth_service.dart)) and `GoogleOAuthManager._performSilentTokenRefresh()` ([google_oauth_manager.dart](../lib/core/services/auth/google_oauth_manager.dart)); `isGoogleTasksTokenExpired`.

#### Testing
* Tested: a new test in [google_oauth_manager_test.dart](../test/core/services/auth/google_oauth_manager_test.dart); `flutter analyze` (0 issues); 278 of 278 tests passing.

## Google Cloud Console OAuth Scopes Alignment & Android Homescreen Calendar Widget Spacing - 2026-08-29

#### Problems & User Requirements
* The app asked Google for full Calendar access, more than what was set up in Google Cloud Console.
* The Full Calendar and Month Agenda widget rows were cramped.

#### Solutions Applied
* The app now asks only for the access set up in Google Cloud: read calendars, manage events, Tasks and email.
* Widget day cells are taller (Full Calendar from 52 to 62 dp, Month Agenda from 32 to 36 dp) with a bit more padding and adjusted text sizes.
* **Technical:** removed `https://www.googleapis.com/auth/calendar` in [google_oauth_manager.dart](../lib/core/services/auth/google_oauth_manager.dart); [widget_full_calendar_row.xml](../android/app/src/main/res/layout/widget_full_calendar_row.xml), [widget_full_calendar_layout.xml](../android/app/src/main/res/layout/widget_full_calendar_layout.xml), [widget_month_agenda_row.xml](../android/app/src/main/res/layout/widget_month_agenda_row.xml).

#### Testing
* Tested: a test checks the broad scope isn't requested ([google_oauth_manager_test.dart](../test/core/services/auth/google_oauth_manager_test.dart)); `flutter analyze` (0 issues); 277 of 277 tests passing.

## Startup Load Times & App Size Optimization - 2026-08-28

#### Problems & User Requirements
* The app downloaded its font on startup, which could make text jump; startup also waited on the network for remote settings and the subscription check.

#### Solutions Applied
* The Outfit font is bundled with the app and never downloaded.
* Remote settings start from local defaults and update in the background; the subscription sync, widget setup and notification permission request no longer hold up the first screen; a duplicate subscription start-up was removed.
* Broad "keep everything" rules were removed from the Android code shrinker so it can shrink more.
* **Technical:** `Outfit-Regular/Medium/SemiBold/Bold.ttf` in `assets/fonts/` and `google_fonts/`; `GoogleFonts.config.allowRuntimeFetching = false` in `AppInitializer.initialize()`; `fetchAndActivate()` unawaited in `_initRemoteConfig()`; `syncWithAuthUserId` in `main.dart`; `TaskProvider.init()`; `android/app/proguard-rules.pro`.

#### Testing
* Tested: `flutter analyze` (0 issues), 277 of 277 tests passing.

## FullCalendar Widget Visual Polish, Smart Event Cells & Homescreen Widgets Skill Update - 2026-08-28

#### Problems & User Requirements
* The Full Calendar widget's look didn't match the in-app calendar: plain event labels, a bright white weekday strip, and purple accents.

#### Solutions Applied
* Events inside day cells look like the app's: a light tint of the event color, a colored border and colored text.
* The previous, next, today and add buttons have round glass backgrounds, and the header colors follow the theme.
* The white weekday strip is gone, and all purple in the widgets was replaced by the brand red (#EF3842).
* The project's AI instructions for home screen widgets got a section of rules learned here (for example, never use a plain `<View>` in a widget layout).
* **Technical:** [widget_event_badge_fill.xml](../android/app/src/main/res/drawable/widget_event_badge_fill.xml), [widget_event_badge_stroke.xml](../android/app/src/main/res/drawable/widget_event_badge_stroke.xml), [widget_full_calendar_row.xml](../android/app/src/main/res/layout/widget_full_calendar_row.xml), `FullCalendarWidgetService.kt`; [widget_nav_icon_bg.xml](../android/app/src/main/res/drawable/widget_nav_icon_bg.xml); [widget_full_calendar_layout.xml](../android/app/src/main/res/layout/widget_full_calendar_layout.xml); [widget_filter_button_active_bg.xml](../android/app/src/main/res/drawable/widget_filter_button_active_bg.xml), [widget_pill_bg.xml](../android/app/src/main/res/drawable/widget_pill_bg.xml), [widget_selected_today_background.xml](../android/app/src/main/res/drawable/widget_selected_today_background.xml), [widget_today_background.xml](../android/app/src/main/res/drawable/widget_today_background.xml), [colors.xml](../android/app/src/main/res/values/colors.xml), [values-night/colors.xml](../android/app/src/main/res/values-night/colors.xml); skill `flutter-homescreen-widgets`.

#### Testing
* Tested: `flutter analyze` (0 issues), 277 of 277 tests passing.

## Application Startup Exceptions & Android Widget Fixes - 2026-08-28

#### Problems & User Requirements
* Adding the Full Calendar widget failed with "Couldn't add widget".
* Startup errors: "DotEnv has not been initialized"; a crash when the phone reported its time zone as "GMT"; and a Flutter warning that list items inside glass cards might not show their background or tap ripple.

Story: How did you track down "Couldn't add widget" to a single forbidden tag in the layout?

#### Solutions Applied
* Why the widget failed: Android widgets only allow certain view types, and the layout used plain `<View>` spacers, which Android refuses to build.
* The spacers were replaced with an allowed type, and no `<View>` tags are left in any layout.
* Settings files are only read once they are loaded; an unknown time zone falls back to UTC; glass cards give list items the background they need.
* The Full Calendar widget can draw the month itself before the app has sent any data, and the app updates the widget at startup.
* **Technical:** `<FrameLayout>` instead of `<View>` in [widget_full_calendar_row.xml](../android/app/src/main/res/layout/widget_full_calendar_row.xml) and [widget_full_calendar_day_item.xml](../android/app/src/main/res/layout/widget_full_calendar_day_item.xml) (`InflateException: Class not allowed to be inflated android.view.View`); `dotenv.isInitialized` in [subscription_service.dart](../lib/core/services/subscription_service.dart) and [firebase_config.dart](../lib/core/config/firebase_config.dart); `tz.timeZoneDatabase.locations.containsKey` in [notification_service.dart](../lib/core/services/notification_service.dart); `Material(type: MaterialType.transparency)` in [glass_container.dart](../lib/shared/ui/widgets/glass_container.dart); `generateFallbackCalendar()` in `FullCalendarWidgetService.kt`, [FullCalendarWidgetProvider.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/FullCalendarWidgetProvider.kt), [task_provider.dart](../lib/features/tasks/presentation/providers/task_provider.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 277 of 277 tests passing.

## ROCIs Brand Identity System & `/brand` Workflow - 2026-08-28

#### Problems & User Requirements
* The user asked for the brand colors to match the app icon: a stylized "R" clipboard with a crimson red check mark on a dark slate background.

#### Solutions Applied
* The main brand color became ROCIs Crimson Red (#EF3842), with dark slate surfaces (#2E3138, #1E2026); green, amber, blue and indigo stayed as secondary colors.
* The design token files were regenerated from the brand guide.
* **Technical:** `docs/brand-guidelines.md`, `assets/design-tokens.json`, `assets/design-tokens.css`, `sync-brand-to-tokens.cjs`.

#### Testing
* Not applicable (design files only).

## FullCalendar Android Home Screen Widget Redesign & Loading Fix - 2026-08-28

#### Problems & User Requirements
* The redesigned Full Calendar widget was stuck on "Loading" and never showed the days.
* The user also asked for a better look, following the project's design skills.

Story: How long was the widget stuck on "Loading" before you found the cause?

#### Solutions Applied
* Why: each row built its day cells on the fly inside the widget's list, which Android widgets don't handle well.
* Each week row is now one fixed layout with the week number and 7 days, so the widget loads immediately.
* Design: weekday header and days line up; today has a soft rounded fill and bold number; the selected day has an outline; Sunday is red and Saturday blue; days from other months are faded; small colored dots for events.
* **Technical:** static `widget_full_calendar_row.xml` instead of `RemoteViews.addView()` in `RemoteViewsFactory.getViewAt()`; `FullCalendarWidgetService.kt`, `widget_full_calendar_layout.xml`; weekend colors #EF4444 and #3B82F6.

#### Testing
* Tested: `flutter test` (277 of 277) and `flutter analyze` (0 issues).
* Not recorded: whether the widget was checked on a device after the fix.

## Android Home Screen Kanban Board Widget - 2026-08-27

#### Problems & User Requirements
* Users asked for a home screen widget for the board: see the To Do, In Focus and Done columns, switch between them, complete tasks, and jump to the board in the app.

#### Solutions Applied
* A new Board widget with light, dark, AMOLED and glass themes, column tabs with counts, cards with category strip, due date, priority and a checkbox, and a tap that opens the board.
* Switching columns is worked out and saved by the widget itself before telling the app (a project rule for widgets).
* **Technical:** `KanbanWidgetProvider.kt`, `KanbanWidgetService.kt` (`kanban_data`), `widget_kanban_layout.xml`, `widget_kanban_item.xml`, `kanban_widget_info.xml`, `AndroidManifest.xml`; `WidgetDataService.updateKanbanWidget()` (`column_todo`, `column_infocus`, `column_done`); `kanban_sync` in `background_handler.dart`; `open_kanban` and `task_detail` in `home_screen.dart`.

#### Testing
* Tested: `test/core/services/widget_data_service_kanban_test.dart`; `flutter test` (277 of 277); `flutter analyze` (0 issues).
* Not recorded: whether the widget was checked on a device.

## Interactive Kanban Board View Feature - 2026-08-27

#### Problems & User Requirements
* Users asked for a board view: tasks in columns side by side, moved by drag and drop, on phones and the web.

#### Solutions Applied
* A board with three ways to group: by status (To Do, In Focus = today, overdue or pinned, Done), by priority (High, Medium, Low), or by category (plus Uncategorized). Dropping a card in a column updates the task to match.
* Cards show the category tint, priority, due date and subtasks, and open the task on tap. On phones, cards need a long press to drag so scrolling still works.
* A "Board" tab on the web, and a list/board switch in the phone's top bar.
* New strings in all 8 languages.
* **Technical:** `KanbanCard` (`LongPressDraggable<Task>`), `KanbanColumn` (`DragTarget<Task>`), `KanbanBoardView` in `lib/features/tasks/presentation/widgets/kanban/`; `web_home_screen.dart`, `home_screen.dart`; ARB keys `boardView`, `listView`, `groupBy`, `groupByStatus`, `groupByPriority`, `groupByCategory`, `columnToDo`, `columnInFocus`, `columnDone`, `emptyColumn`, `uncategorized`, `highPriority`, `mediumPriority`, `lowPriority`.

#### Testing
* Tested: `test/features/tasks/presentation/widgets/kanban_board_test.dart` (cards, columns, grouping modes, completing); `flutter test` (276 of 276); `flutter analyze` (0 issues).

## Mobile Auth Reprompt Elimination & Android Navigation Bar Insets Fix - 2026-08-27

#### Problems & User Requirements
* On phones, Google sign-in and permission screens kept popping up at startup and during background sync.
* On Android phones with the 3-button navigation bar, the system bar covered the app's floating bottom bar.

Story: How did you notice the bottom bar hidden under the system buttons? Was it on your own phone?

#### Solutions Applied
* Why the pop-ups: startup and background renewal asked Google for permissions in a way that opens a screen, and phones asked for Calendar access they didn't use (phones read the calendar from the device at that time).
* Phones now ask only for email and Tasks access (the web keeps Calendar), and background renewal only checks quietly, never opening a screen. (Calendar access on phones came back on 2026-08-29; see "Mobile Google Calendar Direct API Integration".)
* The bottom bar and "+" button now sit above the system navigation bar, whether it is 3 buttons or gestures.
* **Technical:** `googleTasksScopes` by platform and removed `authorizeScopes(...)` fallbacks in favor of `authorizationForScopes(...)` in [google_oauth_manager.dart](../lib/core/services/auth/google_oauth_manager.dart) and [auth_service.dart](../lib/core/services/auth_service.dart); `SafeArea(top: false)` instead of `EdgeInsets.only(bottom: 12)` around `bottomNavigationBar` in [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart).

#### Testing
* Tested: new `test/features/home/home_screen_navigation_test.dart` (bar stays clear of 3-button navigation); updated `google_oauth_manager_test.dart`; `flutter test` (272 of 272); `flutter analyze` (0 issues).

## Google Calendar Web Visibility & OAuth Session Fix - 2026-08-22

#### Problems & User Requirements
* On the web, users couldn't see their Google Calendar at all, even after signing in again and granting every permission.

Story: How long did you spend re-signing in before you realized a holiday calendar with a "#" in its name was breaking everything?

#### Solutions Applied
* Why: subscribed calendars with "#" in their ID (for example the Israeli holidays calendar or the contacts birthday calendar) broke the request address, because the browser treats "#" as the start of a page anchor. Google answered with an error, and one failing calendar made the app throw away every event, including the main calendar's, and show the disconnected banner. Separately, the web never restored the Google user, so access couldn't be renewed after the first hour.
* Request addresses are now built safely; a failing extra calendar is skipped with a warning; only a real "not authorized" counts as disconnected; the web restores the Google user and renews access quietly.
* **Technical:** `Uri.https` with query maps for `calendarList`, `events`, `createOrUpdateTaskEvent`, `deleteEvent` in [calendar_service.dart](../lib/core/services/calendar_service.dart) (IDs like `he.israel#holiday@group.v.calendar.google.com`, `addressbook#contacts`); per-calendar 403/404 handling in `CalendarService.getEvents()`; `_restoreGoogleUser()` and `_performSilentTokenRefresh()` in [auth_service.dart](../lib/core/services/auth_service.dart) and [google_oauth_manager.dart](../lib/core/services/auth/google_oauth_manager.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 271 of 271 tests passing.

## R8 / ProGuard Keep Rules Optimization - 2026-08-22

#### Problems & User Requirements
* The Android code shrinker's "keep" rules were too broad, so it couldn't shrink or optimize much.

#### Solutions Applied
* Broad rules that kept the whole app package, all of Flutter, Google Play Services, widget classes and Hive were removed, because the build tools and libraries already keep what they need. Kept: removing log calls from release builds, and silencing warnings for Play Core.
* **Technical:** [proguard-rules.pro](../android/app/proguard-rules.pro); removed `-keep class com.rocisapps.tasks.** { *; }` and `-keep class io.flutter.** { *; }`; kept `-assumenosideeffects class android.util.Log` and `-dontwarn com.google.android.play.core.**`.

#### Testing
* Tested: `flutter analyze` (0 issues), 271 of 271 tests passing, and a release app bundle builds.
* Not recorded: whether the shrunk release build was run on a device.


## App Launch Crash Resolution: SecureStorage Keystore Resilience & QuickActions Drawables - 2026-08-22

#### Problems & User Requirements
* Release builds of the app crashed immediately on launch.

Story: How did you find out release builds crashed on launch? Was it right before a release? What did you check first?

#### Solutions Applied
* Why: reading the encryption key from secure storage could fail (for example after Android's key store was damaged or the app's signature changed), and that error wasn't caught, so startup crashed before the first screen. The home screen shortcuts pointed to icons that didn't exist. And any error or time-out in a secondary service at startup stopped the app from starting at all.
* A broken key store is now reset and a new key is made instead of crashing.
* The missing shortcut icons were added, and shortcut setup can't crash the app.
* Secondary services can fail or time out without stopping startup; the app always reaches its first screen.
* **Technical:** `AndroidOptions(resetOnError: true)` in [encryption_service.dart](../lib/core/services/encryption_service.dart) (`KeyStoreException`/`BadPaddingException` in `_initEncryption()`); [ic_add.xml](../android/app/src/main/res/drawable/ic_add.xml), [ic_delete.xml](../android/app/src/main/res/drawable/ic_delete.xml), [ic_sync.xml](../android/app/src/main/res/drawable/ic_sync.xml); try/catch in [quick_actions_service.dart](../lib/core/services/quick_actions_service.dart); [app_initializer.dart](../lib/core/services/app_initializer.dart) and [main.dart](../lib/main.dart) always call `runApp(const AppRoot())`.

#### Testing
* Tested: `flutter analyze` (0 issues), 271 of 271 tests passing; the Gradle build and a Shorebird release build succeed.
* Not recorded: whether the fixed release build was launched on a device.

## Android Gradle Plugin 9 (AGP 9), Gradle 9.1.0 & Kotlin 2.3.20 Upgrade - 2026-08-22

#### Problems & User Requirements
* Upgrade the Android build tools (no user-visible change).

#### Solutions Applied
* Android Gradle Plugin 9.0.1, Gradle 9.1.0 and Kotlin 2.3.20. Two compatibility switches were left on because some Flutter plugins still use the old build APIs.
* **Technical:** [gradle-wrapper.properties](../android/gradle/wrapper/gradle-wrapper.properties), [settings.gradle.kts](../android/settings.gradle.kts), [build.gradle.kts](../android/build.gradle.kts) (`CommonExtension` instead of `BaseExtension`, `compileSdk = 36`); `android.newDsl=false`, `android.builtInKotlin=false` in `android/gradle.properties`.

#### Testing
* Tested: `./gradlew help` and `./gradlew build --dry-run` succeed; `flutter analyze` (0 issues); 271 of 271 tests passing.

## Side-by-Side Calendar Month Navigation, Date Selection & Dynamic Accent Colors - 2026-08-22

#### Problems & User Requirements
* On the Month & Agenda widget, next and previous month changed the title but not the days.
* Tapping any day in that widget always selected Sunday.
* Opening the Calendar or Settings screen in the app could crash.
* Widgets still used purple instead of the accent color chosen in widget settings.

Story: Tapping any day selected Sunday. How did you work out why?

#### Solutions Applied
* Why the days didn't change: the widget reused the app's saved grid instead of working out the new month. Why Sunday: the 7 day cells in a row were added in code with the same ID, so Android matched every tap to the first one.
* The widget now works out the 42 days of each month itself, and each day cell has its own ID, so taps select the right day.
* The app crashes were fixed: the calendar screen loads normally, an empty display name no longer crashes, and calendar lookups and date ranges are safe.
* All widgets use the chosen accent color (default indigo #6366F1); the app's default calendar purple became sky blue (#0284C7).
* **Technical:** `MonthAgendaGridFactory` with `PREF_MONTH_OFFSET` in [MonthAgendaWidgetService.kt](../android/app/src/main/kotlin/com/rocisapps/tasks/MonthAgendaWidgetService.kt); IDs `widget_month_day_0..6` and others in [widget_month_agenda_row.xml](../android/app/src/main/res/layout/widget_month_agenda_row.xml); removed `LazyInitializationWidget` in [home_screen.dart](../lib/features/home/presentation/screens/home_screen.dart); `displayName.isNotEmpty` in [settings_screen.dart](../lib/features/home/presentation/screens/settings_screen.dart) and [web_home_screen.dart](../lib/features/home/presentation/screens/web_home_screen.dart); [calendar_screen.dart](../lib/features/calendar/presentation/screens/calendar_screen.dart); `full_calendar_highlight_color` read by the widget services and `widget_customization_screen.dart`; `CalendarColorService`.

#### Testing
* Tested: `flutter analyze` (0 issues), 271 of 271 tests passing, `compileDebugKotlin` succeeds.

## Android Widgets Task Filtering, Contrast & Layout Collision Resolution - 2026-08-22

#### Problems & User Requirements
* Completed and deleted tasks showed in the Today Agenda, Month Agenda and Timeline widgets, and tasks without a date leaked into date views.
* Widget text was dark grey on a dark background with the default theme, so it couldn't be read.
* Default widget colors were purple, against the project's "no purple" rule.
* The Quick Actions widget showed its numbers on top of its chart.
* The Month & Agenda widget missed event dates (only 30 days were loaded) and had invisible text.

#### Solutions Applied
* Widgets skip completed and deleted tasks; tasks without a date count as today; widgets load 60 days back and 120 days ahead.
* Text is white with a light grey for secondary text on dark backgrounds; purple defaults became indigo.
* Quick Actions hides the numbers when the chart is shown.
* **Technical:** [widget_data_service.dart](../lib/core/services/widget_data_service.dart); `values/colors.xml`, `values-night/colors.xml`, `widget_pill_bg.xml`, `widget_selected_background.xml`, `widget_selected_today_background.xml`, `widget_today_background.xml`, `ic_check_circle_filled.xml` (#6366F1 instead of #6C63FF and #BB86FC); `MonthAgendaWidgetService.kt`, `TodayAgendaWidgetService.kt`, `TimelineAgendaWidgetService.kt`, `UpNextWidgetProvider.kt`, `QuickActionWidgetProvider.kt`, `widget_quick_action_layout.xml`.

#### Testing
* Tested: `flutter analyze` (0 issues), 271 of 271 tests passing.

## CI/CD Google Services, FirebaseConfig & Crashlytics Mapping Resolution - 2026-08-22

#### Problems & User Requirements
* The CI release build failed because the Firebase config file for Android was missing (it is kept out of git and had no example file).
* Local release builds failed without internet, because Crashlytics tried to upload its code map during the build.

#### Solutions Applied
* An example Firebase config file was added, and CI fills in the real one from a secret, checking its format and falling back to the example.
* Crashlytics no longer uploads the code map during the build.
* CI now builds an installable release APK.
* **Technical:** [google-services.json.example](../android/app/google-services.json.example); `mappingFileUploadEnabled = false` in [build.gradle.kts](../android/app/build.gradle.kts); `scripts/setup_ci_configs.py` (Base64 or raw, JSON check, example fallback); [flutter-ci.yml](../.github/workflows/flutter-ci.yml).

#### Testing
* Tested: `flutter build appbundle --release` succeeds (181.7 s); 271 of 271 tests passing.

## Android Free 1-Widget Limit & Side-by-Side Calendar Integration - 2026-08-22

#### Problems & User Requirements
* The free plan's one-widget limit didn't apply in debug builds, so it couldn't be tested.
* The Month & Agenda widget needed full Google Calendar support: events over several days, real calendar colors and the whole date range.

#### Solutions Applied
* The limit now depends only on Pro status, for all 7 widgets. Extra widgets on the free plan show the Pro banner. The app tells the widgets whether the user is Pro.
* The Month & Agenda and Today Agenda widgets use the real calendar colors and show multi-day events on every day they cover.
* **Technical:** `WidgetLimitHelper.isWidgetAllowed` (removed the `BuildConfig.DEBUG`/`FLAG_DEBUGGABLE` check), `widget_pro_overlay`; `is_premium` saved to HomeWidget in `SubscriptionService.init()`; `WidgetDataService.updateTodayAgendaWidget` and `updateMonthAgendaWidget` with `_calendarService.getCalendarColors()`.

#### Testing
* Tested: `flutter analyze` (0 issues), 271 of 271 tests passing.

## Lemon Squeezy Production Checkout URLs & Lifetime Web Paywall UI - 2026-08-21

#### Problems & User Requirements
* Switch the web checkout to the live Lemon Squeezy store and offer a Lifetime plan.

#### Solutions Applied
* The web paywall links to the live Monthly, Yearly and Lifetime checkouts.
* It shows three plans, with "Best Value" on Lifetime, and text that shrinks to fit. Lifetime texts in all 8 languages.
* **Technical:** checkout URLs in [app_config.dart](../lib/core/config/app_config.dart); `_buildPlanCard` (index 2) and `FittedBox` in [paywall_screen.dart](../lib/features/premium/presentation/screens/paywall_screen.dart).

#### Testing
* Tested: `flutter analyze` (0 issues), 271 of 271 tests passing.
* Not recorded: whether a live purchase was tried.

## Version 0.2.10+81 & Kotlin 2.2.20 Upgrade - 2026-08-21 (0.2.10+81)

#### Problems & User Requirements
* The Android build needed a newer Kotlin version than the project used (Flutter's minimum had moved).

#### Solutions Applied
* Kotlin raised from 2.1.10 to 2.2.20, and the version set to 0.2.10+81 everywhere.
* **Technical:** [settings.gradle.kts](../android/settings.gradle.kts) (`org.jetbrains.kotlin.android`); [pubspec.yaml](../pubspec.yaml), [app_config.dart](../lib/core/config/app_config.dart), [CHANGELOG.md](../docs/CHANGELOG.md).

#### Testing
* Not recorded.

## UI/UX Pro Max: 5-Pillar App-Wide Interaction & Aesthetics Enhancement Suite - 2026-08-21

#### Problems & User Requirements
* A round of interaction and design improvements across the app (the trigger is not recorded beyond the project's `/ui-ux-pro-max` design skill named in the title).

#### Solutions Applied
* New-task screen: one-tap date chips (Today, Tomorrow, This Weekend, Next Week).
* Calendar: days show a row of dots in each task's category or calendar color, with "+N" past 3; the empty day view scrolls instead of overflowing.
* Task list: 4 starter templates when the list is empty (Grocery & Shopping, Work Sprint, Daily Routine, Study & Assignment), completed tasks folded into a "Completed (N)" section, and an "All done for today! 🎉" banner.
* Sort and filter: pill buttons instead of radio buttons, and a "Reset All" button.
* Tapping a task's due date opens a quick reschedule menu (+1 day, +1 week, Move to Today).
* **Technical:** `add_task_screen.dart`, `calendar_screen.dart`, `task_list_screen.dart` (`ExpansionTile`, `_buildCelebrationBanner`), `task_sort_filter_sheet.dart`, `TaskProvider.resetAllFilters()`, `task_tile.dart`.

#### Testing
* Tested: new widget tests `quick_date_chips_test.dart`, `task_sort_filter_sheet_test.dart`, `task_tile_reschedule_test.dart`, `calendar_screen_test.dart`; `flutter analyze` (0 issues); 271 of 271 tests passing.

## Widget Preview Gallery, Haptics & Empty States - 2026-08-21

This entry was inside the previous one in the old file. Its date comes from commit `12fc244` ("multi-widget live preview gallery, tactile haptics, and elevated empty states").

#### Problems & User Requirements
* Unclear from the code what prompted it. The work adds previews of every widget to widget settings, more vibration feedback, and better empty screens.

#### Solutions Applied
* Widget settings has a switcher to preview and set up all 6 home screen widgets (Full Calendar, Day Agenda, Month & Agenda, Schedule Timeline, Quick Actions, Up Next), and the previews follow the chosen theme and accent color live.
* Light vibrations on tab changes, swipes between pages, the widget picker, the "+" button and empty-state buttons.
* Empty task lists and empty calendar days have an icon, a short message and a button that opens a new task (for that day).
* **Technical:** `WidgetCustomizationScreen`; `HapticFeedback.selectionClick()` and `lightImpact()`; `AddTaskScreen` with `initialDueDate`.

#### Testing
* Tested: `flutter analyze` (0 issues), 262 of 262 tests passing.

## ROCIs-Schedule: 8-Language Localization Suite Parity - 2026-08-20

This entry is about ROCIs Schedule, the sister app, not ROCIs Tasks.

#### Problems & User Requirements
* Give ROCIs Schedule the same 8 languages as ROCIs Tasks.

#### Solutions Applied
* Full translations in English, Hebrew, Spanish, German, French, Arabic, Hindi and Swedish, with right-to-left layouts for Arabic and Hebrew, and a language picker in Settings (system default or any of the 8).
* **Technical:** `AppLocalizations.supportedLocales` in `MaterialApp.router`; `SettingsScreen`.

#### Testing
* Tested: `test/unit/l10n_test.dart`; 36 of 36 ROCIs Schedule tests passing; no analyzer issues in either project.

## ROCIs-Schedule: Full Auth Suite & Guest Mode Parity - 2026-08-20

This entry is about ROCIs Schedule, not ROCIs Tasks.

#### Problems & User Requirements
* ROCIs Schedule's release signing failed.
* ROCIs Schedule only had Google sign-in; it should match ROCIs Tasks (email and password, and a guest mode).

#### Solutions Applied
* Why signing failed: a space at the end of the keystore password line. It was removed and the signing key was checked with `keytool`.
* Email and password sign-in, sign-up and password reset; a guest mode to use the app offline without an account.
* A new login screen ("Skip for now", email and password, forgot password, Google button, link to register), a register screen, and guest-friendly profile and settings ("Sign in to sync your schedule").
* **Technical:** `ROCIs-Schedule/android/key.properties` (`storePassword`); `AuthService` (`signInWithEmailAndPassword`, `signUpWithEmailAndPassword`, `sendPasswordResetEmail`, `continueAsGuest`, `isGuest`, `effectiveUserId = 'guest'`); `LoginScreen`, `RegisterScreen` (`/register`), `ProfileScreen`, `SettingsScreen`; English and Hebrew strings in `app_localizations.dart`.

#### Testing
* Tested: 26 of 26 ROCIs Schedule tests and 262 of 262 ROCIs Tasks tests passing; no analyzer issues.

## ROCIsApps Ecosystem: ROCIs Schedule Cross-App Synergy & Deep Linking - 2026-08-20

This entry is mostly about ROCIs Schedule.

#### Problems & User Requirements
* Let ROCIs Schedule send assignments to ROCIs Tasks and open it directly.

#### Solutions Applied
* ROCIs Schedule can be opened by link (`rocisschedule://` and `https://schedule.rocisapps.com`) and can see whether ROCIs Tasks is installed.
* A "Send to ROCIs Tasks" button on each assignment opens ROCIs Tasks with the assignment, or the Play Store or web app if it isn't installed.
* A "ROCIs Suite Ecosystem" section in ROCIs Schedule's settings.
* **Technical:** Android manifest with `<queries>` for `com.rocisapps.tasks` and `rocistasks://`; `CrossAppBridgeService.sendAssignmentToTasks`; `AssignmentListScreen`; `SettingsScreen`.

#### Testing
* Tested: 22 of 22 ROCIs Schedule tests and 262 of 262 ROCIs Tasks tests passing; no analyzer issues.

## ROCIsApps Ecosystem: ROCIs Schedule Feature Suite & rocisapps.com Showcase - 2026-08-20

This entry is about ROCIs Schedule and the rocisapps.com website.

#### Problems & User Requirements
* Add core student features to ROCIs Schedule and present it on rocisapps.com.

#### Solutions Applied
* Reminders before class (10, 15 or 30 minutes), with room and lecturer, and for assignment due dates.
* A countdown banner for upcoming exams.
* Grades on courses, with total credits, GPA (4.0 scale) and average grade.
* Import of `.ics` calendar files from Canvas or Moodle, picking up weekly repeats, rooms and event types, without duplicate courses.
* A ROCIs Schedule section on rocisapps.com with a preview and a "Coming Soon" badge.
* **Technical:** `NotificationService`, `ScheduleScreen`, `Course.grade` with SQLite schema version 3, `CourseListScreen`, `IcsImportService`; site repo `ROCIsApp.github.io`.

#### Testing
* Tested: 20 of 20 ROCIs Schedule tests and 262 of 262 ROCIs Tasks tests passing; no analyzer issues.

## ROCIsApps Ecosystem Expansion: ROCIs Schedule Phase 2 (UI/UX & Glassmorphism Transformation) - 2026-08-20

This entry is about ROCIs Schedule.

#### Problems & User Requirements
* Give ROCIs Schedule the same glass design as ROCIs Tasks.

#### Solutions Applied
* The glass card was brought over, tinted by course color, with an on/off switch in Settings (English and Hebrew).
* The schedule, assignments and courses screens were redesigned: course-colored cards, a week strip, priority pills, swipe to delete, a light vibration when an assignment is completed, and course details in a pull-up sheet.
* **Technical:** `GlassContainer`, `ThemeProvider.useGlassmorphism`, `ScheduleScreen`, `AssignmentListScreen`, `CourseListScreen`.

#### Testing
* Tested: `test/unit/glass_container_test.dart`, `screens_smoke_test.dart`, `sync_and_models_test.dart`; 15 of 15 ROCIs Schedule tests and 262 of 262 ROCIs Tasks tests passing.

## ROCIsApps Ecosystem Expansion: ROCIs Schedule Phase 1 (Sync & Auth Reliability) - 2026-08-20

This entry is about ROCIs Schedule.

#### Problems & User Requirements
* Bring ROCIs Schedule into the ROCIs apps family and make its sync reliable.

#### Solutions Applied
* ROCIs Schedule was set up in its own folder, and a package version conflict with Flutter was fixed.
* Courses, events and assignments now download from the cloud and merge with what's on the phone; each user gets their own local database; signing out clears it; syncing no longer triggers itself again in a loop.
* This lines up with the ROCIs Tasks code that reads timetables and assignments from ROCIs Schedule.
* **Technical:** `material_color_utilities: ^0.13.0` conflict; database `rocis_schedule_<uid>.db`; `LocalDbService.clearCache()`; ROCIs Tasks `ScheduleFirestoreService`.

#### Testing
* Tested: 7 of 7 new unit tests passing.

## Fix: Android RemoteViews Inflation Crash ("Couldn't load widget") - 2026-08-20

#### Problems & User Requirements
* Every new home screen widget showed "Couldn't load widget" when placed.

Story: You had just built five new widgets and every one said "Couldn't load widget". How did that moment feel? How did you find the cause?

#### Solutions Applied
* Why: Android widgets only allow a short list of view types, and the new layouts used plain `<View>` elements for dividers and color strips, which Android refuses to build. Some buttons also used a theme effect that fails on other launchers, and one image used a tint attribute.
* All `<View>` elements became an allowed type, and the theme effect and tint attribute were removed.
* **Technical:** `<FrameLayout>` instead of `<View>` in `widget_today_agenda_layout.xml`, `widget_today_agenda_item.xml`, `widget_month_agenda_layout.xml`, `widget_timeline_agenda_layout.xml`, `widget_timeline_header_item.xml`, `widget_timeline_event_item.xml`, `widget_up_next_layout.xml` (`InflateException: Class not allowed to be inflated in RemoteViews: android.view.View`); removed `?android:attr/selectableItemBackgroundBorderless` and `android:tint` (`widget_quick_action_layout.xml`); keep rules for `AppWidgetProvider` and `RemoteViewsService` in `proguard-rules.pro`.

#### Testing
* Tested: `flutter analyze` (0 issues), 262 of 262 tests passing.
* Not recorded: whether the fixed widgets were placed on a device. (Later commits on 2026-08-21 and 08-22 kept fixing widget loading, so it was not fully solved here.)

## Android Home Screen Widgets Suite, Direct Task Completion & Freemium 1-Widget Limit - 2026-08-20 (0.2.9)

#### Problems & User Requirements
* Build 5 new home screen widgets: Day Agenda (move day by day), Month & Agenda (month grid next to a day list), Schedule Timeline (a scrolling multi-day timeline), Quick Actions & Progress Ring (one-tap add and live progress), and Up Next (the next item with a countdown).
* Let tasks be completed straight from a widget without opening the app.
* Free users can use every widget type but place only one widget at a time; Pro users can place any number. Extra widgets on the free plan show an upgrade card that opens the paywall.

#### Solutions Applied
* The 5 widgets were built, with navigation (day, month) handled by the widget itself, as the project rules require.
* Ticking a task in a widget completes it in the background, and then all widgets refresh.
* The limit counts placed widgets across all 7 widget types and shows the upgrade card on the extra ones.
* The app updates all widgets after every task change and sync. Widget settings shows a gallery of all 6 widgets with setup guides. Widget names and descriptions are in all 8 languages.
* **Technical:** drawables `ic_circle_outline.xml`, `ic_check_circle_filled.xml`, `ic_lock_pro.xml`, `widget_card_bg.xml`, `widget_pill_bg.xml`; layouts for each widget and a Pro overlay; `WidgetLimitHelper.kt`; `TodayAgendaWidgetProvider/Service.kt` (`rocistasks://complete?id=...`), `MonthAgendaWidgetProvider/Service.kt`, `MonthAgendaGridService.kt`, `TimelineAgendaWidgetProvider/Service.kt`, `QuickActionWidgetProvider.kt`, `UpNextWidgetProvider.kt`; `WidgetDataService.updateAllWidgets()` and per-widget updates; `BackgroundHandler`; `TaskProvider`; `WidgetCustomizationScreen`; deep link `rocistasks://paywall`.

#### Testing
* Tested: `test/features/home/new_widgets_data_test.dart`; `flutter analyze` (0 issues); 262 of 262 tests passing.
* Not tested on a device at this point: placing them showed "Couldn't load widget" (see the entry above).

## Custom Lines, Recurring Tasks, CI SHA Pinning & Open-Source Public Release - 2026-08-20 (0.2.8+78)

#### Problems & User Requirements
* Add "custom lines" on tasks (contacts, places, links, notes) that you can tap to act on.
* Add recurring tasks for Pro users.
* Prepare a public, open-source copy of the repo: remove private keys and secrets, and fix CI problems.

#### Solutions Applied
* Custom lines: tapping one calls, emails, opens maps or opens the link. Quick-add chips in the task screens.
* Recurring tasks: daily, weekdays, weekly, monthly, yearly or custom, picked from a sheet. For Pro users, completing a task creates the next one.
* CI: example config files are copied in for clean checkouts; GitHub Actions are pinned to exact versions; workflow files are now tracked in git.
* A clean public copy (without history) was pushed to the public repo.
* **Technical:** `custom_field.dart`, `CustomFieldActionService`, `task_custom_fields_section.dart`; `task_recurrence_service.dart`, `recurrence_picker_sheet.dart`; `.github/workflows/flutter-ci.yml` (`.env.example`, `firebase_options.dart.example`, `firebase_schedule_options.dart.example`; `actions/cache` v4.2.2 pinned by SHA); `.gitignore`.

#### Testing
* Tested: 256 of 256 tests passing; `flutter analyze` (0 issues).

## Guest Mode, Lifetime Paywall Plan & Onboarding Revamp - 2026-08-20 (0.2.7+75)

#### Problems & User Requirements
* Let people try the app without signing up.
* Offer a Lifetime Pro plan on the web for people who don't want a subscription.
* Update the onboarding to show Google Tasks and Calendar sync, the glass design and widgets.

#### Solutions Applied
* "Continue as Guest" on the login screen gives full access right away. Settings shows a guest card with "Sign In", and the task list shows a small banner suggesting sign-in for sync and backup. Guest mode ends when you sign in or sign out.
* The web paywall offers Monthly, Yearly (with savings badge) and Lifetime (Best Value).
* New onboarding slides for two-way Google sync, the glass design and widgets.
* All new strings in 8 languages.
* **Technical:** `AuthService.isGuestMode`, `continueAsGuest()`, `exitGuestMode()` (`is_guest_mode`); `AppRouter` (`hasAccess = isLoggedIn || isGuestMode`); `login_screen.dart`, `settings_screen.dart`, `task_list_screen.dart`; `AppConfig.lemonSqueezyLifetimeUrl`, `paywall_screen.dart`; `onboarding_screen.dart`.

#### Testing
* Tested: a guest-mode test in `login_screen_test.dart`; `flutter analyze` (0 issues); 222 of 222 tests passing. Version 0.2.7+75.


## Timezone Selection & Calendar Synchronization - 2026-08-15

#### Problems & User Requirements
* Let users choose the app's time zone in Settings (automatic or a specific zone), and make calendar events and times follow it.

#### Solutions Applied
* Settings has a Time Zone item showing the current zone and its UTC offset (for example "UTC+03:00"), with a searchable list and an "Automatic" option. Changing it reloads the calendar right away.
* Google Calendar times are converted from UTC into the chosen zone.
* New strings in all 8 languages.
* **Technical:** `TimezoneService` in `timezone_service.dart` (`app_selected_timezone`), wired into `AppInitializer._initTimezone` and `main.dart`; `_toTZDateTime` uses `tz.TZDateTime.from(dt.toUtc(), tz.local)` in `calendar_service.dart`; `_TimezonePickerSheet` in `settings_screen.dart`; ARB keys `timezone`, `selectTimezone`, `automaticTimezone`, `searchTimezone`.

#### Testing
* Tested: `test/core/services/timezone_service_test.dart` (5 tests: default, sorting, setting a zone, restoring automatic, offset); `flutter analyze` (0 issues); 221 of 221 tests passing. Web deployed.

## Google Calendar API 403 (Forbidden) Root Cause & Scope Expansion - 2026-08-15

#### Problems & User Requirements
* On the web, Google Calendar answered "403 Forbidden" for the calendar list and the main calendar's events.

Story: This was one of several web Google Calendar fixes in August. How did it feel to keep seeing an empty calendar? What finally made it click?

#### Solutions Applied
* The app asked Google for full Calendar access as well, and logs Google's error text on 401 and 403 answers.
* The fix also needed a step outside the code: the Google Calendar API had to be turned on in the Google Cloud project, and the steps were written down.
* The full Calendar access was removed again on 2026-08-29 to match what is set up in Google Cloud.
* A commit from the same day is titled "calendar fix (finally!)" (`f955849`).
* **Technical:** `https://www.googleapis.com/auth/calendar` added to `googleTasksScopes` in `google_oauth_manager.dart`; response body logged in `calendar_service.dart`; Google Cloud project `rocis-todo`.

#### Testing
* Tested: `flutter analyze` (0 issues), 216 of 216 tests passing, web release build succeeds. Web deployed.

## Web OAuth Reconnect & 403 Handling Fix - 2026-08-13

#### Problems & User Requirements
* Reconnecting Google Tasks and Google Calendar on the web didn't reliably work.
* "Forbidden" (403) answers from Google didn't put the app into the "reconnect" state.

#### Solutions Applied
* The web sign-in popup now always shows the consent screen, so Google issues access for everything the app asks for instead of reusing an older, smaller grant. (This was undone on 2026-09-23 because it made users approve again and again.)
* Google Calendar and Google Tasks treat 403 like 401: both lead to "reconnect".
* **Technical:** `prompt: consent` instead of `prompt: select_account` in `signInWithGoogle()` and `linkGoogleTasks()` (`auth_service.dart`); `GoogleTokenExpiredException(..., true)` on 403 in `calendar_service.dart` and `google_tasks_service.dart`.

#### Testing
* Not recorded.

## Web Google Calendar Reauth Access Token Fix & Android Startup Prompt Elimination - 2026-08-08

#### Problems & User Requirements
* On the web, Google Calendar stayed empty even after signing in again.
* On Android, the app asked users to sign in with Google again at startup.

Story: How long had the "sign in again" prompt been showing up on Android before this? Did users report it?

#### Solutions Applied
* Phones now ask Google only for email and Tasks access; the web keeps Calendar access too. (Phones got Calendar access back on 2026-08-29.)
* The web sets up Google sign-in with the app's web client ID, so it can get tokens.
* When the hourly token expires, the app renews it in the background and saves it, so phones stop asking at startup.
* Users who signed in with email and password and never linked Google no longer trigger a Google sign-in at startup.
* **Technical:** `googleTasksScopes` by platform; `GoogleSignIn.instance` initialized with `webClientId`; `authorizeScopes(googleTasksScopes)` fallback in `_performSilentTokenRefresh()` (removed again on 2026-08-27 because it could open a screen); tokens saved as `google_access_token` and `google_access_token_expires_at`; `_restoreGoogleUser()` checks `providerData` first (`auth_service.dart`, `google_oauth_manager.dart`).

#### Testing
* Tested: `flutter analyze` (0 issues); 216 of 216 tests passing; web release build succeeds (110.5 s); the built web files load locally (HTTP 200).
* Not recorded: whether the web calendar was checked with a real Google account.

## Git Push Large Build Artifacts Cleanup - 2026-08-07

#### Problems & User Requirements
* `git push` was refused because a committed build file was over GitHub's 100 MB limit.

Story: What was in the 100 MB file, and how did it end up committed?

#### Solutions Applied
* Build folders and a generated `repomix-output.xml` were added to `.gitignore`, removed from the local commits that hadn't been pushed yet, and the branch was pushed.
* **Technical:** `.gitignore` (`build/`, `**/build/`, `android/app/build/`, `android/build/`, `repomix-output.xml`); `git filter-branch` on unpushed commits; `git push AG Public`.

#### Testing
* Not applicable (repository cleanup).

## Web Google Calendar & Tasks Scope Consent & Reconnect Sync Fix - 2026-08-07

#### Problems & User Requirements
* On the web, tapping "Reconnect" asked the user to sign in again and again, and the calendar stayed empty.

Story: How many times did you press "Reconnect" before you started digging?

#### Solutions Applied
* The web sign-in asks for consent, so Google grants the missing Calendar permissions instead of reusing a token without them.
* An expired token is no longer used when a quiet refresh fails on the web.
* After reconnecting, the "expired" state is cleared and both the calendar and Google Tasks reload.
* **Technical:** `googleProvider.setCustomParameters({'prompt': 'consent'})` in `signInWithGoogle()` and `linkGoogleTasks()` (`auth_service.dart`); `getGoogleAccessToken()` (`google_oauth_manager.dart`); `resetTokenExpiredState()` (`calendar_provider.dart`); reconnect handlers in `web_home_screen.dart` and `task_list_screen.dart` call `loadEvents()` and `syncGoogleTasksToLocal()`.

#### Testing
* Not recorded.

## Security Hardening: GitHub Actions Commit SHA Pinning - 2026-08-06

#### Problems & User Requirements
* A security scan flagged that the CI workflow referred to GitHub Actions by version tags, which can be moved to different code (a supply-chain risk).

#### Solutions Applied
* Every action in the CI workflow is pinned to an exact commit: checkout v4.2.2, setup-java v4.7.1, flutter-action v2.18.0, cache v4.0.2 and upload-artifact v4.6.2.
* **Technical:** `.github/workflows/flutter-ci.yml`; for example `actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683`.

#### Testing
* Not recorded.

## Silent Google OAuth Token Refresh & Re-Sign-In Fix - 2026-08-05 (0.2.5+73)

#### Problems & User Requirements
* On the web and Android, users kept getting "Reconnect" prompts for Google Tasks and Calendar.

Story: How did the repeated "Reconnect" prompts affect your own use of the app? When did you decide it had to be fixed now?

#### Solutions Applied
* Why: Google sign-in on the web only asked for Tasks access, so Google Calendar refused with 403 or 401, leaving the calendar empty and showing the reconnect banner. A quiet refresh that briefly came back empty (for example at startup) was also treated as "expired".
* The web sign-in now asks for Calendar access too.
* If a quiet refresh comes back empty, the saved token is used. Tasks retries getting a token before giving up.
* Only a real refusal from Google's servers marks Google Tasks or Calendar as disconnected.
* **Technical:** `signInWithGoogle()` requests all `googleTasksScopes` (`auth_service.dart`); `return freshToken ?? token;` in `getGoogleAccessToken()`; `isServerRejection` on `GoogleTokenExpiredException`; `_getWebAccessToken()` and `_calendarService.setAuthService(_authService)` in `main.dart`; `google_tasks_service.dart`; `task_sync_manager.dart`, `calendar_provider.dart`.

#### Testing
* Not recorded.

## Full UI/UX Visual Redesign & App Version Bump to 0.2.5+72 - 2026-08-01 (0.2.5+72)

#### Problems & User Requirements
* Redesign task cards and the new-task screen using the project's `ui-ux-pro-max` design rules.

#### Solutions Applied
* Task cards show priority as glowing "HIGH", "MED" and "LOW" pills instead of dots, and the pin button is easier to tap (44 × 44 dp).
* The new-task screen picks priority from three cards with a glow and a light vibration, instead of a dropdown.
* **Technical:** `task_tile.dart` (colors #FF5252, #FFAB40, #69F0AE); `add_task_screen.dart`; version in `pubspec.yaml`, `app_config.dart`, `CHANGELOG.md`.

#### Testing
* Tested: `flutter analyze` (0 issues), 216 of 216 tests passing.

## UI/UX Design System Guidelines & Task Attachment Component Enhancements - 2026-08-01 (0.2.5+71)

#### Problems & User Requirements
* Write down design rules (micro-interactions, haptics, 48 dp tap targets, a checklist before release) and apply them to task attachments.

#### Solutions Applied
* The style guide gained rules for attachment chips, minimum 48 × 48 dp tap targets, loading skeletons and empty states (no emojis as icons), and a pre-release checklist.
* Tapping an attachment opens it (images in a zoomable preview, other files in another app). The remove button is easier to hit, and non-image files show a badge like "PDF" or "DOCX".
* **Technical:** `THEME_STYLE_GUIDE.md`; `AttachmentUtils.openAttachment(context, path)` in `lib/features/tasks/presentation/widgets/task_attachments_section.dart`.

#### Testing
* Tested: new `task_attachments_section_test.dart` (empty state, badges, long names, tap and remove); `flutter analyze` (0 issues); all tests passing.


## Architectural Refactoring, Modularization & Hive CE Migration - 2026-08-01 (0.2.4+70)

#### Problems & User Requirements
* The task logic lived in a single file of 2,058 lines.
* The local database package (`hive`) was no longer maintained.
* No change for users was intended; the aim was cleaner code and more tests.

#### Solutions Applied
* The task logic was split into separate parts for filtering, notifications and sync, without changing how the rest of the app uses it.
* The database moved to the community-maintained fork, Hive CE.
* Google sign-in handling moved out of the sign-in service into its own class, and the attachments section of the new-task screen became its own widget.
* **Technical:** `TaskFilterService`, `TaskNotificationManager`, `TaskSyncManager` in `lib/features/tasks/presentation/providers/helpers/`; `hive_ce: ^2.7.0`, `hive_ce_flutter: ^2.3.0`, `hive_ce_generator: ^1.4.0` replacing `hive: ^2.2.3` and `hive_flutter: ^1.1.0` (imports updated in 9 files); `GoogleOAuthManager` in `lib/core/services/auth/google_oauth_manager.dart`; `TaskAttachmentsSection`.

#### Testing
* Tested: new `task_filter_service_test.dart`, `task_notification_manager_test.dart`, `google_oauth_manager_test.dart`; `flutter analyze` (0 issues); 214 of 214 tests passing.

## Version Bump to 0.2.4+69 - 2026-08-01 (0.2.4+69)

#### Problems & User Requirements
* Raise the build number by one.

#### Solutions Applied
* Version 0.2.4+69 in `pubspec.yaml`, `lib/core/config/app_config.dart`, the CHANGELOG and this file.

#### Testing
* Not applicable (version number only).

## Silent Background Google Token Renewal & Task List Stream Sync Fix - 2026-07-30 (0.2.4+68)

#### Problems & User Requirements
* Google Tasks and Calendar kept disconnecting, needing a manual reconnect.
* Some tasks in the list stopped receiving updates from the cloud for good after a checklist auto-completed them.

Story: How did you notice that some tasks had stopped updating? What did that look like on screen?

#### Solutions Applied
* Why the stuck tasks: when you edited a task or ticked a subtask, the app marked it as "waiting for my own save" so cloud updates would be ignored for a moment, but for these two actions it never removed that mark, so the task ignored cloud updates forever.
* The mark is now removed 15 seconds after the save finishes.
* Google access: a valid token (under 55 minutes old) is reused without any network call or pop-up. An expired one is renewed quietly in the background, and only one renewal runs at a time even when several syncs ask at once.
* **Technical:** `_tokenRefreshCompleter` single-flight lock and `_performSilentTokenRefresh()` (`attemptLightweightAuthentication()` then `authorizationForScopes()`) in `auth_service.dart`; `.whenComplete()` removing `_pendingLocalWrites` entries in `updateTask()` and `toggleSubTask()` (`task_provider.dart`).

#### Testing
* Tested: `flutter analyze` (0 issues), 201 of 201 tests passing.

## Google Auth Silent Refresh, Google Tasks Due Time Sync, Grocery List Feature & Attachment Viewer Fix - 2026-07-24 (0.2.4+67)

#### Problems & User Requirements
* Signed-in users kept being asked to sign in with Google again when their token expired, including pop-ups at startup.
* Due times (hour and minute) were lost when syncing with Google Tasks.
* The user wanted a grocery or shopping list kind of task.
* Attachments couldn't be opened on some platforms.
* Ticking a task as done could undo itself, and the counter notification lagged behind.

Story: Ticked tasks un-ticking themselves is a strange bug to see. How did you first notice it, and what did you think was going on?

#### Solutions Applied
* Attachments: images open full screen with pinch to zoom; other files open in another app, with a second way to open them if the first fails. File paths work with both Windows and Unix separators.
* Startup no longer runs the Google sign-in step that opened pop-ups; saved tokens are read directly.
* Why ticks undid themselves: when a completed task left the cloud's "active tasks" list, the app fetched the task again, got an old copy that still said "not done", and saved it. Now the local "done" state is kept while the save is on its way, and the waiting time was raised from 3 to 15 seconds for slow mobile networks. The counter notification updates right away on complete, delete and restore.
* Due times are kept exactly when sending to and reading from Google Tasks.
* "Task List" mode (first called Grocery or Shopping list): a task made of checklist items, without its own checkbox. It completes itself when every item is ticked and becomes active again when an item is unticked or added. It has a checklist badge.
* 9 new strings in all 8 languages.
* **Technical:** `AttachmentUtils` (`InteractiveViewer`, `LaunchMode.externalApplication` then `platformDefault`) used by `TaskDetailScreen` and `AddTaskScreen`; removed `attemptLightweightAuthentication()` from `_initAuth()`, `ensureSecondaryAuth()`, `getGoogleAccessToken()`; `SyncEventType.removed` and `fetchTaskById` handling, `_pendingLocalWrites` timeout, `_updateTaskCounterNotification()` in `task_provider.dart`; ISO 8601 UTC due times in `google_tasks_service.dart`; `task.dart`, `sub_task.dart`, `task_detail_screen.dart`, `add_task_screen.dart`, `task_tile.dart` (`Icons.checklist_rounded`).

#### Testing
* Tested: `flutter analyze` (0 issues). Test runs not recorded.

## AGP 9 Migration Audit & Compatibility Findings - 2026-07-23 (0.2.3+65)

#### Problems & User Requirements
* Try upgrading the Android build to Android Gradle Plugin 9.0.0 and Gradle 9.1.0, with backups so it could be undone.

#### Solutions Applied
* The original build files were backed up first.
* The upgrade failed: Flutter's own Android build plugin crashed, because it and several plugins (device_calendar, dynamic_color, firebase_analytics, home_widget and others) still used older build APIs that AGP 9 removed.
* Everything was restored from the backup, and the build was confirmed working again on AGP 8.12.3 and Gradle 8.14. (The upgrade succeeded later, on 2026-08-22, with compatibility switches.)
* **Technical:** backups in `android/agp9_backup/` (`gradle-wrapper.properties`, `settings.gradle.kts`, `app_build.gradle.kts`, `root_build.gradle.kts`, `gradle.properties`); `NullPointerException` in `FlutterPluginUtils.kt`; removed APIs `BaseExtension`, `ApkVariant`, `BaseVariantOutput`.

#### Testing
* Tested: `./gradlew.bat help` succeeds after the restore.

## Hindi Localization & NotebookLM Knowledge Grounding Documentation - 2026-07-23 (0.2.3+65)

#### Problems & User Requirements
* Add Hindi to the app.
* Write documents about the project to load into NotebookLM, for planning features with AI.

#### Solutions Applied
* Full Hindi translation (388+ strings), and Hindi (हिंदी) in the language picker; the word "Hindi" was added to every language.
* Four guides in `docs/notebooklm/`: a project overview, the architecture and features, a guide for adding things, and a summary of the main code.
* **Technical:** `lib/l10n/app_hi.arb`; key `hindi` in all ARB files; `supportedLanguageCodes` in `l10n_helper.dart`; `SettingsScreen`; `01_PROJECT_OVERVIEW.md`, `02_ARCHITECTURE_AND_FEATURES.md`, `03_DEVELOPER_GUIDE_FOR_ADDITIONS.md`, `04_FULL_CODEBASE_SUMMARY.md`.

#### Testing
* Not recorded.

## Web Checkout Overlay, Cross-Platform Billing, and UI Optimizations - 2026-07-18 (0.2.3+65)

#### Problems & User Requirements
* Open the Lemon Squeezy checkout as a pop-up inside the web app, so buying feels built in.
* Receive payment notifications for free, without moving Firebase to the paid Blaze plan.
* Keep Pro status in step between the web (Lemon Squeezy) and phones (RevenueCat).
* Make the task checkbox easier to tap (48 dp) without moving it visually.
* Let glass cards follow wallpaper colors (Material You), and make list animations quicker.

#### Solutions Applied
* The checkout opens as a pop-up on the web, with code that only loads on the web so phone builds aren't affected.
* Payment notifications go through Pipedream, which checks the signature and updates the user record, so the free Firebase plan was enough. (On 2026-09-25 this moved to a Firebase Cloud Function on the paid plan.)
* Pro status is read from both the database and RevenueCat; phones copy RevenueCat Pro into the database and unlock web purchases. (On 2026-09-25 this copying moved to the server, because users could write their own Pro flag.)
* The checkbox's tap area is 48 × 48 dp, with margins adjusted so it looks the same.
* Glass cards use the wallpaper-based surface color when Material You is on, and list animations are shorter (250 ms).
* **Technical:** `web_helper_web.dart`, `web_helper_stub.dart`; `SubscriptionService`; `GlassContainer` with `theme.colorScheme.surface`; animation offset `30.0`; `useMaterialTheme` stub in `task_tile_test.dart`.

#### Testing
* A test stub was fixed so the task tile tests run. Other testing not recorded.

## Web Paywall Fix, Gradle & Build Optimization, and Live Lemon Squeezy Integration - 2026-07-18 (0.2.2+64)

#### Problems & User Requirements
* The web paywall crashed, because the RevenueCat paywall widgets don't work on the web.
* Android builds failed (Gradle, code shrinking and plugin namespace errors).
* Empty screens flickered while the calendar and tasks loaded.
* Web Pro was only simulated; it needed real payments.

Story: Where did you see the web paywall crash? Was it before anyone tried to pay?

#### Solutions Applied
* The web plan cards send users to the Lemon Squeezy checkout with their account ID, and the web app watches the database for Pro changes and remembers them.
* A Cloud Function checks Lemon Squeezy's signature and updates the user. (It was never deployed; see 2026-09-25, "Paywall Funnel, Free Trial & Web Purchase Webhook".)
* Release builds work again: Play Core warnings silenced, build settings aligned on AGP 8.12.1, Kotlin 2.1.10 and SDK 36.
* Pulsing placeholders show while lists load, instead of an empty screen.
* Notifications completed in the background sync back to Google Tasks.
* Startup loads only the current language and builds the calendar only when opened.
* **Technical:** `WebPaywallView`; Firestore listener in `SubscriptionService`; `functions/index.js` (HMAC); `TaskListSkeleton`, `TaskTileSkeleton`; deferred l10n loading; `CalendarScreen` built lazily.

#### Testing
* Not recorded.

## Decoupled UI Bindings from Background Isolate & Test Suite Restoration - 2026-07-17 (0.2.2+63)

This and the next entry were under one version heading in the old file; each now has its own heading.

#### Problems & User Requirements
* Completing a task from a notification or widget used a part of Flutter that isn't ready in the background, which can fail on some phones.
* Two tests failed: one on the version number format, one on a missing test stub.

#### Solutions Applied
* Background completion reads the device settings in a way that works in the background.
* The version test accepts build numbers (like `0.2.2+63`), and the missing stub was added.
* **Technical:** `PlatformDispatcher.instance` instead of `WidgetsBinding.instance.platformDispatcher` in `BackgroundHandler._completeTaskInBackground`; `app_config_test.dart`; `getGoogleAccessToken()` stub in `task_provider_test.dart`.

#### Testing
* Tested: the two failing tests were fixed. Full run not recorded.

## Google Tasks Back-Sync (Completions, Uncompletions, and Deletions) - 2026-07-17 (0.2.2+63)

#### Problems & User Requirements
* Changes made in Google Tasks (completing, un-completing or deleting a task) should come back to ROCIs Tasks.

#### Solutions Applied
* ROCIs Tasks reads the whole synced Google Tasks list, including completed and hidden tasks, and copies over: completed there means completed here, unchecked means active, missing means moved to trash.
* It runs at startup, on "Sync Now" in Settings, and when you open the Tasks tab on the phone or the web.
* **Technical:** `GoogleTasksService.getTasks()` (paginated); `TaskProvider.syncGoogleTasksToLocal()` from `syncWithCloud`, Settings, `home_screen.dart` and `web_home_screen.dart`; version in `app_config.dart`.

#### Testing
* Not recorded.

## Google Tasks Sync Failures & Disconnection Handling - 2026-07-17 (0.2.2+62)

#### Problems & User Requirements
* Google Tasks sync still failed on every platform, with no message to the user.

Story: How long had Google Tasks sync been failing quietly before you found out? How did you find out?

#### Solutions Applied
* Why: the Google Tasks API wasn't turned on in the Google Cloud project; when the hourly token expired, the error was swallowed, so sync failed forever without telling anyone; and the web had no way to renew the token, so web users had to sign in again every hour.
* The Google Tasks API was turned on.
* The token is renewed quietly on the web and phones.
* When Google access has expired, a banner on the Tasks tab (phone) or sidebar (web) says so, and tapping it reconnects. Banner text in every language.
* **Technical:** silent scope authorization in `getGoogleAccessToken()`; `isGoogleTasksTokenExpired` on `AuthService`; `GoogleTokenExpiredException` was ignored in `TaskProvider`.

#### Testing
* Not recorded.

## Google Tasks Sync Multiple Prompts Regression - 2026-07-17 (0.2.2+60)

The CHANGELOG dates this release 2026-07-16.

#### Problems & User Requirements
* On phones, turning on Google Tasks sync and then creating a task asked the user to sign in with Google several times in a row.

Story: What did it feel like to be asked to sign in twice for one task? Was this the first of the many Google sign-in bugs?

#### Solutions Applied
* Why: in version 7 of the Google sign-in package, signing in and granting access are separate steps. The app ran the sign-in step every time it needed a token and the saved one was missing or expired, and on Android that step can show an account chooser. The signed-in account was never kept in memory, so every token request started from scratch. Phones also asked for Google Calendar access they didn't use (phones read the calendar from the device at that time), which added a scary permission screen.
* The signed-in Google account is kept in memory and kept up to date.
* At startup the session is restored quietly, and only for users who signed in with Google or linked Google Tasks.
* Phones ask only for email, profile and Tasks; the web also asks for Calendar.
* The token is saved on phones too, so it survives restarts, and signing out deletes it.
* **Technical:** `_googleUser` in `AuthService`; `_googleSignIn.authenticationEvents`; `_restoreGoogleSignInSession()` with `attemptLightweightAuthentication()`; SharedPreferences token cache; `signOut()`.

#### Testing
* Not recorded.


## Before July 17, 2026: How These Entries Were Written

Before 2026-07-17 there was no summary file. The entries below were written afterwards, from three sources:

* **Git history.** It starts on 2026-01-02. Commit dates and short commit IDs are given where a commit exists.
* **The CHANGELOG** ([CHANGELOG.md](CHANGELOG.md)). Its version notes start at 1.0.0+4 on 2026-04-28.
* **`pubspec.yaml` history**, for the version numbers.

There are three gaps:

* **Before 2026-01-02:** nothing. Work began around November 2025, but none of it is in git, so it is not described here.
* **2026-02-23 to 2026-05-10:** no commits. The first public release (2026-04-28) and the fixes in the week after it are known only from the CHANGELOG. Their code reached git in one large commit on 2026-05-10.
* **2026-06-12 to 2026-07-01 and 2026-07-04 to 2026-07-17:** no commits. Versions from those weeks are known from the CHANGELOG, and their code reached git with the next commit.

Where an entry is based only on the CHANGELOG, it says so. What the user saw is described only where the CHANGELOG or the code shows it.

## Google Calendar on the Web & Google Tasks Permission Fix - 2026-07-16 (0.2.2+58)

Source: CHANGELOG only (no commits between 2026-07-04 and 2026-07-17).

#### Problems & User Requirements
* Google Calendar needed to work with web sign-in.
* Signing in on a phone didn't grant the Google Tasks permission correctly.

#### Solutions Applied
* Google Calendar support was added to web sign-in and to account linking.
* The Google Tasks permission is requested correctly when signing in on a phone.
* **Technical:** unclear from the code; this version has no commit of its own.

#### Testing
* Not recorded.

## Full Web Version & Calendar Widget Options - 2026-07-04 (0.2.1+54)

Source: CHANGELOG. The commits from 2026-07-03 bump the version to 0.2.1+50; no commit carries +54.

#### Problems & User Requirements
* The app should be released as a full web version.
* The selected day in the Full Calendar widget showed as a solid block of color, a drawing bug.

#### Solutions Applied
* The full web version was released.
* The calendar widget gained options for a custom theme, week numbers and weekends.
* The selected day is shown in bold brand-colored text instead of with a border. Today keeps its soft 10% tint.
* On 2026-07-03, before this release, the Firebase settings files were taken out of git, and a syntax error in the Kotlin widget code was fixed.
* **Technical:** `eaf88ae`, `0bf849e` (Firebase option files untracked and ignored); `2ba2e21` (version 0.2.1+50 and changelog); `9c7007b` (l10n `synthetic-package` setting); `c81bdc6` (14 keys translated); `b35c8e9` (`FullCalendarWidgetService.kt` syntax fix).

#### Testing
* Not recorded.

## Open-Source Preparation, Google Tasks Sync & Widget Customization - 2026-07-01 to 2026-07-02 (0.1.19+48 to 0.1.20+49)

Source: commits `ab3dcf9`, `ff3019d`, `6651266`, `881b250`, `095b098`, `df9af9b`, `aacdd83`, `30a6a05`, `6ad3145`, `5889cd8`, `ded7788`, and CHANGELOG 0.1.20+49 (2026-07-02).

#### Problems & User Requirements
* Make the repository ready to be public: no secrets in it, and clear setup steps.
* Tasks were synced to Google Calendar, but Google Tasks was the better fit.
* Let users customize the Full Calendar widget.

#### Solutions Applied
* Example config files were added, with setup steps in the README (commits titled "public repo readyness").
* Task sync moved from Google Calendar to Google Tasks, into a list called "ROCIs Tasks".
* The Full Calendar widget gained themes, week numbers, weekend highlights and a live preview in the app.
* The new-task screen, translation updates and the Full Calendar widget support were committed on 2026-07-02. These commits also carried the work from 2026-06-13 to 2026-06-27 (versions 1.1.7 to 0.1.19, below), which had no commits of its own.
* **Technical:** `ab3dcf9` "docs: add configuration templates and update setup instructions"; `aacdd83` "feat: add task creation UI, full calendar widget support, and multi-language localization updates".

#### Testing
* Not recorded beyond "cleaned up static analysis warnings" in the CHANGELOG.

## Glassmorphism Redesign & Version Reset to 0.1.x - 2026-06-25 to 2026-06-27 (0.1.11+39 to 0.1.19+48)

Source: CHANGELOG only. The code reached git on 2026-07-01 and 2026-07-02.

#### Problems & User Requirements
* Give the app a new look: frosted glass (glassmorphism).
* The version number went from 1.1.10+34 back to 0.1.11+39. The reason isn't written down; it matches the project's later rule that the first number stays 0 until the official production release.

#### Solutions Applied
* 0.1.11+39: a reusable glass card; task cards in glass with round checkboxes; the calendar redesigned with events as bars inside the day cells; a soft gradient behind everything so the blur shows.
* 0.1.13+42: a floating glass bottom bar, a glass "New Task" button, and glass empty screens. Analyzer warnings cleaned up.
* 0.1.14+43: the glass look extended to categories, the date picker, the app guide, task details, the sort and filter sheets, the trash and the Pro screen.
* 0.1.15+44: a vibration when a task is ticked (lighter when unticked), with a setting to turn it off.
* 0.1.16+45 to 0.1.18+47: matching spacing in the bottom bar; glass tinted 10-18% with the main color; single task titles in calendar cells; an Easter egg spin on double-tap; soft shadows when glass is off; dates above events in the calendar and widget; the "No events" message centered.
* 0.1.16+45 also fixed two freezes: the widget's month and today buttons now work out the new month natively, and time zone lookups in the background have a time limit. Both became project rules.
* 0.1.19+48: the glass theme became a Pro feature, with lock icons in Settings; the "+" button looks the same on Home and Categories.
* **Technical:** `GlassContainer`, `TaskTile`, `CalendarScreen`; `withOpacity` replaced by `withValues`, `print` by `debugPrint`.

#### Testing
* Not recorded.

## Birthday Promo, Search Symbols & Three New Widgets - 2026-06-13 (1.1.7+31 to 1.1.10+34)

Source: CHANGELOG only. The code reached git on 2026-07-01 and 2026-07-02.

#### Problems & User Requirements
* Changing a task's due date to "no date" didn't clear it, and it also erased the task's repeat rule.
* The task counter notification didn't update when a task was created.
* Some launchers showed "couldn't add widget" for the new widgets.
* Users wanted faster search, a way to turn off reminders for a task, and more widgets.

Story: The due date that wouldn't clear: was it a user report or did you hit it yourself?

#### Solutions Applied
* Why the date didn't clear: the update treated "no date" as "don't change the date". A separate "clear the date" option was added, and the line that always erased the repeat rule was removed.
* The counter notification updates as soon as a task is created.
* Search symbols: @ category, # title, ! priority, % due date, & subtask, * status, ? today. They can be combined, for example `@work !high`.
* A "Do not remind" option on tasks; a prompt to set up a PIN or fingerprint when making a private task; attachments shown in task details.
* Three new widgets: Overdue Tasks, Quick Add and Mini Calendar. Missing preview layouts were added so launchers can place them, and a build error in the Mini Calendar widget was fixed.
* Birthday promo: Pro free for everyone from June 16 to July 16, 2026.
* **Technical:** `clearDueDate` parameter in `updateTask()`; `skipReminders` on `Task`; `android:previewLayout` in the widget info XML files; `findViewById` removed from `MiniCalendarWidgetProvider.kt`.

#### Testing
* Not recorded.

## New Languages, Package Upgrades & Security Fixes - 2026-06-11 to 2026-06-12 (1.1.3+27 to 1.1.6+30)

Source: commits `284931a` "ver 1.1.6+30 - added languages and fixed a few issues" and `0c7f605` "feat: security hardening, package upgrades, test expansion, and bug fixes" (both 2026-06-12), and the CHANGELOG.

#### Problems & User Requirements
* Users hit a crash ("Null check operator used on a null value") when their language wasn't available.
* Ticking a task as done could undo itself right away.
* The Full Calendar widget sometimes showed old data, and switching months was slow.
* Security gaps: data encryption had been switched off since February, the certificate check accepted any certificate, and the "is this a safe build" check always answered yes.
* Most packages were several major versions behind.

Story: Encryption was off from February to June. When did you realize it had never been turned back on?

#### Solutions Applied
* Swedish, German and French were added. On first launch the app picks the phone's language if it is supported, otherwise English. Text lookups fall back to English instead of crashing, including in the background.
* Why ticks undid themselves: when a task was completed, it left the "not completed" list in the cloud, and that event overwrote the local change with old cloud data before the save arrived. Recently ticked tasks now ignore those stale events.
* The widget waits for its data to be saved before redrawing, looks up each day's items directly instead of scanning everything for each of the 42 days, and saves in parallel.
* Encryption works again (old unencrypted data still reads). Certificate pinning checks real fingerprints, and debug builds are flagged as not secure.
* Firebase, RevenueCat, Google sign-in (v7), notifications and other packages were upgraded to new major versions, the code was adapted to their new APIs, and the minimum Android version went from 5.0 (API 21) to 6.0 (API 23).
* The hand-drawn Google "G" badge became the official icon.
* **Technical:** `getSafeAppLocalizations`; `_pendingLocalWrites`; `HomeWidget.saveWidgetData` then a 100 ms delay, Kotlin `notifyAppWidgetViewDataChanged` after 300 ms, debounce cut from 1000 to 200 ms; `EncryptionService.encrypt()` (`base64(iv):base64(ciphertext)`), `SecurityService.getHardenedHttpClient()`, `isEnvironmentSecure()` returns `kReleaseMode`; `google_sign_in` 7.x, `flutter_local_notifications` 22.x, `purchases_flutter` 10.x; `android.builtInKotlin=true`.

#### Testing
* `0c7f605` mentions "test expansion"; numbers not recorded.

## Pro Features, ROCIs Schedule Removed & Widget Improvements - 2026-05-30 to 2026-06-04 (1.0.2+22 to 1.0.3+24)

Source: CHANGELOG, and commits `3cfb4b0` "feat: release v1.0.3 with new premium features", `cabd23a` "chore: remove rocis schedule and improve task widgets" and `24f4014` "bug fixes" (all 2026-06-04).

#### Problems & User Requirements
* Add more Pro features.
* Completed tasks only showed after a manual sync.

#### Solutions Applied
* With "Show Completed Tasks" on, completed tasks are fetched in the background.
* Pro: fingerprint or face unlock, with PIN as backup; file attachments on tasks; private tasks show only their title until unlocked.
* Google Calendar events tagged "(ROCIsTasks)" or "(RT)" are turned into tasks and removed from Google Calendar (Pro).
* Tasks linked to Google Calendar show a small Google icon.
* Repeating tasks and the Insights tab were removed. (Repeating tasks came back on 2026-08-20.)
* The connection to ROCIs Schedule was removed (`cabd23a`, 868 lines deleted). It came back on 2026-08-20.
* CI builds were made faster with Gradle caching.
* **Technical:** `TaskProvider` unit tests added (1.0.2+22).

#### Testing
* Unit tests for `TaskProvider` added. Results not recorded.

## Account Safety, Arabic & Pro Features - 2026-05-21 to 2026-05-24 (1.0.1+12 to 1.0.2+21)

Source: CHANGELOG, and commits `642b757` "ver 19(1.0.1)", `6522003` "20(1.0.2)", `66b364c` "pubspec fix" and CI fixes (2026-05-24).

#### Problems & User Requirements
* Pro status could carry over to a different account on the same phone.
* "Restore purchases" crashed when the receipt belonged to another account, and said "Purchases restored" even when nothing was found.
* An account could be deleted without confirming the password.
* The web app crashed on subscription actions.

Story: Pro carrying over between accounts on one phone: how did you discover it?

#### Solutions Applied
* Email and password sign-in and registration (with password reset), next to Google sign-in.
* A theme choice: system, light or dark, with Material You colors.
* Pro: private categories and a PIN-locked private mode; extra snooze options; repeating "nag" reminders after the due time; quiet hours; an accent color; widget filters; reminders held back until all subtasks are done.
* RevenueCat now logs in and out with the app account, so Pro belongs to the account. A failed restore no longer crashes, and "restored" shows only when there is an active subscription.
* Deleting an account asks for the password (or Google sign-in) again.
* Subscription actions are blocked on the web; missing RevenueCat keys show a clear error; keys can be passed in at build time.
* Arabic translation; the paywall uses RevenueCat's own paywall screen.
* **Technical:** entitlement ID in `AppConfig`; RevenueCat `logIn`/`logOut` on auth changes; `--dart-define` RevenueCat keys; `context.mounted` checks.

#### Testing
* Not recorded.

## Analytics Dashboard, Smart Add & Quick Actions - 2026-05-14 to 2026-05-16 (1.0.1+9 to 1.0.1+11)

Source: CHANGELOG. The next commit is `3ffe4cd` "feat(analytics): add productivity analytics dashboard" (2026-05-22).

#### Problems & User Requirements
* The production App Bundle wouldn't build because of a "non-constant IconData" error.
* Analytics events contained raw task IDs.

#### Solutions Applied
* The build error was fixed (Flutter could not trim unused icons).
* Task IDs were removed from analytics, and all app links use HTTPS.
* A "Skip" button in onboarding; translated notification actions; RevenueCat's Customer Center for managing subscriptions.
* An Insights dashboard with completion trends and a category chart (removed again on 2026-06-04).
* Smart Add: dates and times typed in a task title are detected.
* Home screen shortcuts (new task, trash, sync) and pinned tasks.
* **Technical:** onboarding finish via `GoRouter`; locale handling in the background handler.

#### Testing
* Not recorded.

## "Prod Ready": The Launch-Week Fixes Reach Git - 2026-05-10 (1.0.1+8)

Source: commit `d3a15db` "Prod Ready" (33 files, 2,674 lines added, 1,236 removed). It is the first commit after 2026-02-23, and it holds the code for the fixes from 2026-04-29 and 2026-04-30 described in the next entries. It also added `DEPLOYMENT_GUIDE.md` and `PRODUCTION_READINESS_REPORT.md`.

#### Testing
* Not recorded.

## Launch Week, Bug 2: Tasks Wiped on Startup & Sign-In on Every Launch - 2026-04-30 (1.0.1+8)

Source: CHANGELOG 1.0.1+8, and the code before and after commit `d3a15db`.

#### Problems & User Requirements
* Two days after the first release, local tasks were being deleted when the app started.
* Users were asked to sign in again every time they opened the app.

Story: How did you notice it? What did you think it was at first? How long did it take to find? How did it feel?

#### Solutions Applied
* Why: the task list listened for sign-in changes, and whenever it heard "no user" it treated that as a sign-out and deleted every local task. When the app starts, Firebase can report "no user" for a moment before it has restored the saved session. So a normal app start could look like a sign-out, and the tasks were wiped.
* Local data is now deleted only if a user was signed in before and then signs out. The app also remembers who was signed in when it started.
* Sign-in on every launch: the app treated that first "no user" as final. Now, if the first answer is "no user", it waits 1.5 seconds for Firebase to restore the session before deciding.
* Syncing at startup no longer waits for a network check, and it runs in the background so it doesn't hold up the first screen.
* The same release made search, the trash, haptics and overdue colors part of the app, and fixed text clipping and calendar colors in the Full Calendar widget.
* **Technical:** `_lastUserId` guard around `_source.clearAll()` in the `authStateChanges` listener in [task_provider.dart](../lib/features/tasks/presentation/providers/task_provider.dart); `_initCompleter` with a 1500 ms delay on a null first event in [auth_service.dart](../lib/core/services/auth_service.dart).

#### Testing
* Not recorded.

## Launch Week, Bug 1: Tasks Disappearing Because of Two Box Names - 2026-04-29 (1.0.1+5 and 1.0.1+6)

Source: CHANGELOG 1.0.1+5 and 1.0.1+6, and the code before and after commit `d3a15db`.

#### Problems & User Requirements
* The day after the first release, tasks "sometimes disappeared in the background" (CHANGELOG 1.0.1+6), and the Full Calendar widget showed them unreliably.
* Completing a task from a notification, which runs while the app is closed, didn't work properly.

Story: How did you notice it? What did you think it was at first? How long did it take to find? How did it feel?

#### Solutions Applied
* Why: the app stores tasks on the phone in a Hive "box", which is like a named file. The main app saved tasks in a box called `tasksBox`. The code that runs in the background, for example when "Complete" is tapped on a notification, opened a box called `tasks`: a different, empty box. So the background code looked for the task in the wrong place and never found it. The code was also written to then rebuild the widget's task list from that same empty box. Exactly what each user saw is unclear from the code; the CHANGELOG describes it as tasks disappearing.
* The background code now uses the same box name as the rest of the app, taken from one shared constant, so the two can't drift apart again.
* The same releases also fixed the widget's "today" date, put local tasks first in the widget, showed multi-day Google Calendar events correctly, stopped text spilling out of the day cells, and kept widget filters in sync. Spanish and RevenueCat subscriptions were added.
* **Technical:** `Hive.openBox<Task>('tasks')` in `_completeTaskInBackground` changed to `Hive.openBox<Task>(LocalTaskSource.boxName)` (`'tasksBox'`) in [background_handler.dart](../lib/core/services/background_handler.dart). The wrong name was in the code from commit `ccc131b` (2026-01-03), when the background code was written, until `d3a15db` (2026-05-10).

#### Testing
* Not recorded.

## First Public Release - 2026-04-28 (1.0.0+4)

Source: CHANGELOG only. There are no commits between 2026-02-23 and 2026-05-10.

#### Problems & User Requirements
* The first public release of ROCIs Tasks.

#### Solutions Applied
* The CHANGELOG lists: the core task features, Google sign-in, tasks saved on the phone (Hive) and synced to the cloud (Firestore), and Android home screen widgets.
* **Technical:** unclear from the code which commit was built; the last commit before it is `14e6ab1` (2026-02-23, version 1.0.0+2).

#### Testing
* Not recorded.

## Gap in Git History - 2026-02-23 to 2026-05-10

There are no commits in these eleven weeks, which include the first release on 2026-04-28. Work from this time either reached git in `d3a15db` on 2026-05-10 or is known only from the CHANGELOG.

## Getting Ready for Production: Encryption Off, Sync, Analytics & Payments - 2026-02-06 to 2026-02-23 (1.0.0+2)

Source: commits `7741c8e` "calendarFix", `555c3ea` "remove encryption", `330e256` "syncing and signing" (2026-02-06), `7d2d2e7` and `16f3f89` "prod" (2026-02-12), `a495155` "before monet" (2026-02-13), `6ca9397` "prod_ready" (2026-02-21) and `14e6ab1` (2026-02-23).

#### Problems & User Requirements
* Users saw errors when their encrypted data couldn't be decrypted.
* Get the app ready for production and for making money.

Story: The decryption errors that led to turning encryption off: what did they look like for users, and how hard was the decision?

#### Solutions Applied
* The encryption key was moved to more reliable storage, with a move from the old storage (`7741c8e`).
* Encryption was then switched off. The code comment says: "Encryption is disabled per user request to resolve persistent decryption errors". Instead of showing "[DECRYPTION_ERROR]" or "[SECURE_DATA_LOCKED]", text that can't be decrypted is shown as it is stored (`555c3ea`). Encryption came back on 2026-06-12.
* Sync and sign-in fixes in Settings and the task list (`330e256`).
* Error handling, retries, input checks and widget data were improved (`16f3f89`).
* An analytics service, Firestore security rule changes and a monetization plan (`monetize.md`) were added (`a495155`, "before monet").
* A large clean-up across 81 files, with backup, logging and sync status services and a first version of the ROCIs Schedule link (`6ca9397`).
* RevenueCat's Customer Center for subscriptions (`14e6ab1`).
* **Technical:** `encryption_service.dart`, `firestore_service.dart`, `analytics_service.dart`, `schedule_firestore_service.dart`, `subscription_service.dart`.

#### Testing
* Not recorded.

## The First Month in Git: From Initial Commit to Themes - 2026-01-02 to 2026-01-29 (1.0.0+1)

Source: commits from `efac4a9` "Initial commit" (2026-01-02) to `0e43425` "prod almost ready" (2026-01-29). Work from before 2026-01-02 (the project started around November 2025) is not in git.

#### Problems & User Requirements
* Build the first full version: tasks, cloud sync, notifications, calendar and widgets.

#### Solutions Applied
* 2026-01-02: the whole app arrived in one commit (`18c1938`, 243 files, about 19,500 lines): sign-in, Firestore, notifications, the calendar and themes. The same day brought the Full Calendar widget (`4310a75` "fullcal"), working home screen widgets (`4620cb1` "Widgets working") and data encryption (`cac30d7` "Encryption").
* 2026-01-03: a fix for scheduled notifications using the phone's time zone (`35312e6` "sched noti fix", tagged `alpha`), then background actions and widget data (`ccc131b` "production ready", tagged `beta`). This commit wrote the background code that opened the `tasks` box, the cause of launch-week bug 1 (see 2026-04-29).
* 2026-01-07: offline mode with an online and offline check (`b9b279f` "offline").
* 2026-01-13 to 2026-01-22: app configuration, caching, conflict handling and error services (`09fce2a` "fixed", `02b7b3e`, `bb1dd32`).
* 2026-01-29: theming, calendar colors and reading timetables from ROCIs Schedule (`a27720e` "themeing", 56 files), then clean-up (`0e43425` "prod almost ready").
* **Technical:** `auth_service.dart`, `firestore_service.dart`, `notification_service.dart` (`zonedSchedule`), `encryption_service.dart`, `connectivity_service.dart`, `conflict_resolution_service.dart`, `calendar_color_service.dart`, `schedule_data.dart`, `background_handler.dart`, `widget_data_service.dart`.

#### Testing
* Not recorded.

## Before Git - around November 2025 to 2026-01-01

The project started around November 2025. Git history begins on 2026-01-02, so nothing from before that date can be checked, and this file doesn't describe it.

Story: What made you start building ROCIs Tasks? What did the first version look like?


# Release smoke test (every release, on a real phone, before the Play upload)

Why: 2.3.7 shipped a bug where the keyboard closed as soon as it opened in
every bottom sheet (dhikr add, amal add, ...). All 1944 tests passed; the
phone check of that release looked only at the changed screens. A change to
something shared (sheets, scaffolds, MediaQuery, theme, text fields, the
router) can break screens nobody looked at. So every release runs this list,
whatever it changes. It takes about 5 minutes.

Install the release AAB over the old one (`aab-install.ps1 -KeepData`), on a
phone with the 3-button navigation bar if possible, then:

1. Typing (keyboard opens, stays open, text appears, save works):
   - Dhikr page: + → name and count → save.
   - Amal page: + → name → save.
   - Routine: New time → own time → name.
   - Goals: new goal → title.
   - Muhasabah: write a line.
   - Sign-in screen: email field.
2. Sheets: each sheet above shows its last row and its button above the
   navigation bar, also with the keyboard closed.
3. Counting: tap the dhikr counter 5 times; mark one prayer on the prayer
   page and one amal.
4. Widgets: one tap on the prayer widget and one on the routine widget,
   then open the app: the marks are there.
5. A reminder preview (Settings → reminders) shows and closes.
6. Bangla and English: open Home and Settings in both.

Any failure stops the upload. Then on Play: staged rollout (20 %) for a day,
watch the Release dashboard (crashes, ANRs) and the reviews, then 100 %.

# Release 2.2.0+2078 (production)

Last production build: 2.1.0+64 (2026-11-10). Everything merged since then
ships (#145-#163). The build number jumps to 2078 because local release
APKs 2065-2077 are installed on the test phone; Play's update must be
higher to install over them.

## Checklist
1. Branch `release/2.2.0` from origin/main, version `2.2.0+2078`.
2. `flutter test --concurrency=2` and `flutter analyze` green (no Kotlin
   change since 2.1.0).
3. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`;
   upload certificate SHA-256 must be
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
4. No AndroidManifest, Gradle or Supabase change since 2.1.0: no new
   permission declarations; Supabase has nothing to apply.
5. Play Console: production, release notes below.

## Release notes (Play, under 500 characters each)

<bn-BD>
নতুন:
• রুটিন এখন এক সময় করে: উপরে সময় বেছে নিন, আমল-যিকির-দোয়া আলাদা
• দোয়া পাঠ মোড: একটার পর একটা দোয়া, "পড়েছি, পরেরটা"
• যিকির মোড: বড় তাসবিহ, লক্ষ্য পূরণ হলে নিজে থেকেই পরেরটা
• আরবি ফন্ট বাছাই, মোটা লেখা, সহজে পড়ার মোড, পুরো অ্যাপের লেখার আকার
• নতুন সাজানো সেটিংস, খোঁজার সুবিধা
• জামাতের সময়, যিকির ও পড়ালেখায় সময় ধরে ভাগ
অনেক ছোটখাটো ভুল ঠিক করা হয়েছে।
</bn-BD>

<en-US>
New:
• Routine one time at a time: pick a time, amal, dhikr and duas apart
• Dua reader: duas one after another, "read, next"
• Dhikr session: big tasbih, moves on by itself at the target
• Arabic fonts, bold text, easy reading mode, app-wide text size
• Redesigned settings with search
• Jamaat times; Dhikr and Reading grouped by prayer time
Many small fixes.
</en-US>

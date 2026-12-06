# Amal Tracker marketing playbook (for any Claude session)

Written 2026-12-06 from the owner's feedback, which until now lived only in one
Claude account's memory. Read it before any post, video, image or ad work.
App facts and features: `D:\work\Products\Amal Tracker\other\amal-tracker-all-features.md`.
Never claim a feature that is not in that list or in the app.

## 1. How the owner wants Claude to work

- Reply in Bangla; keep code, file names and technical terms in English.
- Plan first: show the plan, wait for "হ্যাঁ", then build. The owner's words
  for this are "darao lafao kno".
- **Show before you publish.** Before anything goes public (Page, profile,
  Instagram, YouTube, group, ad, Play listing), show the exact text and the
  image or video, and get an OK for *that content*. A "হ্যাঁ" to a plan does
  not approve the content.
- **List every flaw before publishing, never after.** Examples: personal data
  in screenshots, old UI, wrong numbers, cut text. Then ask: fix first, or
  publish as is?
- **Trust the owner's facts and numbers** (e.g. "১০ লাখ জিকির",
  download counts). Do not offer to verify them; he finds that insulting.
  Do flag typos and format problems, e.g. "১০০০০০০" → "১০ লাখ".
- Do exactly what he asked, everywhere he asked. In 2026-12-05 Instagram was
  dropped without asking and he had to say "sob jaygay jabe".
- If something looks wrong (e.g. a post seems live too early), check first
  and then tell him calmly, with proof.
- No long scroll on phones: on web pages use compact tiles, 3 per row.
- When he must copy a long secret between tabs, inject a one-click copy
  button. Never type secrets yourself, and never put keys in files or chat.
- Files over 10 MB: the Chrome tool cannot upload them. Open the picker and
  ask him to choose the file.

## 2. Channels

| Where | Language | Notes |
|---|---|---|
| FB Page "Islamic Amal Tracker" (facebook.com/islamicamaltracker, id 1241669565690051) | Bangla | Download / links go in the **first comment**, as the Page |
| Owner's FB profile "Saleque Bin Hossain Alif" (professional mode) | Bangla | Big feature posts and videos; links in the first comment |
| Instagram @islamicamaltracker | English ("cool" tone) for normal posts | Links do not work in comments: comment "link in bio" |
| YouTube @arvisalek (owner's channel) | Bangla titles + `#shorts` | Links in the description. Playlists: Full Guide (long videos), "আমল ট্র্যাকার: ছোট টিপস (Shorts)" |
| Niyamah FB group (💚💚💚নিয়ামাহ্💚💚💚) | Bangla | A share from the profile waits for admin approval |
| Effy Auto Post (effy-market admin, store `amal-tracker`) | Bangla | Daily Page posts 10:30 and 18:30; auto-approve is off |

Standard link comment:
```
🌸 নিয়ামাহ: https://www.facebook.com/Niyamah.bd
🤍 Islamic Amal Tracker: https://www.facebook.com/islamicamaltracker
📲 অ্যাপ: https://play.google.com/store/apps/details?id=com.amaltracker.app
```
Current stats (owner, 2026-11-27): 4,500+ downloads, 50+ reviews, rating 4.7.
Use the newest numbers he gives you.

### Scheduling gotchas
- Business Suite reels composer: post to the Page, Instagram and groups at
  once. The time field is segmented (hour / minute / AM-PM); check the
  Scheduled tab afterwards.
- A scheduled FB reel opens by its link for admins **before** it is public.
  That is not "published early": check the Page's Reels tab.
- To cancel a schedule, use "Manage post → Move to Drafts" (it shows as
  "Failed to publish").
- YouTube upload: typing a hashtag in the title opens an autocomplete, and
  Enter or Escape can close the dialog. Reopen it with "Edit draft". Pick the
  time from the list; a typed time does not stick.
- To comment as the Page, switch the identity on the comment box avatar.
  Switch back to the profile afterwards.
- To comment on Instagram as @islamicamaltracker, use Business Suite
  (post → comment box). The Chrome Instagram login is a different account.

## 3. Video style (owner: "best of best", 2026-12-04)

Reference project: `D:\amal challenges\week 1\videos\premium\` (Remotion).
- Source: `src/` Hook, Part1, Part2, Vid2, Full, Master.
- Raw clips: `..\edited\`.
- Latest output: `out\amal-challenge-full-v3.mp4` (65 s, 1080x1920).
- `node_modules` is a junction to the guide-promo project.

The approved hook:
- A gold counter (e.g. "১০ লাখ", 0 → 10,00,000) slams in with a flash, a ring
  and a shake on impact.
- The speaker walks **in front of** the big text. He is cut out per frame
  with rembg `u2net_human_seg`.
- Floating dhikr words, gold dust and rays.
- The number flies up into a top badge.
- Big gold captions in Baloo Da 2.

Rules for every talking-head edit:
- Never show him talking non-stop. Cut away often (another background or
  scene) while the voice keeps running.
- Key words are super-animated, bold, highlighted kinetic text, each in a
  different style or background.
- The whole video must feel as premium as the hook.
- No shake or jitter while he is on screen.
- A light nasheed under everything, a bit louder at the end. Vary the
  transitions and sound effects.
- Voice fixes: Cartesia sonic-3.6 (bn), clone "alif 2 amal challenge". The
  API key lives only in an env variable: ask the owner, never write it down.
- 9:16 gets cropped in the FB feed, so ads also need a 4:5 version.

Other video projects:
- Full guide: `D:\work\Products\Amal Tracker\videos\full-guide` (README there;
  skill `.agents/skills/amal-guide-video`).
- Play promo in the same style:
  `D:\work\Products\Amal Tracker\videos\app-guide\reels\play-promo\v2\`.

## 4. Image style

- **First choice:** the owner's background
  `D:\work\Products\Amal Tracker\images\backgrounds\Golden Dawn Mosque Arch Background.png`
  (gold arch, glowing mosque skyline, green waves). On top go the brand,
  headline and ribbon, then one or two **real** phones with real screenshots
  (front + tilted), small cream tags, and the 5 points on the green band.
  Template: `images\play-store\_src\poster.html?id=N`, render with
  `node render.mjs`.
- Older cream style: `images\ads\_src\cream916.html`. The phone must look
  real, not flat, with the whole screen visible.
- Stats and report images: premium dark green + gold, few sections, always
  show installs. Template: `images\facebook-post\_src\compare.html`. The
  owner called a cream bar chart "childish" and a dense report "messy".
- Never invent UI. AI images once added fake mosque art and misspelled
  "আমাল".
- The folder `D:\work\Products\Amal Tracker` has only `images\`, `videos\`,
  `screenshots\`, `other\` and a README at the top. Never add new top-level
  folders.

## 5. Ad copy rules (Effy Market rule, also good here)

- The price / "free" must be big and clear.
- Every Amal creative shows: সম্পূর্ণ ফ্রি · কোনো বিজ্ঞাপন নেই · অফলাইনেও চলে.
- Never change live ads or spend without the owner's explicit OK.

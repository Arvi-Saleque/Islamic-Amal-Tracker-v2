import json
from pathlib import Path

en_file = Path("lib/l10n/app_en.arb")
bn_file = Path("lib/l10n/app_bn.arb")

en_keys = {
  "settingsAppGuideTitle": "App Guide",
  "settingsAppGuideSubtitle": "Replay helpful walkthroughs anytime.",
  "settingsReplayHomeGuide": "Replay Home guide",
  "settingsResetAllGuides": "Reset all guides",
  "settingsGuidesResetMessage": "All guides have been reset.",
  "settingsHomeGuideReplayQueued": "Home guide will replay when you return to Home."
}

bn_keys = {
  "settingsAppGuideTitle": "অ্যাপ গাইড",
  "settingsAppGuideSubtitle": "যেকোনো সময় সহায়ক গাইড আবার দেখুন।",
  "settingsReplayHomeGuide": "হোম গাইড আবার দেখুন",
  "settingsResetAllGuides": "সব গাইড রিসেট করুন",
  "settingsGuidesResetMessage": "সব গাইড রিসেট করা হয়েছে।",
  "settingsHomeGuideReplayQueued": "হোমে ফিরলে হোম গাইড আবার দেখানো হবে।"
}

for path, keys in [(en_file, en_keys), (bn_file, bn_keys)]:
    data = json.loads(path.read_text(encoding="utf-8-sig"))
    for k, v in keys.items():
        data[k] = v
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")

print("Updated ARB files successfully.")

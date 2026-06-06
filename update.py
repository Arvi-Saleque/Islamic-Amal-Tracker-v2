import json
import codecs

def update_arb(filepath, is_bn=False):
    with codecs.open(filepath, 'r', 'utf-8') as f:
        content = f.read()
    
    if is_bn:
        old_text = '"prayerTimeSettingsDescription": "আপনার লোকেশন, হিসাবের নিয়ম, আসরের নিয়ম এবং high-latitude নিয়ম বেছে নিন।",'
        new_text = '"prayerTimeSettingsDescription": "আপনার হিসাবের নিয়ম এবং আসরের নিয়ম বেছে নিন।",\n  "prayerTimeSettingsDefaultConcept": "আপনি যদি এই হিসাবের পদ্ধতিগুলো সম্পর্কে নিশ্চিত না হন, তাহলে ডিফল্ট সেটিংস রাখাটাই সবচেয়ে ভালো।",\n  "prayerTimeSettingsAccuracyNote": "আমরা নামাজের সময়কে আরও নির্ভুল এবং নির্ভরযোগ্য করার জন্য নিয়মিত কাজ করে যাচ্ছি।",'
    else:
        old_text = '"prayerTimeSettingsDescription": "Choose your location, calculation rule, Asr rule, and high-latitude adjustment.",'
        new_text = '"prayerTimeSettingsDescription": "Choose your calculation rule and Asr rule.",\n  "prayerTimeSettingsDefaultConcept": "If you are unsure about these calculation methods, it is perfectly fine to leave them on their default settings.",\n  "prayerTimeSettingsAccuracyNote": "We are continuously working to make the prayer time calculations more accurate and reliable.",'
        
    content = content.replace(old_text, new_text)
    
    with codecs.open(filepath, 'w', 'utf-8') as f:
        f.write(content)

update_arb('lib/l10n/app_bn.arb', True)
update_arb('lib/l10n/app_en.arb', False)

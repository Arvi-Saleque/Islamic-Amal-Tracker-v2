class LocationNameLocalizer {
  static final Map<String, String> _bnTranslations = {
    // Divisions & Common
    'Dhaka': 'ঢাকা',
    'Chattogram': 'চট্টগ্রাম',
    'Rajshahi': 'রাজশাহী',
    'Khulna': 'খুলনা',
    'Barishal': 'বরিশাল',
    'Sylhet': 'সিলেট',
    'Rangpur': 'রংপুর',
    'Mymensingh': 'ময়মনসিংহ',
    'Dhaka City (Sadar)': 'ঢাকা শহর',
    'Chattogram City': 'চট্টগ্রাম শহর',
    'Rajshahi City': 'রাজশাহী শহর',
    'Khulna City': 'খুলনা শহর',
    'Barishal City': 'বরিশাল শহর',
    'Sylhet City': 'সিলেট শহর',
    
    // Dhaka Division
    'Gazipur': 'গাজীপুর',
    'Narayanganj': 'নারায়ণগঞ্জ',
    'Tangail': 'টাঙ্গাইল',
    'Narsingdi': 'নরসিংদী',
    'Faridpur': 'ফরিদপুর',
    'Gopalganj': 'গোপালগঞ্জ',
    'Madaripur': 'মাদারীপুর',
    'Rajbari': 'রাজবাড়ী',
    'Shariatpur': 'শরীয়তপুর',
    'Manikganj': 'মানিকগঞ্জ',
    'Munshiganj': 'মুন্সীগঞ্জ',
    'Kishoreganj': 'কিশোরগঞ্জ',

    // Chattogram Division
    'Cox\'s Bazar': 'কক্সবাজার',
    'Comilla': 'কুমিল্লা',
    'Feni': 'ফেনী',
    'Brahmanbaria': 'ব্রাহ্মণবাড়িয়া',
    'Rangamati': 'রাঙ্গামাটি',
    'Bandarban': 'বান্দরবান',
    'Khagrachhari': 'খাগড়াছড়ি',
    'Chandpur': 'চাঁদপুর',
    'Noakhali': 'নোয়াখালী',
    'Lakshmipur': 'লক্ষ্মীপুর',

    // Rajshahi Division
    'Bogura': 'বগুড়া',
    'Pabna': 'পাবনা',
    'Sirajganj': 'সিরাজগঞ্জ',
    'Naogaon': 'নওগাঁ',
    'Natore': 'নাটোর',
    'Joypurhat': 'জয়পুরহাট',
    'Chapainawabganj': 'চাঁপাইনবাবগঞ্জ',

    // Khulna Division
    'Jashore': 'যশোর',
    'Kushtia': 'কুষ্টিয়া',
    'Satkhira': 'সাতক্ষীরা',
    'Bagerhat': 'বাগেরহাট',
    'Jhenaidah': 'ঝিনাইদহ',
    'Magura': 'মাগুরা',
    'Meherpur': 'মেহেরপুর',
    'Narail': 'নড়াইল',
    'Chuadanga': 'চুয়াডাঙ্গা',

    // Barishal Division
    'Patuakhali': 'পটুয়াখালী',
    'Bhola': 'ভোলা',
    'Pirojpur': 'পিরোজপুর',
    'Barguna': 'বরগুনা',
    'Jhalokati': 'ঝালকাঠি',

    // Sylhet Division
    'Moulvibazar': 'মৌলভীবাজার',
    'Habiganj': 'হবিগঞ্জ',
    'Sunamganj': 'সুনামগঞ্জ',

    // Rangpur Division
    'Dinajpur': 'দিনাজপুর',
    'Kurigram': 'কুড়িগ্রাম',
    'Gaibandha': 'গাইবান্ধা',
    'Thakurgaon': 'ঠাকুরগাঁও',
    'Panchagarh': 'পঞ্চগড়',
    'Nilphamari': 'নীলফামারী',
    'Lalmonirhat': 'লালমনিরহাট',

    // Mymensingh Division
    'Jamalpur': 'জামালপুর',
    'Netrokona': 'নেত্রকোনা',
    'Sherpur': 'শেরপুর',
  };

  /// Translates a location string to Bengali if the current locale is 'bn'.
  static String localize(String englishName, String localeCode) {
    if (localeCode != 'bn') return englishName;

    // Check exact match
    if (_bnTranslations.containsKey(englishName)) {
      return _bnTranslations[englishName]!;
    }

    // Try to strip "Sadar", "City" to see if we can match the base name
    String baseName = englishName
        .replaceAll(' Sadar', '')
        .replaceAll(' City', '')
        .trim();
        
    if (_bnTranslations.containsKey(baseName)) {
      final bnBase = _bnTranslations[baseName]!;
      if (englishName.contains('Sadar')) return '$bnBase সদর';
      if (englishName.contains('City')) return '$bnBase শহর';
      return bnBase;
    }

    return englishName;
  }
}

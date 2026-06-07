class BangladeshCity {
  const BangladeshCity({
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final double latitude;
  final double longitude;
}

class BangladeshDistrict {
  const BangladeshDistrict({required this.name, required this.cities});

  final String name;
  final List<BangladeshCity> cities;
}

class BangladeshDivision {
  const BangladeshDivision({required this.name, required this.districts});

  final String name;
  final List<BangladeshDistrict> districts;
}

const String bangladeshTimezone = 'Asia/Dhaka';

const List<BangladeshDivision> bangladeshLocations = [
  BangladeshDivision(
    name: 'Dhaka',
    districts: [
      BangladeshDistrict(
        name: 'Dhaka',
        cities: [
          BangladeshCity(
            name: 'Dhaka City (Sadar)',
            latitude: 23.8103,
            longitude: 90.4125,
          ),
          BangladeshCity(name: 'Savar', latitude: 23.8583, longitude: 90.2667),
          BangladeshCity(
            name: 'Dhamrai',
            latitude: 23.9183,
            longitude: 90.2117,
          ),
          BangladeshCity(
            name: 'Keraniganj',
            latitude: 23.6844,
            longitude: 90.3581,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Gazipur',
        cities: [
          BangladeshCity(
            name: 'Gazipur Sadar',
            latitude: 23.9999,
            longitude: 90.4203,
          ),
          BangladeshCity(name: 'Tongi', latitude: 23.8817, longitude: 90.4012),
          BangladeshCity(
            name: 'Kaliakair',
            latitude: 24.0667,
            longitude: 90.2167,
          ),
          BangladeshCity(
            name: 'Sreepur',
            latitude: 24.2000,
            longitude: 90.4833,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Narayanganj',
        cities: [
          BangladeshCity(
            name: 'Narayanganj Sadar',
            latitude: 23.6238,
            longitude: 90.5000,
          ),
          BangladeshCity(
            name: 'Sonargaon',
            latitude: 23.6389,
            longitude: 90.6028,
          ),
          BangladeshCity(
            name: 'Araihazar',
            latitude: 23.7917,
            longitude: 90.6500,
          ),
          BangladeshCity(
            name: 'Rupganj',
            latitude: 23.7944,
            longitude: 90.5222,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Tangail',
        cities: [
          BangladeshCity(
            name: 'Tangail Sadar',
            latitude: 24.2500,
            longitude: 89.9167,
          ),
          BangladeshCity(
            name: 'Mirzapur',
            latitude: 24.1028,
            longitude: 90.0972,
          ),
          BangladeshCity(
            name: 'Madhupur',
            latitude: 24.6167,
            longitude: 90.0333,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Narsingdi',
        cities: [
          BangladeshCity(
            name: 'Narsingdi Sadar',
            latitude: 23.9229,
            longitude: 90.7177,
          ),
          BangladeshCity(
            name: 'Madhabdi',
            latitude: 23.8967,
            longitude: 90.6611,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Faridpur',
        cities: [
          BangladeshCity(
            name: 'Faridpur Sadar',
            latitude: 23.6071,
            longitude: 89.8429,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Gopalganj',
        cities: [
          BangladeshCity(
            name: 'Gopalganj Sadar',
            latitude: 23.0050,
            longitude: 89.8267,
          ),
          BangladeshCity(
            name: 'Tungipara',
            latitude: 22.9009,
            longitude: 89.9016,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Madaripur',
        cities: [
          BangladeshCity(
            name: 'Madaripur Sadar',
            latitude: 23.1641,
            longitude: 90.1896,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Rajbari',
        cities: [
          BangladeshCity(
            name: 'Rajbari Sadar',
            latitude: 23.7574,
            longitude: 89.6524,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Shariatpur',
        cities: [
          BangladeshCity(
            name: 'Shariatpur Sadar',
            latitude: 23.2106,
            longitude: 90.3510,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Manikganj',
        cities: [
          BangladeshCity(
            name: 'Manikganj Sadar',
            latitude: 23.8617,
            longitude: 89.9993,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Munshiganj',
        cities: [
          BangladeshCity(
            name: 'Munshiganj Sadar',
            latitude: 23.5422,
            longitude: 90.5305,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Kishoreganj',
        cities: [
          BangladeshCity(
            name: 'Kishoreganj Sadar',
            latitude: 24.4310,
            longitude: 90.7818,
          ),
          BangladeshCity(
            name: 'Bhairab',
            latitude: 24.0506,
            longitude: 90.9856,
          ),
        ],
      ),
    ],
  ),
  BangladeshDivision(
    name: 'Chattogram',
    districts: [
      BangladeshDistrict(
        name: 'Chattogram',
        cities: [
          BangladeshCity(
            name: 'Chattogram City',
            latitude: 22.3569,
            longitude: 91.7832,
          ),
          BangladeshCity(
            name: 'Hathazari',
            latitude: 22.5083,
            longitude: 91.8083,
          ),
          BangladeshCity(name: 'Patiya', latitude: 22.2989, longitude: 91.9772),
        ],
      ),
      BangladeshDistrict(
        name: 'Cox\'s Bazar',
        cities: [
          BangladeshCity(
            name: 'Cox\'s Bazar Sadar',
            latitude: 21.4272,
            longitude: 92.0058,
          ),
          BangladeshCity(name: 'Teknaf', latitude: 20.8583, longitude: 92.3083),
        ],
      ),
      BangladeshDistrict(
        name: 'Comilla',
        cities: [
          BangladeshCity(
            name: 'Comilla Sadar',
            latitude: 23.4682,
            longitude: 91.1786,
          ),
          BangladeshCity(name: 'Laksam', latitude: 23.2417, longitude: 91.1250),
        ],
      ),
      BangladeshDistrict(
        name: 'Feni',
        cities: [
          BangladeshCity(
            name: 'Feni Sadar',
            latitude: 23.0135,
            longitude: 91.3962,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Brahmanbaria',
        cities: [
          BangladeshCity(
            name: 'Brahmanbaria Sadar',
            latitude: 23.9571,
            longitude: 91.1119,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Rangamati',
        cities: [
          BangladeshCity(
            name: 'Rangamati Sadar',
            latitude: 22.6574,
            longitude: 92.1771,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Bandarban',
        cities: [
          BangladeshCity(
            name: 'Bandarban Sadar',
            latitude: 22.1950,
            longitude: 92.2184,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Khagrachhari',
        cities: [
          BangladeshCity(
            name: 'Khagrachhari Sadar',
            latitude: 23.1192,
            longitude: 91.9847,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Chandpur',
        cities: [
          BangladeshCity(
            name: 'Chandpur Sadar',
            latitude: 23.2321,
            longitude: 90.6631,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Noakhali',
        cities: [
          BangladeshCity(
            name: 'Noakhali Sadar',
            latitude: 22.8698,
            longitude: 91.0991,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Lakshmipur',
        cities: [
          BangladeshCity(
            name: 'Lakshmipur Sadar',
            latitude: 22.9426,
            longitude: 90.8417,
          ),
        ],
      ),
    ],
  ),
  BangladeshDivision(
    name: 'Rajshahi',
    districts: [
      BangladeshDistrict(
        name: 'Rajshahi',
        cities: [
          BangladeshCity(
            name: 'Rajshahi City',
            latitude: 24.3745,
            longitude: 88.6042,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Bogura',
        cities: [
          BangladeshCity(
            name: 'Bogura Sadar',
            latitude: 24.8481,
            longitude: 89.3730,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Pabna',
        cities: [
          BangladeshCity(
            name: 'Pabna Sadar',
            latitude: 24.0042,
            longitude: 89.2336,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Sirajganj',
        cities: [
          BangladeshCity(
            name: 'Sirajganj Sadar',
            latitude: 24.4577,
            longitude: 89.7080,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Naogaon',
        cities: [
          BangladeshCity(
            name: 'Naogaon Sadar',
            latitude: 24.8054,
            longitude: 88.9482,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Natore',
        cities: [
          BangladeshCity(
            name: 'Natore Sadar',
            latitude: 24.4102,
            longitude: 89.0076,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Joypurhat',
        cities: [
          BangladeshCity(
            name: 'Joypurhat Sadar',
            latitude: 25.0968,
            longitude: 89.0227,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Chapainawabganj',
        cities: [
          BangladeshCity(
            name: 'Chapainawabganj Sadar',
            latitude: 24.5965,
            longitude: 88.2718,
          ),
        ],
      ),
    ],
  ),
  BangladeshDivision(
    name: 'Khulna',
    districts: [
      BangladeshDistrict(
        name: 'Khulna',
        cities: [
          BangladeshCity(
            name: 'Khulna City',
            latitude: 22.8456,
            longitude: 89.5403,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Jashore',
        cities: [
          BangladeshCity(
            name: 'Jashore Sadar',
            latitude: 23.1664,
            longitude: 89.2081,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Kushtia',
        cities: [
          BangladeshCity(
            name: 'Kushtia Sadar',
            latitude: 24.0901,
            longitude: 89.0820,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Satkhira',
        cities: [
          BangladeshCity(
            name: 'Satkhira Sadar',
            latitude: 22.7185,
            longitude: 89.0705,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Bagerhat',
        cities: [
          BangladeshCity(
            name: 'Bagerhat Sadar',
            latitude: 22.6516,
            longitude: 89.7859,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Jhenaidah',
        cities: [
          BangladeshCity(
            name: 'Jhenaidah Sadar',
            latitude: 23.5448,
            longitude: 89.1726,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Magura',
        cities: [
          BangladeshCity(
            name: 'Magura Sadar',
            latitude: 23.4873,
            longitude: 89.4199,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Meherpur',
        cities: [
          BangladeshCity(
            name: 'Meherpur Sadar',
            latitude: 23.7622,
            longitude: 88.6318,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Narail',
        cities: [
          BangladeshCity(
            name: 'Narail Sadar',
            latitude: 23.1693,
            longitude: 89.5044,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Chuadanga',
        cities: [
          BangladeshCity(
            name: 'Chuadanga Sadar',
            latitude: 23.6401,
            longitude: 88.8524,
          ),
        ],
      ),
    ],
  ),
  BangladeshDivision(
    name: 'Barishal',
    districts: [
      BangladeshDistrict(
        name: 'Barishal',
        cities: [
          BangladeshCity(
            name: 'Barishal City',
            latitude: 22.7010,
            longitude: 90.3535,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Patuakhali',
        cities: [
          BangladeshCity(
            name: 'Patuakhali Sadar',
            latitude: 22.3596,
            longitude: 90.3297,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Bhola',
        cities: [
          BangladeshCity(
            name: 'Bhola Sadar',
            latitude: 22.6859,
            longitude: 90.6483,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Pirojpur',
        cities: [
          BangladeshCity(
            name: 'Pirojpur Sadar',
            latitude: 22.5781,
            longitude: 89.9750,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Barguna',
        cities: [
          BangladeshCity(
            name: 'Barguna Sadar',
            latitude: 22.1553,
            longitude: 90.1264,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Jhalokati',
        cities: [
          BangladeshCity(
            name: 'Jhalokati Sadar',
            latitude: 22.6395,
            longitude: 90.1983,
          ),
        ],
      ),
    ],
  ),
  BangladeshDivision(
    name: 'Sylhet',
    districts: [
      BangladeshDistrict(
        name: 'Sylhet',
        cities: [
          BangladeshCity(
            name: 'Sylhet City',
            latitude: 24.8949,
            longitude: 91.8687,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Moulvibazar',
        cities: [
          BangladeshCity(
            name: 'Moulvibazar Sadar',
            latitude: 24.4829,
            longitude: 91.7685,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Habiganj',
        cities: [
          BangladeshCity(
            name: 'Habiganj Sadar',
            latitude: 24.3749,
            longitude: 91.4133,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Sunamganj',
        cities: [
          BangladeshCity(
            name: 'Sunamganj Sadar',
            latitude: 25.0658,
            longitude: 91.3956,
          ),
        ],
      ),
    ],
  ),
  BangladeshDivision(
    name: 'Rangpur',
    districts: [
      BangladeshDistrict(
        name: 'Rangpur',
        cities: [
          BangladeshCity(
            name: 'Rangpur Sadar',
            latitude: 25.7508,
            longitude: 89.2753,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Dinajpur',
        cities: [
          BangladeshCity(
            name: 'Dinajpur Sadar',
            latitude: 25.6217,
            longitude: 88.6354,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Kurigram',
        cities: [
          BangladeshCity(
            name: 'Kurigram Sadar',
            latitude: 25.8054,
            longitude: 89.6361,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Gaibandha',
        cities: [
          BangladeshCity(
            name: 'Gaibandha Sadar',
            latitude: 25.3287,
            longitude: 89.5280,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Thakurgaon',
        cities: [
          BangladeshCity(
            name: 'Thakurgaon Sadar',
            latitude: 26.0336,
            longitude: 88.4619,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Panchagarh',
        cities: [
          BangladeshCity(
            name: 'Panchagarh Sadar',
            latitude: 26.3411,
            longitude: 88.5541,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Nilphamari',
        cities: [
          BangladeshCity(
            name: 'Nilphamari Sadar',
            latitude: 25.9317,
            longitude: 88.8460,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Lalmonirhat',
        cities: [
          BangladeshCity(
            name: 'Lalmonirhat Sadar',
            latitude: 25.9105,
            longitude: 89.4430,
          ),
        ],
      ),
    ],
  ),
  BangladeshDivision(
    name: 'Mymensingh',
    districts: [
      BangladeshDistrict(
        name: 'Mymensingh',
        cities: [
          BangladeshCity(
            name: 'Mymensingh Sadar',
            latitude: 24.7471,
            longitude: 90.4203,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Jamalpur',
        cities: [
          BangladeshCity(
            name: 'Jamalpur Sadar',
            latitude: 24.9372,
            longitude: 89.9328,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Netrokona',
        cities: [
          BangladeshCity(
            name: 'Netrokona Sadar',
            latitude: 24.8700,
            longitude: 90.7200,
          ),
        ],
      ),
      BangladeshDistrict(
        name: 'Sherpur',
        cities: [
          BangladeshCity(
            name: 'Sherpur Sadar',
            latitude: 25.0188,
            longitude: 90.0175,
          ),
        ],
      ),
    ],
  ),
];

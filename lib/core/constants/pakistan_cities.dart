abstract final class PakistanCities {
  static const String defaultCity = 'Lahore';

  static const List<String> all = [
    'Lahore',
    'Karachi',
    'Islamabad',
    'Rawalpindi',
    'Faisalabad',
    'Multan',
    'Peshawar',
    'Quetta',
    'Sargodha',
    'Gujranwala',
    'Sialkot',
    'Hyderabad',
    'Bahawalpur',
    'Abbottabad',
    'Mardan',
    'Sukkur',
    'Larkana',
    'Gujrat',
    'Sahiwal',
    'Sheikhupura',
    'Jhang',
    'Rahim Yar Khan',
    'Okara',
    'Kasur',
    'Dera Ghazi Khan',
    'Wah Cantonment',
    'Nawabshah',
    'Mingora',
    'Jhelum',
    'Kohat',
    'Dera Ismail Khan',
    'Mirpur Khas',
    'Hafizabad',
    'Chiniot',
    'Burewala',
    'Khanewal',
    'Sadiqabad',
    'Bahawalnagar',
    'Mandi Bahauddin',
    'Muzaffarabad',
  ];

  static List<String> search(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return all;
    return all
        .where((city) => city.toLowerCase().contains(normalized))
        .toList();
  }
}
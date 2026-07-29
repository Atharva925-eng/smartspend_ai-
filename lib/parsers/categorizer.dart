class Categorizer {
  static final Map<String, String> keywordCategoryMap = {
    'swiggy': 'Food',
    'zomato': 'Food',

    'blinkit': 'Grocery',
    'zepto': 'Grocery',
    'bigbasket': 'Grocery',

    'uber': 'Travel',
    'ola': 'Travel',
    'rapido': 'Travel',

    'amazon': 'Shopping',
    'flipkart': 'Shopping',
    'myntra': 'Shopping',

    'netflix': 'Entertainment',
    'spotify': 'Entertainment',
    'hotstar': 'Entertainment',

    'apollo': 'Healthcare',
    'pharmeasy': 'Healthcare',
    'hospital': 'Healthcare',
    'medical': 'Healthcare',

    'electricity': 'Bills & Utilities',
    'water': 'Bills & Utilities',
    'gas': 'Bills & Utilities',
    'mseb': 'Bills & Utilities',

    'college': 'Education',
    'faculty': 'Education',
    'university': 'Education',
    'dmiher': 'Education',
  };

  static String categorizeTransaction(
    String merchantOrPerson,
    String mode,
  ) {
    final merchant = merchantOrPerson.toLowerCase().trim();

    for (final entry in keywordCategoryMap.entries) {
      if (merchant.contains(entry.key)) {
        return entry.value;
      }
    }

    final personRegex = RegExp(
      r'^(mr|mrs|ms|dr)?\.?\s*[A-Za-z]+(\s+[A-Za-z0-9]+){1,4}$',
      caseSensitive: false,
    );

    if (personRegex.hasMatch(merchantOrPerson.trim())) {
      return 'Person Transfer';
    }

    if (mode.toLowerCase() == 'cash') {
      return 'Cash';
    }

    return 'Others';
  }
}
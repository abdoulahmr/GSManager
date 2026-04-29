class AppConstants {
  // --- Business Logic Constants ---

  // Karat Settings
  // The base karat used for calculating the value of used gold purchased from customers.
  static const int usedGoldCalcKarat = 730; 

  // The only allowed karats for new gold inventory coming from suppliers.
  static const List<int> newGoldAllowedKarats = [750, 705];

  // Product Statuses (Must match DB values exactly)
  static const String statusAvailable = 'Available';
  static const String statusSold = 'Sold';
  static const String statusMultiPayment = 'Multi-Payment';
  
  static const List<String> allProductStatuses = [
    statusAvailable,
    statusSold,
    statusMultiPayment,
  ];

  // Used Gold Statuses (Must match DB values exactly)
  static const String usedStatusInStore = 'In-Store';
  static const String usedStatusSentToSupplier = 'SentToSupplier';

  static const List<String> allUsedGoldStatuses = [
    usedStatusInStore,
    usedStatusSentToSupplier,
  ];

  // Supplier Types (Must match DB values exactly)
  static const String supplierTypeConsecutive = 'Consecutive';
  static const String supplierTypeOffer = 'Offer';

  static const List<String> allSupplierTypes = [
    supplierTypeConsecutive,
    supplierTypeOffer,
  ];

  // --- UI / Design Constants ---

  // Spacing
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;

  // Border Radius
  static const double radiusCard = 12.0;
  static const double radiusInput = 8.0;

  // Animation Durations
  static const int durationAnimationMs = 300;
}
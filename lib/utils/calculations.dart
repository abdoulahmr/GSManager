/// Logic for Gold Conversion and Profit calculations
class Calculations {

  /// Generic Gold Karat Converter
  /// Converts weight from one karat to another.
  /// Formula: (Input Weight * Source Karat) / Target Karat
  /// 
  /// Example: Convert 100g of 730k to 750k
  /// Result = (100 * 730) / 750 = 97.33g
  /// 
  /// Example: Convert 10g of 750k to 24k (Pure Gold)
  /// Result = (10 * 750) / 24 = 312.5g
  static double convertGoldWeight(double weight, int sourceKarat, int targetKarat) {
    if (targetKarat == 0) return 0.0;
    return (weight * sourceKarat) / targetKarat;
  }

  /// Helper specifically for converting 730k Used Gold to New Gold Karats (750 or 705).
  /// Uses the generic logic above.
  static double convert730ToTarget(double rawWeight730, int targetKarat) {
    return convertGoldWeight(rawWeight730, 730, targetKarat);
  }

  /// Calculates the monetary value of gold based on price per gram
  static double calculateGoldValue(double weight, double pricePerGram) {
    return weight * pricePerGram;
  }
}
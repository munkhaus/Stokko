/// Pure-Dart reusable domain primitives (zero Flutter or SQLite imports).
/// Shared across Finance, Investing, Health/Nutrition, Habit, and TCG apps.
library;

class MinorUnitMoney {
  const MinorUnitMoney(this.minorUnits, this.currencyCode);

  /// Integer minor units (e.g. øre, cents). Never uses floating-point sums.
  final int minorUnits;
  final String currencyCode;

  MinorUnitMoney operator +(MinorUnitMoney other) {
    _assertSameCurrency(other);
    return MinorUnitMoney(minorUnits + other.minorUnits, currencyCode);
  }

  MinorUnitMoney operator -(MinorUnitMoney other) {
    _assertSameCurrency(other);
    return MinorUnitMoney(minorUnits - other.minorUnits, currencyCode);
  }

  double get majorUnits => minorUnits / 100.0;

  void _assertSameCurrency(MinorUnitMoney other) {
    if (currencyCode != other.currencyCode) {
      throw ArgumentError('Currency mismatch: $currencyCode vs ${other.currencyCode}');
    }
  }
}

class CivilDate {
  const CivilDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  factory CivilDate.fromLocal(DateTime local) => CivilDate(local.year, local.month, local.day);

  /// DST-safe day delta using UTC midnight civil calendar arithmetic.
  int daysUntil(CivilDate other) {
    final a = DateTime.utc(year, month, day);
    final b = DateTime.utc(other.year, other.month, other.day);
    return b.difference(a).inDays;
  }

  String toIsoDate() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

abstract final class UnitConverter {
  static const double _kjPerKcal = 4.184;
  static const double _gramsPerOunce = 28.349523125;

  static double kcalToKj(double kcal) => kcal * _kjPerKcal;
  static double kjToKcal(double kj) => kj / _kjPerKcal;
  static double gramsToOunces(double g) => g / _gramsPerOunce;
  static double ouncesToGrams(double oz) => oz * _gramsPerOunce;

  /// Atwater energy reconciliation check: 4P + 4C + 9F.
  static double atwaterKcal({required double proteinG, required double carbsG, required double fatG}) {
    if (proteinG < 0 || carbsG < 0 || fatG < 0) {
      throw ArgumentError('Macros cannot be negative');
    }
    return (4.0 * proteinG) + (4.0 * carbsG) + (9.0 * fatG);
  }
}

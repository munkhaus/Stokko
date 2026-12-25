/// Pure-Dart global stock exchange trading hours & holiday calendar evaluator
/// (zero external tzdata dependencies).
///
/// Combines:
/// 1. Official exchange holiday calendars (DK/OMXC, SE/OMXS, NO/OSE, XETRA/EU,
///    UK/LSE, US NYSE/NASDAQ, Tokyo/TSE, Hong Kong/HKEX) including movable
///    Easter/Ascension/Whit/US/UK holidays.
/// 2. Optional live session bounds (`regularSessionStartUtc` / `regularSessionEndUtc`)
///    from Yahoo Finance `meta.currentTradingPeriod.regular`, which accurately
///    detect half-day early closes (e.g. Dec 24) and unscheduled market closures.
abstract final class MarketHoursEvaluator {
  /// Evaluates whether the exchange for [symbol]/[exchange] is in regular
  /// trading hours at [nowUtc].
  static bool isExchangeOpen({
    required String symbol,
    required String exchange,
    required DateTime nowUtc,
    DateTime? sessionStartUtc,
    DateTime? sessionEndUtc,
    DateTime? sessionFetchedAtUtc,
  }) {
    final utc = nowUtc.toUtc();
    if (utc.weekday == DateTime.saturday || utc.weekday == DateTime.sunday) {
      return false;
    }

    final region = _resolveRegion(symbol: symbol, exchange: exchange);
    final localDate = _localCalendarDate(utc, region);
    if (_isExchangeHoliday(region: region, localDate: localDate)) {
      return false;
    }

    // When we have a freshly fetched live session window from Yahoo Finance
    // (fetched within 6 hours of `nowUtc`), trust it as ground truth so
    // half-day closes (Dec 24) and unscheduled closures are respected immediately.
    if (sessionStartUtc != null &&
        sessionEndUtc != null &&
        sessionEndUtc.isAfter(sessionStartUtc)) {
      final fetched = sessionFetchedAtUtc?.toUtc();
      final isFreshSession = fetched == null ||
          utc.difference(fetched).abs() <= const Duration(hours: 6);
      if (isFreshSession) {
        return !utc.isBefore(sessionStartUtc.toUtc()) &&
            utc.isBefore(sessionEndUtc.toUtc());
      }
    }

    final minsUtc = utc.hour * 60 + utc.minute;
    final euDst = _isEuDst(utc);
    final usDst = _isUsDst(utc);

    return switch (region) {
      // Tokyo Stock Exchange (.T / TYO): 09:00–15:30 JST = 00:00–06:30 UTC
      _ExchangeRegion.tokyo => minsUtc >= 0 && minsUtc < (6 * 60 + 30),
      // Hong Kong (.HK / HKG): 09:30–16:00 HKT = 01:30–08:00 UTC
      _ExchangeRegion.hongKong =>
        minsUtc >= (1 * 60 + 30) && minsUtc < (8 * 60),
      // Copenhagen / Stockholm (.CO, .ST): 09:00–17:00 CET/CEST
      _ExchangeRegion.denmark || _ExchangeRegion.sweden =>
        minsUtc >= (euDst ? 7 * 60 : 8 * 60) &&
            minsUtc < (euDst ? 15 * 60 : 16 * 60),
      // Oslo (.OL / OSE): 09:00–16:25 CET/CEST
      _ExchangeRegion.norway => minsUtc >= (euDst ? 7 * 60 : 8 * 60) &&
          minsUtc < (euDst ? (14 * 60 + 25) : (15 * 60 + 25)),
      // Continental Europe (.DE, .AS, .PA) & London (.L): 08:00–16:30 UTC (07:00–15:30 DST)
      _ExchangeRegion.germany ||
      _ExchangeRegion.euronext ||
      _ExchangeRegion.uk =>
        minsUtc >= (euDst ? 7 * 60 : 8 * 60) &&
            minsUtc < (euDst ? (15 * 60 + 30) : (16 * 60 + 30)),
      // US Exchanges (NYSE, NASDAQ, NYSE Arca): 09:30–16:00 EST/EDT
      _ExchangeRegion.us => minsUtc >= (usDst ? (13 * 60 + 30) : (14 * 60 + 30)) &&
          minsUtc < (usDst ? 20 * 60 : 21 * 60),
    };
  }

  /// Returns true if [localDate] (year/month/day in the exchange's local zone)
  /// is a full-day market holiday for [symbol]/[exchange].
  static bool isHolidayForSymbol({
    required String symbol,
    required String exchange,
    required DateTime nowUtc,
  }) {
    final region = _resolveRegion(symbol: symbol, exchange: exchange);
    final localDate = _localCalendarDate(nowUtc.toUtc(), region);
    return _isExchangeHoliday(region: region, localDate: localDate);
  }

  /// Returns true if [localDate] is an official exchange holiday in [region].
  static bool _isExchangeHoliday({
    required _ExchangeRegion region,
    required DateTime localDate,
  }) {
    final y = localDate.year;
    final m = localDate.month;
    final d = localDate.day;
    final day = DateTime.utc(y, m, d);

    final easter = _easterSundayUtc(y);
    final maundyThursday = easter.subtract(const Duration(days: 3));
    final goodFriday = easter.subtract(const Duration(days: 2));
    final easterMonday = easter.add(const Duration(days: 1));
    final ascension = easter.add(const Duration(days: 39));
    final dayAfterAscension = easter.add(const Duration(days: 40));
    final whitMonday = easter.add(const Duration(days: 50));

    return switch (region) {
      // Nasdaq Copenhagen (OMXC)
      _ExchangeRegion.denmark =>
        (m == 1 && d == 1) ||
            day == maundyThursday ||
            day == goodFriday ||
            day == easterMonday ||
            day == ascension ||
            day == dayAfterAscension ||
            day == whitMonday ||
            (m == 6 && d == 5) || // Grundlovsdag
            (m == 12 && (d == 24 || d == 25 || d == 26 || d == 31)),

      // Nasdaq Stockholm (OMXS)
      _ExchangeRegion.sweden =>
        (m == 1 && (d == 1 || d == 6)) ||
            day == goodFriday ||
            day == easterMonday ||
            (m == 5 && d == 1) ||
            day == ascension ||
            (m == 6 && d == 6) || // Nationaldagen
            (m == 6 &&
                d >= 19 &&
                d <= 25 &&
                day.weekday == DateTime.friday) || // Midsommarafton
            (m == 12 && (d == 24 || d == 25 || d == 26 || d == 31)),

      // Oslo Børs (OSE)
      _ExchangeRegion.norway =>
        (m == 1 && d == 1) ||
            day == maundyThursday ||
            day == goodFriday ||
            day == easterMonday ||
            (m == 5 && (d == 1 || d == 17)) ||
            day == ascension ||
            day == whitMonday ||
            (m == 12 && (d == 24 || d == 25 || d == 26 || d == 31)),

      // Deutsche Börse XETRA (.DE)
      _ExchangeRegion.germany =>
        (m == 1 && d == 1) ||
            day == goodFriday ||
            day == easterMonday ||
            (m == 5 && d == 1) ||
            (m == 12 && (d == 24 || d == 25 || d == 26 || d == 31)),

      // Euronext Paris / Amsterdam (.PA, .AS)
      _ExchangeRegion.euronext =>
        (m == 1 && d == 1) ||
            day == goodFriday ||
            day == easterMonday ||
            (m == 5 && d == 1) ||
            (m == 12 && (d == 25 || d == 26)),

      // London Stock Exchange (.L)
      _ExchangeRegion.uk =>
        day == _ukNextMondayObserved(y, 1, 1) ||
            day == goodFriday ||
            day == easterMonday ||
            day == DateTime.utc(y, 5, _nthWeekdayOfMonth(y, 5, DateTime.monday, 1)) ||
            day == DateTime.utc(y, 5, _lastWeekdayOfMonth(y, 5, DateTime.monday)) ||
            day == DateTime.utc(y, 8, _lastWeekdayOfMonth(y, 8, DateTime.monday)) ||
            _isUkChristmasBankHoliday(day),

      // NYSE / NASDAQ
      _ExchangeRegion.us =>
        day == _usObservedDate(y, 1, 1) ||
            day == DateTime.utc(y, 1, _nthWeekdayOfMonth(y, 1, DateTime.monday, 3)) || // MLK
            day == DateTime.utc(y, 2, _nthWeekdayOfMonth(y, 2, DateTime.monday, 3)) || // Presidents
            day == goodFriday ||
            day == DateTime.utc(y, 5, _lastWeekdayOfMonth(y, 5, DateTime.monday)) || // Memorial
            day == _usObservedDate(y, 6, 19) || // Juneteenth
            day == _usObservedDate(y, 7, 4) || // Independence Day
            day == DateTime.utc(y, 9, _nthWeekdayOfMonth(y, 9, DateTime.monday, 1)) || // Labor
            day == DateTime.utc(y, 11, _nthWeekdayOfMonth(y, 11, DateTime.thursday, 4)) || // Thanksgiving
            day == _usObservedDate(y, 12, 25), // Christmas

      // Tokyo Stock Exchange (.T)
      _ExchangeRegion.tokyo =>
        (m == 1 && (d == 1 || d == 2 || d == 3)) ||
            (m == 2 && (d == 11 || d == 23)) ||
            (m == 4 && d == 29) ||
            (m == 5 && (d == 3 || d == 4 || d == 5)) ||
            (m == 11 && (d == 3 || d == 23)) ||
            (m == 12 && d == 31),

      // Hong Kong Stock Exchange (.HK)
      _ExchangeRegion.hongKong =>
        (m == 1 && d == 1) ||
            day == goodFriday ||
            day == easterMonday ||
            (m == 5 && d == 1) ||
            (m == 7 && d == 1) ||
            (m == 10 && d == 1) ||
            (m == 12 && (d == 25 || d == 26)),
    };
  }

  static _ExchangeRegion _resolveRegion({
    required String symbol,
    required String exchange,
  }) {
    final upperSym = symbol.toUpperCase();
    final upperEx = exchange.toUpperCase();

    if (upperSym.endsWith('.T') ||
        upperEx.contains('TYO') ||
        upperEx.contains('TSE') ||
        upperEx.contains('TOKYO')) {
      return _ExchangeRegion.tokyo;
    }
    if (upperSym.endsWith('.HK') || upperEx.contains('HKG')) {
      return _ExchangeRegion.hongKong;
    }
    if (upperSym.endsWith('.CO') ||
        upperEx.contains('CPH') ||
        upperEx.contains('OMXC')) {
      return _ExchangeRegion.denmark;
    }
    if (upperSym.endsWith('.ST') ||
        upperEx.contains('STO') ||
        upperEx.contains('OMXS')) {
      return _ExchangeRegion.sweden;
    }
    if (upperSym.endsWith('.OL') ||
        upperEx.contains('OSL') ||
        upperEx.contains('OSE')) {
      return _ExchangeRegion.norway;
    }
    if (upperSym.endsWith('.DE') ||
        upperEx.contains('XETRA') ||
        upperEx.contains('GER')) {
      return _ExchangeRegion.germany;
    }
    if (upperSym.endsWith('.AS') ||
        upperSym.endsWith('.PA') ||
        upperEx.contains('AMS') ||
        upperEx.contains('PAR') ||
        upperEx.contains('EPA')) {
      return _ExchangeRegion.euronext;
    }
    if (upperSym.endsWith('.L') || upperEx.contains('LSE')) {
      return _ExchangeRegion.uk;
    }
    return _ExchangeRegion.us;
  }

  static DateTime _localCalendarDate(DateTime utc, _ExchangeRegion region) {
    final offsetHours = switch (region) {
      _ExchangeRegion.tokyo => 9,
      _ExchangeRegion.hongKong => 8,
      _ExchangeRegion.uk => _isEuDst(utc) ? 1 : 0,
      _ExchangeRegion.denmark ||
      _ExchangeRegion.sweden ||
      _ExchangeRegion.norway ||
      _ExchangeRegion.germany ||
      _ExchangeRegion.euronext =>
        _isEuDst(utc) ? 2 : 1,
      _ExchangeRegion.us => _isUsDst(utc) ? -4 : -5,
    };
    final shifted = utc.add(Duration(hours: offsetHours));
    return DateTime.utc(shifted.year, shifted.month, shifted.day);
  }

  /// Anonymous Gregorian algorithm (Meeus/Jones/Butcher) for Easter Sunday.
  static DateTime _easterSundayUtc(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime.utc(year, month, day);
  }

  /// US NYSE/NASDAQ weekend-observance rule (Sat -> Fri, Sun -> Mon).
  static DateTime _usObservedDate(int year, int month, int day) {
    final d = DateTime.utc(year, month, day);
    if (d.weekday == DateTime.saturday) {
      return d.subtract(const Duration(days: 1));
    }
    if (d.weekday == DateTime.sunday) {
      return d.add(const Duration(days: 1));
    }
    return d;
  }

  /// UK substitute day rule (Sat/Sun -> following Monday).
  static DateTime _ukNextMondayObserved(int year, int month, int day) {
    final d = DateTime.utc(year, month, day);
    if (d.weekday == DateTime.saturday) return d.add(const Duration(days: 2));
    if (d.weekday == DateTime.sunday) return d.add(const Duration(days: 1));
    return d;
  }

  static bool _isUkChristmasBankHoliday(DateTime day) {
    final y = day.year;
    final xmas = DateTime.utc(y, 12, 25);
    final boxing = DateTime.utc(y, 12, 26);
    if (day == xmas || day == boxing) return true;
    // Substitute days when Dec 25/26 fall on a weekend.
    if (xmas.weekday == DateTime.friday && day == DateTime.utc(y, 12, 28)) {
      return true;
    }
    if (xmas.weekday == DateTime.saturday &&
        (day == DateTime.utc(y, 12, 27) || day == DateTime.utc(y, 12, 28))) {
      return true;
    }
    if (xmas.weekday == DateTime.sunday &&
        (day == DateTime.utc(y, 12, 26) || day == DateTime.utc(y, 12, 27))) {
      return true;
    }
    return false;
  }

  /// EU / UK Daylight Saving Time: last Sunday of March through last Sunday of October.
  static bool _isEuDst(DateTime utc) {
    if (utc.month > 3 && utc.month < 10) return true;
    if (utc.month < 3 || utc.month > 10) return false;
    final lastSun = _lastWeekdayOfMonth(utc.year, utc.month, DateTime.sunday);
    if (utc.month == 3) {
      return utc.day > lastSun || (utc.day == lastSun && utc.hour >= 1);
    }
    return utc.day < lastSun || (utc.day == lastSun && utc.hour < 1);
  }

  /// US Daylight Saving Time: 2nd Sunday of March through 1st Sunday of November.
  static bool _isUsDst(DateTime utc) {
    if (utc.month > 3 && utc.month < 11) return true;
    if (utc.month < 3 || utc.month > 11) return false;
    if (utc.month == 3) {
      final secondSun = _nthWeekdayOfMonth(utc.year, 3, DateTime.sunday, 2);
      return utc.day > secondSun || (utc.day == secondSun && utc.hour >= 7);
    }
    final firstSun = _nthWeekdayOfMonth(utc.year, 11, DateTime.sunday, 1);
    return utc.day < firstSun || (utc.day == firstSun && utc.hour < 6);
  }

  static int _lastWeekdayOfMonth(int year, int month, int weekday) {
    final lastDay = DateTime.utc(year, month + 1, 0);
    final diff = (lastDay.weekday - weekday + 7) % 7;
    return lastDay.day - diff;
  }

  static int _nthWeekdayOfMonth(int year, int month, int weekday, int n) {
    final first = DateTime.utc(year, month, 1);
    final offset = (weekday - first.weekday + 7) % 7;
    return 1 + offset + ((n - 1) * 7);
  }
}

enum _ExchangeRegion {
  denmark,
  sweden,
  norway,
  germany,
  euronext,
  uk,
  us,
  tokyo,
  hongKong,
}

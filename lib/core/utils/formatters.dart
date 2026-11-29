class AppFormatters {
  AppFormatters._();

  static const _monthsId = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const _daysId = [
    '',
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static String shortDate(DateTime dt) {
    return '${dt.day} ${_monthsId[dt.month]} ${dt.year}';
  }

  static String fullDate(DateTime dt) {
    return '${_daysId[dt.weekday]}, ${dt.day} ${_monthsId[dt.month]} ${dt.year}';
  }

  static String dateTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${shortDate(dt)} • $hh:$mm';
  }

  static String isoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String duration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = safe ~/ 3600;
    final minutes = (safe % 3600) ~/ 60;
    final seconds = safe % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    return '$mm:$ss';
  }

  static String fileSize(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Returns a human-friendly Indonesian deadline label & urgency bucket.
  static ({String label, bool isOverdue, bool isToday, bool isSoon})
      deadlineBadge(DateTime? dueDate, {DateTime? now}) {
    if (dueDate == null) {
      return (
        label: 'Tanpa tenggat',
        isOverdue: false,
        isToday: false,
        isSoon: false,
      );
    }
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diff = due.difference(today).inDays;
    if (diff < 0) {
      return (
        label: 'Terlambat ${diff.abs()} hari',
        isOverdue: true,
        isToday: false,
        isSoon: false,
      );
    }
    if (diff == 0) {
      return (
        label: 'Jatuh tempo HARI INI',
        isOverdue: false,
        isToday: true,
        isSoon: false,
      );
    }
    if (diff == 1) {
      return (
        label: 'Besok (${shortDate(dueDate)})',
        isOverdue: false,
        isToday: false,
        isSoon: true,
      );
    }
    if (diff <= 3) {
      return (
        label: 'H-$diff (${shortDate(dueDate)})',
        isOverdue: false,
        isToday: false,
        isSoon: true,
      );
    }
    return (
      label: shortDate(dueDate),
      isOverdue: false,
      isToday: false,
      isSoon: false,
    );
  }

  /// Normalizes Indonesian WhatsApp numbers (`0812-3456-789` -> `628123456789`).
  static String normalizeWaPhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.startsWith('+')) digits = digits.substring(1);
    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    }
    return digits;
  }

  static String roleLabel(String role) {
    return switch (role) {
      'BOD' => 'BOD / Direksi',
      'MANAGER' => 'Manager',
      'STAFF' => 'Tim / PIC',
      'EXTERNAL' => 'Eksternal / Vendor',
      _ => role,
    };
  }

  static String categoryLabel(String cat) {
    return switch (cat) {
      'BOD' => 'Rapat BOD',
      'CROSS_DEPT' => 'Antar-Manager',
      'INTERNAL' => 'Tim Internal',
      'ONE_ON_ONE' => '1-on-1',
      _ => cat,
    };
  }

  static String statusLabel(String status) {
    return switch (status) {
      'OPEN' => 'Terbuka',
      'IN_PROGRESS' => 'Dikerjakan',
      'WAITING' => 'Menunggu',
      'DONE' => 'Selesai',
      'CANCELLED' => 'Dibatalkan',
      _ => status,
    };
  }

  static String priorityLabel(String priority) {
    return switch (priority) {
      'HIGH' => 'Tinggi',
      'MEDIUM' => 'Sedang',
      'LOW' => 'Rendah',
      _ => priority,
    };
  }

  static String captureModeLabel(String mode) {
    return switch (mode) {
      'LIVE' => 'Rekam Live',
      'DEBRIEF' => 'Voice Debrief',
      'SCAN' => 'Scan / Foto',
      'MANUAL' => 'Manual',
      _ => mode,
    };
  }
}

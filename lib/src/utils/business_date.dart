/// Business dates run from 08:00 EAT until 07:59 EAT, independently of device timezone.
DateTime salonBusinessDate([DateTime? now]) {
  final shifted = (now ?? DateTime.now()).toUtc().subtract(
    const Duration(hours: 5),
  );
  return DateTime(shifted.year, shifted.month, shifted.day);
}

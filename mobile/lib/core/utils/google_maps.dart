/// A Google Maps link that starts directions to a place. It opens the Google
/// Maps app if installed, or the website if not, and starts from the user's
/// current position. A plain link: no API key and no billing.
Uri googleMapsDirections({
  required double latitude,
  required double longitude,
  String? mode,
}) {
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$latitude,$longitude',
    'travelmode': ?mode,
  });
}

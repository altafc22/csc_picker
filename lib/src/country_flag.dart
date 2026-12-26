import 'package:material_ui/material_ui.dart';

/// The flag of a country as a picture, the same on every platform.
///
/// The picker uses it by default. It can also go in widgets of your own.
class CscCountryFlag extends StatelessWidget {
  /// Creates the flag of the country with the ISO code [iso2].
  const CscCountryFlag(
    this.iso2, {
    super.key,
    this.width = 24,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(3)),
  });

  /// Creates a round flag.
  CscCountryFlag.circle(this.iso2, {super.key, double size = 24})
    : width = size,
      height = size,
      borderRadius = BorderRadius.circular(size / 2);

  /// ISO 3166-1 alpha-2 code, such as `AE`.
  final String iso2;

  /// Width.
  final double width;

  /// Height, or three quarters of [width] if null.
  final double? height;

  /// Rounds the corners.
  final BorderRadius borderRadius;

  /// The countries in the order of the picture. See tool/build_flags.py.
  static const _codes =
      'ADAEAFAGAIALAMAOAQARASATAUAWAXAZBABBBDBEBFBGBHBIBJBLBMBNBOBQBRBS'
      'BTBVBWBYBZCACCCDCFCGCHCICKCLCMCNCOCRCUCVCWCXCYCZDEDJDKDMDODZECEE'
      'EGEHERESETFIFJFKFMFOFRGAGBGDGEGFGGGHGIGLGMGNGPGQGRGSGTGUGWGYHKHM'
      'HNHRHTHUIDIEILIMINIOIQIRISITJEJMJOJPKEKGKHKIKMKNKPKRKWKYKZLALBLC'
      'LILKLRLSLTLULVLYMAMCMDMEMFMGMHMKMLMMMNMOMPMQMRMSMTMUMVMWMXMYMZNA'
      'NCNENFNGNINLNONPNRNUNZOMPAPEPFPGPHPKPLPMPNPRPSPTPWPYQARERORSRURW'
      'SASBSCSDSESGSHSISJSKSLSMSNSOSRSSSTSVSXSYSZTCTDTFTGTHTJTKTLTMTNTO'
      'TRTTTVTWTZUAUGUMUSUYUZVAVCVEVGVIVNVUWFWSXKYEYTZAZMZW';
  static const _columns = 16;
  static const _cell = Size(72, 54);

  static final Map<String, int> _places = {
    for (var i = 0; i < _codes.length; i += 2)
      _codes.substring(i, i + 2): i ~/ 2,
  };

  static const ImageProvider _image = AssetImage(
    'assets/flags.webp',
    package: 'csc_picker',
  );

  /// Whether there is a picture for the country with this ISO code.
  static bool has(String iso2) => _places.containsKey(iso2.toUpperCase());

  /// Loads the flags before they are needed, so that they are there from the
  /// first frame.
  static Future<void> precache(BuildContext context) =>
      precacheImage(_image, context);

  @override
  Widget build(BuildContext context) {
    final height = this.height ?? width * 0.75;
    final place = _places[iso2.toUpperCase()];
    if (place == null) return SizedBox(width: width, height: height);

    // Fill the box, and cut off what does not fit.
    final scale = width / height > _cell.width / _cell.height
        ? width / _cell.width
        : height / _cell.height;
    final cell = _cell * scale;
    final rows = (_places.length / _columns).ceil();
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: borderRadius),
        foregroundDecoration: BoxDecoration(
          borderRadius: borderRadius,
          // White flags need an edge on a white background.
          border: Border.all(color: const Color(0x1F000000), width: 0.5),
        ),
        child: Stack(
          // The flags are in rows from the left in every language.
          textDirection: TextDirection.ltr,
          children: [
            Positioned(
              left: -(place % _columns) * cell.width - (cell.width - width) / 2,
              top:
                  -(place ~/ _columns) * cell.height -
                  (cell.height - height) / 2,
              width: cell.width * _columns,
              height: cell.height * rows,
              child: const Image(
                image: _image,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

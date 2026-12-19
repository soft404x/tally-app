import 'package:material_ui/material_ui.dart';

import 'l10n/strings.dart';
export 'l10n/strings.dart';

export 'package:material_ui/material_ui.dart';

extension Labels on BuildContext {
  Strings get l => Strings.of(this);
}

const cream = Color(0xffffefa8),
    light = Color(0xfffff7cf),
    pressed = Color(0xfff5df86),
    brown = Color(0xff6a4a1e),
    tan = Color(0xff8a6428),
    orange = Color(0xfff5a02a),
    red = Color(0xffe8553e),
    green = Color(0xff4f9f55),
    ink = Color(0xff4b3a14),
    muted = Color(0xff8a7440);
const gradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xff4e9e93), Color(0xff8dbb7f), Color(0xfff3d86b)],
  stops: [0, .45, 1],
);
const gap = SizedBox(height: 14, width: 14);
TextStyle style(
  double size, {
  Color color = ink,
  FontWeight weight = FontWeight.w600,
  bool display = false,
}) => TextStyle(
  fontFamily: display ? 'Fredoka' : 'Nunito',
  fontFamilyFallback: const ['KantumruyPro'],
  fontVariations: [FontVariation('wght', weight.value.toDouble())],
  fontSize: size,
  fontWeight: weight,
  color: color,
);
final title = style(24, display: true),
    heading = style(18, display: true, weight: FontWeight.w500),
    number = style(34, display: true, weight: FontWeight.bold),
    body = style(15),
    caption = style(12, weight: FontWeight.w500, color: muted);
ThemeData theme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: brown,
    primary: brown,
    surface: light,
  ),
  fontFamily: 'Nunito',
  fontFamilyFallback: const ['KantumruyPro'],
  textTheme: TextTheme(bodyMedium: body, bodyLarge: body, titleMedium: heading),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: light,
    border: OutlineInputBorder(
      borderSide: BorderSide.none,
      borderRadius: BorderRadius.circular(32),
    ),
  ),
);

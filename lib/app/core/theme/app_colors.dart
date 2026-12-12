import '../material.dart';

/// Semantic colors modelled on Apple's system palette: neutral surfaces,
/// one quiet accent for money, and colour reserved for meaning.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.card,
    required this.fill,
    required this.label,
    required this.secondaryLabel,
    required this.separator,
    required this.positive,
    required this.hero,
    required this.onHero,
  });

  static const light = AppColors(
    background: Color(0xFFF2F2F7),
    card: Color(0xFFFFFFFF),
    fill: Color(0xFFE9E9EE),
    label: Color(0xFF1C1C1E),
    secondaryLabel: Color(0xFF6C6C70),
    separator: Color(0xFFD8D8DC),
    positive: Color(0xFF248A3D),
    hero: Color(0xFF1C1C1E),
    onHero: Color(0xFFFFFFFF),
  );

  static const dark = AppColors(
    background: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    fill: Color(0xFF2C2C2E),
    label: Color(0xFFFFFFFF),
    secondaryLabel: Color(0xFF98989F),
    separator: Color(0xFF38383A),
    positive: Color(0xFF30D158),
    hero: Color(0xFF1C1C1E),
    onHero: Color(0xFFFFFFFF),
  );

  final Color background;
  final Color card;
  final Color fill;
  final Color label;
  final Color secondaryLabel;
  final Color separator;
  final Color positive;
  final Color hero;
  final Color onHero;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

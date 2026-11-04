import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/theme/app_colors.dart';
import 'package:titik_bogor/core/theme/app_theme.dart';

void main() {
  final theme = AppTheme.light();

  test('uses the design colors', () {
    expect(theme.colorScheme.primary, AppColors.rust);
    expect(theme.colorScheme.error, AppColors.red);
    expect(theme.scaffoldBackgroundColor, AppColors.bg);
  });

  test('uses the design fonts', () {
    expect(theme.textTheme.headlineMedium?.fontFamily, 'Fraunces');
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Inter');
    expect(theme.textTheme.labelSmall?.fontFamily, 'JetBrainsMono');
  });
}

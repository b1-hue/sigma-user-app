import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/theme/light_theme.dart';
import 'package:flutter_sixvalley_ecommerce/theme/sigma_care_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light theme keeps every Sigma Care brand token and component theme', () {
    final theme = light(primaryColor: Colors.red, secondaryColor: Colors.green);

    expect(theme.textTheme.bodyLarge?.fontFamily, SigmaCare.fontFamily);
    expect(theme.textTheme.bodyMedium?.fontFamily, SigmaCare.fontFamily);
    expect(theme.primaryColor, SigmaCare.primary);
    expect(theme.brightness, Brightness.light);
    expect(theme.highlightColor, Colors.white);
    expect(theme.hintColor, SigmaCare.muted);
    expect(theme.splashColor, Colors.transparent);
    expect(theme.cardColor, SigmaCare.surface);
    expect(theme.scaffoldBackgroundColor, SigmaCare.page);
    expect(theme.dividerColor, SigmaCare.subtleBorder);

    expect(theme.textTheme.bodyLarge?.color, SigmaCare.ink);
    expect(theme.textTheme.bodyLarge?.height, 1.7);
    expect(theme.textTheme.bodyMedium?.color, SigmaCare.primary);
    expect(theme.textTheme.bodyMedium?.height, 1.7);
    expect(theme.textTheme.bodySmall?.color, SigmaCare.muted);
    expect(theme.textTheme.titleMedium?.color, SigmaCare.muted);

    final c = theme.colorScheme;
    expect(c.primary, SigmaCare.primary);
    expect(c.secondary, SigmaCare.primary);
    expect(c.tertiary, SigmaCare.warning);
    expect(c.tertiaryContainer, SigmaCare.primaryLight);
    expect(c.onTertiaryContainer, SigmaCare.ink);
    expect(c.onPrimary, Colors.white);
    expect(c.surface, SigmaCare.surface);
    expect(c.onSurface, SigmaCare.ink);
    expect(c.onSurfaceVariant, SigmaCare.muted);
    expect(c.onSecondary, Colors.white);
    expect(c.error, const Color(0xFFB3261E));
    expect(c.onSecondaryContainer, SigmaCare.ink);
    expect(c.outline, SigmaCare.border);
    expect(c.outlineVariant, SigmaCare.subtleBorder);
    expect(c.onTertiary, SigmaCare.ink);
    expect(c.shadow, const Color(0xFF66717C));
    expect(c.primaryContainer, SigmaCare.primaryLight);
    expect(c.onPrimaryContainer, SigmaCare.ink);
    expect(c.secondaryContainer, SigmaCare.primaryLight);

    final appBar = theme.appBarTheme;
    expect(appBar.backgroundColor, SigmaCare.page);
    expect(appBar.foregroundColor, SigmaCare.ink);
    expect(appBar.elevation, 0);
    expect(appBar.scrolledUnderElevation, 0);
    expect(appBar.surfaceTintColor, Colors.transparent);
    expect(appBar.titleTextStyle?.fontFamily, SigmaCare.fontFamily);
    expect(appBar.titleTextStyle?.color, SigmaCare.ink);
    expect(appBar.titleTextStyle?.fontSize, 17);
    expect(appBar.titleTextStyle?.fontWeight, FontWeight.w700);

    expect(theme.iconTheme.color, SigmaCare.ink);

    expect(theme.cardTheme.color, SigmaCare.surface);
    expect(theme.cardTheme.elevation, 0);
    expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
    final cardShape = theme.cardTheme.shape as RoundedRectangleBorder;
    expect(cardShape.borderRadius, BorderRadius.circular(SigmaCare.radiusCard));
    expect(cardShape.side.color, SigmaCare.subtleBorder);

    final filled = theme.filledButtonTheme.style!;
    expect(filled.backgroundColor!.resolve({}), SigmaCare.primary);
    expect(filled.foregroundColor!.resolve({}), Colors.white);
    expect(filled.textStyle!.resolve({})?.fontFamily, SigmaCare.fontFamily);
    expect(filled.textStyle!.resolve({})?.fontWeight, FontWeight.w600);
    final filledShape = filled.shape!.resolve({}) as RoundedRectangleBorder;
    expect(filledShape.borderRadius,
        BorderRadius.circular(SigmaCare.radiusControl));

    final elevated = theme.elevatedButtonTheme.style!;
    expect(elevated.backgroundColor!.resolve({}), SigmaCare.primary);
    expect(elevated.foregroundColor!.resolve({}), Colors.white);
    expect(elevated.elevation!.resolve({}), 0);
    final elevatedShape =
        elevated.shape!.resolve({}) as RoundedRectangleBorder;
    expect(elevatedShape.borderRadius,
        BorderRadius.circular(SigmaCare.radiusControl));

    final outlined = theme.outlinedButtonTheme.style!;
    expect(outlined.foregroundColor!.resolve({}), SigmaCare.primary);
    expect(outlined.side!.resolve({})?.color, SigmaCare.border);
    final outlinedShape =
        outlined.shape!.resolve({}) as RoundedRectangleBorder;
    expect(outlinedShape.borderRadius,
        BorderRadius.circular(SigmaCare.radiusControl));

    final textButton = theme.textButtonTheme.style!;
    expect(textButton.foregroundColor!.resolve({}), SigmaCare.primary);

    final input = theme.inputDecorationTheme;
    expect(input.filled, isTrue);
    expect(input.fillColor, SigmaCare.surface);
    expect(input.hintStyle?.color, SigmaCare.placeholder);
    final border = input.border as OutlineInputBorder;
    expect(border.borderRadius,
        BorderRadius.circular(SigmaCare.radiusField));
    expect(border.borderSide.color, SigmaCare.border);
    final enabled = input.enabledBorder as OutlineInputBorder;
    expect(enabled.borderRadius,
        BorderRadius.circular(SigmaCare.radiusField));
    expect(enabled.borderSide.color, SigmaCare.border);
    final focused = input.focusedBorder as OutlineInputBorder;
    expect(focused.borderRadius,
        BorderRadius.circular(SigmaCare.radiusField));
    expect(focused.borderSide.color, SigmaCare.primary);
    expect(focused.borderSide.width, 1.4);

    expect(theme.chipTheme.backgroundColor, SigmaCare.primaryLight);
    expect(theme.chipTheme.labelStyle?.color, SigmaCare.primary);
    expect(theme.chipTheme.side, BorderSide.none);

    expect(theme.navigationBarTheme.backgroundColor, Colors.white);
    expect(theme.navigationBarTheme.surfaceTintColor, Colors.transparent);
    expect(theme.navigationBarTheme.indicatorColor, SigmaCare.primaryLight);

    expect(theme.progressIndicatorTheme.color, SigmaCare.primary);

    final transitions = theme.pageTransitionsTheme.builders;
    expect(transitions[TargetPlatform.android],
        isA<CupertinoPageTransitionsBuilder>());
    expect(transitions[TargetPlatform.iOS], isA<ZoomPageTransitionsBuilder>());
    expect(transitions[TargetPlatform.fuchsia],
        isA<ZoomPageTransitionsBuilder>());
    expect(transitions[TargetPlatform.linux], isNull);
    expect(transitions[TargetPlatform.windows], isNull);
  });
}

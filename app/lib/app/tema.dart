import 'package:flutter/material.dart';

/// Paleta y tema de MiniBanco: azul oscuro con acentos azul eléctrico y cian.
/// Todo el color sale de aquí: si mañana quieres otro tono, cambias solo este archivo.
abstract final class ColoresMiniBanco {
  static const fondoProfundo = Color(0xFF050D1F);
  static const fondo = Color(0xFF0A1830);
  static const superficie = Color(0xFF10264A);
  static const primario = Color(0xFF5B9BFF);
  static const acento = Color(0xFF4FD8EB);
  static const violeta = Color(0xFF7B61FF);
  static const exito = Color(0xFF3DDC97);
  static const peligro = Color(0xFFFF6B81);
  static const textoSuave = Color(0xFF9FB3D1);
}

abstract final class TemaMiniBanco {
  static ThemeData get oscuro {
    final esquema =
        ColorScheme.fromSeed(
          seedColor: ColoresMiniBanco.primario,
          brightness: Brightness.dark,
        ).copyWith(
          primary: ColoresMiniBanco.primario,
          secondary: ColoresMiniBanco.acento,
          surface: ColoresMiniBanco.fondo,
          surfaceContainerHigh: ColoresMiniBanco.superficie,
          error: ColoresMiniBanco.peligro,
          onSurfaceVariant: ColoresMiniBanco.textoSuave,
        );

    final bordeCampo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
    );

    return ThemeData(
      colorScheme: esquema,
      scaffoldBackgroundColor: ColoresMiniBanco.fondoProfundo,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        border: bordeCampo,
        enabledBorder: bordeCampo,
        focusedBorder: bordeCampo.copyWith(
          borderSide: const BorderSide(
            color: ColoresMiniBanco.primario,
            width: 1.5,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ColoresMiniBanco.superficie,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ColoresMiniBanco.superficie,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.06),
        selectedColor: ColoresMiniBanco.primario.withValues(alpha: 0.30),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}

// Aritmética monetaria con enteros para evitar errores de coma flotante.
// Los importes se manejan en centavos de RD$ y las cantidades en milésimas.
// El redondeo es "mitad hacia arriba". Es una estimación local: el servidor
// (`POST /facturas/calcular`) es quien manda y se contrasta con este valor.

/// Convierte texto como `1250.5` o `1,250.50` a centavos; `null` si no es válido.
int? parseCents(String input) => _parseScaled(input, 2);

/// Convierte texto como `2.5` a milésimas; `null` si no es válido.
int? parseMillis(String input) => _parseScaled(input, 3);

int? _parseScaled(String input, int decimals) {
  final cleaned = input.trim().replaceAll(',', '');
  final match = RegExp(r'^(\d+)(?:\.(\d*))?$').firstMatch(cleaned);
  if (match == null) return null;
  final fraction = match.group(2) ?? '';
  if (fraction.length > decimals) return null;
  final padded = fraction.padRight(decimals, '0');
  return int.parse(match.group(1)!) * _pow10(decimals) + int.parse(padded);
}

int _pow10(int exponent) {
  var result = 1;
  for (var i = 0; i < exponent; i++) {
    result *= 10;
  }
  return result;
}

/// Cantidad en milésimas a texto sin ceros sobrantes (`2500` -> `2.5`).
String formatMillis(int millis) {
  final whole = millis ~/ 1000;
  final fraction = (millis % 1000)
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? '$whole' : '$whole.$fraction';
}

/// Centavos a texto editable con dos decimales (`54000` -> `540.00`).
String formatCentsInput(int cents) =>
    '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

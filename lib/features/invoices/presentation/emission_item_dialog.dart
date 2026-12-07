import 'package:flutter/material.dart';

import '../../../core/widgets/app_text_field.dart';
import '../domain/emission_item.dart';
import '../domain/emission_money.dart';

/// Diálogo para editar la cantidad y el descuento de una partida.
class EmissionItemDialog extends StatefulWidget {
  const EmissionItemDialog({required this.item, super.key});

  final EmissionItem item;

  @override
  State<EmissionItemDialog> createState() => _EmissionItemDialogState();
}

class _EmissionItemDialogState extends State<EmissionItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cantidad;
  late final TextEditingController _descuento;

  @override
  void initState() {
    super.initState();
    _cantidad = TextEditingController(
      text: formatMillis(widget.item.cantidadMillis),
    );
    _descuento = TextEditingController(
      text: widget.item.descuentoCents == 0
          ? ''
          : formatCentsInput(widget.item.descuentoCents),
    );
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _descuento.dispose();
    super.dispose();
  }

  String? _validarCantidad(String? value) {
    final millis = parseMillis(value ?? '');
    if (millis == null || millis <= 0) {
      return 'Escribe una cantidad mayor que cero (máx. 3 decimales).';
    }
    return null;
  }

  String? _validarDescuento(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final cents = parseCents(text);
    if (cents == null) return 'Importe inválido (máx. 2 decimales).';
    final millis = parseMillis(_cantidad.text) ?? 0;
    final bruto = (millis * widget.item.precioCents + 500) ~/ 1000;
    if (cents > bruto) return 'El descuento no puede superar el importe.';
    return null;
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    final descuentoText = _descuento.text.trim();
    Navigator.of(context).pop(
      widget.item.copyWith(
        cantidadMillis: parseMillis(_cantidad.text)!,
        descuentoCents: descuentoText.isEmpty ? 0 : parseCents(descuentoText)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.item.descripcion),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            label: 'Cantidad',
            controller: _cantidad,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: _validarCantidad,
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Descuento (RD\$)',
            controller: _descuento,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: _validarDescuento,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _guardar, child: const Text('Guardar')),
    ],
  );
}

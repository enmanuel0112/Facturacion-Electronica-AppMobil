import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:path_provider/path_provider.dart';

import '../../../core/models/pagina_catalogo.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_controller.dart';
import '../domain/factura.dart';
import '../domain/invoice_attachment.dart';
import '../domain/invoice_summary.dart';

class InvoicePage {
  const InvoicePage({
    required this.invoices,
    required this.total,
    required this.page,
  });

  final List<InvoiceSummary> invoices;
  final int total;
  final int page;
}

class InvoicesRepository {
  InvoicesRepository(this._auth);

  final AuthController _auth;

  // Listado de facturas utilizado por tu implementación.
  Future<PaginaCatalogo<Factura>> listar({
    required String query,
    required int pagina,
    required int porPagina,
  }) async {
    final data = await _auth.authenticatedRequest(
      'GET',
      '/facturas',
      queryParameters: {'pagina': pagina, 'por_pagina': porPagina},
    );

    if (data['ok'] != true) {
      throw const ApiException('La respuesta del servidor no indicó éxito.');
    }

    final rawFacturas = data['facturas'];
    if (rawFacturas is! List<dynamic>) {
      throw const ApiException(
        'La respuesta del servidor no incluye la lista de facturas o tiene un formato inválido.',
      );
    }

    final total = data['total'];
    if (total is! num) {
      throw const ApiException(
        'La respuesta del servidor no incluye un total válido.',
      );
    }

    final paginaResp = data['pagina'];
    if (paginaResp is! num) {
      throw const ApiException(
        'La respuesta del servidor no incluye una página válida.',
      );
    }

    final items = <Factura>[];
    for (final item in rawFacturas) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException(
          'La respuesta del servidor incluye una factura con formato inválido.',
        );
      }

      try {
        items.add(Factura.fromJson(item));
      } on FormatException catch (e) {
        throw ApiException('Error al procesar la factura: ${e.message}');
      }
    }

    return PaginaCatalogo(
      items: items,
      total: total.toInt(),
      pagina: paginaResp.toInt(),
      porPagina: porPagina,
    );
  }

  // Listado utilizado por la implementación de integracion.
  Future<InvoicePage> list({required int page, int pageSize = 50}) async {
    final data = await _auth.authenticatedRequest(
      'GET',
      '/facturas',
      queryParameters: {'pagina': page, 'por_pagina': pageSize},
    );

    final rawInvoices = data['facturas'];
    if (rawInvoices is! List) {
      throw const ApiException('La respuesta no incluye la lista de facturas.');
    }

    final invoices = rawInvoices
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('La lista contiene una factura inválida.');
          }
          return InvoiceSummary.fromJson(item);
        })
        .toList(growable: false);

    final total = data['total'];
    final returnedPage = data['pagina'];

    if (total is! num || returnedPage is! num) {
      throw const ApiException('La paginación de facturas no es válida.');
    }

    return InvoicePage(
      invoices: invoices,
      total: total.toInt(),
      page: returnedPage.toInt(),
    );
  }

  // Consultar el detalle de una factura.
  Future<Factura> obtenerDetalle(String id) async {
    final data = await _auth.authenticatedRequest('GET', '/facturas/$id');

    if (data['ok'] != true) {
      throw const ApiException(
        'La respuesta del servidor no indicó éxito al consultar la factura.',
      );
    }

    final jsonFactura = data['factura'];
    if (jsonFactura is! Map<String, dynamic>) {
      throw const ApiException(
        'La respuesta del servidor no incluye los datos de la factura.',
      );
    }

    try {
      return Factura.fromJson(jsonFactura);
    } on FormatException catch (e) {
      throw ApiException(
        'Error al procesar el detalle de la factura: ${e.message}',
      );
    }
  }

  // Descargar y guardar el PDF de una factura.
  Future<String> descargarYGuardarPdf(String id) async {
    final bytes = await _auth.downloadBytes('/facturas/$id/pdf');

    if (bytes.length < 4) {
      throw const ApiException(
        'El archivo PDF descargado está vacío o incompleto.',
      );
    }

    if (bytes[0] != 37 || bytes[1] != 80 || bytes[2] != 68 || bytes[3] != 70) {
      throw const ApiException(
        'El archivo descargado no tiene un formato PDF válido.',
      );
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/factura_$id.pdf');
    await file.writeAsBytes(bytes);

    return file.path;
  }

  // Compartir una factura.
  Future<void> compartir(String id) async {
    final data = await _auth.authenticatedRequest(
      'POST',
      '/facturas/$id/compartir',
    );

    if (data['ok'] != true) {
      throw const ApiException(
        'La respuesta del servidor no indicó éxito al compartir la factura.',
      );
    }
  }

  // Consultar los adjuntos de una factura.
  Future<List<InvoiceAttachment>> listAttachments(String invoiceId) async {
    final data = await _auth.authenticatedRequest(
      'GET',
      '/facturas/${Uri.encodeComponent(invoiceId)}/adjuntos',
    );

    final rawAttachments = data['adjuntos'];
    if (rawAttachments is! List) {
      throw const ApiException('La respuesta no incluye los adjuntos.');
    }

    return rawAttachments
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const ApiException('La lista contiene un adjunto inválido.');
          }
          return InvoiceAttachment.fromJson(item);
        })
        .toList(growable: false);
  }

  // Subir una fotografía como adjunto de una factura.
  Future<InvoiceAttachment> uploadPhoto({
    required String invoiceId,
    required String filePath,
    required String fileName,
    required String mimeType,
    required String description,
    required void Function(int sent, int total) onSendProgress,
    required CancelToken cancelToken,
  }) async {
    final data = await _auth.authenticatedUpload(
      '/facturas/${Uri.encodeComponent(invoiceId)}/adjuntos',
      fieldName: 'archivo',
      filePath: filePath,
      fileName: fileName,
      mimeType: mimeType,
      fields: {'categoria': 'foto', 'descripcion': description},
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );

    final rawAttachment = data['adjunto'];
    if (rawAttachment is! Map<String, dynamic>) {
      throw const ApiException('El servidor no confirmó el adjunto.');
    }

    return InvoiceAttachment.fromJson(rawAttachment);
  }
}

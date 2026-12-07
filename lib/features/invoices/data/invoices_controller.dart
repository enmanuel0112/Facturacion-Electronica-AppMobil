import '../../../core/state/paged_catalog_controller.dart';
import '../domain/factura.dart';
import 'invoices_repository.dart';

class InvoicesController extends PagedCatalogController<Factura> {
  InvoicesController(InvoicesRepository repository)
    : _repository = repository,
      super(fetch: repository.listar);

  // ignore: unused_field
  final InvoicesRepository _repository;
}

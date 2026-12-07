# Mis facturas: adjuntar fotos

`InvoicesPage` obtiene facturas paginadas del servidor. Al abrir una factura, `InvoiceAttachmentsPage` consulta sus adjuntos y permite tomar o elegir una foto, revisar la vista previa y subirla al recurso asociado a ese ID. El servidor confirma la subida y la pantalla vuelve a consultar los adjuntos.

La carga usa `POST /facturas/{id}/adjuntos` con el campo de archivo `archivo` y los campos `categoria=foto` y `descripcion`. El tamaño se limita a 6 MB; la pantalla informa progreso, permite cancelar, y maneja permisos, errores y estados vacíos. Las URLs de adjuntos documentadas son públicas, por lo que las imágenes se recuperan sin enviar el token.

El PR #6 incorpora detalle, PDF, compartir y un mapa de las facturas de la página actual; no representa todas las páginas. Las pruebas automatizadas utilizan datos simulados. Queda pendiente validar estas funciones y los adjuntos con la API real, la bitácora y Android, incluida la apertura y el envío del PDF.

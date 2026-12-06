# FACe: backlog propuesto para Jira

Borrador de planificación. Los responsables son propuestas que debe confirmar el equipo; no son asignaciones en Jira. Sin fechas ni sprints comprometidos. El PR de autenticación #1 ya fue integrado en `main` y la CI pasó; el código base está implementado, pero su integración con la API real aún debe verificarse con una cuenta del curso y la bitácora. No modificar SCRUM-1 ni SCRUM-2 sin conocer su propósito.

Criterio general de terminado: revisión de PR y CI aprobada; funciona en Android; carga, vacío, validación, permisos y errores apropiados; llamadas verificadas en la bitácora cuando aplique; documentación y evidencia sin credenciales. Las pruebas de emisión son controladas en TesteCF.

## Base e integración — César, con todo el equipo

1. Revisar y acordar arquitectura y contratos compartidos. Aceptación: equipo conoce carpetas, dependencias y responsabilidades; acuerdos documentados.
2. Configurar colaboradores GitHub y reglas de PR. Aceptación: los cinco pueden trabajar en ramas y solicitar revisión; no compartir credenciales.
3. Revisar PR #1 de autenticación y cliente HTTP. Aceptación: revisión cruzada, CI y observaciones resueltas; no duplicar lo que ya existe.
4. Configurar entorno Flutter y compilación Android. Aceptación: cada integrante clona, ejecuta análisis/pruebas y genera una compilación local; identificador definitivo queda decidido por el equipo.
5. Definir estilo y componentes compartidos. Aceptación: navegación, formularios, estados de carga/vacío/error y accesibilidad básica acordados.

## Cuenta y sesión — César (base existente en PR #1)

6. Validar registro e inicio de sesión con API del curso. Aceptación: registro/login válidos y errores visibles, llamadas en bitácora; usar la matrícula del capitán con el formato documentado en Swagger (confirmado para el desarrollo).
7. Validar recuperación y cambio de clave temporal. Aceptación: se muestra la clave temporal y se exige cambio antes de continuar; cambio normal también funciona.
8. Validar persistencia, 401 y cierre de sesión. Aceptación: token seguro; se restaura o se limpia correctamente; errores 429 no generan bucles.

## Clientes y productos — Rashel

9. Clientes: lista, búsqueda y paginación si corresponde. Aceptación: datos reales, resultados vacíos y errores manejados.
10. Clientes: crear y consultar RNC. Aceptación: validación de formulario y consulta DGII/API con resultado y errores claros.
11. Clientes: editar y eliminar. Aceptación: cambios reflejados en lista; confirmación de eliminación y errores claros.
12. Productos: lista y búsqueda. Aceptación: datos reales, carga, vacío y errores.
13. Productos: crear, editar y eliminar. Aceptación: validación de nombre, precio e ITBIS de acuerdo con Swagger; cambios reflejados en lista.

## Emisión de comprobantes — Jorge

14. Diseñar flujo e-CF 31/32 y selección de cliente. Aceptación: reglas del receptor se aplican según tipo y Swagger.
15. Agregar y editar partidas. Aceptación: productos y cantidades se pueden añadir, modificar y retirar con validación.
16. Mostrar resumen y contrastar cálculo. Aceptación: subtotal, ITBIS y total antes de emitir; comparación con `/facturas/calcular`.
17. Obtener ubicación real. Aceptación: GPS y permisos concedidos, denegados o servicio desactivado se manejan claramente.
18. Emitir con prevención de duplicados. Aceptación: envío único con uid estable; ante respuesta incierta consultar antes de reintentar; mostrar respuesta DGII.
19. Consultar estado DGII. Aceptación: polling cada 3 segundos hasta `es_final`, cancelable al salir y con manejo de 429/errores.

## Mis facturas y dashboard — Jostin

20. Lista paginada de facturas. Aceptación: carga de páginas, estado vacío y errores sin duplicados visibles.
21. Detalle de factura. Aceptación: partidas, impuestos, importe y estado corresponden a respuesta API.
22. Abrir y compartir PDF. Aceptación: abrir PDF protegido correctamente y compartir mediante mecanismo compatible con la API; probar en dispositivo.
23. Mapa con ubicaciones de facturas. Aceptación: marcador por ubicación disponible y estado claro para datos sin coordenadas.
24. Dashboard con resumen. Aceptación: total facturado, ITBIS y cantidad coinciden con `/estadisticas` y se indica período.
25. Gráfico de dashboard. Aceptación: al menos un gráfico legible alimentado por estadísticas reales y con estado vacío.

## Perfil, multimedia y comunidad — Lenin Vladimir

26. Foto de perfil. Aceptación: capturar o seleccionar imagen, subirla y mostrar resultado; permisos y errores.
27. Adjuntar foto a una factura. Aceptación: seleccionar o capturar, subir y consultar adjunto; respetar restricciones del contrato. Esta es la opción propuesta del módulo VI.
28. Noticias. Aceptación: lista, detalle y estados de carga/vacío/error.
29. Videos. Aceptación: lista con miniatura y reproducción funcional.
30. Foro: consultar preguntas y respuestas. Aceptación: lista y detalle reales con paginación cuando aplique.
31. Foro: publicar pregunta y responder. Aceptación: validaciones, autorización y resultados actualizados.

## Calidad y entrega — Todo el equipo

32. Icono y diseño. Aceptación: icono con caras o avatares de los cinco; apariencia coherente.
33. Prueba integral de rúbrica. Aceptación: cada módulo funciona en APK y se comprueban llamadas del curso; registrar evidencia.
34. Probar APK en otro teléfono. Aceptación: descarga pública e instalación independiente, permisos y recorridos principales comprobados.
35. Grabar video de presentación. Aceptación: aparecen y explican su trabajo los cinco; se demuestra emisión, respuesta DGII, PDF, mapa y demás módulos.
36. Preparar PDF final. Aceptación: por integrante nombre, matrícula y foto; enlaces y QR funcionales para repositorio, APK y video.
37. Ensayar defensa. Aceptación: los cinco pueden explicar arquitectura, organización, aportes, emisión y bitácora.

## Orden sugerido

Primero acceso del equipo, revisión del PR y pruebas de sesión; en paralelo acordar contratos y diseñar pantallas. Después CRUD y emisión; luego facturas/dashboard y comunidad, integrando PR pequeños. Finalmente prueba integral, APK, video, PDF y defensa. Las fechas y responsables se confirman en reunión.

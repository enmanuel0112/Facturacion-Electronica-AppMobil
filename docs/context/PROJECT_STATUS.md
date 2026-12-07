# Estado del proyecto FACe

Revisión: 5 de diciembre de 2026. Rama de integración: `integracion`. Se restauran el diseño y los accesos de inicio junto con los módulos de perfil, comunidad y facturas ya integrados. Este registro describe código y pruebas; no acredita integración real con la API ni instalación del APK.

| Área | Estado | Evidencia y pendiente |
| --- | --- | --- |
| Skills del proyecto | IMPLEMENTED | 18 archivos SKILL.md en [.agents/skills](../../.agents/skills/README.md). El validador quick_validate.py pasó para los 18; se comprobaron 68 enlaces locales del catálogo, skills y este registro. El uso en tareas reales se comprobará progresivamente. |
| Cuenta y sesión | IMPLEMENTED | Registro, acceso y gestión de sesión en `lib/features/auth/`; el diseño de acceso y registro se recuperó. Falta validación completa con API real, bitácora y dispositivo; consultar [autenticación](../autenticacion.md). |
| Clientes y productos | IN_PROGRESS | Pantallas, repositorios y accesos desde Inicio implementados. Falta verificar CRUD, búsqueda y consulta RNC con la API real y completar la bitácora. |
| Emisión | IN_REVIEW | El PR #7 incorpora emisión e-CF 31/32, cálculo y ubicación. Validaciones automatizadas simuladas; pendientes comprobación en Android, API real y bitácora de los cambios de integración. |
| Mis facturas y dashboard | IN_PROGRESS | El PR #6 está integrado; incluye detalle, PDF, compartir, mapa y dashboard. El mapa muestra solo la página actual. Pendientes validación de API, PDF, mapa y compartir en Android. |
| Perfil y comunidad | IN_PROGRESS | Foto de perfil, adjuntos, noticias, videos y foro tienen implementación y pruebas simuladas. Revisar [perfil](../perfil.md), [facturas](../../lib/features/invoices/README.md) y [comunidad](../../lib/features/community/README.md). Falta validación con API real, bitácora y Android. La reproducción de video abre un cliente externo. |
| Entrega académica | NOT_STARTED | Requisitos en [plan](../plan.md); aún falta preparar la entrega final. |
| Icono de equipo | IN_REVIEW | Propuesta en `codex/icono-equipo-face`: cinco avatares genéricos y un comprobante en colores FACe. Pendiente revisión visual del equipo en Android e integración. Ver [diseño](../design/README.md). |

IMPLEMENTED significa que existe el trabajo; VERIFIED exige evidencia de los criterios aplicables. No convertir este inventario en una calificación académica. Antes de comenzar una tarea, revisar código y rama actuales y actualizar únicamente las áreas afectadas.

# Referencias de diseño de FACe

Esta carpeta reúne la referencia visual compartida para las pantallas de FACe. Es la entrada recomendada para integrantes y asistentes de IA antes de implementar o modificar una interfaz.

## Fuente del prototipo

- **Herramienta:** Google Stitch.
- **Enlace editable:** pendiente de agregar por el equipo.
- **Versión de referencia:** prototipo móvil compartido el 3 de diciembre de 2026.
- **Capturas en el repositorio:** 10 archivos PNG disponibles en [`screenshots/`](screenshots/).

El enlace de Stitch conserva el prototipo editable. Las capturas dentro de este repositorio son la referencia visual disponible para todo el equipo al clonar el proyecto. Cuando el prototipo cambie, actualicen las capturas y la fecha de referencia en este índice.

## Archivos principales

- [Icono de FACe](icono/face-equipo.png): propuesta Android con cinco avatares genéricos y un comprobante. Se regenera con `python docs/design/icono/generar_icono.py` (requiere Pillow), que actualiza las cinco densidades Android. Los avatares no son retratos de los integrantes.
- [Sistema de diseño](DESIGN_SYSTEM.md): paleta, tipografía, componentes, estados y reglas de uso.
- [Índice de capturas](screenshots/README.md): lista de imágenes incluidas y su propósito.
- Tema central de Flutter: [`lib/app/theme.dart`](../../lib/app/theme.dart).
- Guía para cambios de interfaz: [skill ui-ux](../../.agents/skills/ui-ux/SKILL.md).

## Mapa de capturas

Las capturas actuales se encuentran en `docs/design/screenshots/`. Abre cada enlace para consultar la imagen completa:

| Pantalla de Stitch | Archivo en el repositorio |
|---|---|
| Acceso a cuentas: inicio de sesión y cuenta | [acceso_cuentas.png](screenshots/acceso_cuentas.png) |
| Clientes: listado y búsqueda | [clientes.png](screenshots/clientes.png) |
| Comunidad: noticias y contenido | [comunidad.png](screenshots/comunidad.png) |
| Dashboard: resumen y gráfica | [dashboard.png](screenshots/dashboard.png) |
| Emisión: selección del tipo de comprobante | [emitir_factura.png](screenshots/emitir_factura.png) |
| Inicio: resumen y accesos rápidos | [inicio.png](screenshots/inicio.png) |
| Mis facturas: listado y filtros | [mis_facturas.png](screenshots/mis_facturas.png) |
| Paleta de colores y tokens visuales | [paletas_colores.png](screenshots/paletas_colores.png) |
| Perfil y adjuntos | [perfil.png](screenshots/perfil.png) |
| Productos: catálogo y búsqueda | [productos.png](screenshots/productos.png) |

No hace falta que cada agente use Google Stitch. Debe consultar primero este índice, la especificación escrita y la captura pertinente. Si su herramienta de IA no puede leer imágenes, la especificación y el tema de Flutter siguen disponibles como guía textual.

## Instrucción breve para tareas de interfaz

> Antes de implementar una pantalla FACe, lee `docs/design/README.md` y `docs/design/DESIGN_SYSTEM.md`, revisa la captura pertinente en `docs/design/screenshots/` y usa el tema de `lib/app/theme.dart`. No inventes estilos locales. Si no puedes visualizar la captura, sigue la especificación escrita e informa cualquier duda que afecte al resultado.

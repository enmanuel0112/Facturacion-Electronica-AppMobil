# Contribuir a FACe

## Flujo del equipo

1. Tener acceso al repositorio y clonar. Actualizar la rama compartida: `git switch integracion` y `git pull origin integracion`.
2. Crear una rama corta desde `integracion`: `git switch -c feature/clientes-lista` (alternativas: `fix/...`, `docs/...`).
3. Trabajar en el módulo asignado y coordinar cambios compartidos antes de modificar `lib/app` o `lib/core`. No subir credenciales.
4. Ejecutar `dart format .`, `flutter analyze` y `flutter test`. Añadir pruebas de comportamiento para lógica relevante y documentar pruebas manuales y permisos.
5. Revisar `git status` y `git diff`, hacer commits descriptivos y subir: `git push -u origin feature/clientes-lista`.
6. Abrir un pull request hacia `integracion` con la plantilla; solicitar revisión a otro integrante. Resolver comentarios y conflictos; fusionar solo con comprobaciones satisfactorias.
7. Para una entrega estable, abrir un PR de `integracion` hacia `main`, verificar que conserva el trabajo de ambas ramas y solicitar revisión. No saltar las protecciones.
8. Mantener `integracion` actualizada con `main` mediante un PR cuando haya cambios en main que no estén en integración. Antes de resolver conflictos, comparar ambos lados y preservar las funcionalidades del equipo.

Las ramas no evitan por sí solas las regresiones: cada PR debe revisarse y probarse, especialmente cuando modifica archivos compartidos o resuelve conflictos. Después de integrar en `integracion`, los integrantes actualizan su copia antes de comenzar otra tarea.

## Revisión de interfaz

Antes de implementar una pantalla, consultar `docs/design/README.md`, `docs/design/DESIGN_SYSTEM.md` y la captura relacionada en `docs/design/screenshots/`. Reutilizar el tema definido en `lib/app/theme.dart` y los widgets compartidos existentes. En el pull request, confirmar que la pantalla conserva la paleta, tipografía, espaciado y estados visuales del sistema FACe; incluir una captura de la implementación cuando sea posible.

Ramas sugeridas: `feature/auth`, `feature/clientes-productos`, `feature/emision`, `feature/facturas-dashboard`, `feature/perfil-comunidad`. Dividirlas en tareas pequeñas. Una rama por cambio y PR facilita la revisión; cada integrante debe conservar evidencia de su contribución.

## Mantenimiento de main

La rama main está protegida: requiere un pull request, una aprobación y el chequeo check exitoso con la rama actualizada. Los administradores pueden omitir estas reglas; deben seguir el mismo flujo por acuerdo del equipo. El administrador puede revisar la configuración de protección en GitHub. Nunca registrar token de acceso ni contraseñas en issues, PR, repositorio o logs.

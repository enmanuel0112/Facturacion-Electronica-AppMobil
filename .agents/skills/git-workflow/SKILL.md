---
name: git-workflow
description: "Gestionar ramas, cambios, commits y pull requests del equipo FACe, preservando trabajo local y las autorizaciones del usuario."
---

# Colaboración con Git y PR

## Fuentes
Leer [CONTRIBUTING](../../../CONTRIBUTING.md), [reglas](../../../AGENTS.md) y [plantilla de PR](../../../.github/PULL_REQUEST_TEMPLATE.md).

## Flujo
- Inspeccionar status, rama, diff y remotos antes de checkout o escritura. Identificar trabajo local ajeno y no descartarlo, incluirlo en commits ni esconderlo con stash sin necesidad y consentimiento.
- Preferir la rama existente si corresponde a la tarea. Si es de otro alcance, preparar una rama específica sin perder cambios; no moverlos ni crear worktrees innecesariamente.
- Verificar integración de dependencias entre PR. No asumir que autenticación ya está en main por verla en una rama.
- Hacer cambios enfocados y revisar diff y archivos nuevos. Conventional Commits con mensaje que describa el resultado.
- Crear las ramas de trabajo desde `integracion` y dirigir sus PR a esa rama; los cambios validados pasan a `main` mediante un PR de `integracion`. Sincronizar ambas ramas por PR cuando diverjan.
- Commit, push y merge requieren autorización cuando no formen parte explícita de la solicitud, según AGENTS.md. No pedirla otra vez si ya existe para esa acción y alcance.
- No hacer push directo a main, force push, reescritura compartida ni eliminación de ramas ajenas.
- Preparar PR con problema, comportamiento resultante, requisito, pruebas reales y límites. Usar la plantilla sin inventar evidencia ni marcar revisión ajena como realizada.
- Al trabajar con Jira respetar instrucciones vigentes: la distribución acordada se mantiene documental hasta que el usuario autorice asignarla. No invitar ni notificar integrantes por iniciativa propia.

## Verificación
Inspeccionar el diff final, estado de comprobaciones y revisión cuando la tarea lo requiera. Distinguir archivo local, commit, push, PR abierto y merge: cada uno es un estado diferente.

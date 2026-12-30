<picture><source media="(prefers-color-scheme: light)" srcset="./assets/hero-dia.svg"><img src="./assets/hero-noche.svg" width="100%" alt="WinTweaks · Reloj de taller"></picture>

[English](./README.md)

**Consulta qué cambiaría en Windows sin tocar la configuración.**

Abre PowerShell y compara los tres planes de WinTweaks con DryRun. Competitive añade ajustes de red al plan Safe. Full incluye también los de privacidad. Puedes hacerlo sin permisos de administrador y sin crear registros ni copias de seguridad.

<picture><source media="(prefers-color-scheme: light)" srcset="./assets/badges-dia.svg"><img src="./assets/badges-noche.svg" width="100%" alt="PowerShell · Solo simulación · MIT"></picture>

<img src="./assets/terminal.png" width="100%" alt="Safe, Competitive y Full no modifican Windows ni requieren permisos de administrador">

Las tres filas muestran `False` en las columnas de cambios del sistema y permisos de administrador. Solo está habilitado el simulacro.

## Primeros pasos

Abre PowerShell en la carpeta del repositorio.

```powershell
.\WinTweaks.ps1 -Mode DryRun
```

Revisa qué servicios, ajustes de energía y valores del registro incluye cada plan. Antes de plantearte un cambio, comprueba qué datos harían falta para deshacerlo.

<picture><source media="(prefers-color-scheme: light)" srcset="./assets/divider-dia.svg"><img src="./assets/divider-noche.svg" width="100%" alt=""></picture>

<p><picture><source media="(prefers-color-scheme: light)" srcset="./assets/flow-dia.svg"><img src="./assets/flow-noche.svg" width="100%" alt="Simular → obtener el plan → revisar"></picture></p>

## Qué se puede recuperar

[Plan.ps1](src/Plan.ps1) describe cada operación y los datos necesarios para revertirla. [State.ps1](src/State.ps1) define cómo guardar y validar el estado anterior. Quitar una aplicación Appx puede exigir que la reinstales a mano.

Los modos Safe, Competitive y Full están bloqueados. El antiguo script de restauración no revierte estos planes. Consulta la [referencia histórica en inglés](README.md#historical-reference) y las [pruebas de sintaxis](https://github.com/BrierAinz/WinTweaks-public/actions).

[Licencia MIT](LICENSE)

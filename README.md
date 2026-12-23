# ESCALA DE LO PEQUEÑO — *Lo que trajimos a la mesa*

Videojuego contemplativo de exploración en **Roblox Studio** (`Luau --!strict` + **Rojo**), construido alrededor del contraste entre megaestructuras colosales (600 a 4,500+ studs) y los pequeños objetos cotidianos de una cena familiar.

## Estructura del Proyecto (Rojo)
- `default.project.json`: Configuración del árbol de sincronización Rojo (`Single-Place` con cuadrícula espacial 3×3 cada `12,000 studs` y `Workspace.StreamingEnabled = true`).
- `src/shared/`: Tipos estrictos (`Types.luau`), registro maestro de los 8 mundos + Epílogo (`WorldRegistry.luau`), ganchos de assets (`AssetConfig.luau`), matemática pura de brújulas (`CompassMath.luau`), limpieza determinista (`CleanupStack.luau`) y canal de red (`Remotes.luau`).
- `src/worlds/`: Utilidades arquitectónicas PBR (`WorldBuilderUtils.luau`) y generadores monumentales por mundo (`World01_CloudPort.luau`, etc.).
- `src/server/`: Persistencia RTBF (`ProgressService.luau`), viaje entre sectores con `RequestStreamAroundAsync` (`TravelService.luau`), arranque de mundos (`WorldBootstrapService.luau`) y presencia silenciosa estilo *Journey* (`TravelerPresenceService.luau`).
- `src/client/`: Atmósfera e iluminación `Future` + paralaje de horizonte (`AtmosphereController.luau`), Viajero Silencioso con bufanda física y gravedad local por `VectorForce` (`CharacterController.luau`), cámara cinematográfica con amplificación de megalofobia y Modo Fotografía (`CameraController.luau`), vehículos físicos con `Constraints` (`VehicleController.luau`), brújulas contextuales (`CompassController.luau`), audio acumulativo (`AudioController.luau`) e interfaces contemplativas (`src/client/ui/`).
- `avances_y_cambios.md`: Bitácora técnica detallada fase por fase.

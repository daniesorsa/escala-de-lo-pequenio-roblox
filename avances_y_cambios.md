# Avances y Cambios — ESCALA DE LO PEQUEÑO (*Lo que trajimos a la mesa*)

> **Bitácora técnica maestra y explícita** de todo el trabajo realizado en el repositorio local para **Rojo** (`c:\Users\Daniel\RobloxGames\EscalaDeLoPequenio`) y sincronizado en vivo con **Roblox Studio** (`Place1`).
> Todos los módulos `.luau` llevan `--!strict` en la primera línea y fueron validados en ejecución real (Servidor + Cliente) con **cero errores de tipos o de runtime**.

---

## 1. Estado Global de la Hoja de Ruta

- [x] **FASE 1 — Vertical Slice Completo (Base Rojo + Personaje + Cámara + Mundo 1 Piloto)** — **COMPLETADA Y VERIFICADA EN PLAYTEST**
- [ ] **FASE 2 — Sistema de Vehículos con Físicas Reales (`Constraints`) + Mundos 2, 3 y 4** — *Lista para iniciar tras confirmación*
- [ ] **FASE 3 — Mundos Estilizados y Monumentales (Mundos 5, 6, 7 y 8)** — *Pendiente*
- [ ] **FASE 4 — Epílogo ("La Mesa y el Horizonte"), Audio Acumulativo, Multijugador Sutil y Pulido Final** — *Pendiente*

---

## 2. Decisiones Arquitectónicas Implementadas (Fase 1)

1. **Single-Place con Cuadrícula Espacial 3×3 (separación de `12,000 studs`) + `Workspace.StreamingEnabled = true`:**
   - Configurado `StreamingMinRadius = 256`, `StreamingTargetRadius = 1024`, `StreamingIntegrityMode = PauseOutsideLoadedArea` y `Gravity = 196.2`.
   - Solución anti-recorte de megaestructuras: las megaestructuras activas del sector usan `ModelStreamingMode = Enum.ModelStreamingMode.Persistent` y las siluetas lejanas a escala kilométrica se renderizan localmente en `Workspace.ClientHorizon` (`AtmosphereController.luau`) con factor de paralaje `0.94`.
   - Desacoplamiento total de navegación: todo cambio de mundo pasa por `TravelService.requestWorldTravel(player, worldId)` con precarga `player:RequestStreamAroundAsync(spawnPos, 3)` y rescate suave sin muerte si el viajero cae al océano de nubes.
2. **Iluminación `Future` y Gravedad 100% Independiente por Jugador:**
   - `AtmosphereController.luau` interpola localmente `Lighting`, `Atmosphere`, `Sky`, `Terrain.Clouds`, `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect` y `DepthOfFieldEffect`.
   - `CharacterController.luau` calcula `hrp.AssemblyMass` y aplica `VectorForce` en `HumanoidRootPart` (`F_y = mass * Workspace.Gravity * (1 - world.gravityScale)`), permitiendo que distintos jugadores habiten mundos con distinta gravedad dentro del mismo servidor sin conflictos.
3. **Adopción de Mejores Prácticas Modernas de Roblox (2026/2027):**
   - **Input Action System (`InputContext`, `InputAction`, `InputBinding`):** Implementado en `Main.client.luau` (`EscalaPlayContext` y `EscalaPhotoContext` con `Direction3D` para vuelo fotográfico y soporte híbrido Teclado + Gamepad), evitando `ContextActionService` obsoleto. *(Nota: como Roblox reserva `F9` para la Developer Console, el Modo Fotografía se vinculó a `[P]`, `[F8]` y al botón `Foto` del HUD).*
   - **Compatibilidad con Avatar Joint Upgrade (`AnimationConstraint`):** El atuendo y la bufanda física del Viajero Silencioso se acoplan mediante `WeldConstraint` con piezas `Massless` y simulación elástica por nodos en `RenderStepped`, sin escribir `Motor6D.C0/C1` sobre rigs R15 modernos.
   - **Claves DataStore compatibles con RTBF:** `ProgressService.luau` almacena en `DataStore("EscalaDeLoPequeno_v1")` bajo el patrón `"User_" .. tostring(player.UserId)` pasando `{ player.UserId }` a `SetAsync`, con reintentos exponenciales y fallback limpio en memoria cuando Studio API Services está desactivado.

---

## 3. Inventario Completo de Archivos Creados y Sincronizados con Roblox Studio

### Raíz del Proyecto Rojo (`c:\Users\Daniel\RobloxGames\EscalaDeLoPequenio\`)
- `default.project.json` — Árbol completo del `DataModel` para Rojo (`ReplicatedStorage.Shared`, `ReplicatedStorage.Worlds`, `ServerScriptService.Server`, `StarterPlayer.StarterPlayerScripts.Client`, más `$properties` de `Workspace`, `Lighting`, `StarterPlayer` y `SoundService`).
- `avances_y_cambios.md` — Este documento de trazabilidad técnica.

### Módulos Compartidos (`src/shared/` → `ReplicatedStorage.Shared`)
1. `Types.luau` (`--!strict`) — Definiciones estrictas (`WorldConfig`, `AtmosphereProfile`, `VehicleSpec`, `ProgressData`, `CompassState`, `WorldRuntimeAnchors`, `CompassKind`, `FootstepStyle`).
2. `WorldRegistry.luau` (`--!strict`) — Fuente única de verdad con los **8 Mundos + Epílogo (`World01`..`World09`)**, coordenadas exactas de sector 3×3, paletas atmosféricas, escalas de gravedad, especificaciones de vehículos y las **9 reflexiones poéticas literales**.
3. `AssetConfig.luau` (`--!strict`) — Ganchos limpios (`MusicStems.Layer1..Layer8`, `AudioSfx`, `Textures` y `resolveCustomModel(category, key)`) para sustituir modelos procedurales o pistas por assets de Blender / Creator Store sin tocar la lógica.
4. `CompassMath.luau` (`--!strict`) — Funciones puras de rumbo relativo (`-pi..pi`), alineación (`0..1`), estabilidad de señal, cadencia acústica (`1.50s → 0.24s`), radio de sonar y cabeceo/alabeo de horizonte artificial.
5. `CleanupStack.luau` (`--!strict`) — Gestor determinista tipo Maid/Trove para limpiar instancias, conexiones, tweens, corrutinas y callbacks sin fugas de memoria.
6. `Remotes.luau` (`--!strict`) — Contenedor tipado `ReplicatedStorage.EscalaRemotes` (`RequestWorldTravel`, `GetProgress`, `ReportObjectDiscovered`, `ProgressUpdated`, `SetSoloMode`, `TravelerPulse`).

### Constructores de Mundos (`src/worlds/` → `ReplicatedStorage.Worlds`)
7. `WorldBuilderUtils.luau` (`--!strict`) — Constructores PBR/estilizados: faroles cálidos, barandillas metálicas, casetas a escala humana con ventanas ámbar iluminadas, el **Frasco de especias (Salero de mesa)** en 3D detallado (cilindro de vidrio `Glass`, interior de especias terracota, etiqueta de papel, tapa de latón, mantelito de lino y granos derramados) y anclas semilla seguras (`buildPreviewSectorAnchor`) para que avanzar al Mundo 2 funcione de extremo a extremo desde Fase 1.
8. `World01_CloudPort.luau` (`--!strict`) — Constructor arquitectónico completo del **Mundo 1 ("Puerto de las Nubes")** en `(0, 300, 0)`:
   - Océano volumétrico de nubes bajo las pasarelas con partículas suaves de humo cálido (`smoke_main.dds`).
   - Red semi-abierta de pasarelas metálicas remachadas (`Metal` + `DiamondPlate`), rampas suaves, barandillas rojo-coral (`#e65a3e`), faroles ámbar y espolones laterales Este/Oeste.
   - Escala humana junto al inicio: caseta del capitán de puerto con ventanas ámbar encendidas, antena con baliza, cajas de madera, grúa pequeña de muelle y banderines ondeando con `Beam` curvos.
   - Megaestructuras (`Persistent`): **4 torres ciclópeas de amarre** (`1,450 studs` de altura) y **3 transatlánticos aéreos colosales** (`1,150`, `1,450` y `1,850 studs` de eslora) con casco negro mate, quilla rojo óxido, superestructura crema Art-Deco, hileras de ojos de buey `Neon`, chimeneas inclinadas humeantes y deriva lenta sincronizada en cliente (`GetServerTimeNow()`).
   - Rincón íntimo en el Mirador Norte (`Z = -340`): mesa de madera desgastada, farol de vidrio cálido y el diminuto **Frasco de especias**.

### Servicios del Servidor (`src/server/` → `ServerScriptService.Server`)
9. `Main.server.luau` (`--!strict`) — Bootstrap ordenado del servidor.
10. `ProgressService.luau` (`--!strict`) — Carga, sanitización, autoguardado al descubrir objetos y guardado en `PlayerRemoving` / `BindToClose`.
11. `WorldBootstrapService.luau` (`--!strict`) — Limpieza de plantilla base (`Baseplate`/`SpawnLocation`), adopción de sectores pre-importados en `Workspace.EscalaWorlds` o construcción procedural bajo demanda.
12. `TravelService.luau` (`--!strict`) — Validación de mundos desbloqueados, `RequestStreamAroundAsync`, posicionamiento limpio de viajeros silenciosos (`DisplayDistanceType.None`) y recuperación suave sin muerte al caer bajo las nubes.
13. `TravelerPresenceService.luau` (`--!strict`) — Retransmisión del pulso armónico/luminoso `[Q]` a otros viajeros cercanos en el mismo mundo respetando la preferencia de `SoloMode`.

### Controladores e Interfaz del Cliente (`src/client/` → `StarterPlayer.StarterPlayerScripts.Client`)
14. `Main.client.luau` (`--!strict`) — Inicialización del `Input Action System` (`EscalaPlayContext` y `EscalaPhotoContext`) y orquestación general del cliente.
15. `AtmosphereController.luau` (`--!strict`) — Perfiles de iluminación `Future`, `DepthOfField` dinámico (Inspección y Modo Foto), `ClientHorizon` Parallax Rig y animación sedosa de los transatlánticos aéreos.
16. `CharacterController.luau` (`--!strict`) — El **Viajero Silencioso**: esclavina/manto, sombrero minimalista, **bufanda física animada** (6 nodos elásticos con viento + `Trail`), gravedad local `VectorForce`, coyote time (`0.12s`), jump buffer (`0.12s`), pisadas con partículas contextuales y ocultamiento de otros avatares en Modo Solitario.
17. `CameraController.luau` (`--!strict`) — 4 modos cinematográficos: `TitleTour`, `Gameplay` (3ra/1ra persona `[V]` + amplificación de megalofobia con contrapicado y apertura de FOV al mirar colosos hacia arriba), `Inspection` (primer plano orbital sobre el objeto pequeño) y `PhotoMode` (`[P]`, radio libre de `40 studs`, FOV `35°–95°`, inclinación y DOF).
18. `AudioController.luau` (`--!strict`) — Jerarquía de `SoundGroups` (`Master`, `MusicStems`, `Ambience`, `SpatialMega`, `SFX`), reloj sincronizador de las 8 capas cada `4s` (`> 0.04s`) con guardas seguras cuando `SoundId == ""`, y silencio suave `[M]`.
19. `VehicleController.luau` (`--!strict`) — Contrato tipado `[E]` listo para recibir en Fase 2 los 4 motores físicos con `Constraints`.
20. `CompassController.luau` (`--!strict`) — Activación `[Q]`, anillo armónico luminoso 3D estilo *Journey*, trazos curvos 3D preparados para Mundo 7 y enlace con `CompassMath`.
21. `InteractionController.luau` (`--!strict`) — Detección de proximidad (`<= 14.5 studs`), secuencia de inspección 3D con desenfoque de fondo, reporte de descubrimiento al servidor y flujo completo *"Quedarse un poco más"* / *"Seguir avanzando"*.
22. `ui/TitleScreen.luau` (`--!strict`) — Pantalla de título contemplativa sobre el tour panorámico en vivo del Mundo 1 (*"Comenzar el viaje"* / *"Continuar el viaje"*).
23. `ui/CompassWidgets.luau` (`--!strict`) — **Horizonte Artificial Analógico** circular de cabina con barra de horizonte inclinable (pitch/roll), aguja direccional con vibración analógica y halo cálido al alinearse con el salero.
24. `ui/DiscoveryModal.luau` (`--!strict`) — Tarjeta poética minimalista con reflexión exacta y las dos decisiones innegociables del Pilar 3 (*"Quedarse un poco más"* / *"Seguir avanzando"*).
25. `ui/HudController.luau` (`--!strict`) — Cartela poética de llegada al mundo, micro-controles discretos, pista `[F] Observar de cerca`, indicador `[Enter] Avanzar a El Varadero Cósmico →`, panel de ayuda `[H]`, barra de estudio de Modo Fotografía `[P]` y cortina de transición `< 1.2s`.
26. `ui/WorldAtlasModal.luau` (`--!strict`) — Atlas de los 8 mundos + Epílogo para revisitar sectores desbloqueados y alternar entre *Viajeros Silenciosos* y *Modo Solitario*.

---

## 4. Verificaciones Realizadas en Roblox Studio (Playtest Real)

- **Compilación `--!strict` y Consola (`get_console_output`):** 0 errores, 0 advertencias inesperadas (únicamente el aviso informativo esperado de fallback en memoria cuando Studio API Services no está activo en un place local sin publicar).
- **Tour Cinematográfico y Pantalla de Título:** Verificado visualmente en `Client` con los transatlánticos colosales desplazándose suavemente tras la tipografía de *ESCALA DE LO PEQUEÑO*.
- **Viajero Silencioso y Brújula `[Q]`:** Verificado el anillo luminoso 3D bajo los pies, la bufanda física ondeando y el dial de Horizonte Artificial marcando `"Rumbo fijado · 126 m"`.
- **Inspección Táctil 3D y Pilar 3 ("Quedarse sin Castigo"):** Verificado el enfoque macro con `DepthOfField` sobre el Frasco de especias, la tarjeta poética con el texto literal, el retorno al control libre al pulsar *"Quedarse un poco más"* y la aparición discreta del botón `[Enter] Avanzar a El Varadero Cósmico →`.

---

## 5. Próximo Paso (Pendiente de Confirmación del Usuario)

- **FASE 2:** Implementar `VehicleController.luau` completo con invocación diegética `[E]` y los 4 motores físicos reales con `Constraints` (`Aeromoto` Hover por 4 raycasts, `Planeador Orbital` de baja gravedad, `Moto Todoterreno Ártica` con derrape sobre sal y `Batiscafo Ágil` hidrodinámico 3D), junto con los constructores monumentales completos de **Mundo 2 ("El Varadero Cósmico")**, **Mundo 3 ("La Matriz Blanca")** y **Mundo 4 ("Abismo de los Gigantes")** y sus 3 instrumentos de brújula dedicados (Osciloscopio Estelar, Arco de Radar con pulso acelerado y Sonar Batimétrico 3D expansivo).

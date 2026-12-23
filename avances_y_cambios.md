# Avances y Cambios — ESCALA DE LO PEQUEÑO (*Lo que trajimos a la mesa*)

> **Bitácora técnica maestra y explícita** de todo el trabajo realizado en el repositorio local para **Rojo** (`c:\Users\Daniel\RobloxGames\EscalaDeLoPequenio`), sincronizado en vivo con **Roblox Studio** (`SmallScale`, `placeId: 129156379572235`) y versionado en GitHub (`https://github.com/daniesorsa/escala-de-lo-pequenio-roblox`).
> Todos los módulos `.luau` llevan `--!strict` en la primera línea y fueron validados en ejecución real (Servidor + Cliente) con **cero errores de tipos o de runtime**.

---

## 1. Estado Global de la Hoja de Ruta

| Fase | Estado | Playtest en Roblox Studio | Control de Versiones (GitHub `main`) |
|---|---|---|---|
| **FASE 1** — Vertical Slice Completo (Base Rojo + Personaje + Cámara + Mundo 1 Piloto) | ✅ **COMPLETADA** | ✅ Verificada (0 errores) | ✅ Subida (`767cbe0`) |
| **FASE 2** — Sistema de Vehículos con Físicas Reales (`Constraints`) + Mundos 2, 3 y 4 | ✅ **COMPLETADA** | ✅ Verificada W1→W4 (0 errores) | ✅ Subida (`5137c00`) |
| **PASE DE PULIDO (FASE 2.5)** — Manejo estilo *Sable* + Cero Fusión de Personaje + Iluminación PBR Natural (0 `Neon`) + Rediseño 360° No Lineal (Mundos 1–4) | ✅ **COMPLETADO** | ✅ Verificado en vivo (0 errores) | ✅ Subido a `origin/main` |
| **FASE 3** — Mundos Estilizados y Monumentales (Mundos 5, 6, 7 y 8 — construidos directamente con el estándar 360° y PBR natural) | ⏳ *Listo para iniciar* | — | — |
| **FASE 4** — Epílogo ("La Mesa y el Horizonte"), Audio Acumulativo, Multijugador Sutil y Pulido Final | ⏳ *Pendiente* | — | — |

---

## 2. Resumen de FASE 1 y FASE 2 Base

- **Arquitectura Single-Place con Sectores Espaciales 3×3 (`12,000 studs`) + `Workspace.StreamingEnabled = true` (`256 / 1024`) + `ClientHorizon` Parallax Rig (`0.94`):** Transiciones atmosféricas en `< 1.2 s` sin pantallas grises de `TeleportService`, con `Lighting` (`Future`), `Atmosphere`, `Clouds` y gravedad por `VectorForce` 100% independientes por jugador.
- **Sistemas Core:** `Types.luau`, `WorldRegistry.luau` (datos y citas poéticas exactas de los 8 mundos + Epílogo), `AssetConfig.luau`, `CompassMath.luau`, `CleanupStack.luau`, `Remotes.luau`, `ProgressService.luau` (claves RTBF `User_{UserId}` con fallback en memoria en Studio), `TravelService.luau` (`RequestStreamAroundAsync` + rescate suave de caídas), `TravelerPresenceService.luau`, `CharacterController.luau` (Viajero Silencioso + bufanda física de 6 nodos + `Trail`), `CameraController.luau` (amplificación de megalofobia + Modo Fotografía `[P]`/`[F8]`), `AudioController.luau` y UI contemplativa (`TitleScreen`, `HudController`, `CompassWidgets`, `DiscoveryModal`, `WorldAtlasModal`).

---

## 3. Detalle Completo del Pase de Pulido de Jugabilidad, Iluminación PBR y Diseño No Lineal 360° (FASE 2.5)

Atendiendo el feedback directo tras el primer playtest de los Mundos 1–4, se ejecutó una reingeniería profunda sobre tres ejes antes de avanzar a la Fase 3:

### Eje 1 — Rediseño Completo de Vehículos y Ocultamiento Limpio del Personaje (Cero Fusión)
1. **Desaparición total del avatar al montar (`src/server/VehicleService.luau` + `src/client/CharacterController.luau`):**
   - Al invocar el vehículo (`[E]`), `VehicleService` guarda en `savedCharStateByUserId` el estado original (`Transparency`, `CanCollide`, `Massless`) de todas las `BasePart` y `Decal` del personaje R15 y las oculta por completo (`Transparency = 1`, `CanCollide = false`, `Massless = true` salvo `HumanoidRootPart`), mientras `CharacterController.setVehicleMounted(true)` aplica `LocalTransparencyModifier = 1` tanto al atuendo como a los 6 segmentos físicos de `PhysicalScarfRig`.
   - Verificado por telemetría en Playtest: `VisibleBody=0 [] | VisibleScarf=0` mientras conduces, y restauración íntegra (`RestoredPartsOnDismount=20`) a `2.6 studs` sobre el chasis al desmontar.
2. **Chasis físico esférico anti-atascos y cabinas cerradas (`src/shared/VehicleCatalogBuilder.luau`):**
   - Se sustituyó el bloque rectangular que se enganchaba en rampas y dunas por un **chasis físico esférico invisible (`Enum.PartType.Ball`, `3×3×3 studs`) con fricción `0.01` y elasticidad `0.0`** (`PhysicalProperties.new(1.4, 0.01, 0.0, 100, 100)`), eliminando por completo rebotes bruscos y trabas geométricas.
   - Los 4 vehículos (`HoverBike`, `OrbitalGlider`, `ArcticMoto`, `Bathyscaphe`) cuentan ahora con cúpulas/cabinas cerradas de cristal tintado (`Enum.Material.Glass`) coherentes con que el viajero viaje en su interior.
3. **Conducción guiada por cámara estilo *Sable* / *Outer Wilds* (`src/client/VehicleController.luau` + `src/client/CameraController.luau`):**
   - **Dirección relativa a la cámara (`WASD`):** Pulsar `W` orienta y acelera orgánicamente el vehículo hacia donde mira el jugador; `A`/`D` trazan curvas amplias con alabeo progresivo (`AlignOrientation`) sin giros rígidos tipo tanque.
   - **Suspensión de 5 raycasts (`HoverBike` y `ArcticMoto`):** Lectura promediada de altura y pendiente para deslizar con suavidad sobre puentes inclinados, rampas de hormigón y salares.
   - **Vuelo y buceo 3D guiado por cabeceo (`OrbitalGlider` y `Bathyscaphe`):** Inclinar la mirada hacia arriba o abajo al avanzar asciende o desciende de forma natural, complementado por `Space` / `Ctrl` (`C`) y frenado estacionario suave cerca del suelo o bajo el agua.
   - **Seguimiento automático suave de cámara:** `CameraController` acompaña suavemente el rumbo del vehículo en curvas cuando no se mantiene presionado el botón derecho del ratón.

### Eje 2 — Iluminación PBR Pictórica y Eliminación Total de Brillos Artificiales (`0` instancias de `Neon`)
1. **Auditoría global `Material.Neon` → `0` coincidencias en todo el proyecto:**
   - Se eliminaron todas las piezas `Enum.Material.Neon` en transatlánticos, torres de amarre, anillo planetario, balizas de nave estelar, postes utilitarios, faros de camión, ojos de gigantes abisales, objetos pequeños, estelas de vehículos y ondas 3D de brújula, reemplazándolas por **`Enum.Material.Glass` satinado o `SmoothPlastic`** con luces puntuales cálidas de corto alcance (`Brightness = 0.38..1.35`) y haces volumétricos tenues (`Beam.LightEmission = 0.18..0.28`).
2. **Calibración PBR global y por mundo (`default.project.json`, `WorldRegistry.luau`, `AtmosphereController.luau`):**
   - `EnvironmentDiffuseScale = 0.50`, `EnvironmentSpecularScale = 0.42`.
   - `BloomEffect` reducido drásticamente a valores cinematográficos naturales (`Intensity = 0.04..0.15`, `Threshold = 2.05..2.50`) y `Atmosphere.Glare` contenido (`0.00..0.24`).
   - Ajuste fino tras inspección de capturas en Studio: hora crepuscular dorada legible en el desierto del Mundo 2 (`ClockTime = 18.12`, `OutdoorAmbient = #7d5b48`) y densidad abisal equilibrada en el Mundo 4 (`Atmosphere.Density = 0.45`) para que las siluetas colosales se recorten en la bruma turquesa a media distancia.

### Eje 3 — Rediseño de Niveles Semi-Abiertos 360° No Lineales y Susurros de Descubrimiento
1. **Desacoplamiento entre llegada y objetivo (`WorldRegistry.getWorldSpawnCFrame` + `spawnLookOffset`):**
   - Al llegar a cada mundo, el viajero ya **no** aparece mirando en línea recta hacia el objeto pequeño al fondo de un pasillo `-Z`. Aparece orientado hacia una gran vista panorámica (`spawnLookOffset`), mientras el santuario del objeto cotidiano descansa fuera de eje (Noroeste o Noreste), dando verdadero propósito a perderse explorando y a sintonizar la brújula contextual `[Q]`.
2. **Susurros poéticos de lugares (`EscalaLandmarkZone` en `WorldBuilderUtils.luau`, `InteractionController.luau`, `HudController.luau`):**
   - Sin listas de tareas ni marcadores intrusivos: acercarse por curiosidad a un hito del paisaje muestra durante `4.3 s` un susurro tipográfico discreto abajo a la izquierda (`HudController.showLandmarkWhisper`).
3. **Nuevas geografías 360° construidas en los Mundos 1 a 4:**
   - **Mundo 1 — `World01_CloudPort.luau` (Archipiélago Aéreo en Bucle):** 8 amplias plataformas (`92–140 studs` de ancho) enlazadas por **10 puentes de `28–34 studs`** en todas direcciones: *Rotonda Central de Amarre* `(0, 0, 20)`, *Muelle de Carga Este* `(220, 6, 10)` con pórtico grúa, *Dique Seco de Barlovento* `(340, 12, -185)` conectado en bucle alto con el *Mirador de los Trasatlánticos* `(45, 14, -335)` (con binoculares y bancos escénicos), *Pasarelas Bajas de Niebla* `(-195, -14, 175)` con turbinas y sirenas de bruma a ras de nubes, *Isla de Suministros Oeste* `(-235, 12, -75)` y la elevada **Terraza del Faro de Sotavento** `(-385, 24, -310)` donde aguarda el **Frasco de especias**.
   - **Mundo 2 — `World02_CosmicYard.luau` (Cuenca Desértica de `3,600 × 3,600 studs`):** Llanura abierta en 4 cuadrantes sin migas de pan lineales, con el *Campamento de Reconocimiento Sur* `(-12, 0, 185)`, el **Túnel de Costillas Caídas** `(-250, 0, -240)` (5 cuadernas gigantes atravesables volando en el `OrbitalGlider`), el *Cráter del Propulsor Sur* `(-540, 0, 95)`, el *Valle de las Cápsulas y Velas Solares* `(240, 0, 130)`, los *Arcos de Arenisca Roja* `(330, 0, -145)` y, al Noreste, el **Refugio del Ala Quebrada** `(540, 16, -390)` con la **Cuchara de metal desgastada**.
   - **Mundo 3 — `World03_WhiteArray.luau` (Campo Radioastronómico 360° de `3,600 × 3,600 studs`):** **20 antenas parabólicas gigantes** repartidas por todo el horizonte (Norte, Este, Sur, Oeste y Noroeste) y líneas de postes que se bifurcan desde el *Puesto de Carretera Sur* `(0, 0, 162)` hacia la *Subestación Eléctrica Este* `(385, 0, -90)`, el *Mástil Meteorológico Norte* `(155, 0, -520)`, el *Búnker de Telemetría Oeste* `(-315, 0, 45)` y el **Abrigo Cortavientos Noroeste** `(-490, 2.32, -440)` donde reposa la **Pequeña radio de sobremesa**.
   - **Mundo 4 — `World04_GiantsAbyss.luau` (Caldera Submarina Multi-Profundidad de `3,600 × 3,600 studs`):** Exploración 3D abierta entre la *Estación Bentónica Alfa* `(0, 0, 145)`, el **Arco de las Manos Dormidas** `(-355, 0, -165)` (dos manos colosales enfrentadas formando un arco submarino atravesable de `240 studs`), las *Chimeneas Hidrotermales* `(-430, 0, 185)` con microburbujas y kelp abisal, la *Cornisa del Titán Norte* `(-75, 8, -510)` y la elevada **Terraza Científica Gamma** `(430, 20.16, -350)` al Noreste con el **Vaso de agua clara**.

---

## 4. Punto Exacto Actual de la Edición

- **Dónde quedó exactamente el proyecto ahora mismo:**
  - Los **31 scripts Luau (`--!strict`)** están sincronizados, probados y guardados tanto en el place en la nube de **Roblox Studio (`SmallScale`, `placeId: 129156379572235`)** —incluyendo el nuevo `World01_Sector` 360° pre-construido en `Workspace.EscalaWorlds` para inspección directa en modo Edit— como en **GitHub (`origin/main`)**.
  - **Mundos 1 a 4** cuentan ya con vehículos pulidos sin fusión de avatar, iluminación PBR natural con cero `Neon` y geografías 360° no lineales con susurros de descubrimiento.
- **Siguiente paso inmediato al retomar:** Iniciar la **FASE 3 — Mundos Estilizados y Monumentales (Mundos 5, 6, 7 y 8)** aplicando desde su construcción inicial este mismo estándar de **exploración 360° no lineal, hitos con susurros poéticos e iluminación PBR natural**:
  1. `World05_BrassVaults.luau` ("Bóvedas de Latón y Sol"): Valle abierto de invernaderos ciclópeos, 4 turbinas eólicas gigantes, **columnas térmicas ascendentes reales (`EscalaThermalColumn`)**, `ClockworkGlider` desplegable en el aire, Veleta de Latón + polen dorado 3D y **Hogaza de pan tibio (y taza humeante)**.
  2. `World06_AeroAtrium.luau` ("El Atrio Aero"): Archipiélago Frutiger Aero con pisos reflectantes suaves, **widgets Y2K flotantes con `SurfaceGui` animadas en tiempo real** (relojes funcionales y ecualizadores), aros de agua y burbujas gigantes, `AeroSkimmer`, widget Aero Glass y **Portarretrato familiar**.
  3. `World07_InkMargin.luau` ("Margen de Tinta"): Paisaje surrealista sketch B&N sobre papel crema (`GlobalShadows = false`, `Saturation = -0.82`), contornos negros con `Highlight` agrupados (`<= 12` contenedores), achurado a grafito, monolitos y escaleras Escher 360°, `InkSkimmer`, **cero HUD tecnológico** (5 trazos curvos 3D con `Beam` al pulsar `[Q]`) y **Receta escrita a mano (con manchas)**.
  4. `World08_LegacySanctuary.luau` ("Santuario del Legado"): Valle crepuscular 360° con titanes y anillos orbitales caídos cubiertos de musgo, domos botánicos marfil, proyección holográfica astronómica sobre la laguna, `DeltaGlider`, Dial Bio-Cuántico de 7 ecos y **Pequeña lámpara cálida de mesa**.

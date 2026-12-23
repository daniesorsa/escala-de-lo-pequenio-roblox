# Avances y Cambios — ESCALA DE LO PEQUEÑO (*Lo que trajimos a la mesa*)

> **Bitácora técnica maestra y explícita** de todo el trabajo realizado en el repositorio local para **Rojo** (`c:\Users\Daniel\RobloxGames\EscalaDeLoPequenio`), sincronizado en vivo con **Roblox Studio** y versionado en GitHub (`https://github.com/daniesorsa/escala-de-lo-pequenio-roblox`).
> Todos los módulos `.luau` llevan `--!strict` en la primera línea y fueron validados en ejecución real (Servidor + Cliente) con **cero errores de tipos o de runtime**.

---

## 1. Estado Global de la Hoja de Ruta

| Fase | Estado | Playtest en Roblox Studio | Control de Versiones (GitHub `main`) |
|---|---|---|---|
| **FASE 1** — Vertical Slice Completo (Base Rojo + Personaje + Cámara + Mundo 1 Piloto) | ✅ **COMPLETADA** | ✅ Verificada (0 errores) | ✅ Subida (`767cbe0`) |
| **FASE 2** — Sistema de Vehículos con Físicas Reales (`Constraints`) + Mundos 2, 3 y 4 | ✅ **COMPLETADA** | ✅ Verificada W1→W4 (0 errores) | ✅ Subida en este commit |
| **FASE 3** — Mundos Estilizados y Monumentales (Mundos 5, 6, 7 y 8) | ⏳ *Pendiente de confirmación* | — | — |
| **FASE 4** — Epílogo ("La Mesa y el Horizonte"), Audio Acumulativo, Multijugador Sutil y Pulido Final | ⏳ *Pendiente* | — | — |

---

## 2. Resumen de FASE 1 (Base Arquitectónica + Mundo 1)

- **Arquitectura Single-Place con Sectores Espaciales 3×3 (`12,000 studs`) + `Workspace.StreamingEnabled = true` (`256 / 1024`) + `ClientHorizon` Parallax Rig (`0.94`):** Transiciones atmosféricas en `< 1.2 s` sin pantallas de carga de `TeleportService`, con `Lighting` (`Future`), `Atmosphere`, `Clouds` y gravedad por `VectorForce` 100% independientes por jugador.
- **Sistemas Base:** `Types.luau`, `WorldRegistry.luau` (datos y citas poéticas exactas de los 8 mundos + Epílogo), `AssetConfig.luau`, `CompassMath.luau`, `CleanupStack.luau`, `Remotes.luau`, `ProgressService.luau` (claves RTBF `User_{UserId}`), `TravelService.luau` (`RequestStreamAroundAsync` + rescate suave de caídas), `TravelerPresenceService.luau`, `CharacterController.luau` (Viajero Silencioso + bufanda física de 6 nodos + `Trail`), `CameraController.luau` (amplificación de megalofobia + Modo Fotografía `[P]`), `AudioController.luau` y UI contemplativa (`TitleScreen`, `HudController`, `DiscoveryModal`, `WorldAtlasModal`).
- **Mundo 1 ("Puerto de las Nubes"):** Pasarelas metálicas elevadas sobre océano de nubes volumétricas, caseta humana con ventanas ámbar, 4 torres ciclópeas (`1,450 studs`), 3 transatlánticos aéreos colosales (`1,150–1,850 studs`) en deriva sincronizada, Horizonte Artificial Analógico `[Q]` y el **Frasco de especias (Salero de mesa)**.

---

## 3. Detalle Completo de FASE 2 (Vehículos `Constraints` + Mundos 2, 3 y 4)

### A. Sistema de Vehículos con Físicas Reales (`Constraints` + `NetworkOwnership`)
1. **`src/shared/VehicleCatalogBuilder.luau` (`--!strict`):**
   - Ensambla los modelos 3D multi-pieza estilizados de cada arquetipo (con gancho directo a `AssetConfig.resolveCustomModel("Vehicles", spec.id)`) e instala `SuspensionVectorForce`, `DriveLinearVelocity` y `AttitudeAlignOrientation`:
     - **Aeromoto (`HoverBike`, Mundo 1):** Chasis retro-futurista acero/coral con aletas frontales, manillar de latón y doble turbina trasera con doble estela luminosa (`Trail`).
     - **Planeador Orbital (`OrbitalGlider`, Mundo 2):** Alas delta barridas en marfil y oro (`#ebe6dc` / `#d9a745`), quilla dorsal, barra de control y estelas doradas en las puntas.
     - **Moto Todoterreno Ártica (`ArcticMoto`, Mundo 3):** Chasis blanco/óxido (`#e8edf0` / `#d15524`), neumáticos gruesos, faro cálido `SpotLight` y emisor trasero `WheelSprayEmitter` de sal/nieve.
     - **Batiscafo Ágil (`Bathyscaphe`, Mundo 4):** Casco esférico presurizado amarillo-crema con cúpula de cristal panorámica, hélice trasera giratoria (`PropellerRotor`), burbujas de propulsión y foco volumétrico frontal (`SpotLight` + cono `Beam`).
2. **`src/server/VehicleService.luau` (`--!strict`):**
   - Invocado vía `Remotes.RequestToggleVehicle`; verifica proximidad al suelo cuando `canDeployInAir == false` (permitiendo despliegue en pleno aire para planeadores y submarino), sienta y suelda limpiamente al viajero (`PilotChassisWeld`) y asigna **`chassis:SetNetworkOwner(player)`** para lograr **cero latencia** en el cliente mientras otros viajeros ven el vehículo en tiempo real. Desmonta automáticamente al viajar de mundo o desconectarse.
3. **`src/client/VehicleController.luau` (`--!strict`):**
   - **Materialización diegética en `0.35 s`** al pulsar `[E]` (pulso esférico luminoso + transición suave de transparencia).
   - **4 Motores Físicos Reales:**
     - *Hover (`HoverBike`):* **4 raycasts** en las esquinas calculan fuerza de resorte-amortiguador (`VectorForce`), propulsión `LinearVelocity` en modo `Plane` (dejando el eje Y libre para suspensión real), inclinación en curvas y cabeceo según pendiente (`AlignOrientation`).
     - *Glider (`OrbitalGlider`):* Sustentación aerodinámica proporcional a la velocidad horizontal sobre gravedad `0.35x`, ascenso/picado suave (`Space` / `Ctrl` o `C`), colchón de efecto suelo sobre dunas y soporte preparado para columnas térmicas (`EscalaThermalColumn`).
     - *Moto (`ArcticMoto`):* Suspensión raycast de 2 ejes, **derrape lateral controlado de baja fricción** sobre el salar, inclinación pronunciada de hasta `33°` en giros y estela dinámica de sal.
     - *Submarine (`Bathyscaphe`):* Vuelo hidrodinámico 3D de 6 grados de libertad con flotabilidad neutra, ascenso/descenso (`Space` / `Ctrl` o `C`), cabeceo suave y rotación continua de la hélice trasera.
   - **Integración con Cámara y Personaje:** `CameraController.luau` amplía suavemente la distancia de seguimiento y abre el `FieldOfView` de `70°` hasta **`84°`** con turbo `[LeftShift]`. `CharacterController.luau` añade inercia suave a pie sobre el hielo/sal del Mundo 3 y **flotabilidad subacuática libre 3D sin ahogamiento** en el Mundo 4.

### B. Constructores Monumentales de los Mundos 2, 3 y 4 (`src/worlds/`)
1. **`src/worlds/World02_CosmicYard.luau` — Mundo 2: "El Varadero Cósmico"** `(12000, 0, 0)` | Gravedad `0.35x`
   - Llanura árida ocre con dunas suaves esculpidas, polvo mineral arrastrado por el viento y balizas doradas de ruta.
   - **Megaestructuras:** **Planeta anillado colosal** en `ClientHorizon` bajo cielo estrellado (`StarCount = 4000`) y una **nave interestelar blanca y dorada de `3,650 studs`** encallada en diagonal (ensamblada en 3 secciones gigantes + 14 costillas estructurales + 3 toberas doradas de `195 studs` + balizas lentas `EscalaSlowBeacon`).
   - **Escala humana y Objeto Pequeño:** Campamento de reconocimiento con antena, cajas metálicas y foco de trabajo al inicio; en la cresta norte reposa la **Cuchara de metal desgastada** sobre una servilleta doblada de lino (`WorldBuilderUtils.buildWornSpoonObject`).
2. **`src/worlds/World03_WhiteArray.luau` — Mundo 3: "La Matriz Blanca"** `(-12000, 0, 0)` | Gravedad `1.0x` + baja fricción
   - Salar cristalino blanco infinito con vetas geométricas y ventisca horizontal fina.
   - **Contraste Simon Stålenhag inmediato al nacer:** Caseta diminuta con ventana ámbar encendida, hilera de 9 postes con cables tensados en catenaria (`Beam`) y un **camión utilitario naranja/blanco** estacionado con faros volumétricos encendidos (`WorldBuilderUtils.buildUtilityTruck`).
   - **Megaestructuras y Objeto Pequeño:** Hilera interminable de **18 antenas parabólicas gigantes naranja óxido (`#d15524`, `680–820 studs`)** sobre pedestales brutalistas de hormigón girando casi imperceptiblemente (`EscalaRotatingDish`), y la **Pequeña radio de sobremesa** con dial ámbar retroiluminado y antena telescópica sobre una bobina de madera (`WorldBuilderUtils.buildTabletopRadioObject`).
3. **`src/worlds/World04_GiantsAbyss.luau` — Mundo 4: "Abismo de los Gigantes"** `(0, -600, 12000)` | Flotabilidad `0.25x` 3D
   - Lecho marino en bruma abisal turquesa (`Atmosphere.Density = 0.62`), rayos solares volumétricos descendiendo `560 studs` desde la superficie y nieve marina en suspensión.
   - **Megaestructuras (`EscalaSonarSilhouette`):** **2 cabezas mecánico-pétreas colosales (`790` y `980 studs`)** con ojos cian tenues (`#72f5eb`) y una **mano abierta articulada gigante (`~860 studs`)** emergiendo del sedimento abisal.
   - **Escala humana y Objeto Pequeño:** **3 hábitats científicos blancos** sobre patas metálicas con ojos de buey ámbar intenso (`#ff9d2e`) y haces volumétricos; sobre el pedestal frente al tercer hábitat descansa el **Vaso de agua clara** sobre posavasos de madera (`WorldBuilderUtils.buildClearWaterGlassObject`).

### C. Brújulas Contextuales de los Mundos 2, 3 y 4 (`CompassWidgets.luau` + `CompassController.luau`)
- **Mundo 2 (`StellarOscilloscope`):** Visor horizontal minimalista de 32 muestras cuya onda dorada ruidosa se estabiliza en una **sinusoide pura y luminosa** cuando la mirada se alinea con la cuchara (`CompassMath.computeSignalStability`).
- **Mundo 3 (`RustRadar`):** Arco brutalista naranja óxido con barrido azimutal acompañado de un pulso direccional 3D cuya cadencia acelera progresivamente de **`1.50 s` (lejos) a `0.24 s` (cerca)** (`CompassMath.computeRadarCadence`).
- **Mundo 4 (`BathymetricSonar`):** Emite un **domo físico expansivo cian 3D (`#4ef7f0`, hasta `1,150 studs`)** que delinea temporalmente con un `Highlight` cian las siluetas de los gigantes dormidos al alcanzarlos y despierta un **ping luminoso cálido (`#ffd070`)** desde el vaso de agua clara.

---

## 4. Punto Exacto Actual de la Edición

- **Dónde estamos ahora mismo:** **FASE 2 100% terminada, sincronizada en Roblox Studio, probada en Playtest real de principio a fin (`Mundo 1 → Mundo 2 → Mundo 3 → Mundo 4`) con 0 errores `--!strict` y subida a GitHub (`main`).**
- **Qué sigue a continuación (tras confirmación del usuario):** **FASE 3 — Mundos Estilizados y Monumentales (Mundos 5, 6, 7 y 8)**:
  1. `World05_BrassVaults.luau` ("Bóvedas de Latón y Sol"): Invernaderos ciclópeos, 4 turbinas eólicas gigantes, **columnas térmicas ascendentes reales**, Ala Delta Mecánica desplegable en el aire, Veleta de Latón + corrientes 3D de polen dorado, y **Hogaza de pan tibio y taza humeante**.
  2. `World06_AeroAtrium.luau` ("El Atrio Aero"): Pisos ultrarreflectantes Frutiger Aero, **pantallas/widgets Y2K flotantes con `SurfaceGui` animadas en tiempo real** (relojes funcionales y ecualizadores), aros de agua y burbujas gigantes, Aero-Deslizador de Cristal, widget Aero Glass y **Portarretrato familiar**.
  3. `World07_InkMargin.luau` ("Margen de Tinta"): Estética pura sketch B&N sobre papel crema (`GlobalShadows = false`, `Saturation = -0.82`), contornos negros con `Highlight` agrupados respetando el límite de 31 instancias, achurado, monolitos Escher, Deslizador de Tinta, **cero HUD tecnológico** (5 trazos curvos 3D con `Beam` al pulsar `[Q]`) y **Receta escrita a mano**.
  4. `World08_LegacySanctuary.luau` ("Santuario del Legado"): Titanes y anillos orbitales caídos cubiertos de musgo integrados con domos botánicos marfil, proyección holográfica astronómica sobre la laguna, Planeador Científico Delta, Dial Bio-Cuántico de 7 ecos y **Pequeña lámpara cálida de mesa**.

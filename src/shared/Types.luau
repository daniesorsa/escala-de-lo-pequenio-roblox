--!strict
-- Types.luau
-- Contratos de tipos estrictos para ESCALA DE LO PEQUEÑO (Lo que trajimos a la mesa)

export type CompassKind =
	"ArtificialHorizon"
	| "StellarOscilloscope"
	| "RustRadar"
	| "BathymetricSonar"
	| "BrassWeathervane"
	| "AeroGlassWidget"
	| "InkPerspective"
	| "BioQuantumDial"
	| "None"

export type VehicleArchetype = "Hover" | "Glider" | "Moto" | "Submarine" | "None"

export type FootstepStyle =
	"Metal"
	| "Sand"
	| "Salt"
	| "Bubbles"
	| "Pollen"
	| "Glass"
	| "Ink"
	| "Moss"
	| "GoldDust"

export type UiThemeMode = "Dark" | "Aero" | "Ink" | "Golden"

export type VehicleSpec = {
	id: string,
	displayName: string,
	archetype: VehicleArchetype,
	maxSpeed: number,
	boostSpeed: number,
	hoverHeight: number,
	turnSpeed: number,
	canDeployInAir: boolean,
	primaryColor: Color3,
	accentColor: Color3,
}

export type AtmosphereProfile = {
	clockTime: number,
	brightness: number,
	globalShadows: boolean,
	ambient: Color3,
	outdoorAmbient: Color3,
	colorShiftTop: Color3,
	skyZenith: Color3,
	skyHorizon: Color3,
	skyHazeColor: Color3,
	starCount: number,
	atmosphereDensity: number,
	atmosphereOffset: number,
	atmosphereColor: Color3,
	atmosphereDecay: Color3,
	atmosphereGlare: number,
	atmosphereHaze: number,
	cloudsEnabled: boolean,
	cloudsCover: number,
	cloudsDensity: number,
	cloudsColor: Color3,
	bloomIntensity: number,
	bloomSize: number,
	bloomThreshold: number,
	saturation: number,
	contrast: number,
	tintColor: Color3,
	sunRaysIntensity: number,
}

export type WorldConfig = {
	id: string,
	order: number,
	romanNumeral: string,
	title: string,
	subtitle: string,
	epigraph: string,
	objectName: string,
	poeticReflection: string,
	sectorOrigin: Vector3,
	spawnOffset: Vector3,
	spawnLookOffset: Vector3,
	objectOffset: Vector3,
	tourCameraStartOffset: Vector3,
	tourCameraLookOffset: Vector3,
	gravityScale: number,
	isUnderwater: boolean,
	lowFrictionSurface: boolean,
	hasThermals: boolean,
	compassKind: CompassKind,
	footstepStyle: FootstepStyle,
	accentColor: Color3,
	uiThemeMode: UiThemeMode,
	musicStemIndex: number,
	atmosphere: AtmosphereProfile,
	vehicle: VehicleSpec,
	nextWorldId: string?,
}

export type ProgressData = {
	currentWorldId: string,
	discoveredWorlds: { [string]: boolean },
	epilogueUnlocked: boolean,
	soloMode: boolean,
}

export type CompassState = {
	active: boolean,
	pulseAlpha: number,
	relativeBearingRad: number,
	alignment: number,
	signalStability: number,
	distanceStuds: number,
	radarCadenceSec: number,
	pitchRad: number,
	rollRad: number,
}

export type WorldRuntimeAnchors = {
	worldId: string,
	rootFolder: Folder,
	spawnCFrame: CFrame,
	smallObjectModel: Model,
	smallObjectFocusPart: BasePart,
}

return {}

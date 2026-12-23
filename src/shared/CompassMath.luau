--!strict
-- CompassMath.luau
-- Lógica matemática pura para todas las brújulas diegéticas y efectos de orientación 3D.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))

local CompassMath = {}

-- Calcula el rumbo horizontal relativo en radianes (-pi a +pi).
-- 0 = mirando directo al objetivo; positivo = el objetivo está a la derecha; negativo = a la izquierda.
function CompassMath.computeRelativeBearing(observerCFrame: CFrame, targetPos: Vector3): number
	local delta = targetPos - observerCFrame.Position
	local flatDelta = Vector3.new(delta.X, 0, delta.Z)
	if flatDelta.Magnitude < 0.001 then
		return 0
	end
	local dir = flatDelta.Unit

	local look = observerCFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.001 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end

	local right = Vector3.new(-flatLook.Z, 0, flatLook.X)
	local forwardDot = math.clamp(flatLook:Dot(dir), -1, 1)
	local rightDot = math.clamp(right:Dot(dir), -1, 1)

	return math.atan2(rightDot, forwardDot)
end

-- Alineación normalizada 0..1 con curva suave concentrada en el cono frontal.
function CompassMath.computeAlignment(observerCFrame: CFrame, targetPos: Vector3): number
	local bearing = math.abs(CompassMath.computeRelativeBearing(observerCFrame, targetPos))
	local raw = 1 - (bearing / math.pi)
	return math.clamp(raw ^ 2.4, 0, 1)
end

-- Estabilidad de señal 0..1 (usada por el Osciloscopio del Mundo 2 y Chimes del Mundo 6).
function CompassMath.computeSignalStability(alignment: number, distanceStuds: number): number
	local proximityBonus = 1 - math.clamp(distanceStuds / 1800, 0, 1)
	local combined = (alignment * 0.82) + (proximityBonus * 0.18)
	return math.clamp(combined, 0, 1)
end

-- Cadencia del pulso acústico de radar (Mundo 3): de 1.50 s (lejos) hasta 0.24 s (muy cerca).
function CompassMath.computeRadarCadence(distanceStuds: number): number
	local minCadence = 0.24
	local maxCadence = 1.50
	local alpha = math.clamp((distanceStuds - 18) / 1100, 0, 1)
	return minCadence + (maxCadence - minCadence) * (alpha ^ 0.85)
end

-- Radio actual de onda expansiva del Sonar Batimétrico 3D (Mundo 4).
function CompassMath.computeSonarRadius(elapsedSec: number, maxRadius: number, durationSec: number): number
	if durationSec <= 0 then
		return 0
	end
	local t = math.clamp(elapsedSec / durationSec, 0, 1)
	local eased = 1 - ((1 - t) ^ 2.2)
	return maxRadius * eased
end

-- Ángulos de cabeceo (pitch) y alabeo (roll) de cámara para el Horizonte Artificial (Mundo 1).
function CompassMath.computeHorizonAngles(cameraCFrame: CFrame): (number, number)
	local look = cameraCFrame.LookVector
	local right = cameraCFrame.RightVector
	local pitchRad = math.asin(math.clamp(look.Y, -1, 1))
	local rollRad = math.asin(math.clamp(right.Y, -1, 1))
	return pitchRad, rollRad
end

function CompassMath.computeState(
	observerPos: Vector3,
	cameraCFrame: CFrame,
	targetPos: Vector3,
	active: boolean,
	pulseAlpha: number
): Types.CompassState
	local distanceStuds = (targetPos - observerPos).Magnitude
	local relativeBearingRad = CompassMath.computeRelativeBearing(cameraCFrame, targetPos)
	local alignment = CompassMath.computeAlignment(cameraCFrame, targetPos)
	local signalStability = CompassMath.computeSignalStability(alignment, distanceStuds)
	local radarCadenceSec = CompassMath.computeRadarCadence(distanceStuds)
	local pitchRad, rollRad = CompassMath.computeHorizonAngles(cameraCFrame)

	return {
		active = active,
		pulseAlpha = math.clamp(pulseAlpha, 0, 1),
		relativeBearingRad = relativeBearingRad,
		alignment = alignment,
		signalStability = signalStability,
		distanceStuds = distanceStuds,
		radarCadenceSec = radarCadenceSec,
		pitchRad = pitchRad,
		rollRad = rollRad,
	}
end

return CompassMath

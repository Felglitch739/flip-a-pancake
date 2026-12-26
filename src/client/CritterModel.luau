--!strict
-- Provisional critters for the pen, drawn with parts. M09 swaps in the Blender models here.
-- The front faces -Z and the origin sits at the feet.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles

local BODY: { [string]: string } = {
	ButterBlob = "ffcc58", BerryBear = "be7adf", BaconDragon = "ff765a", GoldenSyrupTitan = "ffad24",
}
local BELLY: { [string]: string } = {
	ButterBlob = "fff3ba", BerryBear = "ffe2df", BaconDragon = "ffce83", GoldenSyrupTitan = "ffdf83",
}
local SKINS: { [string]: string } = {
	Gold = "ffce36", Emerald = "3ec96e", Ruby = "e03a4c", Diamond = "62dcff",
	Toxic = "8ef530", Rainbow = "ff6ed6", Secret = "824ae8",
}
-- Same scales the tower used.
local SIZES: { [string]: number } = { Normal = 1, Big = 1.15, Large = 1.3, Huge = 1.45, Immense = 1.6, Abyssal = 1.8 }
local FEET = 0.915
local HALF_WIDTH = 1.4 -- Widest species (folded dragon wings) at scale 1.

export type Critter = { Model: Model, Parts: { BasePart }, Offsets: { CFrame }, Scale: number, HalfWidth: number }

local CritterModel = {}

function CritterModel.Build(id: string, size: string, skin: string): Critter
	local scale = SIZES[size] or 1
	local tint = SKINS[skin] or BODY[id] or "ffbe51"
	local model = Instance.new("Model")
	model.Name = id
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local function add(name: string, frame: CFrame, dims: Vector3, color: string, box: boolean?): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = dims * scale
		part.Color = Color3.fromHex(color)
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.CastShadow = name == "Body"
		if color == tint and SKINS[skin] then part.Reflectance = 0.14 end
		if not box then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		table.insert(parts, part)
		table.insert(offsets, C((frame.Position + V(0, FEET, 0)) * scale) * frame.Rotation)
		part.Parent = model
		return part
	end
	local function orb(name: string, x: number, y: number, z: number, d: number, color: string): Part
		return add(name, C(x, y, z), V(d, d, d), color)
	end

	model.PrimaryPart = add("Body", C(), V(1.86, 1.83, 1.86), tint)
	add("Belly", C(0, -0.54, -0.645) * A(-0.51, 0, 0), V(0.94, 0.66, 0.32), BELLY[id] or "fff3ba")
	local mouthY = if id == "BerryBear" or id == "BaconDragon" then -0.399 else -0.178
	add("Smile", C(0, mouthY, -0.932), V(0.37, 0.236, 0.102), "4b1830")
	for _, s in { -1, 1 } do
		add("Eye", C(s * 0.36, 0.115, -0.834), V(0.34, 0.414, 0.22), "28182e")
		orb("Shine", s * 0.36 - 0.05, 0.203, -0.945, 0.12, "fffdf8")
		add("Blush", C(s * 0.564, -0.127, -0.741) * A(0, -s * 0.45, 0), V(0.29, 0.142, 0.083), "ff7182")
		orb("Foot", s * 0.42, -0.69, -0.4, 0.45, tint)
		if id == "BerryBear" then
			orb("Ear", s * 0.64, 0.74, 0, 0.78, "702b82")
			for j = 0, 2 do
				local a = j * math.pi * 2 / 3 + math.pi / 2
				orb("Berry", s * 0.64 + 0.24 * math.cos(a), 0.74 + 0.24 * math.sin(a), -0.18, 0.4, tint)
			end
			orb("Muzzle", s * 0.117, -0.19, -0.88, 0.41, "ffe7bc")
			orb("Paw", s * 0.8, -0.29, -0.42, 0.39, tint)
		elseif id == "BaconDragon" then
			add("Horn", C(0.54 * s, 0.83, 0) * A(0, 0, -0.53 * s), V(0.23, 0.62, 0.25), "ffe39c", true)
			-- Wings stay folded so the largest dragon fits its bed.
			for j = 0, 2 do
				local wing = C(s * (0.86 + j * 0.14), 0.12 + j * 0.42, 0.32) * A(0, 0, s * ({ -0.3, 0.3, -0.3 })[j + 1])
				add("Wing", wing, V(0.42, 0.56, 0.24), "f65b42", true)
				add("Stripe", wing, V(0.44, 0.16, 0.27), "ffcf96", true)
			end
			orb("Muzzle", s * 0.14, -0.24, -0.87, 0.44, "ffba78")
			orb("Nostril", s * 0.15, -0.2, -1.08, 0.09, "612b2a")
		elseif id == "GoldenSyrupTitan" then
			add("Sugar", C(s * 0.46, 1.04, 0) * A(0, 0, -s * 0.49), V(0.4, 0.71, 0.45), "ffe471", true)
			add("Drip", C(s * 0.9, -0.22, 0), V(0.32, 1, 0.34), tint)
		else
			add("Melt", C(s * 0.68, -0.59, 0), V(1.12, 0.42, 1.18), tint)
		end
	end
	if id == "BerryBear" then
		orb("Nose", 0, -0.13, -1.07, 0.19, "482539")
	elseif id == "GoldenSyrupTitan" then
		add("CrownBand", C(0, 0.91, 0), V(1.4, 0.26, 0.92), "ffb725")
		add("Ruby", C(0, 0.961, -0.485) * A(0, 0, 0.785), V(0.234, 0.234, 0.088), "c92943", true)
	elseif id ~= "BaconDragon" then
		add("Hat", C(-0.16, 0.92, 0) * A(0, 0, 0.16), V(0.7, 0.33, 0.6), "fff2cd", true)
		orb("Toque", -0.2, 1.18, 0, 0.72, "fffdf0")
	end
	return { Model = model, Parts = parts, Offsets = offsets, Scale = scale, HalfWidth = HALF_WIDTH * scale }
end

return CritterModel

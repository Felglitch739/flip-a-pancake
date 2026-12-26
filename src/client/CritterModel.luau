--!strict
-- Critters for the pen, drawn from their Blender meshes. The old parts stay as a fallback if mesh APIs are off.
-- The front faces -Z and the origin sits at the feet.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local CritterSkins = require(script.Parent:WaitForChild("CritterSkins"))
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

-- Fit keeps an Abyssal inside its bed. Bands is the direction the rainbow runs, from first to last band.
local SPECIES: { [string]: { Data: { Body: string, Eyes: string }, Fit: number, Bands: Vector3 } } = {
	ButterBlob = { Data = require(script.Parent:WaitForChild("ButterBlobMesh")), Fit = 0.68, Bands = -Vector3.yAxis },
	BerryBear = { Data = require(script.Parent:WaitForChild("BerryBearMesh")), Fit = 0.62, Bands = V(0, -0.5, 1).Unit },
	BaconDragon = { Data = require(script.Parent:WaitForChild("BaconDragonMesh")), Fit = 0.55, Bands = V(0, -0.5, 1).Unit },
	GoldenSyrupTitan = { Data = require(script.Parent:WaitForChild("GoldenSyrupTitanMesh")), Fit = 0.5, Bands = -Vector3.yAxis },
}

type Soup = { Points: { Vector3 }, Colors: { Color3 }, Lights: { number }, Triangles: { { number } } }
type Piece = { Part: MeshPart, Center: Vector3, Size: Vector3 }
-- Built once and cloned per critter. "Tint" is gray so a skin can color it.
type Baked = { Color: Piece, Tint: Piece, Gold: Piece, Rainbow: { Piece }, Eyes: Piece, Half: number }

local function decode(data: string): Soup
	local raw = EncodingService:Base64Decode(buffer.fromstring(data))
	local soup: Soup = { Points = {}, Colors = {}, Lights = {}, Triangles = {} }
	local vertices, triangles = buffer.readu16(raw, 0), buffer.readu16(raw, 2)
	for index = 0, vertices - 1 do
		local at = 4 + index * 10
		soup.Points[index + 1] = V(buffer.readi16(raw, at), buffer.readi16(raw, at + 2), buffer.readi16(raw, at + 4)) / 8000
		soup.Colors[index + 1] = Color3.fromRGB(buffer.readu8(raw, at + 6), buffer.readu8(raw, at + 7), buffer.readu8(raw, at + 8))
		soup.Lights[index + 1] = buffer.readu8(raw, at + 9) / 255
	end
	for index = 0, triangles - 1 do
		local at = 4 + vertices * 10 + index * 6
		soup.Triangles[index + 1] = { buffer.readu16(raw, at) + 1, buffer.readu16(raw, at + 2) + 1, buffer.readu16(raw, at + 4) + 1 }
	end
	return soup
end

-- Keeps the side of the mesh where point . normal <= limit, with a clean edge.
local function clip(soup: Soup, normal: Vector3, limit: number): Soup
	local result: Soup = { Points = {}, Colors = {}, Lights = {}, Triangles = {} }
	local known: { [number]: number } = {}
	local function point(a: number, b: number, alpha: number): number
		local key = if alpha == 0 then a else math.min(a, b) * 65536 + math.max(a, b)
		if not known[key] then
			table.insert(result.Points, soup.Points[a]:Lerp(soup.Points[b], alpha))
			table.insert(result.Colors, soup.Colors[a]:Lerp(soup.Colors[b], alpha))
			table.insert(result.Lights, soup.Lights[a] + (soup.Lights[b] - soup.Lights[a]) * alpha)
			known[key] = #result.Points
		end
		return known[key]
	end
	for _, triangle in soup.Triangles do
		local kept: { number } = {}
		for corner = 1, 3 do
			local a, b = triangle[corner], triangle[corner % 3 + 1]
			local da, db = soup.Points[a]:Dot(normal) - limit, soup.Points[b]:Dot(normal) - limit
			if da <= 0 then table.insert(kept, point(a, a, 0)) end
			if (da <= 0) ~= (db <= 0) then table.insert(kept, point(a, b, da / (da - db))) end
		end
		for corner = 3, #kept do table.insert(result.Triangles, { kept[1], kept[corner - 1], kept[corner] }) end
	end
	return result
end

local function bake(name: string, soup: Soup, colorOf: (index: number) -> Color3): Piece
	local mesh = assert(AssetService:CreateEditableMesh(), "No mesh memory")
	local ids: { number }, colors: { number } = {}, {}
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, position in soup.Points do low, high = low:Min(position), high:Max(position) end
	local center = (low + high) / 2
	for index, position in soup.Points do
		ids[index], colors[index] = mesh:AddVertex(position - center), mesh:AddColor(colorOf(index), 1)
	end
	for _, t in soup.Triangles do
		mesh:SetFaceColors(mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]]), { colors[t[1]], colors[t[2]], colors[t[3]] })
	end
	-- Players get a small budget for editable meshes and the reveal needs it too, so keep a frozen copy only.
	local result, frozen = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	assert(result == Enum.CreateContentResult.Success, "Could not freeze the mesh: " .. tostring(result))
	local part = AssetService:CreateMeshPartAsync(frozen, { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = name
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = name ~= "Eyes"
	return { Part = part, Center = center, Size = part.Size }
end

local baked: { [string]: Baked } = {}
for id, species in SPECIES do
	local ok, problem = pcall(function()
		local body, eyes = decode(species.Data.Body), decode(species.Data.Eyes)
		local function gray(from: Soup): (number) -> Color3
			return function(index)
				local light = 0.5 + 0.5 * from.Lights[index] ^ 0.6
				return Color3.new(light, light, light)
			end
		end
		local first, last, half = math.huge, -math.huge, 0
		for _, position in body.Points do
			local along = position:Dot(species.Bands)
			first, last = math.min(first, along), math.max(last, along)
			half = math.max(half, math.abs(position.X), math.abs(position.Z))
		end
		local bands: { Piece } = {}
		local rest = body
		for band = 1, CritterSkins.BANDS do
			local slice = rest
			if band < CritterSkins.BANDS then
				local limit = first + (last - first) * band / CritterSkins.BANDS
				slice, rest = clip(rest, species.Bands, limit), clip(rest, -species.Bands, -limit)
			end
			table.insert(bands, bake("Band", slice, gray(slice)))
		end
		baked[id] = {
			Color = bake("Body", body, function(index) return body.Colors[index] end),
			Tint = bake("Body", body, gray(body)),
			Gold = bake("Body", body, function(index) return CritterSkins.Gold(body.Lights[index]) end),
			Eyes = bake("Eyes", eyes, function(index) return eyes.Colors[index] end),
			Rainbow = bands, Half = half * species.Fit,
		}
	end)
	if not ok then warn(id .. " mesh unavailable: ", problem) end
end

local function buildMesh(id: string, meshes: Baked, skin: string, scale: number): Critter
	local model = Instance.new("Model")
	model.Name = id
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local fit = SPECIES[id].Fit * scale
	local function add(piece: Piece)
		local part = piece.Part:Clone()
		part.Size = piece.Size * fit
		table.insert(parts, part)
		table.insert(offsets, C(piece.Center * fit))
		part.Parent = model
	end
	if skin == "Rainbow" then
		for _, piece in meshes.Rainbow do add(piece) end
	else
		add(if skin == "Normal" then meshes.Color elseif skin == "Gold" then meshes.Gold else meshes.Tint)
	end
	model.PrimaryPart = parts[1]
	CritterSkins.Apply(model, table.clone(parts), skin, scale)
	add(meshes.Eyes) -- Eyes keep their own colors in every skin.
	return { Model = model, Parts = parts, Offsets = offsets, Scale = scale, HalfWidth = meshes.Half * scale }
end

local CritterModel = {}

function CritterModel.Build(id: string, size: string, skin: string): Critter
	local scale = SIZES[size] or 1
	if baked[id] and (skin == "Normal" or CritterSkins.Has(skin)) then
		return buildMesh(id, baked[id], skin, scale)
	end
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

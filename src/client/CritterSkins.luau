--!strict
-- One model, many skins: a color filter plus particles on top. Client-side looks only.
-- Expects meshes with grayscale vertex colors, so Part.Color tints them and the shading stays.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

type Look = {
	Color: Color3, Reflectance: number, Glints: { Color3 }, Rate: number,
	Texture: string?, Size: number?, Rise: number?, Outline: Color3?,
}
local hex = Color3.fromHex
local LOOKS: { [string]: Look } = {
	-- Gold paints its own tones into the mesh, so the part stays white.
	Gold = { Color = hex("ffffff"), Reflectance = 0.05, Glints = { hex("fff2a0"), hex("ffd54a") }, Rate = 5 },
	Emerald = { Color = hex("2bd977"), Reflectance = 0.1, Glints = { hex("d9ffe6"), hex("5dffa0") }, Rate = 4 },
	Ruby = { Color = hex("ff3350"), Reflectance = 0.1, Glints = { hex("ffd0d6"), hex("ff5c74") }, Rate = 4 },
	Diamond = { Color = hex("9beaff"), Reflectance = 0.12, Glints = { hex("ffffff"), hex("d8f8ff") }, Rate = 6 },
	Toxic = {
		Color = hex("9dff2b"), Reflectance = 0.02, Glints = { hex("c8ff5a"), hex("4fae12") }, Rate = 5,
		Texture = "rbxasset://textures/particles/smoke_main.dds", Size = 0.9, Rise = 1.6,
	},
	Rainbow = {
		Color = hex("ffffff"), Reflectance = 0.05, Rate = 6,
		Glints = { hex("ff5a5a"), hex("ffe14a"), hex("4dff8a"), hex("4ab8ff"), hex("c96bff") },
	},
	Secret = {
		Color = hex("5b35b8"), Reflectance = 0.08, Glints = { hex("ffffff"), hex("b98cff") }, Rate = 8,
		Rise = 1.2, Outline = hex("d9b8ff"),
	},
}
-- A plain tint looks flat on dark critters, so gold maps light to these tones instead.
local GOLD = { hex("5a3000"), hex("b06d00"), hex("f5b51e"), hex("ffd95a"), hex("fff6c8") }
local BANDS = 6 -- Rainbow stripes along the body.
local NEAR = 45 -- Same range the pen animates. TODO: tune on a real phone.
local CYCLE = 8 -- Seconds for a color to travel the whole body.
local STEP = 1 / 20

type Entry = { Parts: { BasePart }, Emitters: { ParticleEmitter }, Rainbow: boolean }
local active: { [Model]: Entry } = {}
local heartbeat: RBXScriptConnection? = nil

local function paint(parts: { BasePart }, hue: number)
	for index, part in parts do
		part.Color = Color3.fromHSV((hue + (index - 1) / BANDS) % 1, 0.72, 1)
	end
end

local elapsed = 0
local function update(dt: number)
	elapsed += dt
	if elapsed < STEP then return end
	elapsed = 0
	local camera = workspace.CurrentCamera
	if not camera then return end
	local eye, still = camera.CFrame.Position, GuiService.ReducedMotionEnabled
	for _, entry in active do
		local near = not still and (entry.Parts[1].Position - eye).Magnitude < NEAR
		if entry.Emitters[1].Enabled ~= near then
			for _, emitter in entry.Emitters do emitter.Enabled = near end
		end
		if near and entry.Rainbow then paint(entry.Parts, os.clock() / CYCLE) end
	end
end

local function remove(model: Model)
	active[model] = nil
	if next(active) == nil and heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
end

local CritterSkins = { BANDS = BANDS }

-- Light goes from 0 (shadows) to 1.
function CritterSkins.Gold(light: number): Color3
	local at = (0.15 + 0.72 * math.clamp(light, 0, 1) ^ 0.65) * (#GOLD - 1) -- Mostly mid tones, or it turns brown.
	local index = math.min(math.floor(at), #GOLD - 2)
	return GOLD[index + 1]:Lerp(GOLD[index + 2], at - index)
end

function CritterSkins.Has(skin: string): boolean
	return LOOKS[skin] ~= nil
end

-- Rainbow expects one part per band, in order.
function CritterSkins.Apply(model: Model, parts: { BasePart }, skin: string, scale: number)
	local look = LOOKS[skin]
	if not look then return end
	local rainbow = skin == "Rainbow"
	local keys = {}
	for index, color in look.Glints do
		table.insert(keys, ColorSequenceKeypoint.new((index - 1) / (#look.Glints - 1), color))
	end
	local emitters: { ParticleEmitter } = {}
	for _, part in parts do
		part.Color, part.Reflectance = look.Color, look.Reflectance
		local glints = Instance.new("ParticleEmitter")
		glints.Name = "SkinGlints"
		glints.Texture = look.Texture or "rbxasset://textures/particles/sparkles_main.dds"
		glints.Color = ColorSequence.new(keys)
		glints.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, (look.Size or 0.42) * scale),
			NumberSequenceKeypoint.new(1, 0),
		})
		glints.Lifetime, glints.Rate, glints.Speed = NumberRange.new(0.6, 1.1), look.Rate / #parts, NumberRange.new(0.2, 0.6)
		glints.Acceleration = Vector3.yAxis * (look.Rise or 0)
		glints.SpreadAngle, glints.Rotation = Vector2.new(180, 180), NumberRange.new(0, 90)
		glints.LightEmission, glints.LightInfluence, glints.ZOffset = 0.7, 0, 0.6
		glints.Enabled = false
		glints.Parent = part
		table.insert(emitters, glints)
	end
	if rainbow then paint(parts, 0) end
	if look.Outline then
		local outline = Instance.new("Highlight")
		outline.FillTransparency, outline.OutlineColor = 1, look.Outline
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.Parent = model
	end

	active[model] = { Parts = parts, Emitters = emitters, Rainbow = rainbow }
	model.Destroying:Once(function() remove(model) end)
	if not heartbeat then heartbeat = RunService.Heartbeat:Connect(update) end
end

return CritterSkins

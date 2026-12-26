--!strict
-- Publishes who lives in each bed of the plot's critter pen. Clients draw and animate them (CritterPen).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TowerContract = require(ReplicatedStorage:WaitForChild("Shared").TowerContract)

local BED_HEIGHT, BED_DIAMETER = 0.45, 4.2
-- Studs from TowerAnchor, front row first. Bed 1 greets the player at the entrance.
local BEDS: { Vector3 } = {
	Vector3.new(2.6, 0, -3), Vector3.new(-2.6, 0, -3), Vector3.new(7.8, 0, -3), Vector3.new(-7.8, 0, -3),
	Vector3.new(2.6, 0, 1.8), Vector3.new(-2.6, 0, 1.8), Vector3.new(7.8, 0, 1.8), Vector3.new(-7.8, 0, 1.8),
}
local EDGE, TOP = Color3.fromRGB(184, 104, 45), Color3.fromRGB(244, 190, 104)
local SOIL_EDGE, SOIL = Color3.fromRGB(104, 146, 62), Color3.fromRGB(120, 164, 72)

type Bed = { Base: Part, Top: Part, Uid: string? }
type Pen = { Model: Model, Anchor: BasePart, Beds: { Bed } }
local pens: { [Player]: Pen } = {}
local TowerRenderer = {}

local function disc(name: string, frame: CFrame, height: number, diameter: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(height, diameter, diameter)
	part.CFrame = frame * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	return part
end

local function build(player: Player, plot: Model, anchor: BasePart): Pen
	local model = Instance.new("Model")
	model.Name = "CritterPen"
	model:SetAttribute("OwnerUserId", player.UserId)
	local beds: { Bed } = {}
	for index, offset in BEDS do
		local frame = anchor.CFrame * CFrame.new(offset)
		local base = disc("Bed" .. index, frame, BED_HEIGHT, BED_DIAMETER)
		local top = disc("Top", frame, BED_HEIGHT + 0.05, BED_DIAMETER - 0.5)
		base:SetAttribute("OwnerUserId", player.UserId)
		base:SetAttribute("Uid", "")
		top.Parent = base
		base.Parent = model
		CollectionService:AddTag(base, TowerContract.PEN_BED_TAG)
		beds[index] = { Base = base, Top = top, Uid = nil }
	end
	return { Model = model, Anchor = anchor, Beds = beds }
end

-- A critter keeps its bed while it stays equipped, even when another one leaves.
local function update(pen: Pen, layers: { TowerContract.EquippedLayer }, maxSlots: number)
	local pending: { [string]: TowerContract.EquippedLayer } = {}
	for _, layer in layers do pending[layer.Uid] = layer end
	for index, bed in pen.Beds do
		local open = index <= maxSlots
		if bed.Base:GetAttribute("Open") ~= open then
			bed.Base.Color = if open then EDGE else SOIL_EDGE
			bed.Top.Color = if open then TOP else SOIL
			bed.Base:SetAttribute("Open", open)
		end
		local layer = if bed.Uid then pending[bed.Uid] else nil
		if layer then
			bed.Base:SetAttribute("Rate", layer.SyrupPerSec)
			pending[layer.Uid] = nil
		elseif bed.Uid then
			bed.Uid = nil
			bed.Base:SetAttribute("Uid", "")
		end
	end
	for _, layer in layers do
		if not pending[layer.Uid] then continue end
		for _, bed in pen.Beds do
			if bed.Uid then continue end
			bed.Uid = layer.Uid
			bed.Base:SetAttribute("CritterId", layer.Id)
			bed.Base:SetAttribute("Size", layer.Size)
			bed.Base:SetAttribute("Skin", layer.Skin)
			bed.Base:SetAttribute("Rate", layer.SyrupPerSec)
			bed.Base:SetAttribute("Uid", layer.Uid) -- Last: clients redraw when it changes.
			break
		end
	end
end

function TowerRenderer.Remove(player: Player)
	local pen = pens[player]
	if not pen then return end
	pens[player] = nil
	pen.Model:Destroy()
end

function TowerRenderer.Sync(player: Player, plot: Model?, layers: { TowerContract.EquippedLayer }, maxSlots: number)
	local anchor = if plot then plot:FindFirstChild("TowerAnchor") else nil
	if not plot or not anchor or not anchor:IsA("BasePart") then
		TowerRenderer.Remove(player)
		return
	end
	local pen = pens[player]
	if pen and pen.Anchor == anchor and pen.Model.Parent == plot then
		update(pen, layers, maxSlots)
		return
	end
	TowerRenderer.Remove(player)
	local created = build(player, plot, anchor)
	pens[player] = created
	update(created, layers, maxSlots)
	created.Model.Parent = plot
end

function TowerRenderer.Clear()
	for player in pens do TowerRenderer.Remove(player) end
end

return TowerRenderer

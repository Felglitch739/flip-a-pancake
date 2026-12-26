--!strict
-- Draws the critters of nearby pens. The server decides who lives in each bed.
-- In your own pen, an empty bed opens the collection and a locked one opens the shop.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CritterModel = require(script.Parent:WaitForChild("CritterModel"))
local TowerContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TowerContract"))
local ShopContract = require(ReplicatedStorage.Shared:WaitForChild("ShopContract"))
local remotes = TowerContract.GetRemotes()
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- TODO: tune on a real phone.
local SHOW, HIDE, ANIMATE = 80, 95, 45
local TAP_RANGE = 30
local STEP = 1 / 30
local HOP_TIME, HOP_HEIGHT = 0.45, 0.7
local ROOM = Vector2.new(2.5, 2.3) -- Half of the space each bed can use.

type Resident = {
	Critter: CritterModel.Critter, Hit: Part, Key: string,
	From: Vector3, To: Vector3, Yaw: number, NextYaw: number, HopAt: number, Resting: boolean, Frames: { CFrame },
}
local beds: { [BasePart]: { Resident: Resident?, EmptyTap: Part?, Connection: RBXScriptConnection } } = {}
local connections: { RBXScriptConnection } = {}
local rng = Random.new()

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "CritterPenGui", false, 1
local card = Instance.new("Frame")
card.Name, card.Visible = "CritterCard", false
card.AnchorPoint, card.Position, card.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 60), UDim2.fromOffset(284, 56)
card.BackgroundColor3 = Color3.fromHex("fff0c7")
card.Parent = gui
local function round(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, 14), target
end
round(card)
local stroke = Instance.new("UIStroke")
stroke.Thickness, stroke.Color, stroke.Parent = 3, Color3.fromHex("48281f"), card
local caption = Instance.new("TextLabel")
caption.Name, caption.BackgroundTransparency = "Caption", 1
caption.Position, caption.Size = UDim2.fromOffset(12, 4), UDim2.new(1, -24, 1, -8)
caption.Font, caption.TextSize, caption.TextColor3 = Enum.Font.FredokaOne, 15, Color3.fromHex("48281f")
caption.TextXAlignment, caption.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
caption.Parent = card
local remove = Instance.new("TextButton")
remove.Name, remove.Text = "Remove", "Remove"
remove.AnchorPoint, remove.Position, remove.Size = Vector2.new(1, 0.5), UDim2.new(1, -6, 0.5, 0), UDim2.fromOffset(84, 44)
remove.Font, remove.TextSize = Enum.Font.FredokaOne, 15
remove.BackgroundColor3, remove.TextColor3 = Color3.fromHex("8c4931"), Color3.fromHex("fff8db")
round(remove)
remove.Parent = card

local selected: BasePart? = nil
local selectedAt = 0
local function closeCard()
	selected = nil
	card.Visible = false
end
local function openCard(bed: BasePart)
	selected, selectedAt = bed, os.clock()
	local mine = bed:GetAttribute("OwnerUserId") == player.UserId
	remove.Visible = mine
	caption.Size = UDim2.new(1, if mine then -108 else -24, 1, -8)
	caption.Text = string.format("%s\n%s · %s  +%.1f/s", tostring(bed:GetAttribute("CritterId")),
		tostring(bed:GetAttribute("Size")), tostring(bed:GetAttribute("Skin")), tonumber(bed:GetAttribute("Rate")) or 0)
	card.Visible = true
end
table.insert(connections, remove.Activated:Connect(function()
	local bed = selected
	local uid = if bed then bed:GetAttribute("Uid") else nil
	closeCard()
	if typeof(uid) == "string" and uid ~= "" then
		remotes.TowerEquipIntent:FireServer({ Action = "Unequip", Uid = uid })
	end
end))

local PANELS = { CollectionGui = "CollectionPanel", ShopGui = "ShopPanel", PetGui = "PetsPanel", RebirthGui = "RebirthModal" }
local function getPanel(guiName: string): GuiObject?
	local screen = playerGui:FindFirstChild(guiName)
	local panel = if screen then screen:FindFirstChild(PANELS[guiName]) else nil
	return if panel and panel:IsA("GuiObject") then panel else nil
end
local function menuOpen(): boolean
	for guiName in PANELS do
		local panel = getPanel(guiName)
		if panel and panel.Visible then return true end
	end
	return false
end
local function openMenu(bed: BasePart)
	if menuOpen() then return end
	local open = bed:GetAttribute("Open") == true
	local panel = getPanel(if open then "CollectionGui" else "ShopGui")
	if not panel then return end
	closeCard()
	panel.Visible = true
	if open then
		remotes.TowerEquipIntent:FireServer({ Action = "Sync" })
	else
		ShopContract.GetRemotes().ShopBuyIntent:FireServer({ Action = "Sync" })
	end
end

-- Beds are cylinders lying on their side: X points up.
local function restFrame(bed: BasePart): CFrame
	return bed.CFrame * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.new(0, bed.Size.X / 2, 0)
end

local function pose(bed: BasePart, resident: Resident, now: number, still: boolean)
	local alpha = if still then 1 else math.clamp((now - resident.HopAt) / HOP_TIME, 0, 1)
	if alpha >= 1 and resident.Resting then return end
	resident.Resting = alpha >= 1
	local smooth = alpha * alpha * (3 - 2 * alpha)
	local spot = resident.From:Lerp(resident.To, smooth)
	local yaw = resident.Yaw + (resident.NextYaw - resident.Yaw) * smooth
	local root = restFrame(bed) * CFrame.new(spot + Vector3.yAxis * HOP_HEIGHT * math.sin(alpha * math.pi))
		* CFrame.Angles(0, yaw, 0)
	for index, offset in resident.Critter.Offsets do resident.Frames[index] = root * offset end
	workspace:BulkMoveTo(resident.Critter.Parts, resident.Frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function hide(bed: BasePart)
	local entry = beds[bed]
	local resident = if entry then entry.Resident else nil
	if not entry or not resident then return end
	entry.Resident = nil
	resident.Critter.Model:Destroy()
	resident.Hit:Destroy()
	if selected == bed then closeCard() end
end

local function clearEmptyTap(bed: BasePart)
	local entry = beds[bed]
	if not entry or not entry.EmptyTap then return end
	entry.EmptyTap:Destroy()
	entry.EmptyTap = nil
end

-- Attributes can arrive one by one, so a resident is its Uid plus its looks.
local function residentKey(bed: BasePart): string
	local uid = bed:GetAttribute("Uid")
	if typeof(uid) ~= "string" or uid == "" then return "" end
	return string.format("%s/%s/%s/%s", uid, tostring(bed:GetAttribute("CritterId")),
		tostring(bed:GetAttribute("Size")), tostring(bed:GetAttribute("Skin")))
end

local function tapPart(bed: BasePart, size: Vector3, onTap: () -> ()): Part
	local hit = Instance.new("Part")
	hit.Name, hit.Transparency = "Tap", 1
	hit.Size = size
	hit.CFrame = restFrame(bed) * CFrame.new(0, size.Y / 2, 0)
	hit.Anchored, hit.CanCollide, hit.CanTouch, hit.CastShadow = true, false, false, false
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = TAP_RANGE
	click.MouseClick:Connect(onTap)
	click.Parent = hit
	return hit
end

local function show(bed: BasePart, key: string)
	local critter = CritterModel.Build(tostring(bed:GetAttribute("CritterId")), tostring(bed:GetAttribute("Size")),
		tostring(bed:GetAttribute("Skin")))
	-- The whole bed takes the tap, so small critters stay easy to hit on a phone.
	local height = math.max(4, 2.4 * critter.Scale)
	local hit = tapPart(bed, Vector3.new(4.8, height, 4.4), function() openCard(bed) end)
	local resident: Resident = {
		Critter = critter, Hit = hit, Key = key, From = Vector3.zero, To = Vector3.zero, Yaw = 0, NextYaw = 0,
		HopAt = os.clock() + rng:NextNumber(0.5, 3), Resting = false, Frames = {},
	}
	beds[bed].Resident = resident
	pose(bed, resident, os.clock(), true)
	critter.Model.Parent = bed
	hit.Parent = bed
end

local function refresh(bed: BasePart, eye: Vector3)
	local entry = beds[bed]
	if not entry then return end
	local key = residentKey(bed)
	local distance = (bed.Position - eye).Magnitude
	if entry.Resident and (entry.Resident.Key ~= key or distance > HIDE) then hide(bed) end
	if not entry.Resident and key ~= "" and distance < SHOW then show(bed, key) end
	if key ~= "" or distance > HIDE then
		clearEmptyTap(bed)
	elseif not entry.EmptyTap and distance < SHOW and bed:GetAttribute("OwnerUserId") == player.UserId then
		local tap = tapPart(bed, Vector3.new(bed.Size.Y, 0.3, bed.Size.Z), function() openMenu(bed) end)
		entry.EmptyTap = tap
		tap.Parent = bed
	end
end

local function cameraPosition(): Vector3
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

local function addBed(item: Instance)
	if not item:IsA("BasePart") or beds[item] then return end
	local bed = item :: BasePart
	beds[bed] = {
		Connection = bed.AttributeChanged:Connect(function() refresh(bed, cameraPosition()) end),
	}
	refresh(bed, cameraPosition())
end
local function removeBed(item: Instance)
	local bed = item :: BasePart
	local entry = beds[bed]
	if not entry then return end
	hide(bed)
	clearEmptyTap(bed)
	entry.Connection:Disconnect()
	beds[bed] = nil
end
table.insert(connections, CollectionService:GetInstanceAddedSignal(TowerContract.PEN_BED_TAG):Connect(addBed))
table.insert(connections, CollectionService:GetInstanceRemovedSignal(TowerContract.PEN_BED_TAG):Connect(removeBed))
for _, item in CollectionService:GetTagged(TowerContract.PEN_BED_TAG) do addBed(item) end

local frameTime, checkTime = 0, 0
table.insert(connections, RunService.Heartbeat:Connect(function(dt: number)
	frameTime += dt
	checkTime += dt
	if frameTime < STEP then return end
	frameTime = 0
	local eye, now = cameraPosition(), os.clock()
	if checkTime > 0.4 then
		checkTime = 0
		for bed in beds do refresh(bed, eye) end
		if selected and (now - selectedAt > 6 or menuOpen()) then closeCard() end
	end
	local still = GuiService.ReducedMotionEnabled
	for bed, entry in beds do
		local resident = entry.Resident
		if not resident or (bed.Position - eye).Magnitude > ANIMATE then continue end
		if not still and now > resident.HopAt + HOP_TIME and resident.Resting then
			local half = resident.Critter.HalfWidth
			local x, z = math.clamp(ROOM.X - half, 0, 0.7), math.clamp(ROOM.Y - half, 0, 0.5)
			resident.From, resident.Yaw = resident.To, resident.NextYaw
			resident.To = Vector3.new(rng:NextNumber(-x, x), 0, rng:NextNumber(-z, z))
			local turn = math.clamp(ROOM.X - half, 0.04, 0.45) -- Wide critters barely turn, so wings never cross.
			resident.NextYaw = rng:NextNumber(-turn, turn)
			resident.HopAt = now + rng:NextNumber(1.5, 4)
			resident.Resting = false
		end
		if still or now >= resident.HopAt then pose(bed, resident, now, still) end
	end
end))

script.Destroying:Once(function()
	for _, connection in connections do connection:Disconnect() end
	for bed in beds do removeBed(bed) end
	gui:Destroy()
end)
gui.Parent = playerGui

--!strict
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Tower = require(RS:WaitForChild("Shared"):WaitForChild("TowerContract"))
local remotes = Tower.GetRemotes()
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "CollectionGui", false
local toggle = Instance.new("TextButton")
toggle.Name, toggle.Text = "TowerToggle", "Tower"
toggle.Parent = gui
local panel = Instance.new("Frame")
panel.Name, panel.Visible = "CollectionPanel", false
panel.BackgroundColor3 = Color3.fromHex("48281f")
panel.Parent = gui
local header = Instance.new("TextLabel")
header.Size, header.BackgroundTransparency = UDim2.new(1,0,0,38), 1
header.Name, header.Text, header.Font, header.TextSize = "Heading", "Your critters", Enum.Font.FredokaOne, 18
header.TextColor3 = Color3.fromHex("fff0c7")
header.Parent = panel
local list = Instance.new("ScrollingFrame")
list.Name, list.Size, list.Position = "Critters", UDim2.new(1,-20,1,-52), UDim2.fromOffset(10,40)
list.CanvasSize, list.AutomaticCanvasSize = UDim2.fromOffset(0,0), Enum.AutomaticSize.Y
list.ScrollBarThickness, list.BackgroundTransparency = 5, 1
local layout = Instance.new("UIListLayout")
layout.Padding, layout.SortOrder = UDim.new(0,5), Enum.SortOrder.LayoutOrder
layout.Parent = list
list.Parent = panel

local owned: {[string]: Tower.CritterEntry} = {}
local function draw(state: Tower.TowerStatePayload)
	if state.Inventory then owned = state.Inventory end
	if not panel.Visible or state.Accepted == nil then return end
	local equipped: {[string]: boolean} = {}
	for _, layer in state.Equipped do equipped[layer.Uid] = true end
	for _, row in list:GetChildren() do if row:IsA("TextButton") then row:Destroy() end end
	header.Text = if not next(owned) then "Flip to find your first critter!" elseif state.Reason == "SlotsFull" then "Tower full · remove one first"
		else string.format("Your tower   %d / %d", #state.Equipped, state.MaxSlots)
	for uid, critter in owned do
		local on = equipped[uid]
		local row = Instance.new("TextButton")
		row.Name, row.LayoutOrder = "Critter", if on then 1 else 2
		row.Size, row.TextWrapped = UDim2.new(1,-8,0,50), true
		row.Font, row.TextSize, row.TextColor3 = Enum.Font.GothamBold, 13, Color3.fromHex("fff8db")
		row.BackgroundColor3 = Color3.fromHex(if on then "12745b" else "8c4931")
		row.Text = string.format("%s  ·  %s / %s\n%s   •   %.2f base/s", critter.Id, critter.Size, critter.Skin,
			if on then "Remove" else "Equip", Tower.GetCritterSyrupPerSec(critter))
		local corner = Instance.new("UICorner")
		corner.Parent = row
		row.Activated:Connect(function()
			remotes.TowerEquipIntent:FireServer({Action = if on then "Unequip" else "Equip", Uid = uid})
		end)
		row.Parent = list
	end
end
toggle.Activated:Connect(function()
	panel.Visible = not panel.Visible
	toggle.Text = if panel.Visible then "Close" else "Tower"
	if panel.Visible then remotes.TowerEquipIntent:FireServer({Action = "Sync"}) end
end)
local connection = remotes.TowerState.OnClientEvent:Connect(draw)
script.Destroying:Once(function() connection:Disconnect(); gui:Destroy() end)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

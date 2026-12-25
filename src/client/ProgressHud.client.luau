--!strict
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Art=require(script.Parent:WaitForChild("HudArt"))
local player = Players.LocalPlayer
local g = player:WaitForChild("PlayerGui")
local shared = RS:WaitForChild("Shared")
local rb = require(shared:WaitForChild("RebirthContract"))
local shop = require(shared:WaitForChild("ShopContract"))
local zone = require(shared:WaitForChild("ZoneContract"))
local events = RS:WaitForChild("Remotes")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "ProgressHud", false, 3
local ink = Color3.fromHex("47251f")
local cream = Color3.fromHex("fff3cf")
local function style(obj: GuiObject, hex: string)
	obj.BackgroundColor3, obj.BorderSizePixel = Color3.fromHex(hex), 0
	local round = obj:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	round.CornerRadius, round.Parent = UDim.new(0,14), obj
	Art.edge(obj,3)
	if obj:IsA("TextButton") then Art.glaze(obj); Art.press(obj) end
end
local money = Instance.new("TextLabel")
money.Name, money.Position = "Syrup", UDim2.fromOffset(10,8)
money.Size, money.Font, money.TextColor3, money.TextSize = UDim2.fromOffset(172,46), Enum.Font.FredokaOne, ink, 15
style(money,"fff3cf")
money.RichText = true
money.TextXAlignment=Enum.TextXAlignment.Left
local pad=Instance.new("UIPadding")
pad.PaddingLeft,pad.Parent=UDim.new(0,47),money
local syrup=Art.icon(money,"Syrup")
syrup.Position=UDim2.new(0,-23,.5,0)
money.Parent = gui
local progress = Instance.new("TextLabel")
progress.Name, progress.AnchorPoint = "Progress", Vector2.new(1,0)
progress.Position, progress.Size = UDim2.new(1,-10,0,8), UDim2.fromOffset(142,46)
progress.TextColor3, progress.TextSize, progress.Font = cream, 15, Enum.Font.FredokaOne
style(progress,"653a91")
local rail = Instance.new("Frame")
rail.Position, rail.Size = UDim2.new(0,12,1,-12), UDim2.new(1,-24,0,6)
rail.BackgroundColor3, rail.BorderSizePixel = Color3.fromHex("372047"), 0
rail.Parent = progress
local fill = Instance.new("Frame")
fill.BackgroundColor3, fill.BorderSizePixel = Color3.fromHex("ffdd51"), 0
fill.Parent = rail
for _,bar in {rail,fill} do
	local cap=Instance.new("UICorner")
	cap.CornerRadius,cap.Parent=UDim.new(1,0),bar
end
Art.edge(rail,1.5,Color3.fromHex("391a4c"))
progress.Parent = gui
local action = Instance.new("TextButton")
action.Name, action.AnchorPoint, action.Visible = "Train", Vector2.new(.5,1), false
action.Position, action.Size = UDim2.new(.5,0,1,-26), UDim2.fromOffset(164,52)
action.TextColor3, action.Font, action.TextSize = ink, Enum.Font.FredokaOne, 16
style(action,"66e1c4")
action.Activated:Connect(function() shop.GetRemotes().TrainForceIntent:FireServer({Action="Train"}) end)
action.Parent = gui
gui.Parent = g

local panels: {Frame} = {}
local buttons: {TextButton} = {}
local icons: {Frame} = {}
local scales: {UIScale} = {}
local connections: {RBXScriptConnection} = {}
local function bind(name: string, toggle: string, panel: string, right: boolean, row: number, color: string)
	local screen = g:WaitForChild(name) :: ScreenGui
	screen.DisplayOrder=2
	local btn, body = screen:WaitForChild(toggle) :: TextButton, screen:WaitForChild(panel) :: Frame
	local constraint = btn:FindFirstChildOfClass("UISizeConstraint")
	if constraint then constraint.MinSize = Vector2.new(72,46) end
	btn.AnchorPoint = Vector2.new(if right then 1 else 0,0)
	btn.Position = UDim2.new(if right then 1 else 0, if right then -10 else 10+row*92,0,if right then 68+row*54 else 118)
	btn.Size, btn.Font, btn.TextSize = UDim2.fromOffset(82,46), Enum.Font.FredokaOne, 17
	btn.TextColor3 = ink
	style(btn,color)
	local inset=Instance.new("UIPadding")
	inset.PaddingBottom,inset.Parent=UDim.new(0,7),btn
	local icon=Art.icon(btn,({"Gear","Pets","Tower","Rebirth"})[#buttons+1])
	icon.Position=UDim2.new(.5,0,0,24)
	local scale=Instance.new("UIScale")
	scale.Parent=icon
	table.insert(icons,icon)
	table.insert(scales,scale)
	body.AnchorPoint, body.Position = Vector2.new(.5,.5), UDim2.new(.5,0,.5,27)
	body.Size = UDim2.new(1,-20,1,-80)
	local limits = body:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint")
	limits.MaxSize, limits.Parent = Vector2.new(386,418), body
	style(body,"432a26")
	table.insert(panels,body)
	table.insert(buttons,btn)
end
bind("ShopGui","ShopToggleButton","ShopPanel",false,0,"ffb538")
bind("PetGui","PetsToggleButton","PetsPanel",false,1,"7edbd0")
bind("CollectionGui","TowerToggle","CollectionPanel",true,0,"ffe49c")
bind("RebirthGui","RebirthToggleButton","RebirthModal",true,1,"d5adff")
local timing = g:WaitForChild("FlipTimingGui") :: ScreenGui
local travel = g:WaitForChild("ZoneGui") :: ScreenGui
local travelButton = travel:WaitForChild("TravelButton") :: TextButton
style(travelButton,"70432c")
travel.DisplayOrder=2
travelButton.Font=Enum.Font.FredokaOne
travelButton.Position = UDim2.new(.5,0,1,-22)
local rate, balance = 0,0
for _,name in {"ShopState","PetState","PuddleState","RebirthState"} do
	local remote = events:WaitForChild(name) :: RemoteEvent
	table.insert(connections,remote.OnClientEvent:Connect(function(s)
		if s.Syrup and s.Reason~="NoProfile" then balance=s.Syrup end
	end))
end
table.insert(connections,events.TowerState.OnClientEvent:Connect(function(s)
	if s.Accepted ~= false then rate,balance = s.SyrupPerSec,s.Syrup end
end))
local function number(n: number): string
	return if n>=1e6 then string.format("%.2fM",n/1e6) elseif n>=1e4 then string.format("%.1fk",n/1000) else tostring(math.floor(n))
end
local lastSize, lastMenu = Vector2.zero, -1
local function refresh()
	local menu: number? = nil
	for i, panel in panels do if panel.Visible then menu = i end end
	local viewport=gui.AbsoluteSize
	local compact=viewport.Y<450 or viewport.X<520
	local narrow=viewport.X<405
	if viewport~=lastSize or (menu or 0)~=lastMenu then
		lastSize,lastMenu=viewport,menu or 0
		local width=if compact then 72 else 86
		local height=if compact then 59 else 78
		local mw=if narrow then math.floor(viewport.X*.53)-12 elseif compact then 200 else 250
		money.Size=UDim2.fromOffset(mw,if compact then 48 else 62)
		money.TextSize=if narrow then 13 elseif compact then 16 else 20
		progress.Size=UDim2.fromOffset(if narrow then math.floor(viewport.X*.47)-19 elseif compact then 156 else 192,if compact then 48 else 62)
		progress.TextSize=if narrow then 13 elseif compact then 16 else 19
		for i, btn in buttons do
			local opened=menu==i
			btn.Visible = not menu or opened
			icons[i].Visible=not opened
			btn.TextYAlignment=if opened then Enum.TextYAlignment.Center else Enum.TextYAlignment.Bottom
			btn.TextSize=if compact then 15 else 18
			scales[i].Scale=if compact then .76 else 1.12
			icons[i].Position=UDim2.new(.5,0,0,if compact then 18 else 25)
			btn.Size=UDim2.fromOffset(width,if opened then 46 else height)
			btn.AnchorPoint=Vector2.new(if opened or i>2 then 1 else 0,0)
			-- Leave the upper-left chat area free. On short displays, clear the joystick as well.
			local paired=viewport.Y<420 and viewport.X>=490
			if opened then btn.Position=UDim2.new(1,-10,0,8)
			elseif paired then
				local x=11+(i-1)%2*(width+11)
				btn.Position=UDim2.new(btn.AnchorPoint.X,if i>2 then -x else x,0,118)
			else
				btn.Position=UDim2.new(btn.AnchorPoint.X,if i>2 then -11 else 11,0,122+(i-1)%2*(height+12))
			end
			btn.Text=if opened then "Close" else icons[i].Name
		end
	end
	money.Visible, progress.Visible = true, menu==nil
	travel.Enabled = menu == nil
	local bottom=if viewport.X<490 then -118 else -22
	travelButton.Position=UDim2.new(.5,0,1,bottom)
	action.Position=UDim2.new(.5,0,1,bottom)
	local r = player:GetAttribute("RebirthCount") or 0
	local nextTier = rb.GetNextTier(r)
	local pct = if nextTier then math.clamp(balance/nextTier.Cost,0,1) else 0
	progress.Text = string.format("★  Rebirth %d   %d%%\n", r, math.floor(pct*100))
	fill.Size = UDim2.fromScale(pct,1)
	local amount=number(balance)
	local income=if rate>=10000 then number(rate) else string.format("%.2f",rate)
	local force=player:GetAttribute("Strength") or 0
	local strength=if force>999 then number(force) else string.format("%.3f",force)
	money.Text=string.format("%s Syrup\n<font size='%d' color='#08745c'>+%s/s</font>  <font size='%d'>%s Force</font>",amount,if compact then 13 else 16,income,if compact then 12 else 15,strength)
	if narrow then money.Text=string.format("%s Syrup\n<font size='11'>+%s/s  %s F</font>",amount,income,strength) end
	local flip, gym = false, false
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local map = workspace:FindFirstChild("M06Blockout")
	if menu or not root or not root:IsA("BasePart") or not map or zone.GetNearbyPortal(root.Position) then timing.Enabled,action.Visible=false,false; return end
	local function near(part: Instance?, range: number): boolean
		return part ~= nil and part:IsA("BasePart") and (part.Position-root.Position).Magnitude <= range
	end
	for _, model in map:GetChildren() do
		if model:GetAttribute("OwnerUserId")==player.UserId then
			gym = near(model:FindFirstChild("TrainingAnchor"),shop.TRAINING_RANGE)
			action.Text = "Train  •  " .. string.format("%.3f",player:GetAttribute("Strength") or 0)
			flip = flip or near(model:FindFirstChild("HomeGriddle"),8)
		elseif zone.DISTRICTS[model.Name] then
			for _, part in model:GetChildren() do
				if part.Name:match("^PublicGriddle%d+$") and near(part,8) then flip=true end
			end
		end
	end
	timing.Enabled, action.Visible = flip, gym and not flip
end
local elapsed = 0
for _, panel in panels do table.insert(connections,panel:GetPropertyChangedSignal("Visible"):Connect(refresh)) end
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed >= .1 then elapsed = 0; refresh() end
end))
events.TowerEquipIntent:FireServer({Action="Sync"})
script.Destroying:Once(function()
	for _, c in connections do c:Disconnect() end
	gui:Destroy()
end)

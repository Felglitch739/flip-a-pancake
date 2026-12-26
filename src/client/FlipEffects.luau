--!strict
local Players=game:GetService("Players")
local GuiService=game:GetService("GuiService")
local Zone=require(game:GetService("ReplicatedStorage").Shared.ZoneContract)
local Debris=game:GetService("Debris")
local TweenService=game:GetService("TweenService")
local Audio=require(script.Parent:WaitForChild("MarketAudio"))
local Effects={}
local function socket(part: BasePart, offset: Vector3): Attachment
	local a=Instance.new("Attachment")
	a.Position,a.Parent=offset,part
	return a
end

-- Short-lived presentation, shown only to the player who made the throw.
local function accent(title: string, color: Color3, rare: boolean, reduced: boolean)
	local gui=Instance.new("ScreenGui")
	gui.Name,gui.DisplayOrder,gui.ResetOnSpawn="FlipAccents",7,true
	local label=Instance.new("TextLabel")
	label.Name=if rare then "RareBanner" else "PerfectHeight"
	label.AnchorPoint=Vector2.new(.5,.5)
	-- The rare banner stays above the tallest crown.
	label.Position=UDim2.fromScale(.5,if rare then .07 else .32)
	label.Size=UDim2.new(.54,0,0,if rare then 43 else 52)
	label.BackgroundTransparency=if rare then .08 else 1
	label.BackgroundColor3=Color3.fromHex("421e32")
	label.Font,label.TextColor3,label.TextScaled=Enum.Font.FredokaOne,color,true
	label.Text=title
	local cap=Instance.new("UISizeConstraint")
	cap.MaxSize,cap.Parent=Vector2.new(if rare then 330 else 235,54),label
	local fontSize=Instance.new("UITextSizeConstraint")
	fontSize.MaxTextSize,fontSize.Parent=if rare then 26 else 33,label
	local outline=Instance.new("UIStroke")
	outline.Thickness,outline.Color,outline.Parent=2.7,Color3.fromHex("4c222b"),label
	if rare then
		local radius=Instance.new("UICorner")
		radius.CornerRadius,radius.Parent=UDim.new(.5,0),label
		local rim=Instance.new("UIStroke")
		rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
		rim.Color,rim.Thickness,rim.Parent=color,3,label
	end
	label.Parent=gui
	gui.Parent=Players.LocalPlayer.PlayerGui
	local lifetime=if rare then .82 else .55
	Debris:AddItem(gui,lifetime)
	if reduced then return end
	local scale=Instance.new("UIScale")
	scale.Scale,scale.Parent=.66,label
	TweenService:Create(scale,TweenInfo.new(.19,Enum.EasingStyle.Back),{Scale=1}):Play()
	if not rare then
		TweenService:Create(label,TweenInfo.new(.48,Enum.EasingStyle.Quad),{Position=UDim2.fromScale(.5,.19)}):Play()
	end
	local fade=TweenInfo.new(.14,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,lifetime-.15)
	TweenService:Create(label,fade,{TextTransparency=1,BackgroundTransparency=1}):Play()
	for _,child in label:GetChildren() do
		if child:IsA("UIStroke") then TweenService:Create(child,fade,{Transparency=1}):Play() end
	end
end

local function flash(at: Attachment, color: Color3, intensity: number)
	local light=Instance.new("PointLight")
	light.Color,light.Range,light.Brightness=color,8,intensity
	light.Parent=at
	TweenService:Create(light,TweenInfo.new(.19),{Brightness=0}):Play()
	Debris:AddItem(light,.23)
end

local function confetti(at: Attachment, color: Color3)
	local cf=workspace.CurrentCamera.CFrame.Rotation
	for i=1,22 do
		local bit=Instance.new("Part")
		bit.Name="SugarConfetti"
		bit.Size=Vector3.new(.105,.235,.045)
		bit.Material=Enum.Material.Neon
		bit.Anchored,bit.CanCollide,bit.CanTouch,bit.CanQuery,bit.CastShadow=true,false,false,false,false
		bit.Color=({color,Color3.fromHex("ffb839"),Color3.fromHex("fff0cb"),Color3.fromHex("ff5777")})[i%4+1]
		local side=if i%2==0 then 1 else -1
		local origin=CFrame.new(at.WorldPosition)*cf
		bit.CFrame=origin*CFrame.new(side*.67,-.55,.32)
		bit.Parent=at
		local x=side*(1.18+(i%6)*.56)
		local top=origin*CFrame.new(x,1+(i*7%11)*.25,.35)*CFrame.Angles(i,.3,i*2)
		local up=TweenService:Create(bit,TweenInfo.new(.19+i%4*.028,Enum.EasingStyle.Quad),{CFrame=top})
		up.Completed:Once(function()
			if not bit.Parent then return end
			local bottom=origin*CFrame.new(x*1.24,-1.8,.4)*CFrame.Angles(i+2,1,i+1)
			TweenService:Create(bit,TweenInfo.new(.44,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{CFrame=bottom,Transparency=1}):Play()
		end)
		up:Play()
	end
end

local function poof(at: Attachment, weight: number)
	local mist=Instance.new("ParticleEmitter")
	mist.Name,mist.Rate="LandingMist",0
	mist.Texture="rbxasset://textures/particles/smoke_main.dds"
	mist.Color=ColorSequence.new(Color3.fromHex("fff1d1"))
	mist.LightEmission=.58
	mist.Lifetime=NumberRange.new(.27,.45)
	mist.Speed=NumberRange.new(3,6*weight)
	mist.SpreadAngle=Vector2.new(92,92)
	mist.Size=NumberSequence.new(.56,1.78)
	mist.Transparency=NumberSequence.new(.16,1)
	mist.Parent=at
	mist:Emit(15)
end

function Effects.launch(cake: Part, event: any, reduced: boolean): Trail?
	local ice=event.Pan=="Glaciar"
	local copper=event.Pan=="Cobre"
	Audio.hit(event.Station,"Pan",if ice then 1.52 elseif copper then 1.26 else 1.09)
	if event.Quality~="Burnt" then Audio.hit(event.Station,"Air",if event.Height>55 then .86 else 1.14) end
	if event.Quality~="Perfect" then return nil end
	local mine=event.UserId==Players.LocalPlayer.UserId
	if mine then
		accent(string.format("Perfect!  %d studs",event.Height),Color3.fromHex("ffde65"),false,reduced)
		Audio.hit(event.Station,"Perfect",1.22,true)
	end
	if reduced then return nil end
	local contact=socket(event.Station,event.Station.CFrame:PointToObjectSpace(cake.Position))
	Debris:AddItem(contact,.28)
	flash(contact,Color3.fromHex("ffd472"),2.6)
	local trail=Instance.new("Trail")
	trail.Attachment0=socket(cake,Vector3.new(0,0,-.42))
	trail.Attachment1=socket(cake,Vector3.new(0,0,.42))
	trail.Color=ColorSequence.new(Color3.fromHex("fff9c6"),Color3.fromHex(if ice then "3cf5ff" elseif copper then "ff743a" else "ffba23"))
	trail.LightEmission,trail.Lifetime,trail.FaceCamera=.54,.13,true
	trail.WidthScale=NumberSequence.new(1,0)
	trail.Transparency=NumberSequence.new(.05,1)
	trail.Parent=cake
	return trail
end

local impact: {[string]: number}={Normal=1,Big=1.08,Large=1.16,Huge=1.24,Immense=1.32,Abyssal=1.4}
local notes: {[string]: number}={Common=1,Uncommon=1.07,Rare=1.14,Mythic=1.22}
local rarityColors: {[string]: string}={Common="ffed9b",Uncommon="71ffbb",Rare="73ceff",Mythic="ec83ff",Secret="ff5685"}
Effects.RarityColors=rarityColors
function Effects.burst(event: any, pos: Vector3, reduced: boolean)
	local prize=event.Reveal
	local perfect=event.Quality=="Perfect"
	local color=Color3.fromHex(if prize then rarityColors[prize.Rarity] or "ffdc71" else "64565a")
	local weight=if prize then impact[prize.Size] or 1 else 1
	Audio.hit(event.Station,if perfect then "Good" else event.Quality,(if prize then notes[prize.Rarity] or 1 else 1)/math.sqrt(weight))
	local at=socket(event.Station,event.Station.CFrame:PointToObjectSpace(pos))
	at.Name="FlipReveal"
	Debris:AddItem(at,1.1)
	local special=prize and (prize.Rarity=="Rare" or prize.Rarity=="Mythic" or prize.Rarity=="Secret")
	-- On phones the banner lands on the critter's head, so SkyCamera's card carries the rarity instead.
	local view=workspace.CurrentCamera.ViewportSize
	local phone=view.Y<500 or view.X<490
	if special and not phone and event.UserId==Players.LocalPlayer.UserId then
		accent(string.upper(prize.Rarity).."  -  "..prize.Id,color,true,reduced)
	end
	if reduced then return end
	if prize then
		local base=socket(event.Station,event.Station.CFrame:PointToObjectSpace(pos-Vector3.yAxis*1.14))
		Debris:AddItem(base,.55)
		poof(base,weight)
	end
	if special then confetti(at,color) end
	local fx=Instance.new("ParticleEmitter")
	fx.Name,fx.Rate="Burst",0
	fx.Texture="rbxasset://textures/particles/"..(if prize then "sparkles_main.dds" else "smoke_main.dds")
	fx.Color=ColorSequence.new(color)
	fx.Lifetime=NumberRange.new(.33,if prize then .55 else .8)
	fx.LightEmission=if prize then .72 else 0
	fx.Speed=if perfect then NumberRange.new(7,13) elseif prize then NumberRange.new(3,6) else NumberRange.new(1.7,4)
	fx.SpreadAngle=if prize then Vector2.new(180,180) else Vector2.new(36,36)
	fx.Acceleration=Vector3.yAxis*(if prize then -12 else 4)
	fx.Size=if prize then NumberSequence.new(if perfect then 1.48 else .91,0) else NumberSequence.new(.96,3.2)
	fx.Transparency=NumberSequence.new(if prize then 0 else .23,1)
	fx.RotSpeed=NumberRange.new(-120,120)
	fx.Parent=at
	fx:Emit(math.round(weight*(if perfect then 16 elseif prize then 8 else 9)))
	if special or perfect then flash(at,color,if special then 2.2 else 1) end
end

-- A stationary arrival should still trace the ribbon even before the first step.
function Effects.watchTravel(): RBXScriptConnection
	return Zone.GetRemotes().ZoneState.OnClientEvent:Connect(function(state: Zone.State)
		if state.Accepted~=true or GuiService.ReducedMotionEnabled then return end
		local character=Players.LocalPlayer.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then return end
		for _,side in {-1,1} do
			local a=socket(root,Vector3.new(side*2.65,-2.5,.6))
			local b=socket(root,Vector3.new(side*2.65,-2.03,.6))
			a.Name,b.Name="ArrivalRibbon","ArrivalEdge"
			local ribbon=Instance.new("Trail")
			ribbon.Attachment0,ribbon.Attachment1=a,b
			ribbon.Lifetime,ribbon.LightEmission,ribbon.FaceCamera=.33,.65,true
			ribbon.Transparency=NumberSequence.new(.05,1)
			ribbon.Color=ColorSequence.new(Color3.fromHex("fff6be"),Color3.fromHex("ff9431"))
			ribbon.Parent=a
			for _,edge in {a,b} do
				local target=Vector3.new(side*.48,edge.Position.Y+5,-.42)
				TweenService:Create(edge,TweenInfo.new(.47,Enum.EasingStyle.Sine),{Position=target}):Play()
				Debris:AddItem(edge,.87)
			end
		end
	end)
end
return Effects

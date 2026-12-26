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
	for i=1,14 do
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

-- Adornments draw flat shapes without parts or textures.
local function adorn(class: string, at: Attachment, cf: CFrame, color: Color3): any
	local shape: any=Instance.new(class)
	shape.Adornee=at.Parent
	shape.CFrame=(at.Parent :: BasePart).CFrame:ToObjectSpace(cf)
	shape.Color3,shape.AlwaysOnTop,shape.ZIndex=color,false,1
	shape.Parent=at
	return shape
end
local function ring(at: Attachment, cf: CFrame, color: Color3, radius: number)
	local hoop=adorn("CylinderHandleAdornment",at,cf,color)
	hoop.Height,hoop.Radius,hoop.InnerRadius,hoop.Transparency=.04,.3,.2,.1
	TweenService:Create(hoop,TweenInfo.new(.28,Enum.EasingStyle.Quad),{Radius=radius,InnerRadius=radius*.94,Transparency=1}):Play()
end
-- The map shade tints anything see-through, so rays and the column core are solid and shrink instead of fading.
local function beam(name: string, at: Attachment, cf: CFrame, size: Vector3, color: Color3): Part
	local bar=Instance.new("Part")
	bar.Name,bar.Size,bar.Color,bar.Material=name,size,color,Enum.Material.Neon
	bar.Anchored,bar.CanCollide,bar.CanTouch,bar.CanQuery,bar.CastShadow=true,false,false,false,false
	bar.CFrame=cf
	bar.Parent=at
	return bar
end
local function rays(at: Attachment, cf: CFrame, color: Color3, length: number)
	for i=1,12 do
		local ray=beam("Ray",at,cf*CFrame.Angles(0,0,i*math.pi/6)*CFrame.new(0,length*.5+.5,0),Vector3.new(if i%2==0 then .24 else .12,length,.05),color)
		local gone=TweenService:Create(ray,TweenInfo.new(.3,Enum.EasingStyle.Quad,Enum.EasingDirection.In,0,false,.3),{Size=Vector3.new(.001,length,.001)})
		gone.Completed:Once(function() ray:Destroy() end)
		gone:Play()
	end
end
local function column(at: Attachment, pos: Vector3, color: Color3)
	local fade=TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
	local halo=adorn("CylinderHandleAdornment",at,CFrame.new(pos+Vector3.yAxis*8)*CFrame.Angles(math.pi/2,0,0),color)
	halo.Height,halo.Radius,halo.Transparency=16,1.2,.55
	TweenService:Create(halo,fade,{Radius=.2,Transparency=1}):Play()
	local core=beam("ColumnCore",at,CFrame.new(pos+Vector3.yAxis*8)*CFrame.Angles(0,0,math.pi/2),Vector3.new(16,.8,.8),color)
	core.Shape=Enum.PartType.Cylinder
	local gone=TweenService:Create(core,fade,{Size=Vector3.new(16,.001,.001)})
	gone.Completed:Once(function() core:Destroy() end)
	gone:Play()
end
-- The pancake breaks into big wedges that fall away from the camera side.
local function shell(at: Attachment, weight: number)
	local camera=workspace.CurrentCamera.CFrame.Position
	local center=at.WorldPosition
	local toward=math.atan2(camera.X-center.X,camera.Z-center.Z)
	for i=1,6 do
		local angle=toward+math.rad(50+(i-1)*52)
		local out=Vector3.new(math.sin(angle),0,math.cos(angle))
		local bit=Instance.new("Part")
		bit.Name,bit.Size="PancakePiece",Vector3.new(.85,.26,.7)*weight
		bit.Color,bit.Material=Color3.new(1,1,1),Enum.Material.SmoothPlastic
		bit.Anchored,bit.CanCollide,bit.CanTouch,bit.CanQuery,bit.CastShadow=true,false,false,false,false
		bit.CFrame=CFrame.lookAt(center,center+out)*CFrame.new(0,0,-.5)
		bit.Parent=at
		TweenService:Create(bit,TweenInfo.new(.1),{Color=Color3.fromHex(if i%2==0 then "ffbe51" else "d98a35")}):Play()
		local top=CFrame.new(center+out*1.5*weight+Vector3.yAxis*(.55+i%3*.3))*CFrame.Angles(i,angle,.7)
		local up=TweenService:Create(bit,TweenInfo.new(.16,Enum.EasingStyle.Quad),{CFrame=top})
		up.Completed:Once(function()
			if not bit.Parent then return end
			local low=CFrame.new(center+out*2.5*weight-Vector3.yAxis*1.7)*CFrame.Angles(i+2,angle,2)
			TweenService:Create(bit,TweenInfo.new(.38,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{CFrame=low,Size=bit.Size*.05}):Play()
		end)
		up:Play()
	end
end

function Effects.launch(cake: Part, event: any, reduced: boolean): Trail?
	local ice=event.Pan=="Glaciar"
	local copper=event.Pan=="Cobre"
	local perfect=event.Quality=="Perfect"
	Audio.hit(event.Station,"Pan",if ice then 1.52 elseif copper then 1.26 else 1.09)
	if event.Quality=="Burnt" then return nil end
	Audio.hit(event.Station,"Air",if event.Height>55 then .86 else 1.14)
	if perfect and event.UserId==Players.LocalPlayer.UserId then
		accent(string.format("Perfect!  %d studs",event.Height),Color3.fromHex("ffde65"),false,reduced)
		Audio.hit(event.Station,"Perfect",1.22,true)
	end
	if reduced then return nil end
	local contact=socket(event.Station,event.Station.CFrame:PointToObjectSpace(cake.Position))
	Debris:AddItem(contact,.5)
	poof(contact,if perfect then 1.2 else .8)
	if perfect then flash(contact,Color3.fromHex("ffd472"),2.6) end
	local half=if perfect then .42 else .22
	local trail=Instance.new("Trail")
	trail.Attachment0=socket(cake,Vector3.new(0,0,-half))
	trail.Attachment1=socket(cake,Vector3.new(0,0,half))
	trail.Color=ColorSequence.new(Color3.fromHex("fff9c6"),Color3.fromHex(if ice then "3cf5ff" elseif copper then "ff743a" else "ffba23"))
	trail.LightEmission,trail.Lifetime,trail.FaceCamera=.45,if perfect then .22 else .12,true
	trail.WidthScale=NumberSequence.new(1,0)
	trail.Transparency=NumberSequence.new(if perfect then .05 else .4,1)
	trail.Parent=cake
	return trail
end

-- Thin streaks that run down past the pancake while it climbs.
function Effects.wind(station: BasePart): Attachment
	local at=Instance.new("Attachment")
	at.Name="ClimbWind"
	local streaks=Instance.new("ParticleEmitter")
	streaks.Texture="rbxasset://textures/particles/sparkles_main.dds"
	streaks.EmissionDirection=Enum.NormalId.Bottom
	streaks.Orientation=Enum.ParticleOrientation.VelocityParallel
	streaks.Rate,streaks.Lifetime,streaks.Speed=16,NumberRange.new(.15,.26),NumberRange.new(26,38)
	streaks.SpreadAngle=Vector2.new(24,24)
	streaks.Size,streaks.Squash=NumberSequence.new(.5),NumberSequence.new(3)
	streaks.Transparency,streaks.LightEmission=NumberSequence.new(.45,1),.3
	streaks.Parent=at
	at.Parent=station
	return at
end

-- One soft pop per pulse of the dough, a little higher each time.
function Effects.pulse(event: any, step: number)
	Audio.hit(event.Station,"Good",1.5+.22*step,false,.35)
end

local impact: {[string]: number}={Normal=1,Big=1.08,Large=1.16,Huge=1.24,Immense=1.32,Abyssal=1.4}
local tiers: {[string]: number}={Common=1,Uncommon=2,Rare=3,Mythic=4,Secret=5}
local rarityColors: {[string]: string}={Common="ffed9b",Uncommon="71ffbb",Rare="73ceff",Mythic="ec83ff",Secret="ff5685"}
-- Pitches of G4, B4, D5 and G5. Each rarity adds one note, so it can be told by ear.
local SCALE={1,1.26,1.5,2}
local CHORDS={{1},{1,3},{1,2,3},{1,2,3,4},{1,2,3,4}}
Effects.RarityColors=rarityColors
function Effects.isRare(rarity: string): boolean
	return (tiers[rarity] or 1)>=3
end
function Effects.hush() Audio.hush(.2) end

-- land: seconds until the critter touches the pan, when it comes out of the pancake right here.
function Effects.burst(event: any, pos: Vector3, reduced: boolean, land: number?)
	local prize=event.Reveal
	local color=Color3.fromHex(if prize then rarityColors[prize.Rarity] or "ffdc71" else "64565a")
	local weight=if prize then impact[prize.Size] or 1 else 1
	local tier=if prize then tiers[prize.Rarity] or 1 else 0
	local mine=event.UserId==Players.LocalPlayer.UserId
	Audio.hit(event.Station,if prize then "Good" else "Burnt",1/math.sqrt(weight),false,if prize then .7 else 1)
	if prize then
		for i,note in CHORDS[tier] do
			task.delay((i-1)*.08,Audio.hit,event.Station,"Note",SCALE[note],mine)
		end
		if tier>=4 then Audio.hit(event.Station,"Pan",.5) end
		if land and not reduced then task.delay(land,Audio.hit,event.Station,"Pan",.95/weight,false,.55) end
	end
	-- Outside the map, or the dark reveal background would tint the effects too.
	local stage=Instance.new("Part")
	stage.Name,stage.Transparency,stage.Size="FlipReveal",1,Vector3.one*.1
	stage.Anchored,stage.CanCollide,stage.CanTouch,stage.CanQuery,stage.CastShadow=true,false,false,false,false
	stage.CFrame=CFrame.new(pos)
	stage.Parent=workspace
	Debris:AddItem(stage,1.1)
	local at=socket(stage,Vector3.zero)
	-- On phones the banner lands on the critter's head, so SkyCamera's card carries the rarity instead.
	local view=workspace.CurrentCamera.ViewportSize
	local phone=view.Y<500 or view.X<490
	if tier>=3 and not phone and mine then
		accent(string.upper(prize.Rarity).."  -  "..prize.Id,color,true,reduced)
	end
	if reduced then return end
	if not prize then
		local smoke=Instance.new("ParticleEmitter")
		smoke.Name,smoke.Rate="Burst",0
		smoke.Texture="rbxasset://textures/particles/smoke_main.dds"
		smoke.Color=ColorSequence.new(color)
		smoke.Lifetime,smoke.Speed=NumberRange.new(.33,.8),NumberRange.new(1.7,4)
		smoke.SpreadAngle,smoke.Acceleration=Vector2.new(36,36),Vector3.yAxis*4
		smoke.Size,smoke.Transparency=NumberSequence.new(.96,3.2),NumberSequence.new(.23,1)
		smoke.RotSpeed=NumberRange.new(-120,120)
		smoke.Parent=at
		smoke:Emit(9)
		return
	end
	-- Common gets the pieces and a puff. Every rarity above adds one more thing.
	local base=socket(stage,-Vector3.yAxis*1.3)
	if land then shell(at,weight) end
	task.delay(land or 0,function()
		if base.Parent then poof(base,weight*.8) end
	end)
	local camera=workspace.CurrentCamera.CFrame.Position
	local back=CFrame.lookAt(pos,camera)*CFrame.new(0,0,.6)
	flash(at,color,1+tier*.4)
	if tier>=2 then ring(at,back,color,2.4*weight) end
	if tier>=3 then
		rays(at,back,color:Lerp(Color3.new(),.25),1.9*weight) -- Neon brightens it back.
		confetti(at,color)
	end
	-- The column starts above the head, so it never tints the face or hides behind the stall sign.
	if tier>=4 then column(at,pos+Vector3.yAxis*(1.2+(weight-1)*2.9),color) end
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

--!strict
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Flip=require(RS:WaitForChild("Shared"):WaitForChild("FlipContract"))
local remotes=Flip.GetRemotes()
local Details=require(script.Parent:WaitForChild("MarketDetails"))
local Effects=require(script.Parent:WaitForChild("FlipEffects"))
local cleanupAmbience=require(script.Parent:WaitForChild("MarketAmbience"))(workspace:WaitForChild("M06Blockout"))
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local PanMotion=require(script.Parent:WaitForChild("PanMotion"))
local SkyCamera=require(script.Parent:WaitForChild("SkyCamera"))
local stops: {[Model]: ()->()}={}
local covered: {[BasePart]: {count: number, original: number}}={}
local active: {[Model]: boolean} = {}
local Morph=require(script.Parent:WaitForChild("CritterMorph"))
-- Share of the flight spent climbing. The fall takes the rest, so total time and cooldown stay the same.
local RISE=.64
local CLOUD_FLOOR=Flip.SKY[3].Floor
local CLOUD_TUFTS={
	{offset=Vector3.new(2.62,.05,-.32),size=Vector3.new(3.55,3.1,3.0)},
	{offset=Vector3.new(4.43,.72,-.95),size=Vector3.new(3.6,3.5,3.42)},
	{offset=Vector3.new(5.4,-.64,-.2),size=Vector3.new(2.92,2.28,3.0)},
	{offset=Vector3.new(2.25,-.74,-.78),size=Vector3.new(1.9,1.68,1.85)},
}
local CREAM_ANGLES={.22,.58,.94,1.29,1.64,1.99,2.34,2.69,3.04}
local function present(event: any)
	local station, prize = event.Station, event.Reveal
	local camera = workspace.CurrentCamera
	if not station or not station.Parent or not camera or (camera.CFrame.Position-station.Position).Magnitude>95 then return end
	local owner=Players:GetPlayerByUserId(event.UserId)
	local ch=if owner then owner.Character else nil
	local root=if ch then ch:FindFirstChild("HumanoidRootPart") else nil
	if not ch or not root or not root:IsA("BasePart") then return end
	local model = Instance.new("Model")
	model.Name = "FlipArc"
	model:SetAttribute("Owner",event.UserId)
	model:SetAttribute("Pan",event.Pan)
	model:SetAttribute("Quality",event.Quality)
	local function piece(name: string, size: Vector3, colour: string, cf: CFrame, shape: Enum.PartType): Part
		local p = Instance.new("Part")
		p.Name,p.Size,p.CFrame,p.Color,p.Shape = name,size,cf,Color3.fromHex(colour),shape
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery = true,false,false,false
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
		return p
	end
	local base = station.CFrame * CFrame.new(if station.Name=="HomeGriddle" then .35 else -.35,1.15,0)
	local cake = piece("Pancake",Vector3.new(.28,2.1,2.1),if prize then "ffbe51" else "562b22",base*CFrame.Angles(0,0,math.pi/2),Enum.PartType.Cylinder)
	model.PrimaryPart = cake
	local art = station:FindFirstChild("Kitchen") or station.Parent:FindFirstChild("Kitchen")
	local rig=PanMotion(ch,event.Pan,base,workspace)
	local hidden: {BasePart} = {}
	if art then
		for _, part in art:GetDescendants() do
			if part:IsA("BasePart") and (part.Parent.Name=="Pancake" or part.Parent.Name:match("^Batter") or (rig and (part.Parent.Name=="Skillet" or part.Parent.Name=="Cobre" or part.Parent.Name=="Glaciar" or part.Name=="Ice"))) then
				local cover=covered[part] or {count=0,original=part.LocalTransparencyModifier}
				cover.count+=1
				covered[part]=cover
				part.LocalTransparencyModifier=1
				table.insert(hidden,part)
			end
		end
	end
	active[model]=true
	model.Parent=workspace
	local start = os.clock()
	local reduced = GuiService.ReducedMotionEnabled
	local director=if owner==player then SkyCamera(camera,root,event) else nil
	local duration=event.FlightTime
	local launch=Flip.PICKUP_TIME
	local landing=launch+duration
	local finish=landing+Flip.REVEAL_TIME
	local from=base.Position
	local trail: Trail?=nil
	local butter=piece("Pat",Vector3.new(.18,.5,.47),"fff49a",cake.CFrame*CFrame.new(.22,0,0),Enum.PartType.Block)
	local syrup=piece("Syrup",Vector3.new(.055,1.85,1.85),"ae4c0e",cake.CFrame*CFrame.new(.15,0,0),Enum.PartType.Cylinder)
	cake.Material=Enum.Material.Sand
	syrup.Material,syrup.Reflectance=Enum.Material.SmoothPlastic,.23
	local marks=if prize then Details.toast(model,syrup) else {}
	local offsets={}
	for i,mark in marks do offsets[i]=syrup.CFrame:ToObjectSpace(mark.CFrame) end
	local morph: ((Vector3,Camera,number,number,boolean)->())?=nil
	local wind: Attachment?=nil
	local pulses,pulsed,hushed=0,0,false
	local mine=event.UserId==player.UserId
	local revealed,flying=false,false
	local rise=if prize and not reduced then RISE else .5
	local canCoat=prize~=nil and not reduced and event.Height>=CLOUD_FLOOR
	local cloudContact=if canCoat then .5-.5*math.sqrt(1-CLOUD_FLOOR/event.Height) else math.huge
	local cloudParts: {Part}={}
	local creamParts: {Part}={}
	local cloudAxis=root.CFrame.RightVector*6.1-root.CFrame.LookVector*3.8
	local brushRotation=CFrame.lookAt(cloudAxis,Vector3.zero).Rotation
	local function clear()
		if not active[model] then return end
		active[model],stops[model]=nil,nil
		if director then director.clear() end
		if rig then rig.clear() end
		if wind then wind:Destroy() end
		for _,part in hidden do
			local cover=covered[part]
			cover.count-=1
			if cover.count==0 then
				covered[part]=nil
				if part.Parent then part.LocalTransparencyModifier=cover.original end
			end
		end
		model:Destroy()
	end
	stops[model]=clear
	local function animate()
		while active[model] and station.Parent and root.Parent and owner and owner.Character==ch and (station.Position-root.Position).Magnitude<16 do
			local t=os.clock()-start
			local after=t-landing
			local held=if rig then rig.pose(t,finish) else base
			if not flying then
				from=held.Position
				if t>=launch then
					flying=true
					trail=Effects.launch(cake,event,reduced)
					if prize and mine and not reduced and event.Height>=Flip.SKY[2].Floor then wind=Effects.wind(station) end
				end
			end
			-- clock runs evenly and times the morph. u is the position on the arc, with the peak at .5.
			local clock=math.clamp((t-launch)/duration,0,1)
			local u=if clock<rise then .5*clock/rise else .5+.5*(clock-rise)/(1-rise)
			if trail and u>.5 then trail.Enabled=false end
			local h=event.Height*4*u*(1-u)
			local visualHeight=if reduced then math.min(3,event.Height)*4*u*(1-u) else h
			local pos=from:Lerp(held.Position,u)+Vector3.yAxis*visualHeight
			if prize and (not reduced or after>=0) then
				pos+=Vector3.yAxis*1.32*math.clamp((clock-.84)/.16,0,1)
			end
			if wind then
				if u<.42 then
					wind.WorldCFrame=CFrame.new(pos+Vector3.yAxis*3.5)
				else
					wind:Destroy()
					wind=nil
				end
			end
			-- Rare and better: the ambience steps back just before the critter comes out.
			if prize and mine and not hushed and after>=-.2 and after<0 and Effects.isRare(prize.Rarity) then
				hushed=true
				Effects.hush()
			end
			if director then director.frame(t,u,pos,h,after) end
			if not prize and after>=0 and not revealed then
				revealed=true
				Effects.burst(event,pos,reduced)
			end
			if prize and after>=0 and not revealed then
				revealed=true
				cake.Transparency,butter.Transparency,syrup.Transparency=1,1,1
				if trail then trail.Enabled=false end
				Effects.burst(event,pos,reduced,Morph.LAND)
				model:SetAttribute("Reveal",prize.Id)
				model:SetAttribute("Rarity",prize.Rarity)
				model:SetAttribute("Skin",prize.Skin)
			end
			if prize and (revealed or (clock>=rise and not reduced)) then
				-- Keep the hidden rig out of the pan pickup and launch pivots.
				local share=math.clamp((clock-rise)/(1-rise),0,1)
				if not morph then
					pulses=Morph.pulses(duration*(1-rise))
					cake.Size=Vector3.new(.28,2.1,2.1)
				end
				local draw=morph or Morph.new(prize,cake,butter,syrup,pulses)
				morph=draw
				draw(pos,camera,share,after,reduced)
				local step=Morph.step(share,pulses)
				if step>pulsed and after<0 then
					pulsed=step
					Effects.pulse(event,step)
				end
				for i,mark in marks do
					mark.Transparency=syrup.Transparency
					mark.CFrame=syrup.CFrame*offsets[i]
				end
			else
				local spins=math.clamp(math.ceil(event.Height/35),1,5)
				local rotation=if u==0 or u==1 then held.Rotation else CFrame.Angles(if reduced then 0 else u*math.pi*2*spins,0,0)
				model:PivotTo(CFrame.new(pos)*rotation*CFrame.Angles(0,0,math.pi/2))
				if flying and prize and not reduced then
					-- Stretch off the pan, then settle back to a flat disk.
					local kick=math.exp(-(t-launch)*11)*math.cos((t-launch)*24)
					cake.Size=Vector3.new(.28*(1+.9*kick),2.1*(1-.14*kick),2.1*(1-.14*kick))
				end
			end
			if canCoat and flying then
				-- Place the tuft at the point where the pancake crosses the Clouds floor.
				local contact=from:Lerp(held.Position,cloudContact)+Vector3.yAxis*CLOUD_FLOOR
				local sinceContact=(clock-cloudContact*2*rise)*duration
				if sinceContact<=.52 and owner==player then
					local brush=CFrame.new(contact)*brushRotation
					local drift=math.max(0,sinceContact)
					for i,tuft in CLOUD_TUFTS do
						local puff=cloudParts[i]
						if not puff then
							puff=piece("CreamCloud",tuft.size,"fff3dd",brush,Enum.PartType.Ball)
							puff.Shape=Enum.PartType.Block
							puff.Size=tuft.size*Vector3.new(1,.84,1)
							local mesh=Instance.new("SpecialMesh")
							mesh.MeshType=Enum.MeshType.Sphere
							mesh.Parent=puff
							puff.CastShadow=false
							cloudParts[i]=puff
						end
						local offset=tuft.offset+Vector3.new(drift*(2+i*.36),-drift*1.1,0)
						puff.CFrame=brush*CFrame.new(offset)
						local baseAlpha=.035*i
						puff.Transparency=baseAlpha+(1-baseAlpha)*math.clamp((sinceContact-.16)/.36,0,1)
					end
				elseif #cloudParts>0 then
					for _,puff in cloudParts do puff:Destroy() end
					table.clear(cloudParts)
				end
				if sinceContact>=0 and cake.Transparency<1 then
					local spread=math.clamp(sinceContact/.10,0,1)
					for i,angle in CREAM_ANGLES do
						local dab=creamParts[i]
						if not dab then
							dab=piece("CreamCoating",Vector3.new(.57,.57,.54),if i%3==0 then "ffe6bb" else "fff8e8",cake.CFrame,Enum.PartType.Ball)
							dab.CastShadow=false
							creamParts[i]=dab
						end
						-- These dabs follow the spinning disk even while its shape changes.
						local rim=Vector3.new(cake.Size.X*.34,math.cos(angle)*cake.Size.Y*.465,math.sin(angle)*cake.Size.Z*.465)
						dab.CFrame=cake.CFrame*CFrame.new(rim)
						dab.Transparency=math.max(cake.Transparency,1-math.clamp(spread*2-(i-1)*.105,0,1))
					end
				elseif #creamParts>0 then
					for _,dab in creamParts do dab:Destroy() end
					table.clear(creamParts)
				end
			end
			if t>=finish then break end
			RunService.RenderStepped:Wait()
		end
	end
	local ok,err=pcall(animate)
	clear()
	if not ok then warn("Flip presentation: ",err) end
end
local travel=Effects.watchTravel()
local connection = remotes.FlipPresentation.OnClientEvent:Connect(present)
script.Destroying:Once(function()
	connection:Disconnect()
	travel:Disconnect()
	for _,stop in stops do stop() end
	cleanupAmbience()
end)

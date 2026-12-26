--!strict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Scenery=require(script.Parent:WaitForChild("SkyScenery"))
local Audio=require(script.Parent:WaitForChild("MarketAudio"))
local Effects=require(script.Parent:WaitForChild("FlipEffects"))
local Flip=require(RS.Shared.FlipContract)
local GuiService=game:GetService("GuiService")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local function smooth(x: number): number
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end

return function(camera: Camera, root: BasePart, event: any)
	local player=Players.LocalPlayer
	local origin,focus,kind,fov=camera.CFrame,camera.Focus,camera.CameraType,camera.FieldOfView
	local track=not GuiService.ReducedMotionEnabled and kind==Enum.CameraType.Custom and not game:GetService("VRService").VREnabled
	local gui=Instance.new("ScreenGui")
	gui.Name,gui.DisplayOrder,gui.ResetOnSpawn="SkyMeter",5,false
	local old=player:WaitForChild("PlayerGui"):FindFirstChild("SkyMeter")
	if old then old:Destroy() end
	local label=Instance.new("TextLabel")
	label.AnchorPoint,label.Position=Vector2.new(.5,1),UDim2.new(.5,0,1,-18)
	label.Size,label.BackgroundColor3=UDim2.new(.51,0,0,62),Color3.fromHex("4b2728")
	label.Font,label.TextColor3,label.TextSize=Enum.Font.FredokaOne,Color3.fromHex("fff1be"),21
	label.RichText=true
	local corner=Instance.new("UICorner")
	corner.CornerRadius,corner.Parent=UDim.new(0,16),label
	local stroke=Instance.new("UIStroke")
	stroke.ApplyStrokeMode,stroke.Thickness,stroke.Color=Enum.ApplyStrokeMode.Border,3,Color3.fromHex("ffcf5a")
	stroke.Parent=label
	local limit=Instance.new("UISizeConstraint")
	limit.MaxSize,limit.Parent=Vector2.new(368,68),label
	label.Parent=gui
	gui.Parent=player:WaitForChild("PlayerGui")
	if gui.AbsoluteSize.X<490 then
		label.Size,label.Position,label.TextSize=UDim2.new(.9,0,0,64),UDim2.new(.5,0,1,-120),18
	end
	local peak,last=0,0
	local startRoot=root.CFrame
	local scenery=if track and event.Height>=Flip.SKY[2].Floor then Scenery(startRoot,event.Height,event.Zone) else nil
	local light=Instance.new("ColorCorrectionEffect")
	light.Name="SkyGrade"
	if scenery then light.Parent=camera end
	local dawn=Color3.fromHex(if event.Zone=="DessertBar" then "ffdaea" elseif event.Zone=="Brunch" then "e3ffe5" else "ffebce")
	local skyColor=Color3.fromHex(if event.Zone=="DessertBar" then "ffe8fc" elseif event.Zone=="Brunch" then "d8fff8" else "e3f6ff")
	local cue=1
	local hidden: {[BasePart]: number}={}
	local trail=workspace.M06Blockout:FindFirstChild("BreakfastTrail")
	if scenery and trail and event.Height>=Flip.SKY[3].Floor then
		for _,cloud in trail:GetChildren() do
			if cloud.Name~="Cloud" then continue end
			for _,p in cloud:GetChildren() do
				if p:IsA("BasePart") and (p.Position-root.Position).Magnitude<65 then
					hidden[p]=p.LocalTransparencyModifier
					p.LocalTransparencyModifier=1
				end
			end
		end
	end
	local right=startRoot.RightVector
	local look=startRoot.LookVector
	local launchEye=startRoot:PointToWorldSpace(Vector3.new(7,2,3))
	local displayedPeak,named=-1,false
	-- Never name the critter before it comes out (see CritterMorph).
	local reduced=GuiService.ReducedMotionEnabled
	local nameAt=Flip.PICKUP_TIME+event.FlightTime+(if reduced then 0 else .12)
	-- Rare and better: dim the map and the sky behind the critter, so it stands out without dimming it.
	-- The stall is too close to the pan for a wall to fit between them, so a highlight tints the map
	-- by depth and the wall stays far back for the sky, just before the map fog (130) would hide it.
	local prize=event.Reveal
	local shade: Part?,shadeInk: Frame?,mapShade: Highlight?=nil,nil,nil
	if track and prize and (prize.Rarity=="Rare" or prize.Rarity=="Mythic" or prize.Rarity=="Secret") then
		local wall=Instance.new("Part")
		wall.Name,wall.Transparency="RevealShade",1
		wall.Anchored,wall.CanCollide,wall.CanTouch,wall.CanQuery,wall.CastShadow=true,false,false,false,false
		local face=Instance.new("SurfaceGui")
		face.Face,face.CanvasSize,face.LightInfluence=Enum.NormalId.Back,Vector2.new(200,200),0
		local ink=Instance.new("Frame")
		ink.Size,ink.BorderSizePixel=UDim2.fromScale(1,1),0
		ink.BackgroundColor3,ink.BackgroundTransparency=Color3.fromHex("1b1033"),1
		ink.Parent=face
		face.Parent=wall
		wall.Parent=workspace
		local tint=Instance.new("Highlight")
		tint.Name,tint.DepthMode="RevealMapShade",Enum.HighlightDepthMode.Occluded
		tint.FillColor,tint.FillTransparency,tint.OutlineTransparency=ink.BackgroundColor3,1,1
		tint.Enabled,tint.Adornee=false,workspace.M06Blockout
		tint.Parent=wall
		shade,shadeInk,mapShade=wall,ink,tint
	end
	local function updateShade(after: number)
		if not shade or not shadeInk or not mapShade then return end
		local amount=smooth((after+.12)/.16)*(1-smooth((after-.5)/.25))
		shadeInk.BackgroundTransparency=1-.66*amount
		mapShade.FillTransparency=1-.56*amount
		mapShade.Enabled=amount>0
		if amount==0 then return end
		local depth=120
		local tall=2.2*depth*math.tan(math.rad(camera.FieldOfView/2))
		local view=camera.ViewportSize
		shade.Size=Vector3.new(math.min(2048,tall*view.X/view.Y),tall,.05)
		shade.CFrame=camera.CFrame*CFrame.new(0,0,-depth)
	end
	local function updateMeter()
		local band=Flip.BandAt(peak)
		local sky=Flip.SKY[band]
		local nextLayer=Flip.SKY[band+1]
		if band~=last then
			last=band
			if track and band>1 then
				stroke.Thickness=6
				TweenService:Create(stroke,TweenInfo.new(.22),{Thickness=3}):Play()
			end
			stroke.Color=Color3.fromHex(sky.Color)
		end
		local nextText=if nextLayer then "Next: "..nextLayer.Name.." at "..nextLayer.Floor.." studs" else "All species in reach"
		if named then
			local c=event.Reveal
			local rarity=Effects.RarityColors[c.Rarity] or "ffdc71"
			stroke.Color=Color3.fromHex(rarity)
			if not reduced then
				stroke.Thickness=7
				TweenService:Create(stroke,TweenInfo.new(.3),{Thickness=4}):Play()
			end
			label.Text=string.format("<font size='%d'>%s • <font color='#%s'>%s</font></font>\n<font size='15'>%s  /  %s   •   %d studs</font>",label.TextSize+2,c.Id,rarity,c.Rarity,c.Size,c.Skin,event.Height)
		elseif event.Band==0 then
			label.Text="Burnt!\n<font size='15'>Try the green zone</font>"
		else
			label.Text=string.format("<font color='#%s'>%s</font>   %d studs\n<font size='14'>%s  •  %s</font>",sky.Color,sky.Name,peak,event.Quality,nextText)
		end
	end
	local function frame(t: number, u: number, pos: Vector3, height: number, after: number)
		peak=if u>=.5 then event.Height else math.max(peak,math.round(height))
		if scenery then
			local high=smooth((height-42)/18)
			local warmth=smooth((height-7)/10)*(1-smooth((height-75)/24))
			light.TintColor=Color3.new(1,1,1):Lerp(dawn:Lerp(skyColor,high),warmth)
			light.Brightness=.035*high*warmth
			local crossing=Flip.BandAt(math.min(event.Height,height+4))
			if event.Height>=Flip.SKY[3].Floor and crossing>cue and crossing<=3 and u<=.5 then
				cue=crossing
				Audio.hit(event.Station,if cue==2 then "Air" else "Good",if cue==2 then 1.42 else 1.65,true)
			end
		end
		local naming=event.Reveal~=nil and t>=nameAt
		if peak~=displayedPeak or naming~=named then
			displayedPeak,named=peak,naming
			updateMeter()
		end
		if not track then return end
		if workspace.CurrentCamera~=camera or (camera.CameraType~=Enum.CameraType.Scriptable and camera.CameraType~=kind) then return end
		camera.CameraType=Enum.CameraType.Scriptable
		local blend=smooth(t/.32)*(1-smooth((after-.42)/.4))
		local follow=smooth(height/10)
		local eye=launchEye:Lerp(pos+right*6.1-look*3.8+Vector3.yAxis*(.9+u*2.4-2.5*smooth(height/110)),follow)
		local target=(startRoot.Position+right+look*1.6):Lerp(pos,math.max(.45+.55*follow,.85*smooth((u-.9)/.1)))
		camera.CFrame=origin:Lerp(CFrame.lookAt(eye,target),blend)
		camera.Focus=focus:Lerp(CFrame.new(target),blend)
		camera.FieldOfView=fov+(6*math.sin(math.pi*u)-8)*blend
		updateShade(after)
	end
	local function clear()
		if track and camera.CameraType==Enum.CameraType.Scriptable then
			camera.CFrame,camera.Focus,camera.FieldOfView=origin,focus,fov
			camera.CameraType=kind
		end
		light:Destroy()
		if shade then shade:Destroy() end
		if scenery then scenery:Destroy() end
		for p,value in hidden do if p.Parent then p.LocalTransparencyModifier=value end end
		-- The name now comes later, so leave it up a moment, clear of the timing bar.
		if named and root.Parent then
			label.AnchorPoint,label.Position=Vector2.new(.5,0),UDim2.fromScale(.5,.16)
			Debris:AddItem(gui,.9)
		else
			gui:Destroy()
		end
	end
	return {frame=frame,clear=clear}
end

--!strict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Scenery=require(script.Parent:WaitForChild("SkyScenery"))
local Audio=require(script.Parent:WaitForChild("MarketAudio"))
local Flip=require(RS.Shared.FlipContract)
local GuiService=game:GetService("GuiService")
local TweenService=game:GetService("TweenService")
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
	local scenery=if track and event.Height>=Flip.SKY[2].Floor then Scenery(startRoot,event.Height) else nil
	local light=Instance.new("ColorCorrectionEffect")
	light.Name="SkyGrade"
	if scenery then light.Parent=camera end
	local cue=1
	local hidden: {[BasePart]: number}={}
	local trail=workspace.M06Blockout:FindFirstChild("BreakfastTrail")
	if scenery and trail then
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
	local displayedPeak,landed=-1,false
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
		local nextText=if nextLayer then Flip.CRITTER_POOL[band+1].Id.." at "..nextLayer.Floor.." studs" else "All species in reach"
		if landed and event.Reveal then
			local c=event.Reveal
			label.Text=string.format("%s • %s\n<font size='14'>%s  /  %s   •   %d studs</font>",c.Id,c.Rarity,c.Size,c.Skin,event.Height)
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
			light.TintColor=Color3.new(1,1,1):Lerp(Color3.fromHex("ffebce"):Lerp(Color3.fromHex("e3f6ff"),high),warmth)
			light.Brightness=.035*high*warmth
			local crossing=Flip.BandAt(math.min(event.Height,height+4))
			if crossing>cue and crossing<=3 and u<=.5 then
				cue=crossing
				Audio.hit(event.Station,if cue==2 then "Air" else "Good",if cue==2 then 1.42 else 1.65,true)
			end
		end
		if peak~=displayedPeak or (after>=0 and not landed) then
			displayedPeak,landed=peak,after>=0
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
	end
	local function clear()
		if track and camera.CameraType==Enum.CameraType.Scriptable then
			camera.CFrame,camera.Focus,camera.FieldOfView=origin,focus,fov
			camera.CameraType=kind
		end
		light:Destroy()
		if scenery then scenery:Destroy() end
		for p,value in hidden do if p.Parent then p.LocalTransparencyModifier=value end end
		gui:Destroy()
	end
	return {frame=frame,clear=clear}
end

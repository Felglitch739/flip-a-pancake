--!strict
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local Audio=require(script.Parent:WaitForChild("MarketAudio"))
local function mist(where: BasePart, offset: Vector3, stove: boolean): Attachment
	local nozzle=Instance.new("Attachment")
	nozzle.Name,nozzle.Position="WarmAir",offset
	local vapor=Instance.new("ParticleEmitter")
	vapor.Name,vapor.Texture="Steam","rbxasset://textures/particles/smoke_main.dds"
	vapor.LightInfluence,vapor.LightEmission=.12,.28
	vapor.Size=NumberSequence.new(.24,if stove then 1.5 else 3.7)
	vapor.Transparency=NumberSequence.new({
		NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.28,if stove then .64 else .48),NumberSequenceKeypoint.new(1,1),
	})
	vapor.Speed,vapor.Rate=NumberRange.new(1.4,2.5),if stove then 4 else 2
	vapor.Lifetime=if stove then NumberRange.new(.7,1.2) else NumberRange.new(2,3.5)
	vapor.Acceleration=Vector3.new(if stove then .7 else 1.45,.5,0)
	vapor.RotSpeed=NumberRange.new(-45,45)
	vapor.Enabled=false
	vapor.Parent=nozzle
	nozzle.Parent=where
	return nozzle
end

return function(map: Model)
	local steam: {[BasePart]: Attachment}={}
	local sway: {[BasePart]: CFrame}={}
	local function add(p: Instance)
		if not p:IsA("BasePart") then return end
		if p.Name:match("^PublicGriddle%d+$") or p.Name=="HomeGriddle" then
			if p.Name=="HomeGriddle" and not p.Parent:FindFirstChild("Kitchen") then return end
			Audio.bind(p,"Sizzle")
			steam[p]=mist(p,Vector3.new(if p.Name=="HomeGriddle" then .3 else -.3,1.37,0),true)
		elseif p.Name=="Cap" and p.Parent.Name=="Cottage" then
			steam[p]=mist(p,Vector3.new(0,.25,0),false)
		elseif p.Name=="Valance" or p.Name=="Pennant" then
			sway[p]=p.CFrame
		elseif p.Name=="Lookout" or (p.Name=="Soil" and math.abs(p.Position.X+91)<1) or p.Name=="PlazaSpawn" then
			Audio.bind(p,"Birds")
		end
	end
	local function remove(p: Instance)
		if not p:IsA("BasePart") then return end
		Audio.unbind(p)
		if steam[p] then steam[p]:Destroy(); steam[p]=nil end
		sway[p]=nil
	end
	local added=map.DescendantAdded:Connect(function(item)
		if item.Name=="Kitchen" and item.Parent:IsA("Model") then
			local home=item.Parent:FindFirstChild("HomeGriddle")
			if home then add(home) end
		else add(item) end
	end)
	local removed=map.DescendantRemoving:Connect(function(item)
		if item.Name=="Kitchen" and item.Parent and item.Parent:IsA("Model") then
			local home=item.Parent:FindFirstChild("HomeGriddle")
			if home then remove(home) end
		else remove(item) end
	end)
	for _,p in map:GetDescendants() do add(p) end
	local elapsed,check=0,0
	local tickConnection=RunService.Heartbeat:Connect(function(dt)
		elapsed+=dt
		check+=dt
		if elapsed<.05 or not workspace.CurrentCamera then return end
		elapsed=0
		local eye=workspace.CurrentCamera.CFrame.Position
		local reduced=GuiService.ReducedMotionEnabled
		if check>.3 then
			check=0
			for p,a in steam do
				local emitter=a:FindFirstChildOfClass("ParticleEmitter")
				if emitter then emitter.Enabled=not reduced and (p.Position-eye).Magnitude<80 end
			end
		end
		if reduced then return end
		local t=os.clock()*2.7
		for p,cf in sway do
			if (cf.Position-eye).Magnitude<65 then
				p.CFrame=cf*CFrame.Angles(0,.105*math.sin(t+cf.X*.57),0)
			end
		end
	end)
	return function()
		tickConnection:Disconnect()
		added:Disconnect()
		removed:Disconnect()
		for p in steam do remove(p) end
		for p,cf in sway do p.CFrame=cf end
		Audio.destroy()
	end
end

--!strict
local kit = game:GetService("ServerStorage"):WaitForChild("PlotKit")
local Kit = {}
local V, C = Vector3.new, CFrame.new

function Kit.place(root: Model, template: string, cf: CFrame, tint: Color3?, scale: number?): Model
	local asset = (kit:FindFirstChild(template) :: Model):Clone()
	for _, p in asset:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local factor = scale or 1
		p.Size *= factor
		p.CFrame = cf * CFrame.new(p.Position * factor) * p.CFrame.Rotation
		if tint and (p.Name=="Banner" or p.Name=="Roof" or p.Name=="Crown" or p.Name=="Fruit" or p.Name=="Enamel") then p.Color=tint end
		if p.Name=="Post" or p.Name=="Trunk" or p.Name=="Pillar" or p.Name=="Door" then p.Material=Enum.Material.Wood end
		if p.Name=="Light" or p.Name=="Window" then p.Material=Enum.Material.Neon end
		if template=="Route" then
			p.CFrame *= CFrame.Angles(0,if (cf:PointToObjectSpace(p.Position)).X>0 then -.48 else .48,0)
		end
	end
	asset.Parent=root
	return asset
end

function Kit.sign(target: BasePart, caption: string)
	local surface = Instance.new("SurfaceGui")
	surface.Face, surface.CanvasSize = Enum.NormalId.Back, Vector2.new(math.round(180*target.Size.X/target.Size.Y),180)
	surface.LightInfluence, surface.MaxDistance = 0, 125
	local txt = Instance.new("TextLabel")
	txt.Size, txt.BackgroundTransparency = UDim2.fromScale(.98,.96),1
	txt.Position = UDim2.fromScale(.01,.02)
	txt.Text, txt.TextScaled, txt.Font = caption,true,Enum.Font.FredokaOne
	txt.TextColor3 = Color3.fromHex("512720")
	txt.Parent = surface
	surface.Parent = target
end


function Kit.part(root: Instance, name: string, at: CFrame, size: Vector3, hex: string, shape: Enum.PartType?, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Color = name, true, Color3.fromHex(hex)
	p.Shape, p.Size, p.CFrame = shape or Enum.PartType.Block, size, at
	p.CanCollide, p.CanTouch, p.CanQuery = solid==true, false, solid==true
	p.Material = if name=="Timber" or name=="Deck" then Enum.Material.Wood else Enum.Material.SmoothPlastic
	p.Parent = root
	return p
end

function Kit.lamp(p: BasePart, brightness: number, range: number)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = Color3.fromHex("ffdc98"), brightness, range
	light.Parent = p
end

function Kit.board(root: Model, at: CFrame, text: string, width: number, color: string)
	Kit.part(root,"Timber",at*C(0,-1.7,-.12), V(.38,3.6,.45),"994728")
	Kit.part(root,"Frame",at,V(width+.4,2,.4),"883e24")
	Kit.sign(Kit.part(root,"Sign",at*C(0,0,.22),V(width,1.6,.12),color),text)
end

function Kit.crate(root: Model, at: CFrame, fruit: string)
	Kit.part(root,"Timber",at*C(0,.57,0),V(2.9,1.12,2),"b96338")
	for _,y in {.21,.99} do Kit.part(root,"Timber",at*C(0,y,0),V(3.1,.28,2.14),"f3ab58") end
	for i=-1,1 do
		for _,s in {-1,1} do
			local cf=at*C(i*.87,1.2+.11*((s+i)%2),s*.42)
			Kit.part(root,"Fruit",cf,V(.9,.9,.9),fruit,Enum.PartType.Ball)
			Kit.part(root,"Leaf",cf*C(.12,.44,0)*CFrame.Angles(0,0,.45),V(.46,.16,.27),"6bb531",Enum.PartType.Ball)
		end
	end
end
return Kit

--!strict
-- Local decorations. The anchor owns its embellishments for streaming and cleanup.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local Details = {}

local function shape(parent: Instance, name: string, cf: CFrame, size: Vector3, color: string, oval: boolean?): Part
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size, p.Color = name, cf, size, Color3.fromHex(color)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	if oval then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = parent
	return p
end

-- The pan uses a cylinder with its X axis pointing up.
local spots = {
	V(.53,.12,.32), V(-.57,.29,.26), V(.12,-.68,.29), V(-.3,-.44,.17),
	V(.36,.54,.18), V(-.58,-.15,.13), V(-.06,.72,.12),
}
function Details.toast(parent: Instance, syrup: BasePart): {Part}
	local pieces = {}
	for i,spot in spots do
		local cf = syrup.CFrame*C(syrup.Size.X/2+.006,spot.X,spot.Y)
		local mark = shape(parent,"Caramel",cf,V(.018,spot.Z,spot.Z),if i%2==1 then "ed9837" else "ffbc52")
		mark.Shape = Enum.PartType.Cylinder
		table.insert(pieces,mark)
	end
	return pieces
end

local function blossoms(root: Model, cf: CFrame, side: number)
	for i=1,2 do
		local at = cf*C(side*(5.45+i*.47),.41,-1.02+i*.21)
		shape(root,"Stone",at*C(.32,-.17,.08),V(.71,.37,.55),"ac8071",true)
		shape(root,"Leaf",at*A(0,.28,.35*side),V(1.23,.32,.65),"58983b",true)
		for petal=1,5 do
			local angle = math.pi*2*petal/5
			shape(root,"Petal",at*C(.203*math.sin(angle),.24+.184*math.cos(angle),.17),
				V(.29,.29,.21),if i==1 then "fff3bb" else "ff8269",true)
		end
		shape(root,"Pollen",at*C(0,.245,.265),V(.26,.26,.16),"ffac22",true)
	end
end

function Details.stall(station: BasePart): Model
	local root = Instance.new("Model")
	root.Name = "BreakfastFinishes"
	local cf = station.CFrame*C(0,-1,0)
	local stack = cf*C(0,3.94,-5.2)
	shape(root,"Maple",stack,V(2.62,.17,2.62),"86300f",true).Reflectance=.09
	for j,length in {.52,.94,.34,.76,.43} do
		local edge = stack*A(0,(j-3)*.55,0)*C(0,0,1.266)
		shape(root,"Maple",edge*C(0,-length*.43,0),V(.25,length+.16,.22),"95380d",true).Reflectance=.1
		shape(root,"Glint",edge*C(-.045,-length*.66,.1),V(.05,.14,.028),"ffc25d",true)
	end
	for _,side in {-1,1} do
		blossoms(root,cf,side)
		local crate = cf*C(side*6.6,.62,-1.51)
		for _,post in {-1,1} do
			local corner = crate*C(post*1.29,0,0)
			shape(root,"Brace",corner,V(.24,1.12,.12),"a76237").Material=Enum.Material.Wood
			shape(root,"Rivet",corner*C(0,.31,.075),V(.104,.104,.051),"4f3231",true)
		end
		local label = cf*C(side*3.75,3.05,-4.56)
		shape(root,"Stamp",label*C(0,0,.055)*A(0,0,.78),V(.21,.21,.05),"ffbf4f")
		local sign = cf*C(side*3.94,8.4,-1.07)
		for j=0,2 do
			shape(root,"Flapjack",sign*C(0,(j-1)*.201,0),V(1.09,.27,.21),if j==2 then "e89031" else "aa4b1c",true)
		end
		shape(root,"Butter",sign*C(.05,.397,0)*A(0,0,-.19),V(.39,.19,.21),"ffca35")
	end
	root.Parent=station
	return root
end

-- Restyle existing skyline puffs without resizing world parts or changing their hitboxes.
function Details.cloud(p: BasePart): () -> ()
	local original = p.Transparency
	local layer = math.clamp(math.round((p.Position.Y-37)/9),0,2)
	local core = p.Size.X==13 or p.Size.X>17
	local profile = math.sin(p.Position.X*.19)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = V(1.23+.18*profile,(if core then .69 else .53)+.13*profile,.82)
	mesh.Offset = V(0,profile*.73,0)
	mesh.Parent = p
	p.Transparency = .025+layer*.105+(if core then 0 else .06)
	return function()
		mesh:Destroy()
		p.Transparency = original
	end
end

return Details

--!strict
-- Local parallax layers, positioned behind the flight path. No colliders or world triggers.
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local Flip=require(game:GetService("ReplicatedStorage").Shared.FlipContract)

-- Apron stripe, waffle, cloud, dusk, starlight and crest.
local palettes: {[string]: {string}}={
	Breakfast={"f24a38","e38c37","ffedcd","5a94ef","292153","ffcc4c"},
	Brunch={"1fbb84","9ec53f","e3fff3","199fb8","112f55","b9ff74"},
	DessertBar={"ed4a95","9c4845","ffd1e6","af7ade","4c174d","ffa2d6"},
}
return function(root: CFrame, peak: number, zone: string?)
	local palette=palettes[zone or "Breakfast"] or palettes.Breakfast
	local clouds=peak>=Flip.SKY[3].Floor
	local scene=Instance.new("Model")
	scene.Name="SkyScenery"
	local view=CFrame.lookAt(root.Position,root.Position-root.RightVector*6.1+root.LookVector*3.8)
	local function part(at: CFrame,size: Vector3,hex: string,shape: Enum.PartType): Part
		local p=Instance.new("Part")
		p.Shape,p.CFrame,p.Size,p.Color=shape,at,size,Color3.fromHex(hex)
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.Material=Enum.Material.SmoothPlastic
		p.Parent=scene
		return p
	end
	local rng=Random.new(233)
	local function block(cf: CFrame,size: Vector3,color: string,material: Enum.Material)
		part(cf,size,color,Enum.PartType.Block).Material=material
	end
	local function cream(cf: CFrame, scale: number, opacity: number)
		-- Flat shaded base, lifted curls and a smaller trailing wisp.
		local function puff(offset: Vector3, size: Vector3, tint: string, alpha: number)
			local p=part(cf*C(offset*scale),size*scale,tint,Enum.PartType.Block)
			local mesh=Instance.new("SpecialMesh")
			mesh.MeshType=Enum.MeshType.Sphere
			mesh.Parent=p
			p.Transparency=math.clamp(1-opacity+alpha,0,1)
		end
		puff(V(0,-.47,0),V(8.6,1.78,3.95),"e3d8ee",.1)
		puff(V(-1.8,.22,0),V(4.36,2.28,3.41),palette[3],.035)
		puff(V(.55,.65,.15),V(4.3,3.45,3.72),"fff9ee",0)
		puff(V(2.94,.06,.09),V(3.18,1.91,2.83),palette[3],.085)
	end
	local bread=Enum.Material.Sand
	-- The grip sits about four studs to camera-right of the root.
	local lane=view*C(4,1,0)
	-- Striped festival balloons above the real roofs. Leave the throw lane clear.
	local function balloon(cf: CFrame,k: number)
		for i,d in {2.33,3.88,5.09,5.58,5.27,4.03,2.3} do
			local color=if i==4 then palette[6] elseif i==2 or i==6 then "fff2d1" else palette[1]
			part(cf*C(0,(i-4)*.78*k,0)*A(0,0,math.pi/2),V(.799,d,d)*k,color,Enum.PartType.Cylinder)
		end
		for _,s in {-1,1} do
			block(cf*C(s*.74*k,-3.47*k,0)*A(0,0,-s*.149),V(.086,2.29,.086)*k,"824127",Enum.Material.Wood)
		end
		block(cf*C(0,-4.92*k,0),V(1.75,1.24,1.47)*k,"b45723",Enum.Material.WoodPlanks)
		block(cf*C(0,-4.36*k,0),V(1.99,.292,1.633)*k,palette[6],Enum.Material.SmoothPlastic)
	end
	balloon(lane*C(-10.6,32,-13)*A(0,.23,-.15),.934)
	balloon(lane*C(16.7,42,-20)*A(0,-.13,.173),1.36)
	if not clouds then scene.Parent=workspace return scene end
	for _,side in {-1,1} do
		local deck=lane*C(side*9.25,if side<0 then 62 else 68,-8)*A(.38,side*.34,side*.09)
		block(deck,V(9,1.45,9),"a94917",bread)
		block(deck*C(0,.53,0),V(9.1,.72,9.1),palette[2],bread)
		for j=-2,2 do
			local edge=if math.abs(j)==2 then "f2a039" else palette[6]
			block(deck*C(j*2.14,1,0),V(.49,.53,9.06),edge,bread)
			block(deck*C(0,1,j*2.14),V(9.06,.54,.49),edge,bread)
		end
		cream(deck*C(0,-1.5,0),1.45,.98)
		cream(deck*C(side*2,2.3,-2),.68,.97)
		block(deck*C(0,1.64,-1)*A(0,.4,0),V(2,.76,1.9),palette[6],bread)
	end
	for i=1,12 do
		local layer=(i-1)%3+1
		local x=(if i%2==0 then -1 else 1)*rng:NextNumber(10,32)
		local cf=view*C(x,24+i*4.85,-(10+layer*7))*A(0,rng:NextNumber(-.5,.5),rng:NextNumber(-.12,.12))
		cream(cf,({.94,1.51,2.36})[layer],({.93,.76,.54})[layer])
	end
	-- The darkening sky and the pancake planet only enter view on high launches.
	do
		local top=math.clamp(peak+125,260,1950)
		local horizon=view*C(0,85+top/2,-54)
		local backdrop=part(horizon,V(360,top,.2),"211654",Enum.PartType.Block)
		backdrop.Transparency=1
		local sky=Instance.new("SurfaceGui")
		sky.Face,sky.CanvasSize,sky.LightInfluence=Enum.NormalId.Back,Vector2.new(1200,1100),0
		local canvas=Instance.new("Frame")
		canvas.Size,canvas.BackgroundColor3,canvas.BorderSizePixel=UDim2.fromScale(1,1),Color3.new(1,1,1),0
		local grad=Instance.new("UIGradient")
		grad.Rotation=90
		grad.Color=ColorSequence.new({
			ColorSequenceKeypoint.new(0,Color3.fromHex(palette[5]):Lerp(Color3.fromHex("100c30"),.42)),
			ColorSequenceKeypoint.new(1-129/top,Color3.fromHex(palette[5])),
			ColorSequenceKeypoint.new(1-83/top,Color3.fromHex(palette[4])),
			ColorSequenceKeypoint.new(1,Color3.fromHex(palette[3])),
		})
		grad.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1-114/top,0),NumberSequenceKeypoint.new(1-70/top,.39),NumberSequenceKeypoint.new(1-24/top,1),NumberSequenceKeypoint.new(1,1)})
		grad.Parent=canvas
		canvas.Parent=sky
		sky.Parent=backdrop
		if peak<95 then scene.Parent=workspace return scene end
		for i=1,100 do
			local d=rng:NextNumber(.09,.54)
			local cf=view*C(rng:NextNumber(-45,45),rng:NextNumber(99,math.max(peak+18,165)),-rng:NextNumber(22,50))
			part(cf*A(0,0,.78),V(d,d,.08),if i%3==0 then "ffcf59" else "eaddff",Enum.PartType.Block).Material=Enum.Material.Neon
		end
		-- Four-point sugar stars and the tail of a distant comet.
		for i=1,8 do
			local at=view*C((if i%2==0 then 1 else -1)*(13+i*2.87),123+i*5.36,-31)
			for j=0,1 do
				block(at*A(0,0,math.pi*j/2),V(.22,if j==0 then 2.64 else 1.84,.13),palette[6],Enum.Material.Neon)
			end
		end
		local comet=lane*C(14,143,-18)*A(0,0,.44)
		part(comet,V(2.214,2.214,2.214),palette[6],Enum.PartType.Ball).Material=Enum.Material.Neon
		for i=-1,1 do
			local d=if i==0 then 15.14 else 8.57
			local ribbon=part(comet*C(d*.5,i*.56,0),V(d,.19,.127),if i==0 then "fff4d8" else palette[6],Enum.PartType.Block)
			ribbon.Material,ribbon.Transparency=Enum.Material.Neon,if i==0 then .231 else .54
		end
		local orbit=view*C(-17,145,-22)*A(0,0,.31)
		for i=0,2 do
			part(orbit*C(0,i*1.85,0)*A(0,0,math.pi/2),V(1.86,12,12),if i%2==0 then "e68331" else "ffc663",Enum.PartType.Cylinder)
		end
		part(orbit*C(0,4.62,0)*A(0,0,math.pi/2),V(.35,11.6,11.6),"974422",Enum.PartType.Cylinder)
		part(orbit*C(0,5.27,0),V(3,1,3),"fff187",Enum.PartType.Block)
		for i=1,26 do
			part(orbit*A(0,i*math.pi/13,0)*C(9,1.1,0),V(.44,.44,.44),palette[6],Enum.PartType.Ball).Material=Enum.Material.Neon
		end
	end
	scene.Parent=workspace
	return scene
end

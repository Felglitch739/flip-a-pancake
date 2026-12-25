--!strict
-- Local parallax layers, positioned behind the flight path. No colliders or world triggers.
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
return function(root: CFrame, peak: number)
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
	local function cream(cf: CFrame,scale: number)
		for j=-1,1 do
			local d=if j==0 then 4.8 else 3.3
			part(cf*C(j*2.1*scale,(1-math.abs(j))*.68*scale,0),V(d,d*.8,d)*scale,
				if j==0 then "fffdf1" else "ffeede",Enum.PartType.Ball)
		end
	end
	local wood,clay,bread=Enum.Material.Wood,Enum.Material.Concrete,Enum.Material.Sand
	-- The grip sits about four studs to camera-right of the root.
	local lane=view*C(4,1,0)
	for _,side in {-1,1} do
		local roof=lane*C(side*8,if side<0 then 16 else 21,-6)*A(0,-side*.32,0)
		block(roof*C(0,-2,0),V(10,4,6),"e3a665",wood)
		for j=-1,1 do
			block(roof*C(j*4,-2,3),V(.42,4,.46),"743934",wood)
		end
		block(roof*C(0,-.5,3.3),V(11,.55,.58),"7d4231",wood)
		for j=-1,1 do
			block(roof*C(j*3,-1.35,3.5)*A(0,0,.73),V(.33,2.45,.38),"9c552a",wood)
		end
		local slope=roof*A(.46,0,0)
		for row=0,3 do
			for j=-3,3 do
				local tile=slope*C(j*1.53,1.5+.09*row,3.36-2*row)
				block(tile,V(1.49,.32,2.24),if (j+row)%3==0 then "ed7640" else "c54b35",clay)
				part(tile*C(0,0,1.1),V(1.49,.32,.32),"f58a55",Enum.PartType.Cylinder).Material=clay
			end
		end
		local stack=roof*C(-side*2.5,3,0)
		block(stack,V(1.6,4,1.6),"9c4332",clay)
		block(stack*C(0,2,0),V(2,.55,2),"ffd298",clay)
		cream(stack*C(.4,3.8,0),.48)
		local line=lane*C(side*5,18+side*1.7,1)*A(0,0,.32*side)
		block(line,V(6,.06,.06),"693835",wood)
		for j=-1,1 do
			block(line*C(j*1.64,-.56,0)*A(0,0,.78),V(.89,.89,.09),
				({"ff5163","ffda55","23bfba"})[j+2],Enum.Material.SmoothPlastic)
		end
		if peak<48 then continue end
		cream(lane*C(side*6.25,55+side*1.5,1),.86)
		local deck=lane*C(side*8,if side<0 then 61 else 66,-6)*A(.38,side*.34,side*.09)
		block(deck,V(9,1.45,9),"a94917",bread)
		block(deck*C(0,.53,0),V(9.1,.72,9.1),"e68a29",bread)
		for j=-2,2 do
			local edge=if math.abs(j)==2 then "f2a039" else "ffce66"
			block(deck*C(j*2.14,1,0),V(.49,.53,9.06),edge,bread)
			block(deck*C(0,1,j*2.14),V(9.06,.54,.49),edge,bread)
		end
		cream(deck*C(0,-1.5,0),1.45)
		cream(deck*C(side*2,2.3,-2),.68)
		block(deck*C(0,1.64,-1)*A(0,.4,0),V(2,.76,1.9),"fff285",bread)
	end
	for i=1,14 do
		local x=(if i%2==0 then -1 else 1)*rng:NextNumber(11,35)
		local cf=view*C(x,24+i*4,-rng:NextNumber(13,34))
		for j=-1,1 do
			part(cf*C(j*4.5,if j==0 then 1.5 else 0,0),V(9,7,8),if i%2==0 then "fff3ec" else "eefbff",Enum.PartType.Ball)
		end
	end
	-- The darkening sky and the pancake planet only enter view on high launches.
	if peak>=85 then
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
			ColorSequenceKeypoint.new(0,Color3.fromHex("161343")),
			ColorSequenceKeypoint.new(1-85/top,Color3.fromHex("242462")),
			ColorSequenceKeypoint.new(1-45/top,Color3.fromHex("65389b")),
			ColorSequenceKeypoint.new(1,Color3.fromHex("6ebdff")),
		})
		grad.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1-36/top,0),NumberSequenceKeypoint.new(1,1)})
		grad.Parent=canvas
		canvas.Parent=sky
		sky.Parent=backdrop
		for i=1,100 do
			local d=rng:NextNumber(.09,.54)
			local cf=view*C(rng:NextNumber(-45,45),rng:NextNumber(99,math.max(peak+18,165)),-rng:NextNumber(22,50))
			part(cf*A(0,0,.78),V(d,d,.08),if i%3==0 then "ffcf59" else "eaddff",Enum.PartType.Block).Material=Enum.Material.Neon
		end
		local orbit=view*C(-17,145,-22)*A(0,0,.31)
		for i=0,2 do
			part(orbit*C(0,i*1.85,0)*A(0,0,math.pi/2),V(1.86,12,12),if i%2==0 then "e68331" else "ffc663",Enum.PartType.Cylinder)
		end
		part(orbit*C(0,4.62,0)*A(0,0,math.pi/2),V(.35,11.6,11.6),"974422",Enum.PartType.Cylinder)
		part(orbit*C(0,5.27,0),V(3,1,3),"fff187",Enum.PartType.Block)
		for i=1,26 do
			part(orbit*A(0,i*math.pi/13,0)*C(9,1.1,0),V(.44,.44,.44),"fff388",Enum.PartType.Ball).Material=Enum.Material.Neon
		end
	end
	scene.Parent=workspace
	return scene
end

--!strict
-- Local scenery only. Existing map parts keep their collision, size and transform.
local Zones=require(game:GetService("ReplicatedStorage").Shared.ZoneContract)
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local M=Enum.Material
local tau=2*math.pi
local flat=A(0,0,math.pi/2)
local cream,gold,wood="fff0bf","f7b337","924725"

local function part(root: Model,name: string,cf: CFrame,size: Vector3,hex: string,mat: Enum.Material?): Part
	local p=Instance.new("Part")
	p.Name,p.CFrame,p.Size=name,cf,size
	p.Material,p.Color=mat or M.SmoothPlastic,Color3.fromHex(hex)
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Parent=root
	return p
end
local function disk(root: Model,cf: CFrame,d: number,h: number,hex: string,mat: Enum.Material?): Part
	local p=part(root,"Round",cf*flat,V(h,d,d),hex,mat)
	p.Shape=Enum.PartType.Cylinder
	return p
end
local function oval(root: Model,cf: CFrame,size: Vector3,hex: string): Part
	local p=part(root,"Petal",cf,size,hex)
	if size.X==size.Y and size.Y==size.Z then
		p.Shape=Enum.PartType.Ball
		return p
	end
	local mesh=Instance.new("SpecialMesh")
	mesh.MeshType,mesh.Parent=Enum.MeshType.Sphere,p
	return p
end

local function flowers(root: Model,at: CFrame,hex: string)
	local head=at*C(0,.61,0)*A(-.65,0,0)
	oval(root,at*C(0,.24,0)*A(0,.5,.22),V(1.56,.52,.76),"5eab39")
	for i=1,5 do
		oval(root,head*A(0,0,tau*i/5)*C(0,.245,0),V(.35,.53,.24),hex)
	end
	oval(root,head*C(0,0,.125),V(.39,.39,.24),gold)
end
local function tuft(root: Model,at: CFrame)
	for i=-1,1 do
		local p=part(root,"Grass",at*C(.24*i,.28,0)*A(0,i*.3,-i*.52),V(.21,.83-.23*math.abs(i),.18),
			if i==0 then "93d641" else "559432")
		p.Shape=Enum.PartType.Wedge
	end
end
local function garden(root: Model,at: CFrame,hex: string)
	oval(root,at*C(0,-.04,0),V(4.8,.34,2.42),"af793c")
	oval(root,at*C(.13,.043,-.22),V(4.37,.35,2.3),"719f38")
	oval(root,at*C(-.59,.53,-.23),V(2.54,1.6,1.72),"379453")
	oval(root,at*C(.65,.48,-.21),V(2.2,1.17,1.45),"84c83c")
	oval(root,at*C(-1.51,.23,.58),V(.86,.55,.61),"b88b66")
	flowers(root,at*C(-.63,.38,.56),hex)
	flowers(root,at*C(.52,.14,.72),cream)
	tuft(root,at*C(1.57,.12,.33))
end
local function festoon(root: Model,a: Vector3,b: Vector3,n: number,sag: number)
	local prev=a
	for i=1,n do
		local t=i/n
		local pos=a:Lerp(b,t)-Vector3.yAxis*(sag*math.sin(math.pi*t))
		part(root,"Wire",CFrame.lookAt((pos+prev)*.5,pos),V(.064,.064,(prev-pos).Magnitude+.04),"643332")
		if i<n then
			local socket=C(pos)
			disk(root,socket*C(0,-.12,0),.2,.27,"854225",M.Metal)
			oval(root,socket*C(0,-.366,0),V(.39,.49,.39),if i%3==0 then "ffa13b" else "ffda75").Material=M.Neon
		end
		prev=pos
	end
end

-- Front plaza. A butter pat on a syrup sun, surrounded by pastry tiles.
local function plaza(root: Model)
	for i,row in {"a9562e","fff0be","238c7b","fad77e","b45421","ef9936","ffcd51"} do
		local d=({20.94,20.34,19.63,16.42,14.82,14.25,13.24})[i]
		disk(root,C(0,.109+i*.012,0),d,.019,row,if i<=4 then M.Concrete else M.Sand)
	end
	for i=1,24 do
		local axis=A(0,tau*i/24,0)
		part(root,"Ray",axis*C(0,.154,8.99)*A(0,math.pi/4,0),V(.72,.024,.72),if i%3==0 then "ffb13b" else cream)
		if i%2==0 then
			oval(root,axis*C(0,.209,5.85),V(.51,.029,.34),"e88b29")
		end
	end
	disk(root,C(0,.217,0),9.15,.037,"b44a17")
	for i=1,7 do
		local r=({1.63,2.21,1.28,2.04,1.55,2.36,1.11})[i]
		local cf=A(0,i*tau/7,0)*C(0,.217,4.27)
		disk(root,cf,r,.037,"b44a17")
	end
	for _,side in {-1,1} do
		part(root,"PadTrim",C(side*3.69,.108,11),V(.35,.18,7.72),wood,M.Wood)
		for _,z in {7.39,14.63} do
			disk(root,C(side*3.69,.241,z),.49,.155,gold,M.Metal)
		end
	end
	local pat=C(0,.26,0)*A(0,.32,0)
	part(root,"Toast",pat*C(.16,0,.25),V(4.83,.04,4.15),"8d371d")
	part(root,"Butter",pat*C(0,.051,0),V(4.76,.069,4.03),gold)
	part(root,"Butter",pat*C(0,.099,-.17),V(4.76,.046,3.75),"ffdf56")
	part(root,"Glaze",pat*C(-.45,.139,-1.55),V(3.24,.02,.15),"fff6a5")
	for _,side in {-1,1} do
		for _,z in {-5.3,5.25,12.64} do
			garden(root,C(side*12.45,.079,z)*A(0,side*.31,0),if z>0 then "ff8f69" else "ff5476")
		end
		festoon(root,V(side*6.15,5.72,-17),V(side*7.2,9.92,-26.5),8,1.25)
		for i=0,9 do
			local z=-19-i*8.65
			local at=C(side*5.99,-.3,z)
			oval(root,at,V(1.49,.54,4.49),"a87944")
			tuft(root,at*C(0,.28,0))
			if i%2==0 then flowers(root,at*C(.04,.12,1.2),if i%4==0 then "ff7454" else cream) end
		end
		for i=1,4 do
			garden(root,C(side*8.95,-.38,-27-i*16)*A(0,-side*1.16,0),"ff8054")
		end
	end
	festoon(root,V(-7.2,9.95,-27),V(7.2,9.95,-27),11,1.17)
end

-- Keep all additions at the edges of the authored walkways.
local function orchard(root: Model,tree: Model)
	local crown=tree:FindFirstChild("Crown")
	if not crown or not crown:IsA("BasePart") then return end
	local size=crown.Size.X
	local at=C(crown.Position)*A(0,math.sin(crown.Position.X+crown.Position.Z)*.85,0)
	local col=crown.Color
	local green=col.G>col.R
	local bright=col:Lerp(Color3.fromHex(if green then "dbff59" else "fff47d"),.41)
	local dark=col:Lerp(Color3.fromHex(if green then "19764e" else "a53b1a"),.46)
	oval(root,at*C(-.32*size,-.098*size,.135*size),V(.65,.54,.6)*size,dark:ToHex())
	oval(root,at*C(.203*size,.197*size,.29*size),V(.62,.57,.54)*size,bright:ToHex())
	oval(root,at*C(-.16*size,.476*size,0)*A(0,0,-.5),V(.41,.14,.196)*size,"49983a")
	if size>10 then return end
	if math.abs(crown.Position.X)<22 or crown.Position.Z < -113 then
		for i=0,2 do
			local fruit=at*C(size*(-.187+i*.104),size*(if i==1 then -.157 else -.051),size*.476)
			oval(root,fruit,V(.135,.16,.135)*size,if green then "ff6842" else "fff077")
		end
	end
	local trunk=tree:FindFirstChild("Trunk")
	if trunk and trunk:IsA("BasePart") then
		local base=C(trunk.Position-Vector3.yAxis*trunk.Size.X*.5)
		oval(root,base,V(size*.82,.33,size*.67),"9d783e")
		tuft(root,base*C(.212*size,.08,1))
	end
end

local function barrel(root: Model,cf: CFrame)
	disk(root,cf*C(0,1.12,0),2.03,2.14,"b66837",M.Wood)
	for i,y in {.28,1.03,1.91} do
		disk(root,cf*C(0,y,0),2.11,.15,if i==2 then "ecae58" else "663746",M.Metal)
	end
	disk(root,cf*C(0,2.19,0),1.92,.12,"e3984b",M.WoodPlanks)
end
local function jar(root: Model,cf: CFrame,accent: string)
	disk(root,cf*C(0,.54,0),.935,.96,"a83911")
	local glass=disk(root,cf*C(0,.633,0),1.052,1.19,"ffdda1",M.Glass)
	glass.Transparency=.52
	glass.Reflectance=.12
	disk(root,cf*C(0,1.221,0),.904,.19,accent,M.Metal)
	disk(root,cf*C(0,1.335,0),.838,.069,cream)
	oval(root,cf*C(-.246,.774,.463),V(.085,.51,.09),"fff7b2")
	part(root,"Label",cf*C(.065,.52,.53)*A(0,0,.785),V(.473,.473,.054),cream)
end
local function produce(root: Model,cf: CFrame,i: number)
	if i==2 then
		for j=-1,1 do
			oval(root,cf*C(j*.248,.374,0)*A(0,j*.22,-j*.73),V(.447,1.136,.35),
				if j==0 then "99ea68" else "15ab65")
		end
	else
		local berry=if i==1 then "f3354c" else "8a39ba"
		for j=-1,1 do
			oval(root,cf*C(.35*j,if j==0 then .59 else .29,0),V(.69,.68,.69),berry)
		end
		oval(root,cf*C(.158,.908,0)*A(0,0,.4),V(.667,.21,.27),"68bd36")
	end
end
local function apron(root: Model,cf: CFrame,accent: string)
	-- The floor stain is small, flat and tucked under a prop, clear of collectible puddles.
	local spot=cf*C(6.17,.116,.71)
	for i,d in {1.39,.733,.34,.18} do
		disk(root,spot*C(-i*.35,0,if i<3 then i*.26 else i*.61),d,.026,"af511c")
	end
	oval(root,spot*C(-.17,.018,.55),V(.31,.02,.11),"ffa43e")
	for _,s in {-1,1} do
		part(root,"Edging",cf*C(8.33*s,.087,0),V(.25,.096,10.1),accent)
	end
	part(root,"Edging",cf*C(0,.094,4.96),V(16.84,.098,.19),accent)
end
local function breakfast(root: Model,base: CFrame)
	for i,accent in {"f34646","06a98c","9851cd"} do
		local cf=base*C((i-2)*20,0,-14)
		apron(root,cf,accent)
		for j=-5,5 do
			local hem=cf*C(j*1.33,7.013,-1.075)
			local tint=if j%2==0 then accent else "fff1c8"
			part(root,"Fold",hem*C(0,.019,.138),V(1.329,.786,.24),tint,M.SmoothPlastic)
			oval(root,hem*C(0,-.325,.171),V(1.325,.93,.253),tint)
			oval(root,hem*C(0,-.399,.115),V(1.343,.946,.249),"ffc65b")
		end
		for _,s in {-1,1} do
			local post=cf*C(s*5,0,-4)
			part(root,"Support",post*C(-s*.79,6.04,0)*A(0,0,s*.78),V(.263,2.33,.28),wood,M.Wood)
			part(root,"Foot",post*C(0,3.03,0),V(.644,1.12,.644),"843b25",M.Wood)
			part(root,"Trim",post*C(0,3.55,0),V(.74,.133,.74),gold,M.Metal)
			jar(root,cf*C(s*2.2,2.495,-5.24),accent)
			produce(root,cf*C(s*5.514,2.501,-4.92),i)
		end
		barrel(root,cf*C(-6.08,.1,.836))
		jar(root,cf*C(-6.08,2.36,.836),accent)
		festoon(root,(cf*C(-5,6.62,-3.85)).Position,(cf*C(5,6.62,-3.85)).Position,8,1.17)
		produce(root,cf*C(0,9.49,-1.454),i)
	end
end

type Theme={floor: string,stone: string,rim: string,accent: string,leaf: string}
local menus: {[string]: Theme}={
	Breakfast={floor="f3bd70",stone="ffdfa3",rim="b87842",accent="e9533d",leaf="669e38"},
	Brunch={floor="79d5b3",stone="d2f3c5",rim="249e8f",accent="ffad30",leaf="319a55"},
	DessertBar={floor="ef98b7",stone="ffdece",rim="9c495a",accent="bd396b",leaf="873982"},
}
local function court(root: Model,base: CFrame,t: Theme)
	-- A promenade leading into a fan of three service lanes.
	for i=0,6 do
		local at=base*C(0,.019,27.47-4.92*i)
		part(root,"Walk",at,V(9.87,.032,4.81),if i%3==0 then cream else t.stone,M.Concrete)
		for _,s in {-1,1} do
			part(root,"Curb",at*C(s*5.21,.004,0),V(.53,.095,4.87),t.rim,M.Cobblestone)
		end
	end
	for _,s in {-1,1} do
		local cf=base*C(15.16*s,0,-6.16)
		part(root,"Apron",cf*C(0,.031,0),V(29.21,.04,5.36),t.rim,M.Cobblestone)
		for j=-3,3 do
			part(root,"Paver",cf*C(j*4.13,.059,0),V(4.04,.036,4.79),if j%3==0 then cream else t.stone,M.Concrete)
		end
		for _,x in {10,20} do
			garden(root,base*C(x*s,.05,12.94)*A(0,-s*.68,0),t.accent)
		end
		garden(root,base*C(26.9*s,.05,-1.63),t.accent)
		garden(root,base*C(31.31*s,.05,-11.7)*A(0,-s*.84,0),cream)
		for j=1,6 do
			local soil=base*C(s*(7+j*4.5),.034,15.77)
			oval(root,soil,V(6.34,.211,3.2),if j%2==0 then t.leaf else "996032")
			tuft(root,soil*C(.95,.08,-.96))
		end
		local edge=base*C(s*15.73,0,2.98)
		oval(root,edge,V(9.94,.154,2.54),t.leaf)
		oval(root,edge*C(-2.6,.307,0),V(2.88,1.41,2.25),t.leaf)
		oval(root,edge*C(2.22,.26,.28),V(3.3,1.3,2.1),t.leaf)
		for j=-1,1 do
			local at=edge*C(2.29*j,.085,1.36)
			tuft(root,at)
			flowers(root,at*C(.71,.151,0),if j==0 then t.accent else cream)
		end
		for j=1,5 do
			local at=base*C(s*(6.3+j*3.52),.011,5.06+.78*math.sin(j*2))
			oval(root,at*A(0,j*.29,0),V(1.93+.3*math.cos(j),.054,1.05),t.stone)
		end
	end
	for i,d in {13.82,13.28,12.68,10.09,9.55} do
		disk(root,base*C(0,.084+.012*i,-5.89),d,.022,({t.rim,cream,t.accent,cream,t.stone})[i],M.Concrete)
	end
	for j=1,16 do
		local star=base*C(0,.133,-5.89)*A(0,j*tau/16,0)*C(0,0,5.66)
		part(root,"Inlay",star*A(0,.785,0),V(.594,.024,.594),cream)
	end
	if t==menus.Brunch then
		oval(root,base*C(0,.163,-5.89),V(7.17,.06,5.573),"fffefa")
		disk(root,base*C(.32,.212,-5.82),3.17,.057,"ffa325")
		oval(root,base*C(-.17,.25,-6.44),V(.821,.034,.463),"ffed88")
		return
	elseif t==menus.DessertBar then
		local cone=base*C(0,.167,-5.92)*A(0,.329,0)
		part(root,"Cone",cone*C(0,0,1)*A(0,.785,0),V(3.42,.04,3.42),"ce7941")
		disk(root,cone*C(0,.042,-1.13),4.47,.05,t.accent)
		disk(root,cone*C(-.71,.081,-2.28),.79,.027,"ffd4be")
		return
	end
	-- A spatula inlaid into the medallion.
	local spatula=base*C(0,.168,-5.89)*A(0,-.565,0)
	part(root,"Handle",spatula*C(0,0,1.61),V(.82,.03,4.5),t.rim)
	part(root,"Blade",spatula*C(0,0,-1.52),V(3.09,.04,3.49),t.rim)
	for j=-1,1 do
		part(root,"Slot",spatula*C(.729*j,.031,-1.55),V(.31,.023,2.23),t.stone)
	end
end

local function placard(root: Model,at: CFrame,title: string,shade: string)
	part(root,"Frame",at,V(8.97,2.06,.35),shade,M.Wood)
	local front=part(root,"Menu",at*C(0,0,.188),V(8.5,1.67,.12),cream)
	local surface=Instance.new("SurfaceGui")
	surface.Face,surface.CanvasSize,surface.MaxDistance=Enum.NormalId.Back,Vector2.new(810,162),117
	surface.LightInfluence=0
	local label=Instance.new("TextLabel")
	label.Size,label.Position=UDim2.fromScale(.91,.87),UDim2.fromScale(.045,.065)
	label.BackgroundTransparency=1
	label.TextScaled,label.Font,label.TextColor3=true,Enum.Font.FredokaOne,Color3.fromHex("522031")
	label.Text,label.Parent=title,surface
	surface.Parent=front
end

local function specialty(root: Model,cf: CFrame,sweet: boolean,accent: string)
	if sweet then
		disk(root,cf*C(0,.43,0),1.39,.8,"b16e42",M.Wood)
		disk(root,cf*C(0,.78,0),1.57,.21,"fabb71")
		oval(root,cf*C(0,1.09,0),V(1.61,1.27,1.61),accent)
		oval(root,cf*C(.044,1.52,0),V(1.19,.81,1.19),"fff0e2")
		oval(root,cf*C(.061,1.963,.092),V(.49,.49,.49),"f1264a")
	else
		disk(root,cf*C(0,.073,0),2.11,.133,cream)
		disk(root,cf*C(0,.621,0),1.47,1.06,accent)
		disk(root,cf*C(0,1.186,0),1.52,.109,cream)
		disk(root,cf*C(0,1.248,0),1.24,.035,"652d18")
		oval(root,cf*C(.86,.774,0),V(.731,.653,.245),accent)
		oval(root,cf*C(.859,.787,.084),V(.431,.361,.239),cream)
	end
end

local function pavilion(root: Model,base: CFrame,sweet: boolean,t: Theme)
	local accents=if sweet then {"f34786","9558c5","824035"} else {"169782","f28334","4ab663"}
	local names=if sweet then {"CHERRY","SORBET","COCOA"} else {"MATCHA","CITRUS","PISTACHIO"}
	for i,accent in accents do
		local cf=base*C((i-2)*20,0,-14)
		part(root,"Tiles",cf*C(0,.042,0),V(16.71,.079,10.07),t.stone,M.Concrete)
		apron(root,cf,accent)
		-- The two original posts are 9.4 studs apart.
		part(root,"Bar",cf*C(0,1.11,-4.27),V(9.1,2.24,1.67),accent,M.WoodPlanks)
		part(root,"Top",cf*C(0,2.276,-4.27),V(9.9,.25,2.01),cream)
		for j=-5,5 do
			local pos=cf*C(.94*j,6.56,-3.9)
			local color=if j%2==0 then accent else (if sweet then "ffd5db" else cream)
			part(root,"Stripe",pos*C(0,.24,.45)*A(.198,0,0),V(.937,.22,3.42),color)
			part(root,"Fold",pos*C(0,-.1,2.067),V(.939,.79,.224),color)
			oval(root,pos*C(0,-.39,2.12),V(.942,if sweet then 1.35-.25*(j%2) else 1.05,.35),color)
		end
		placard(root,cf*C(0,7.76,-1.71),names[i],t.rim)
		festoon(root,(cf*C(-4.7,5.98,-3.83)).Position,(cf*C(4.7,5.98,-3.83)).Position,6,.77)
		for _,s in {-1,1} do
			jar(root,cf*C(s*3.43,2.419,-4.13),accent)
			garden(root,cf*C(s*6.46,.09,-2.32)*A(0,-s*.53,0),accent)
		end
		specialty(root,cf*C(0,2.415,-4),sweet,accent)
		specialty(root,cf*C(0,8.765,-1.83),sweet,accent)
	end
	for _,s in {-1,1} do
		for j=0,3 do
			local at=base*C(s*(9.45+7.3*j),0,-24.72)
			oval(root,at*C(0,1.1,0),V(9.83,4.55,5.14),if j%2==0 then t.leaf else (if sweet then "cb6ea7" else "65c947"))
			if sweet then
				local lolly=at*A(0,0,s*.16*(-1)^j)
				disk(root,lolly*C(0,4,0),.42,8,cream)
				local pop=lolly*C(0,7.45+j%2*1.34,0)*A(math.pi/2,0,0)
				for k,col in {t.accent,cream,"ff8839",cream,t.accent} do
					disk(root,pop*C(0,k*.091,0),5.66-.938*k,.961,col)
				end
			else
				local tree=at*C(0,5.8,0)*A(0,0,.22*s*(-1)^j)
				disk(root,tree,.719,12.7,wood,M.Wood)
				for k=1,6 do
					local palm=tree*A(0,k*tau/6,0)*C(2.316,5.8,0)*A(0,0,-.25-.14*(k%2))
					oval(root,palm,V(6.97,1.12,2.59),if k%2==0 then "329356" else "99db3d")
				end
			end
		end
	end
end

-- Distant breakfast islands stay outside the vertical griddle lanes.
local function island(root: Model,at: CFrame,id: string,k: number)
	local t=menus[id]
	local function tier(y: number,d: number,h: number,color: string,material: Enum.Material?)
		disk(root,at*C(0,y*k,0),d*k,h*k,color,material)
	end
	local function lump(x: number,y: number,z: number,d: number,color: string)
		oval(root,at*C(x*k,y*k,z*k),V(d,d,d)*k,color)
	end
	tier(-2.3,3.58,1.39,t.rim,M.Sand)
	tier(-1.34,6.45,1.09,t.rim,M.Sand)
	tier(-.61,8.57,.75,"cf7138",M.Sand)
	tier(-.151,8.77,.398,t.stone)
	for j=1,5 do
		local a=j*1.98
		oval(root,at*C(2.99*math.cos(a)*k,-2.22*k,2.39*math.sin(a)*k),V(4.1,1.84,3.12)*k,"fff2db").Transparency=.16
	end
	if id=="Breakfast" then
		for j=1,3 do
			tier(.48+(j-1)*.84,6.33,.87,if j%2==1 then "e5822b" else "fbae37",M.Sand)
		end
		tier(2.64,6.4,.24,"a03512")
		part(root,"Butter",at*C(0,3.031*k,0)*A(0,.58,.084),V(2.77,.77,2.54)*k,"ffec66")
		for j=-1,1 do
			local angle=j*.648
			oval(root,at*C(math.sin(angle)*3.09*k,2.24*k,math.cos(angle)*3.09*k),V(.77,1.6+.57*j,.439)*k,"a03512")
		end
	elseif id=="Brunch" then
		oval(root,at*C(0,.37*k,0),V(6.688,1.098,5.3)*k,"fff9db")
		lump(0,.78,0,2.79,"ffb10c")
		for j=0,1 do
			local citrus=at*C((j*4.29-2.13)*k,2.07*k,-.922*k)*A(0,.19,-.3+j*.57)*A(math.pi/2,0,0)
			for m,hex in {"489738","ffe895","ff9325"} do
				disk(root,citrus*C(0,m*k*.15,0),(5.87-.65*m)*k,.675*k,hex)
			end
			for m=1,3 do
				part(root,"Segment",citrus*C(0,.799*k,0)*A(0,m*tau/6,0),V(4,.085,.17)*k,cream)
			end
		end
	else
		tier(.48,6.5,.9,"824130")
		tier(1.05,6.61,.27,"ff83a8")
		lump(-1.47,1.71,0,3.75,"d14681")
		lump(1.45,1.85,0,3.75,"ffb3c3")
		lump(0,3.62,-.14,3.63,"fff2df")
		lump(0,5.57,0,1.51,"e31438")
		oval(root,at*C(.788*k,6.28*k,0)*A(0,0,.41),V(1.856,.52,.721)*k,"70b933")
	end
end
local function highMist(root: Model,cf: CFrame,tint: string)
	-- Three distances, with different silhouettes and a trailing wisp.
	for i,k in {.66,1.32,1.93} do
		local pivot=cf*C((i-2)*28+8,({17,26,36})[i],-40-i*2)
		local function curl(x: number,y: number,w: number,h: number)
			local p=oval(root,pivot*C(x*k,y*k,0),V(w,h,4.4)*k,tint)
			p.Transparency=({.08,.24,.42})[i]
		end
		curl(-1.43,0,13,1.68)
		curl(.64,1.2,6.77,4.47)
		curl(3.95,.61,4.18,2.64)
		curl(-4.04,.69,4.18,2.42)
		curl(-9.75,-.21,2.55,.83)
	end
end

return function(map: Model)
	local art=map:WaitForChild("BreakfastTrail")
	local root=Instance.new("Model")
	root.Name="MarketFinishes"
	local saved: {() -> ()}={}
	local function paint(p: BasePart,mat: Enum.Material,hex: string)
		local original,color=p.Material,p.Color
		table.insert(saved,function() p.Material,p.Color=original,color end)
		p.Material,p.Color=mat,Color3.fromHex(hex)
	end
	local rng=Random.new(926)
	local tile={"f5cf91","eed094","f6d7aa","efc58f","ffe3ae"}
	local function paving(p: BasePart)
		local i=rng:NextInteger(1,#tile)
		local x,z=p.Position.X,p.Position.Z
		local edge=(math.abs(x)>2.4 and math.abs(x)<5 and z>-102) or (z<-102 and z>-112 and math.abs(z+106)>2.5)
		paint(p,if edge then M.Cobblestone else M.Concrete,tile[i])
	end
	plaza(root)
	for _,v in art:GetChildren() do
		if v:IsA("Model") and v.Name=="Tree" then
			orchard(root,v)
		elseif v:IsA("Model") and v.Name=="Paving" then
			for _,p in v:GetChildren() do
				if not p:IsA("BasePart") then continue end
				if p.Name=="Tile" then paving(p) else paint(p,M.Slate,"b66435") end
			end
		elseif v:IsA("BasePart") and v.Name=="Tile" then
			paving(v)
		end
	end
	for _,p in map:GetChildren() do
		if not p:IsA("BasePart") then continue end
		if p.Name=="Island" then paint(p,M.Sand,"97d968")
		elseif p.Name=="Plaza" then paint(p,M.Concrete,"efbd81")
		elseif p.Name:match("Path%d*$") then paint(p,M.Cobblestone,"f4c488") end
	end
	local base=C(Zones.DISTRICTS.Breakfast.Center)
	court(root,base,menus.Breakfast)
	breakfast(root,base)
	paint(map:WaitForChild("Breakfast"):WaitForChild("DistrictFloor") :: BasePart,M.Sand,menus.Breakfast.floor)
	for _,id in {"Brunch","DessertBar"} do
		local t=menus[id]
		local zone=map:WaitForChild(id)
		local center=C(Zones.DISTRICTS[id].Center)
		paint(zone:WaitForChild("DistrictFloor") :: BasePart,M.Concrete,t.floor)
		for _,p in zone:GetDescendants() do
			if p:IsA("BasePart") and p.Name=="Awning" then paint(p,M.SmoothPlastic,t.rim) end
		end
		court(root,center,t)
		pavilion(root,center,id=="DessertBar",t)
	end
	for _,id in Zones.DISTRICT_ORDER do
		local cf=C(Zones.DISTRICTS[id].Center)
		highMist(root,cf,if id=="Breakfast" then "fff0de" elseif id=="Brunch" then "dffff8" else "ffdcee")
		island(root,cf*C(-22,20,-35)*A(.057,.32,-.104),id,1.34)
		island(root,cf*C(27,29,-29)*A(-.19,-.22,.14),id,.871)
	end
	root.Parent=map
	return function()
		root:Destroy()
		for _,reset in saved do reset() end
	end
end

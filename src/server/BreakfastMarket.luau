--!strict
local Kit = require(script.Parent.MarketKit)
local place, part = Kit.place, Kit.part
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local ball, round = Enum.PartType.Ball, Enum.PartType.Cylinder
local gold, cream, red = "ffbe32","fff2c8","ef5042"

local function bottle(root: Model, cf: CFrame)
	for _,layer in {{.58,1.15,.94,"af4819"},{.61,.51,.96,cream},{1.25,.4,.48,"883915"},{1.52,.23,.6,gold}} do
		local y,h,d,hex=table.unpack(layer)
		part(root,"Syrup",cf*C(0,y,0)*A(0,0,math.pi/2),V(h,d,d),hex,round)
	end
	part(root,"Maple",cf*C(0,.62,.48)*A(0,0,math.pi/4),V(.29,.29,.055),red)
end

local function bunting(root: Model, a: Vector3, b: Vector3, count: number)
	local function point(t: number): Vector3
		return a:Lerp(b,t)-Vector3.yAxis*(1.4*math.sin(t*math.pi))
	end
	for i=1,count do
		local u,v=point((i-1)/count),point(i/count)
		local cf=CFrame.lookAt((u+v)/2,v)*A(0,math.pi/2,0)
		part(root,"Cord",cf,V((u-v).Magnitude+.04,.09,.09),"85452f")
		local flag=part(root,"Pennant",cf*C(0,-.57,0)*A(0,0,math.pi/4),V(.91,.91,.09),({red,cream,"39c7a4",gold})[1+i%4])
		flag.CastShadow=false
	end
end

local function plaza(art: Model)
	-- Inlaid rings and pastry tiles keep the original spawn and pad clear.
	for i,hex in {"db8d54","ffefc1","ffc564","ffdf9a","ffedc5"} do
		local d=({21,20.5,19,18.25,13})[i]
		part(art,"Sunrise",C(0,.012*i,0)*A(0,0,math.pi/2),V(.02,d,d),hex,round)
	end
	for i=1,16 do
		part(art,"Inlay",A(0,math.pi*i/8,0)*C(0,.072,7.78)*A(0,math.pi/4,0),V(1.08,.04,1.08),cream)
	end
	for _,s in {-1,1} do
		for i=-2,2 do
			local cf=C(s*12.6,.05,i*5.85)
			part(art,"Tile",cf,V(4.6,.09,5.7),if i%2==0 then "ffdfa1" else "ffedbd")
		end
		local home=C(15*s,0,-20)*A(0,-s*.72,0)
		part(art,"WindowBox",home*C(-1.6,1.39,4.15),V(3.4,.6,1.1),"a54624")
		for i=-1,1 do
			part(art,"Leaves",home*C(-1.6+i,1.8,4.15),V(1.2,.87,.95),"69ad36",ball)
			part(art,"Bloom",home*C(-1.6+i,2,4.53),V(.56,.57,.52),if i==0 then cream else red,ball)
		end
		for _,k in {-1,1} do
			part(art,"Icing",home*C(2.3*k,6.24,4.31)*A(0,0,-k*.69),V(6.8,.38,.38),cream)
		end
		part(art,"Loft",home*C(0,6,3.58)*A(0,math.pi/2,0),V(.4,1.55,1.55),"b4552c",round)
		part(art,"LoftLight",home*C(0,6,3.8)*A(0,math.pi/2,0),V(.1,1.13,1.13),gold,round).Material=Enum.Material.Neon
		Kit.crate(art,C(13*s,0,-9)*A(0,-s*.48,0),if s==1 then red else "a775ef")
		for i=1,3 do
			local cf=C(s*(13+i*4),-.4,-6.6)
			part(art,"Timber",cf,V(4.2,1.7,2.5),"cd6b34")
			place(art,"Shrub",cf*C(0,.56,0),nil,.91)
		end
		bunting(art,V(s*7.28,11.6,-26.5),V(s*15,10.5,-16.8),7)
		part(art,"Timber",C(s*15,5.25,-16.8),V(.19,10.6,.19),"a1532d")
		for i=0,3 do
			place(art,"Tree",C(s*(20+i*6),-.48,-27-i%2*9),Color3.fromHex(if i%2==0 then "7cd04a" else "ffb82d"),1.8+i%3*.4)
		end
		-- A face on the stack over the arch matches the plaza mascots.
		part(art,"Eye",C(s*1.13,13.86,-24.22),V(.48,.67,.42),"422032",ball)
		part(art,"Glint",C(s*1.13-.06,13.99,-24.04),V(.16,.16,.12),"ffffff",ball)
		part(art,"Blush",C(s*1.81,13.48,-24.47),V(.67,.4,.35),"ff7865",ball)
		for i=0,1 do
			local d=if i==0 then 1.48 else .88
			part(art,"Drip",C(s*(2.4+i*.68),14.54,-24.94-i*.53),V(.68,d,.68),"ac4709",Enum.PartType.Block)
		end
		Kit.board(art,C(s*8.3,3.6,-34)*A(0,-s*.39,0),"Breakfast",6.5,"ffdb71")
	end
	part(art,"Smile",C(0,13.57,-24.06),V(.48,.39,.2),"4c2626",ball)
	for _,piece in art:GetChildren() do
		if piece.Name=="Lantern" then
			local bulb=piece:FindFirstChild("Light") :: BasePart
			Kit.lamp(bulb,.72,8)
			part(piece,"Finial",bulb.CFrame*C(0,1.35,0),V(.42,.55,.42),gold,ball)
		end
	end
end

return function(art: Model, center: Vector3)
	plaza(art)
	local base=C(center)
	for i=0,8 do place(art,"Paving",C(-8-i*9.93,.01,-106)*A(0,math.pi/2,0)) end
	Kit.board(art,C(-9,3.25,-111),"<  Breakfast",9,"ffdc62")
	for _,s in {-1,1} do
		for i=0,4 do
			local cf=base*C(s*(8+i*6.6),0,17)
			place(art,"Shrub",cf,nil,1.12)
			place(art,"Border",cf*C(0,0,1.6)*A(0,math.pi/2,0))
		end
		for i=0,3 do
			place(art,"Tree",base*C(s*36,0,12-9*i),Color3.fromHex(if i%2==0 then "fc754f" else "92d641"),2.15)
		end
		place(art,"Bench",base*C(s*16,0,1)*A(0,math.pi,0),nil,1.2)
		place(art,"Lantern",base*C(s*12,0,1))
		bunting(art,center+V(s*5,8,-18),center+V(s*15,8,-18),6)
	end
	for i=-4,4 do
		local cf=base*C(i*8,0,-26)
		place(art,"Shrub",cf,nil,1.9)
		if i%2==0 then place(art,"Tree",cf*C(0,0,-1),Color3.fromHex("73c747"),1.95) end
	end
	for i,x in {-20,0,20} do
		local cf=base*C(x,0,-14)
		local color=({red,"16bb98","bb74eb"})[i]
		for j=-2,2 do
			for k=-1,1 do
				part(art,"Tile",cf*C(j*3.4,.04,k*3.4),V(3.32,.09,3.32),if (j+k)%2==0 then cream else "ffdda1")
			end
		end
		part(art,"Backbar",cf*C(0,1.16,-5.3),V(12,2.3,2),color)
		part(art,"Counter",cf*C(0,2.36,-5.3),V(12.5,.24,2.4),cream)
		for _,s in {-1,1} do
			part(art,"Timber",cf*C(s*5,4,-4),V(.5,8,.5),"b25c38")
			bottle(art,cf*C(s*3.75,2.48,-5))
			Kit.crate(art,cf*C(s*6.6,0,-2.6),if s==1 then red else "9260cd")
		end
		for j=-5,5 do
			local stripe=if j%2==0 then color else cream
			local roof=cf*C(j*1.33,8,-4.4)
			part(art,"Canopy",roof*A(.23,0,0),V(1.33,.34,6.6),stripe)
			part(art,"Valance",roof*C(0,-1,3.14)*A(0,math.pi/2,0),V(.45,1.31,1.31),stripe,round)
		end
		part(art,"Frame",cf*C(0,8.38,-1.48),V(9.9,2.34,.52),"88402b")
		local board=part(art,"Station",cf*C(0,8.38,-1.33),V(9.5,1.94,.44),cream)
		Kit.sign(board,({"BERRY","MINT","GRAPE"})[i].."  •  0"..i)
		Kit.lamp(board,1.55,12)
		for j=1,4 do
			part(art,"Stack",cf*C(0,2.31+j*.36,-5.2)*A(0,0,math.pi/2),V(.35,2.6,2.6),if j%2==0 then "ea8b37" else gold,round)
		end
		part(art,"Pat",cf*C(0,3.99,-5.2)*A(0,.47,0),V(.92,.27,.91),"ffef76")
	end
end

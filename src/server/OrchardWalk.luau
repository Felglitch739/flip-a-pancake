--!strict
local Kit = require(script.Parent.MarketKit)
local part, place = Kit.part, Kit.place
local V, C = Vector3.new, CFrame.new
local function walk(root: Model, nodes: {Vector3}, width: number)
	for i=2,#nodes do
		local a,b=nodes[i-1],nodes[i]
		local cf=CFrame.lookAt((a+b)*.5,b) + Vector3.yAxis*(.003*i+.002*width)
		part(root,"Promenade",cf*C(0,-.22,0),V(width,.54,(a-b).Magnitude+.3),"f6bd79",nil,true)
		part(root,"Biscuit",cf*C(0,.056,0),V(width-.95,.02,(a-b).Magnitude+.3),"ffe2aa")
		if i<#nodes then
			part(root,"Corner",C(b)*CFrame.Angles(0,0,math.pi/2),V(.24,width,width),"ffe2aa",Enum.PartType.Cylinder,true)
		end
	end
end

return function(root: Model)
	local art=Instance.new("Model")
	art.Name="OrchardWalk"
	local fork, orchard = V(-46,0,-44), V(-94,0,-68)
	walk(art,{V(-28,0,0),V(-44,0,-16),fork,orchard,V(-94,0,-103)},9)
	walk(art,{fork,V(-46,0,-90),V(-70,0,-106)},6)
	walk(art,{orchard,V(-125,0,-60),V(-158,0,-68),V(-184,0,-68),V(-205,8,-68)},9)
	part(art,"Headland",C(-214,-2.5,-68),V(28,4,60),"8cd453",nil,true)
	part(art,"Lookout",C(-215,3.7,-68),V(20,8.6,25),"bc6943",nil,true)
	for i=-6,6 do
		part(art,"Deck",C(-215,8.05,-68+2*i),V(20,.18,1.95),if i%2==0 then "e3914c" else "f7ad68")
	end
	for _,s in {-1,1} do
		for i=0,5 do
			part(art,"Timber",C(-225+i*4,9.2,-68+12*s),V(.5,2.6,.5),"ad5832",nil,true)
		end
		part(art,"Timber",C(-215,10,-68+12*s),V(21,.45,.48),"ffdaa1",nil,true)
		part(art,"Timber",C(-215,8.9,-68+12*s),V(20,.32,.35),"ffdaa1",nil,true)
	end
	part(art,"Timber",C(-225,9.2,-68),V(.5,2.4,24),"b56538",nil,true)
	local yaw = CFrame.Angles
	for _,s in {-1,1} do
		place(art,"Lantern",C(-206,8.15,-68+8*s)*yaw(0,math.pi,0))
		place(art,"Bench",C(-222,8.15,-68+s*6)*yaw(0,math.pi/2,0))
		for i=1,5 do
			local cf=C(-115-i*13,-.45,-67+s*(13+i%3*4))
			if s<0 then cf=C(-115-i*13,-.45,-80-i%2*2) end
			place(art,"Tree",cf,Color3.fromHex(if i%2==0 then "89cf45" else "ffac47"),1.6+i%2*.4)
			place(art,"Shrub",cf*C(3,0,2))
		end
		for i=0,5 do
			local p=C(-184-i*4.2,1.08+i*1.6,-68+4.8*s)
			part(art,"Timber",p,V(.46,2.24,.46),"995034")
			if i<5 then
				part(art,"Timber",p*C(-2.1,1.73,0)*yaw(0,0,-.364),V(4.65,.35,.4),"ffcc8d")
			end
		end
	end
	-- Small telescope pointed back towards the districts.
	local scope=CFrame.lookAt(V(-213,11,-74),V(-94,6,-145))
	part(art,"Timber",C(-213,9.6,-74),V(.5,3,.5),"8a4429")
	for i,hex in {"694132","eda93b","ffdf73","52364a","64ebe9"} do
		local d=if i==5 then 1.15 else .47+i*.25
		part(art,"Scope",scope*C(0,0,1.8-i*.63)*yaw(0,math.pi/2,0),V(if i==5 then .12 else .68,d,d),hex,Enum.PartType.Cylinder)
	end
	Kit.board(art,C(-26,3.3,-6)*yaw(0,1.16,0),"<  Orchard",8,"98eabb")
	Kit.board(art,C(-39,3.3,-49)*yaw(0,-.65,0),"Breakfast",8,"ffcd56")
	Kit.board(art,C(-101,3.3,-76)*yaw(0,.87,0),"<  Lookout",8,"99ecd0")
	Kit.board(art,C(-52,3.3,-94)*yaw(0,math.pi,0),"Plaza  >",7,"fff0c7")
	place(art,"Cottage",C(-112,-.46,-83)*yaw(0,.69,0),Color3.fromHex("ec5345"),1.35)
	place(art,"Bench",C(-103,-.44,-83)*yaw(0,.6,0))
	for i=0,3 do
		local hue=({"f34c51","ff9b24","cf5acd","ff6356"})[i+1]
		local row=C(-81-i*10,-.45,-43)*yaw(0,-.26,0)
		part(art,"Timber",row,V(7,.85,19),"cb7746")
		part(art,"Soil",row*C(0,.45,0),V(6.45,.14,18.5),"89492f")
		for _,z in {-6,0,6} do
			local tree=row*C(0,.45,z)
			place(art,"Tree",tree,Color3.fromHex("77c941"),1.1)
			for j=0,4 do
				local fruit=tree*yaw(0,j*1.257,0)*C(0,4+j%2*1.35,1.93)
				part(art,"Apple",fruit,V(.95,1,.95),hue,Enum.PartType.Ball)
			end
		end
		Kit.crate(art,row*C(.4,0,-11),hue)
		place(art,"Border",row*C(0,0,10)*yaw(0,math.pi/2,0))
		place(art,"Tree",C(-59-i*6,-.5,-81-i%2*6),Color3.fromHex(hue),1.5)
		place(art,"Shrub",C(-61-i*5,-.5,-76-i%2*5),nil,1.4)
	end
	for _,pos in {V(-38,0,-19),V(-51,0,-37),V(-51,0,-63),V(-41,0,-82),V(-67,0,-48),V(-85,0,-70),V(-101,0,-93),V(-122,0,-53),V(-150,0,-60),V(-171,0,-74)} do
		local lantern=place(art,"Lantern",C(pos)*yaw(0,.7,0))
		Kit.lamp(lantern:FindFirstChild("Light") :: BasePart,.67,9)
		place(art,"Shrub",C(pos+V(1.5,-.43,0)),nil,.77)
	end
	for i=1,9 do
		local cf=C(-57-i*3.8,-.47,-54-i*1.9)
		for j=-1,1 do
			part(art,"Grass",cf*C(j*.39,.46,j*.35)*yaw(0,0,-j*.36),V(.32,if j==0 then 1.5 else 1.12,.29),"66b034")
		end
		part(art,"Bud",cf*C(0,1.25,0),V(.53,.53,.53),if i%2==0 then "ff654d" else "fff5bc",Enum.PartType.Ball)
	end
	art.Parent=root
end

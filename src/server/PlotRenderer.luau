--!strict
local ServerStorage = game:GetService("ServerStorage")
local kit = ServerStorage:WaitForChild("PlotKit")
local PlotRenderer = {}
local Kit = require(script.Parent.MarketKit)
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local part = Kit.part

local function place(root: Model, name: string, frame: CFrame, colours: {[string]: string}?): Model
	local model = kit:FindFirstChild(name) :: Model
	local copy = model:Clone()
	for _, piece in copy:GetChildren() do
		if piece:IsA("BasePart") then
			piece.CFrame = frame * piece.CFrame
			if colours and colours[piece.Name] then piece.Color = Color3.fromHex(colours[piece.Name]) end
		end
	end
	copy.Parent = root
	return copy
end

function PlotRenderer.Clear(plot: Model, replacing: boolean?): ()
	local art = plot:FindFirstChild("Kitchen")
	if art then art:Destroy() end
	plot:SetAttribute("Appearance",nil)
	local plate = plot:FindFirstChild("HomeGriddle") :: BasePart
	plate.Transparency = 1
	local vacant=plot:FindFirstChild("Vacant")
	if vacant then vacant:Destroy() end
	if not replacing then
		local yard=Instance.new("Model")
		yard.Name="Vacant"
		local cf=(plot:FindFirstChild("Floor") :: BasePart).CFrame+Vector3.yAxis*.25
		for _,side in {-1,1} do
			Kit.place(yard,"Border",cf*C(side*8,0,-11)*A(0,math.pi/2,0))
			Kit.place(yard,"Shrub",cf*C(side*8,0,8))
		end
		-- Cover the occupied collision volume without suggesting an active station.
		part(yard,"Timber",plate.CFrame,V(6,2,4),"b86439")
		for _,y in {.28,1.72} do part(yard,"Trim",plate.CFrame*C(0,y-1,0),V(6.13,.42,4.12),"eba15c") end
		Kit.place(yard,"Shrub",plate.CFrame*C(0,1,0))
		Kit.place(yard,"Bench",cf*C(7,0,-3)*A(0,math.pi,0))
		Kit.place(yard,"Mascot",cf*C(0,0,7)*A(0,math.pi,0),nil,.68)
		yard.Parent=plot
	end
	local sign = plot:FindFirstChild("PlotSign") :: BasePart
	local label = sign:FindFirstChildWhichIsA("TextLabel",true)
	if label then label.BackgroundColor3=Color3.fromRGB(111,68,48); label.Text = "Plot " .. tostring(plot:GetAttribute("PlotIndex")) end
end

function PlotRenderer.Sync(plot: Model, player: Player, data: any): ()
	local u, gear, r = data.Upgrades, data.Gear, data.Rebirth
	local pan, stove = gear.ActivePan, gear.ActiveGriddle
	local gym, batter = math.floor(u.Training/5), math.floor(u.Batter/5)
	local key = table.concat({player.UserId,pan,stove,gym,batter,u.Pan // 5,u.Griddle // 5,r},"/")
	if plot:GetAttribute("Appearance") == key then return end
	PlotRenderer.Clear(plot,true)
	local frame = (plot:FindFirstChild("Floor") :: BasePart).CFrame + Vector3.yAxis*.25
	local anchor = plot:FindFirstChild("HomeGriddle") :: BasePart
	local station = anchor.CFrame - Vector3.yAxis
	local root = Instance.new("Model")
	root.Name = "Kitchen"
	place(root,"Garden",frame)
	local front=frame*A(0,math.pi,0)
	local gymColor=({"53dcb9","49bcff","c998ff","ffcb45"})[gym+1]
	Kit.board(root, front*C(-7,3.3,-.7),"GYM  "..tostring(gym+1),4.8,gymColor)
	local tower=front*C(0,0,-7)
	for i,hex in {"aa5738","ffbc38","fff1ad"} do
		local d=10.2-i*.43
		part(root,"Plinth",tower*C(0,.06*i,0)*A(0,0,math.pi/2),V(.09,d,d),hex,Enum.PartType.Cylinder)
	end
	for _,s in {-1,1} do
		local post=tower*C(4.7*s,0,-1.8)
		part(root,"Timber",post*C(0,1.95,0),V(.24,4,.24),"a8502e")
		part(root,"Topper",post*C(0,4.1,0),V(.55,.55,.55),"ffce4c",Enum.PartType.Ball)
		part(root,"Flag",post*C(.82*s,3.35,0),V(1.63,1.07,.16),if r==0 then "ff6848" else "b77bff")
		if r>0 then Kit.place(root,"Shrub",front*C(s*5,0,9),nil,.78) end
	end
	Kit.board(root,front*C(7,3.27,-1.1),stove.."  "..tostring(u.Griddle // 5+1),5.8,"ffdda1")
	place(root,"Gym" .. gym,(plot:FindFirstChild("TrainingAnchor") :: BasePart).CFrame)
	local enamel = if stove=="Menta" then "21b9a1" elseif stove=="Uva" then "8345ce" else "ed3834"
	place(root,"Stove",station,{Enamel=enamel,Trim=if u.Griddle==15 then "ffb522" else "fff0c7"})
	if stove~="Coral" then place(root,stove,station) end
	local rims = if pan=="Cobre" then "df8247" elseif pan=="Glaciar" then "40a9ed" else "47495c"
	place(root,"Skillet",station,{
		Rim=rims, Grip=if pan=="Cobre" then "99542c" elseif pan=="Glaciar" then "264c97" else "303244",
		Band=if u.Pan==15 then "ffb522" else enamel,
	})
	if pan~="Hierro" then place(root,pan,station) end
	-- Details stay outside the spinning pan and use the existing local attachment frame.
	for _,s in {-1,1} do
		local knob=station*C(.32+s*1.17,.9,-1.815)
		part(root,"Rivet",knob*A(0,math.pi/2,0),V(.11,.18,.18),"ffe1a0",Enum.PartType.Cylinder)
		if stove=="Menta" then
			part(root,"Fin",station*C(2.32,1.14,s*.95)*A(.28*s,0,0),V(.17,.68,1.25),"68ffe1")
		elseif stove=="Uva" then
			for j=0,2 do
				part(root,"Grape",station*C(2.29,1.2-.33*j,s*(.68+.18*(j%2))),V(.53,.53,.53),"bf84ff",Enum.PartType.Ball)
			end
		end
		if pan=="Glaciar" then
			part(root,"Ice",station*C(2.57,1.93,s*.31)*A(.38*s,0,.68),V(.41,.67,.33),"8eeaff").Material=Enum.Material.Neon
		end
	end
	place(root,"Pancake",station)
	if batter>0 then place(root,"Batter"..batter,station) end
	if u.Griddle==15 then place(root,"Master",station*CFrame.new(-.75,.92,-1.82)) end
	if u.Pan==15 then place(root,"Master",station*CFrame.new(2.6,1.8,-.22)) end
	if r>=1 then
		for _,side in {-1,1} do place(root,"Tree",frame*CFrame.new(side*9,0,9)) end
	end
	if r>=2 then
		local hue = Color3.fromHSV((r*.083)%1,.67,1):ToHex()
		local canopy = place(root,"Banner",frame*CFrame.new(0,0,10.5))
		for _, stripe in canopy:GetChildren() do
			if stripe.Name=="Awning" and stripe:IsA("BasePart") and stripe.Color.G<.5 then stripe.Color=Color3.fromHex(hue) end
		end
	end
	local sign = plot:FindFirstChild("PlotSign") :: BasePart
	local label = sign:FindFirstChildWhichIsA("TextLabel",true)
	if label then label.Text = player.DisplayName .. "   ★ " .. r
		label.BackgroundColor3=Color3.fromHex(if r>=2 then "7a389e" elseif r==1 then "087969" else "77371e") end
	anchor.Transparency = 1
	root.Parent = plot
	plot:SetAttribute("Appearance",key)
end

return PlotRenderer

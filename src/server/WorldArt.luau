--!strict
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local PlotRenderer=require(script.Parent.PlotRenderer)
local Kit = require(script.Parent.MarketKit)
local place, sign = Kit.place, Kit.sign
local zones = require(RS.Shared.ZoneContract)
local World = {}

function World.Build(root: Model): ()
	Lighting.ClockTime, Lighting.Brightness = 15.35, 2.05
	Lighting.ExposureCompensation = -.08
	Lighting.Ambient = Color3.fromRGB(143,123,137)
	Lighting.OutdoorAmbient = Color3.fromRGB(173,163,169)
	Lighting.GlobalShadows, Lighting.ShadowSoftness = true,.4
	Lighting.FogColor, Lighting.FogStart, Lighting.FogEnd = Color3.fromRGB(164,221,255),130,380
	local bloom=Instance.new("BloomEffect")
	bloom.Name,bloom.Intensity,bloom.Size,bloom.Threshold="MorningBloom",.16,18,1.45
	bloom.Parent=Lighting
	local grade=Instance.new("ColorCorrectionEffect")
	grade.Name,grade.Contrast,grade.Saturation,grade.TintColor="BreakfastSun",.043,.065,Color3.fromRGB(255,250,243)
	grade.Parent=Lighting
	root.Destroying:Once(function() bloom:Destroy(); grade:Destroy() end)
	for _,plot in root:GetChildren() do
		if plot:IsA("Model") and plot:GetAttribute("PlotIndex") then PlotRenderer.Clear(plot) end
	end
	local art = Instance.new("Model")
	art.Name="BreakfastTrail"
	local colors = {Color3.fromHex("ffa83a"), Color3.fromHex("68cb54"), Color3.fromHex("ff8266")}
	for _, s in {-1,1} do
		for i=0,5 do
			local z=-17-i*16
			place(art,"Lantern",CFrame.new(6.1*s,0,z)*CFrame.Angles(0,if s==1 then math.pi else 0,0))
			place(art,"Shrub",CFrame.new(9*s,0,z+1),nil,.85)
			place(art,"Tree",CFrame.new(10*s,0,z-7),colors[1+i%3],1.2+i%2*.45)
			if i==0 or i==4 then
				place(art,"Cottage",CFrame.new(15*s,0,z-3)*CFrame.Angles(0,-s*.72,0),if s==1 then colors[3] else colors[1])
			end
		end
		place(art,"Mascot",CFrame.new(s*8,.1,-11)*CFrame.Angles(0,-s*.58,0),nil,.8)
		for i=-4,4 do
			place(art,"Hills",CFrame.new(i*44,0,s*193),nil,1.1)
			if s==1 or (i~=-2 and i~=-1) then place(art,"Hills",CFrame.new(s*193,0,i*44),nil,1.1) end
			if s==1 or i~=-2 then place(art,"Tree",CFrame.new(s*171,-.45,i*43),colors[1+i%3],2.6) end
		end
		for i=-2,2 do
			place(art,"Tree",CFrame.new(s*132,-.45,if s==-1 and i==-2 then -42 else i*32),colors[1+i%3],1.5)
		end
	end
	for i=1,6 do
		local arrow=place(art,"Route",CFrame.new(-i*14,.14,-106))
		for _, piece in arrow:GetChildren() do
			if piece:IsA("BasePart") then
				local pivot=CFrame.new(-i*14,.14,-106)
				piece.CFrame=pivot*CFrame.Angles(0,math.pi/2,0)*pivot:ToObjectSpace(piece.CFrame)
			end
		end
	end
	for i=1,8 do place(art,"Route",CFrame.new(0,.07,-4-i*11)) end
	for i=0,8 do place(art,"Paving",CFrame.new(0,0,-102+i*9.93)) end
	for _,side in {-1,1} do
		for _,z in {-25,-39,-55,-74,-90} do
			place(art,"Border",CFrame.new(6.72*side,0,z))
		end
		for _,x in {17,27,39,52,74,95} do
			place(art,"Tree",CFrame.new(x*side,-.45,if x==52 then -8 else -10-x%9),colors[1+x%3],1.4+x%3*.37)
			place(art,"Tree",CFrame.new(x*side,-.45,if x==52 then 9 elseif x==74 then 11 else 13+x%7),colors[1+x%3],1.7)
		end
		for i=1,5 do
			place(art,"Cloud",CFrame.new(side*(i*37-12),37+i%3*9,-156+i%2*14),nil,1+i%2*.55)
		end
		place(art,"Shrub",CFrame.new(side*14.9,0,-13),nil,1.42)
		place(art,"Shrub",CFrame.new(side*10,0,-6.3),nil,.95)
	end
	local entrance=place(art,"Arch",CFrame.new(0,0,-28))
	sign(entrance:FindFirstChild("Banner") :: BasePart,"FLIP A PANCAKE")
	for _, id in zones.DISTRICT_ORDER do
		local info=zones.DISTRICTS[id]
		local district=root:FindFirstChild(id) :: Model
		local gate=place(art,"Arch",CFrame.new(info.Center+Vector3.new(0,0,30)),info.Color)
		sign(gate:FindFirstChild("Banner") :: BasePart,info.Name)
		for _, item in district:GetChildren() do
			if not item:IsA("BasePart") then continue end
			if item.Name=="ArchTop" or item.Name=="ArchPost" then
				item.Transparency=1
				local tag=item:FindFirstChildOfClass("BillboardGui")
				if tag then tag.Enabled=false end
			elseif item.Name:match("^PublicGriddle") then
				local frame=item.CFrame*CFrame.new(0,-1,0)*CFrame.Angles(0,math.pi,0)
				item.Transparency=1
				local kitchen=Instance.new("Model")
				kitchen.Name="Kitchen"
				local color=if id=="Breakfast" then Color3.fromHex(({PublicGriddle1="ef5042",PublicGriddle2="16bb98",PublicGriddle3="bb74eb"})[item.Name]) else info.Color
				place(kitchen,"Stove",frame,color)
				place(kitchen,"Skillet",frame)
				place(kitchen,"Pancake",frame)
				if id~="Breakfast" then place(kitchen,"Banner",frame*CFrame.new(0,0,4)) end
				kitchen.Parent=item
			end
		end
		for _,s in {-1,1} do
			place(art,"Tree",CFrame.new(info.Center+Vector3.new(s*30,0,-16)),info.Color,2.4)
			place(art,"Shrub",CFrame.new(info.Center+Vector3.new(s*12,0,24)),nil,1.4)
		end
	end
	require(script.Parent.OrchardWalk)(art)
	require(script.Parent.BreakfastMarket)(art,zones.DISTRICTS.Breakfast.Center)
	art.Parent=root
end

return World

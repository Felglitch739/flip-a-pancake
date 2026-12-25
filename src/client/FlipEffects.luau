--!strict
local Debris=game:GetService("Debris")
local TweenService=game:GetService("TweenService")
local Audio=require(script.Parent:WaitForChild("MarketAudio"))
local Effects={}
local function socket(part: BasePart, offset: Vector3): Attachment
	local a=Instance.new("Attachment")
	a.Position,a.Parent=offset,part
	return a
end

function Effects.launch(cake: Part, event: any, reduced: boolean): Trail?
	local ice=event.Pan=="Glaciar"
	local copper=event.Pan=="Cobre"
	Audio.hit(event.Station,"Pan",if ice then 1.52 elseif copper then 1.26 else 1.09)
	if event.Quality~="Burnt" then Audio.hit(event.Station,"Air",if event.Height>55 then .86 else 1.14) end
	if reduced or event.Quality~="Perfect" then return nil end
	local trail=Instance.new("Trail")
	trail.Attachment0=socket(cake,Vector3.new(0,0,-.42))
	trail.Attachment1=socket(cake,Vector3.new(0,0,.42))
	trail.Color=ColorSequence.new(Color3.fromHex("fff9c6"),Color3.fromHex(if ice then "3cf5ff" elseif copper then "ff743a" else "ffba23"))
	trail.LightEmission,trail.Lifetime,trail.FaceCamera=.54,.13,true
	trail.WidthScale=NumberSequence.new(1,0)
	trail.Transparency=NumberSequence.new(.05,1)
	trail.Parent=cake
	return trail
end

local impact: {[string]: number}={Normal=1,Big=1.08,Large=1.16,Huge=1.24,Immense=1.32,Abyssal=1.4}
local notes: {[string]: number}={Common=1,Uncommon=1.07,Rare=1.14,Mythic=1.22}
local rarityColors: {[string]: string}={Common="ffed9b",Uncommon="71ffbb",Rare="73ceff",Mythic="ec83ff",Secret="ff5685"}
function Effects.burst(event: any, pos: Vector3, reduced: boolean)
	local prize=event.Reveal
	local perfect=event.Quality=="Perfect"
	local color=Color3.fromHex(if prize then rarityColors[prize.Rarity] or "ffdc71" else "64565a")
	local weight=if prize then impact[prize.Size] or 1 else 1
	Audio.hit(event.Station,event.Quality,(if prize then notes[prize.Rarity] or 1 else 1)/math.sqrt(weight))
	local at=socket(event.Station,event.Station.CFrame:PointToObjectSpace(pos))
	at.Name="FlipReveal"
	Debris:AddItem(at,1.1)
	if reduced then return end
	local fx=Instance.new("ParticleEmitter")
	fx.Name,fx.Rate="Burst",0
	fx.Texture="rbxasset://textures/particles/"..(if prize then "sparkles_main.dds" else "smoke_main.dds")
	fx.Color=ColorSequence.new(color)
	fx.Lifetime=NumberRange.new(.33,if prize then .55 else .8)
	fx.LightEmission=if prize then .72 else 0
	fx.Speed=if perfect then NumberRange.new(7,13) elseif prize then NumberRange.new(3,6) else NumberRange.new(1.7,4)
	fx.SpreadAngle=if prize then Vector2.new(180,180) else Vector2.new(36,36)
	fx.Acceleration=Vector3.yAxis*(if prize then -12 else 4)
	fx.Size=if prize then NumberSequence.new(if perfect then 1.48 else .91,0) else NumberSequence.new(.96,3.2)
	fx.Transparency=NumberSequence.new(if prize then 0 else .23,1)
	fx.RotSpeed=NumberRange.new(-120,120)
	fx.Parent=at
	fx:Emit(math.round(weight*(if perfect then 16 elseif prize then 8 else 9)))
	if perfect then
		local light=Instance.new("PointLight")
		light.Color,light.Range,light.Brightness=color,7,1.35
		light.Parent=at
		TweenService:Create(light,TweenInfo.new(.23),{Brightness=0}):Play()
	end
end
return Effects

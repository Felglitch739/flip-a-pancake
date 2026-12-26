--!strict
local SoundService=game:GetService("SoundService")
local Debris=game:GetService("Debris")
local TweenService=game:GetService("TweenService")
local Audio={}
-- Creator Store effects by ProSoundEffects and DailySoundsFX (Pop).
local clips: {[string]: {number}}={
	Sizzle={9114542867,.085}, Birds={9112750044,.16},
	Air={9120972321,.22}, Pan={9125781216,.22}, Perfect={9126073001,.29},
	Good={106984966606682,.44}, Burnt={9119121299,.32},
	-- Synth Sparkle Tone Bell Ding. Its first .13 s is silent.
	Note={9126073318,.3,.13},
}
local bus=Instance.new("AudioDeviceOutput")
bus.Name="BreakfastOutput"
bus.Parent=SoundService
local function wire(from: Instance, to: Instance, owner: Instance)
	local link=Instance.new("Wire")
	link.SourceInstance,link.TargetInstance=from,to
	link.Parent=owner
end
local listener=Instance.new("AudioListener")
listener.AudioInteractionGroup="Pancake"
listener.Parent=workspace.CurrentCamera
wire(listener,bus,bus)
local cameraChange=workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	listener.Parent=workspace.CurrentCamera
end)
local bank: {[string]: AudioPlayer}={}
for name,clip in clips do
	local player=Instance.new("AudioPlayer")
	player.Name,player.Asset,player.Volume=name,"rbxassetid://"..clip[1],clip[2]
	player.Looping=name=="Sizzle" or name=="Birds"
	player.Parent=bus
	bank[name]=player
	if player.Looping then player:Play() end
end
local emitters: {[BasePart]: AudioEmitter}={}
function Audio.bind(part: BasePart, ambience: string?)
	if emitters[part] then return end
	local emitter=Instance.new("AudioEmitter")
	emitter.Name,emitter.AudioInteractionGroup="MarketSpeaker","Pancake"
	local range=if ambience=="Birds" then 70 else 34
	emitter:SetDistanceAttenuation({[0]=1,[10]=1,[20]=.55,[range]=0})
	if ambience then wire(bank[ambience],emitter,emitter) end
	emitter.Parent=part
	emitters[part]=emitter
end
function Audio.unbind(part: BasePart)
	if emitters[part] then emitters[part]:Destroy(); emitters[part]=nil end
end
function Audio.hit(part: BasePart, sound: string, speed: number, direct: boolean?, level: number?)
	if not emitters[part] then Audio.bind(part,nil) end
	local voice=bank[sound]:Clone()
	voice.PlaybackSpeed=speed
	voice.Volume*=level or 1
	voice.TimePosition=clips[sound][3] or 0
	local output: Instance=if direct then bus else emitters[part]
	if direct then voice.Volume*=.55 end
	wire(voice,output,voice)
	voice.Parent=output
	voice:Play()
	Debris:AddItem(voice,if sound=="Pan" then .45 elseif sound=="Burnt" then .65 else 1.45)
end
-- Pull the ambience down for a moment so the next hit sounds bigger.
function Audio.hush(hold: number)
	for name in {Sizzle=true,Birds=true} do
		local loop=bank[name]
		TweenService:Create(loop,TweenInfo.new(.07),{Volume=clips[name][2]*.25}):Play()
		task.delay(hold,function()
			if loop.Parent then TweenService:Create(loop,TweenInfo.new(.8),{Volume=clips[name][2]}):Play() end
		end)
	end
end
function Audio.destroy()
	cameraChange:Disconnect()
	for part in emitters do Audio.unbind(part) end
	listener:Destroy()
	bus:Destroy()
end
return Audio

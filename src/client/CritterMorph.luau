--!strict
-- Presentation only. The server has already chosen every trait.
-- The pancake stays a pancake for the whole flight, puffs up while it falls,
-- and the critter comes out under one white beat on landing.
local CritterModel=require(script.Parent:WaitForChild("CritterModel"))
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local WARM=Color3.fromHex("ffe9a0")
local PUFFED=.8 -- Share of the fall used to puff up. The rest is held still before the hit.
local LAND=.2 -- Seconds from the burst until the critter's feet touch the pan.
local LEAVE=.68
local TILT=math.rad(60) -- Shows the round top while it puffs up. Edge-on it reads as a box.
local FEET=1.38 -- From the burst down to the pan.
local REVEAL=1.15 -- A bit larger than in the pen.
local AWAY=V(0,4000,0) -- Where the hidden critter waits, so its meshes load before the burst.
local function ease(t: number): number
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

local Morph={LAND=LAND}
-- Short falls only have room for two pulses.
function Morph.pulses(fall: number): number
	return if fall<.55 then 2 else 3
end
-- How many pulses have started at this share of the fall.
function Morph.step(share: number, count: number): number
	return math.clamp(math.floor(share/PUFFED*count)+1,0,count)
end

function Morph.new(prize: any, cake: Part, butter: Part, syrup: Part, count: number)
	local critter=CritterModel.Build(prize.Id,prize.Size,prize.Skin)
	local sizes: {Vector3}={}
	for i,part in critter.Parts do sizes[i]=part.Size end
	-- The pen can show bigger critters than the reveal camera can frame.
	local fit=REVEAL*(1+(critter.Scale-1)*.62)/critter.Scale
	-- Two highlights on one model fight, so a skin outline waits for the cover to clear.
	local outline=critter.Model:FindFirstChildOfClass("Highlight")
	if outline then outline.Enabled=false end
	critter.Model:PivotTo(C(cake.Position+AWAY))
	critter.Model.Parent=cake.Parent
	local cover=Instance.new("Highlight")
	cover.Name,cover.DepthMode="RevealCover",Enum.HighlightDepthMode.Occluded
	cover.FillColor,cover.FillTransparency,cover.OutlineTransparency=WARM,1,1
	cover.Adornee=cake
	cover.Parent=cake.Parent
	local glow=Instance.new("PointLight")
	glow.Color,glow.Range,glow.Brightness=WARM,9,0
	glow.Parent=cake
	local thick,wide,initial=cake.Size.X,cake.Size.Y,cake.Color
	local start=cake.CFrame.Rotation

	local function dough(pos: Vector3, face: CFrame, share: number)
		local through=math.clamp(share/PUFFED,0,1)*count
		local step=Morph.step(share,count)
		local beat=if through>=count then 0 else math.sin((through%1)*math.pi)
		local grown=through/count
		cake.CFrame=C(pos)*start:Lerp(face.Rotation*A(-TILT,0,0)*A(0,0,math.pi/2),ease(share/.4))
		cake.Size=V(thick+.5*grown+.3*beat,wide*(1+.05*step+.1*beat),wide*(1+.05*step+.1*beat))
		cake.Color=initial:Lerp(WARM,.16*step)
		syrup.CFrame=cake.CFrame*C(cake.Size.X*.5,0,0)
		syrup.Size=V(.055,cake.Size.Y*.88,cake.Size.Z*.88)
		butter.CFrame=syrup.CFrame*C(.12,0,0)
		-- Light rises in steps, one per pulse, so each one can be counted.
		glow.Brightness=step*.9
		cover.FillTransparency=1-.17*step-.12*beat
	end

	local function show(pos: Vector3, face: CFrame, age: number, reduced: boolean)
		cover.FillColor=Color3.new(1,1,1)
		cover.FillTransparency=if reduced then 1 else ease((age-.03)/.2)
		cover.Enabled=cover.FillTransparency<1
		-- Even a disabled highlight blocks the skin outline while it points at the same model.
		cover.Adornee=if cover.Enabled then critter.Model else nil
		if outline then outline.Enabled=not cover.Enabled end
		glow.Brightness=0
		local height,drop,turn=1,0,0
		if not reduced then
			if age<LAND then
				height,drop=1.1,.6*(1-(age/LAND)^2)
			else
				local since=age-LAND
				height=1-.18*math.exp(-since*9)*math.cos(since*22)
			end
			turn=math.pi*(1-ease(age/.3))+.3*ease(age/.3)
		end
		local size=fit*(if reduced then 1 else 1-.97*ease((age-LEAVE)/.16))
		local girth=1/math.sqrt(height)
		local stretch=V(girth,height,girth)*size
		local feet=C(pos-V(0,FEET,0)+V(0,drop,0))*face.Rotation*A(0,turn,0)
		for i,part in critter.Parts do
			local offset=critter.Offsets[i]
			-- Turned parts would shear under an uneven stretch, so only their place follows it.
			part.Size=sizes[i]*(if offset.Rotation==CFrame.identity then stretch else V(size,size,size))
			part.CFrame=feet*C(offset.Position*stretch)*offset.Rotation
		end
	end

	return function(pos: Vector3, camera: Camera, share: number, after: number, reduced: boolean)
		local eye=camera.CFrame.Position
		if after<0 then
			dough(pos,CFrame.lookAt(pos,eye),share)
		else
			-- Stay upright on the pan even though the camera looks from above.
			show(pos,CFrame.lookAt(pos,V(eye.X,pos.Y,eye.Z)),after,reduced)
		end
	end
end
return Morph

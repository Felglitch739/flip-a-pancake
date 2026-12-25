--!strict
-- Presentation only. The server has already chosen every trait.
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local species: {[string]: string} = {ButterBlob="ffcc58", BerryBear="be7adf", BaconDragon="ff765a", GoldenSyrupTitan="ffad24"}
local sizes: {[string]: number} = {Normal=1,Big=1.1,Large=1.2,Huge=1.3,Immense=1.4,Abyssal=1.5}
local skins: {[string]: string}={Gold="ffce36",Emerald="3ec96e",Ruby="e03a4c",Diamond="62dcff",Toxic="8ef530",Rainbow="ff6ed6",Secret="824ae8"}
local ranks: {[string]: number}={Common=1,Uncommon=2,Rare=3,Mythic=4}
local function ease(t: number): number
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

return function(prize: any,piece: (string,Vector3,string,CFrame,Enum.PartType)->Part,cake: Part,butter: Part,syrup: Part,coated: boolean)
	local id,skin=prize.Id,prize.Skin
	local scale,rank=sizes[prize.Size] or 1,ranks[prize.Rarity] or 1
	local tint=skins[skin] or species[id] or "ffbe51"
	local dragon,bear,titan=id=="BaconDragon",id=="BerryBear",id=="GoldenSyrupTitan"
	local parts: {{p: Part,cf: CFrame,size: Vector3,side: number,paint: boolean}}={}
	local function add(name: string,cf: CFrame,size: Vector3,color: string,box: boolean?,side: number?)
		local p=piece(name,size,color,cake.CFrame,if box then Enum.PartType.Block else Enum.PartType.Ball)
		p.Transparency,p.CastShadow=1,false
		if color==tint and skin~="Normal" then p.Reflectance=.14 end
		table.insert(parts,{p=p,cf=cf,size=size,side=side or 0,paint=color==tint})
		return p
	end
	local function orb(name: string,x: number,y: number,z: number,d: number,color: string,side: number?)
		return add(name,C(x,y,z),V(d,d,d),color,false,side)
	end
	local body=add("Critter",C(),V(1.86,1.83,1.86),tint)
	for _,s in {-1,1} do
		orb("Eye",s*.34,.1,-.85,.27,"302036")
		orb("Shine",s*.34-.044,.15,-.962,.087,"ffffff")
		add("Blush",C(s*.54,-.105,-.75),V(.245,.12,.11),"ff8793")
		orb("Foot",s*.42,-.69,-.4,.45,tint,s)
		if bear then
			orb("Ear",s*.64,.74,0,.71,"702b82",s)
			for j=0,4 do
				orb("Berry",s*.64+.23*math.cos(j*1.257),.74+.23*math.sin(j*1.257),-.18,.31,tint,s)
			end
			orb("Inner",s*.64,.74,-.31,.33,"ffa7ca",s)
			orb("Muzzle",s*.117,-.19,-.88,.41,"ffe7bc")
			orb("Paw",s*.8,-.29,-.42,.39,tint,s)
		elseif dragon then
			add("Horn",C(.54*s,.83,0)*A(0,0,-.53*s),V(.23,.62,.25),"ffe39c",true)
			for i=0,4 do
				local angle=({.97,.61,-.27,.24,.91})[i+1]
				local y=({.26,.55,.61,.58,.79})[i+1]
				local wing=C(s*(.8+i*.31),y,.23)*A(0,0,s*angle)
				local w=1-i*.092
				add("Wing",wing,V(.53,w,.24),"ae3030",true,s)
				add("Rasher",wing,V(.52,w*.78,.25),"f65b42",true,s)
				add("Stripe",wing*C(0,w*.08,0),V(.54,w*.22,.27),"ffcf96",true,s)
			end
			orb("Muzzle",s*.14,-.24,-.87,.44,"ffba78")
			orb("Nostril",s*.15,-.2,-1.08,.09,"612b2a")
		elseif titan then
			add("Sugar",C(s*.46,1.04,0)*A(0,0,-s*.49),V(.4,.71,.45),"ffe471",true)
			orb("Jewel",s*.6,1.35,0,.23,"fff7aa").Material=Enum.Material.Neon
			add("Drip",C(s*.9,-.22,0),V(.32,1,.34),tint,false,s)
			orb("Drop",s*.91,-.79,0,.31,tint,s)
		else
			add("Melt",C(s*.68,-.59,0),V(1.12,.42,1.18),tint,false,s)
		end
	end
	if dragon then
		-- A quick sideways puff so the flame never covers the face.
		for i=1,6 do
			orb("Ember",0,0,0,.17,if i%2==0 then "ff8c25" else "fff19d",i).Material=Enum.Material.Neon
		end
	elseif titan then
		add("CrownBand",C(0,.91,0),V(1.4,.26,.92),"ffb725")
		orb("SugarGem",0,1.46,0,.29,"fff4ab").Material=Enum.Material.Neon
	end
	if bear then orb("Nose",0,-.13,-1.07,.19,"482539") end
	orb("Smile",0,if bear or dragon then -.395 else -.18,-.928,.18,"56213a")
	add("Butter",C(0,.93,0)*A(0,.35,0),V(.64,if titan then .8 else .25,.53),"fff395",true)
	-- Two brief silhouettes, independent of the actual reward.
	for _,s in {-1,1} do
		orb("Guess",s*.64,.54,0,.63,"ffd371",s)
		add("GuessWing",C(s*1.04,.29,0)*A(0,0,s*.59),V(1.18,.48,.4),"ffe6a3",false,s)
	end
	local glow=Instance.new("PointLight")
	glow.Range,glow.Brightness,glow.Parent=5+rank,0,body
	local count=rank*2+(if skins[skin] then 3 else 0)
	for i=1,count do
		local spark=add("Spark",C(),V(.1,.24,.1),skins[skin] or "fff2ae",true,i)
		spark.Material=Enum.Material.Neon
	end
	local initial=cake.Color
	local start: CFrame?=nil
	return function(pos: Vector3,camera: Camera,u: number,after: number,reduced: boolean)
		if not start then start=cake.CFrame.Rotation end
		local face=CFrame.lookAt(pos,camera.CFrame.Position)
		local form=if coated then ease((u-.83)/.17) else ease((u-.45)/.32)
		local lock=ease((u-.27)/.19)
		local wobble=math.sin((u-.27)*44)*(1-form)
		local hue=if skin=="Rainbow" and not reduced then Color3.fromHSV((u+math.max(0,after)*.55)%1,.7,1) else Color3.fromHex(tint)
		local age=if reduced then 0 else math.max(0,after)
		local bounce=math.sin(math.clamp(age/(.36+.12*(scale-1)),0,1)*math.pi)
		local squash=if reduced then 0 else (.16+.23*(scale-1))*math.exp(-age*7)*math.cos(age*23)*ease((u-.95)/.05)
		local size=scale*(1-.97*ease((age-.61)/.22))
		local gesture=math.sin(math.pi*math.clamp((age-.08)/.46,0,1))
		local turn=if dragon then gesture*.55 elseif bear then -.24*bounce else 0
		local lift=if titan then .35*gesture else 0
		local root=face*C(0,bounce*(.63-.45*(scale-1))+lift,0)*A(0,turn,wobble*.26+bounce*(if bear then .33 else -.13))
		local disk=(start :: CFrame):Lerp(face.Rotation*A(0,0,math.pi/2),lock)
		cake.CFrame=C(pos)*disk*A(0,wobble*.52,0)
		cake.Size=V(.28+.37*math.abs(wobble)+form,2.1+.39*wobble,2.1-.39*wobble)
		cake.Color=initial:Lerp(hue,form)
		syrup.CFrame=cake.CFrame*C(cake.Size.X*.5,0,0)
		syrup.Size=V(.055,cake.Size.Y*.88,cake.Size.Z*.88)
		butter.CFrame=syrup.CFrame*C(.12,0,0)
		cake.Transparency,syrup.Transparency,butter.Transparency=form,form,form
		local stretch=V(1+squash*.53,1-squash,1+squash*.53)
		local wave=if reduced then 0 else math.sin(u*21+age*15)
		glow.Color=hue
		glow.Brightness=if reduced then 0 else rank*.24*math.sin(form*math.pi)
		for _,node in parts do
			local p,cf,s=node.p,node.cf,node.side
			local k=if p==body then 1 else ease((form-.19)/.81)
			if p.Name=="Ember" then
				local f=(age-.13-s*.022)/.28
				if f<=0 or f>=1 then
					if p.Transparency~=1 then p.Transparency=1 end
					continue
				end
				local d=math.sin(f*math.pi)*size*(.55-.045*s)
				p.Transparency=f*f
				p.Size=V(d*1.45,d,d)
				p.CFrame=root*C((-f*1.55+.08*math.sin(s*3))*size,(-.4+f*f*.82)*size,(-1-f*.8)*size)
				continue
			end
			if p.Name=="Guess" or p.Name=="GuessWing" then
				local peak=if p.Name=="Guess" then .365 else .49
				local pulse=1-ease(math.abs(u-peak)/.075)
				if (coated or pulse==0) and p.Transparency==1 then continue end
				p.Transparency=1-pulse
				p.Size=node.size*math.max(.02,pulse)
				p.CFrame=root*cf
				continue
			end
			if p.Name=="Spark" then
				if reduced or age>.49 or (coated and u<.86) then
					if p.Transparency~=1 then p.Transparency=1 end
					continue
				end
				local phase=math.clamp((u-.35)*1.5+age,0,1.5)
				local a=s*math.pi*2/count+phase*2.8
				local radius=1.32+age*1.6+.13*math.sin(s*5)
				p.Transparency=if reduced then 1 else 1-ease(phase*4)*(1-ease((age-.17)/.32))
				p.CFrame=root*C(radius*math.cos(a)*size,radius*math.sin(a)*size,.2)*A(0,0,a+.78)
				if skin=="Rainbow" then p.Color=Color3.fromHSV(s/count,.72,1) end
				continue
			end
			if form==0 or k==0 then continue end
			local alpha=if p==body then 1-ease(form*2) else 1-k
			if p.Transparency~=alpha then p.Transparency=alpha end
			if node.paint and skin=="Rainbow" then p.Color=hue end
			if s~=0 then
				if dragon and p.Name~="Foot" then
					cf=C(.65*s,0,0)*A(0,0,s*(wave*.38-(1-k)*.9))*C(-.65*s,0,0)*cf
				elseif p.Name=="Paw" and s==1 then
					cf=C(gesture*(.22+.11*math.sin(age*37)),gesture*.94,-gesture*.16)*cf
				elseif p.Name=="Drop" then
					cf=C(0,-gesture*.38,0)*cf
				else
					cf=C(0,wave*.105*s,0)*cf
				end
			end
			local dims=node.size*stretch*size*math.max(.02,k)
			if p==body then dims=V(2.1,.36,2.1):Lerp(node.size*stretch*size,form) end
			if not reduced and (p.Name=="Eye" or p.Name=="Shine") and math.abs(age-.35)<.043 then dims*=V(1,.13,1) end
			if p.Name=="Melt" then dims*=V(1+.48*bounce,1-.35*bounce,1) end
			if p.Size~=dims then p.Size=dims end
			p.CFrame=root*C(cf.Position*stretch*size*k)*cf.Rotation
		end
	end
end

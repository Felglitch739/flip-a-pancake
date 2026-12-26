--!strict
-- ButterBlob, in studs. The front faces -Z. Build once and instance for each reveal.
local Assets = game:GetService("AssetService")
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, tau = math.sin, math.cos, 2*math.pi
type Shell = {mesh: EditableMesh, inks: {[string]: number}}
type Layer = {part: MeshPart, center: Vector3, size: Vector3}
type Row = {number}
local function shell(): Shell
	return {mesh=assert(Assets:CreateEditableMesh()), inks={}}
end
local function pigment(s: Shell, color: string): number
	local ink = s.inks[color]
	if not ink then
		ink = s.mesh:AddColor(Color3.fromHex(color), 1)
		s.inks[color] = ink
	end
	return ink
end
local function face(s: Shell, a: number, b: number, c: number, color: string, bColor: string?, cColor: string?)
	local id = s.mesh:AddTriangle(a,b,c)
	s.mesh:SetFaceColors(id,{pigment(s,color),pigment(s,bColor or color),pigment(s,cColor or color)})
end

-- Rings from sole to crown. Optional X offset, lobe depth and superellipse power.
local function sculpt(s: Shell, cf: CFrame, n: number, color: string, rows: {Row}, power: number?, lobes: number?)
	local function curve(x: number)
		return math.sign(x)*math.abs(x)^(power or 1)
	end
	local function pleat(r: number, i: number)
		if not lobes or i%4~=3 then return color end
		return if r<=2 then "ba7152" elseif r==3 then "dbac91" elseif r==4 then "e9cfbf" else color
	end
	local prev: {number} = {}
	for j,r in rows do
		local ring = {}
		for i=1,n do
			local a = (i-1)*tau/n
			local w = 1+(r[5] or 0)*cos(a*(lobes or 0))
			ring[i] = s.mesh:AddVertex(cf*V((r[4] or 0)+curve(sin(a))*r[2]*w,r[1],-curve(cos(a))*r[3]*w))
		end
		if j==1 then
			local pole=s.mesh:AddVertex(cf*V(r[4] or 0,r[1],0))
			for i=1,n do face(s,pole,ring[i],ring[i%n+1],color) end
		else
			for i=1,n do
				local k=i%n+1
				face(s,prev[i],ring[i],ring[k],pleat(j-1,i),pleat(j,i),pleat(j,k))
				face(s,prev[i],ring[k],prev[k],pleat(j-1,i),pleat(j,k),pleat(j-1,k))
			end
		end
		prev=ring
	end
	local top=rows[#rows]
	local pole=s.mesh:AddVertex(cf*V(top[4] or 0,top[1],0))
	for i=1,n do face(s,pole,prev[i%n+1],prev[i],color) end
end

-- Thin inlays, curved around the face. Clockwise outline as seen along +Z.
local function patch(s: Shell, cf: CFrame, color: string, points: {Row}, bulge: number?)
	local middle=s.mesh:AddVertex(cf*V(0,0,-(bulge or 0)))
	local edge={}
	for i,p in points do edge[i]=s.mesh:AddVertex(cf*V(p[1],p[2],p[3] or 0)) end
	for i,v in edge do face(s,middle,v,edge[i%#edge+1],color) end
end
local function oval(s: Shell, cf: CFrame, color: string, x: number, y: number, n: number, bulge: number?)
	local points={}
	for i=1,n do
		local a=i*tau/n
		points[i]={x*sin(a),y*cos(a)}
	end
	patch(s,cf,color,points,bulge)
end

local function butter(s: Shell)
	local white="ffffff" -- Tinted per instance for the chosen skin.
	sculpt(s,C(),20,white,{
		{-.785,.62,.49},{-.71,.84,.63},{-.54,.955,.716},{-.24,1,.75},
		{.22,.986,.741},{.47,.93,.69},{.62,.82,.615},{.709,.61,.51},{.738,.32,.28},
	},.62)
	for _,side in {-1,1} do
		-- Flared butter peaks, one paw up in a wave and one stretched out.
		sculpt(s,C(side*.657,.475,0),10,white,{
			{-.07,.283,.39},{.141,.267,.32,.024*side},{.345,.162,.19,.107*side},
			{.478,.079,.092,.198*side},{.505,.033,.035,.223*side},
		},.81)
		local wave=side==-1
		local arm=C(side*1.039,if wave then .05 else -.236,-.17)*A(0,0,if wave then .69 else -2.15)
		sculpt(s,arm,10,white,{
			{-.35,.136,.125},{-.23,.195,.209},{.065,.191,.208},{.248,.229,.245},
			{.386,.182,.191},{.455,.101,.103},
		})
		sculpt(s,arm*C(-.097,.167,-.164),8,white,{{-.136,.055,.044},{0,.12,.105},{.112,.069,.063}})
		sculpt(s,C(side*.508,-.837,-.28)*A(0,-side*.19,side*.11),10,white,{
			{-.205,.178,.222},{-.158,.243,.297},{-.025,.273,.337},
			{.119,.211,.261},{.18,.135,.156},
		},.78)
	end
end
local function features(s: Shell, eyes: Shell)
	local cocoa,cream="40172a","fff3c4"
	-- Crisp griddle edge with a lighter, rolled upper lip.
	sculpt(s,C(),16,"b75318",{{-.85,.671,.535},{-.788,.828,.636},{-.686,.895,.686},{-.647,.87,.63}},.63)
	sculpt(s,C(),16,"ed9020",{{-.721,.886,.657},{-.665,.932,.69},{-.6,.943,.704},{-.571,.886,.65}},.63)
	sculpt(s,C(0,-.512,-.685)*A(.12,0,0),16,cream,{
		{-.275,.211,.061},{-.217,.426,.105},{-.099,.538,.138},
		{.055,.487,.143},{.167,.371,.112},{.216,.23,.098},
	})
	-- Amber drop on the bib.
	sculpt(s,C(0,-.548,-.836),10,"db6914",{
		{-.128,.059,.018},{-.087,.109,.039},{-.014,.111,.047},{.083,.062,.036},{.168,.009,.008,.015},
	})
	oval(s,C(.044,-.574,-.885),"ffdf72",.023,.038,8)
	for _,side in {-1,1} do
		-- Dark chocolate outline, warm iris, two highlights.
		local eye=C(side*.43,.139,-.736)*A(0,-side*.16,0)
		oval(eyes,eye,cocoa,.203,.248,20,.048)
		oval(eyes,eye*C(0,-.024,-.049),"924319",.161,.188,16,.019)
		oval(eyes,eye*C(0,.032,-.066),"241227",.154,.172,16,.017)
		oval(eyes,eye*C(.057,.092,-.087),"ffffff",.072,.077,12)
		oval(eyes,eye*C(-.077,-.056,-.088),"ffefc8",.032,.035,8)
		local brow=C(side*.439,.451,-.686)*A(0,-side*.19,-side*.23)
		patch(s,brow,"582334",{{-.145,-.029},{-.117,.028},{-.04,.068},{.052,.062},
			{.136,.024},{.145,-.026},{.105,-.046},{.018,-.019},{-.086,-.044}},.018)
		local cheek=C(.673*side,-.132,-.677)*A(0,-side*.51,0)
		oval(s,cheek,"ff6880",.159,.071,14,.023)
		oval(s,cheek*C(.046,.013,-.026),"ffb98d",.056,.017,8)
		local ear=C(side*.787,.716,-.247)*A(.63,-side*.24,-side*.4)
		patch(s,ear,"ff9738",{{0,.169},{.088,-.063},{.082,-.096},{-.087,-.096},{-.092,-.062}},.024)
	end
	-- Wide upturned smile, a tiny incisor and a strawberry tongue.
	local grin=C(0,-.144,-.785)
	patch(s,grin,cocoa,{{-.251,.087},{-.196,.071},{-.088,.041},{.054,.045},{.181,.071},
		{.26,.111},{.249,.027},{.208,-.065},{.124,-.147},{.034,-.179},
		{-.063,-.175},{-.153,-.131},{-.215,-.053}},.022)
	patch(s,grin*C(0,-.102,-.033),"ff6380",{{-.122,0},{-.07,.053},{0,.063},{.068,.051},
		{.125,.004},{.068,-.034},{0,-.049},{-.062,-.041}})
	patch(s,grin*C(.095,.014,-.028),"fffdf5",{{-.052,.027},{.053,.04},{.042,-.021},{.012,-.041},{-.039,-.03}})

end

local function topping(s: Shell)
	-- The maple pool wraps over the brow and pools into a hanging drop.
	sculpt(s,C(-.043,.671,-.051),20,"9d3914",{
		{-.081,.805,.667},{-.012,.82,.68},{.055,.714,.59},{.091,.45,.45},
	},.68)
	sculpt(s,C(-.055,-.029,-.816)*A(.228,0,-.124),10,"b34b13",{
		{.235,.052,.042,-.071},{.272,.104,.082,-.067},{.358,.109,.099,-.064},
		{.466,.072,.085,-.044},{.577,.096,.105,-.024},{.671,.171,.155},
	})
	oval(s,C(-.11,.301,-.848)*A(0,0,.42),"ffbd51",.024,.051,9)
	-- Tilted, double-rolled band and eight gathered folds.
	local hat=C(.125,.721,-.093)*A(-.054,0,.126)
	sculpt(s,hat,14,"fffade",{{-.038,.398,.385},{.016,.465,.452},{.227,.447,.427},{.246,.406,.392}},.8)
	sculpt(s,hat,14,"fffdf3",{{.018,.469,.454},{.064,.475,.459},{.088,.467,.451}},.8)
	sculpt(s,hat,14,"dcab77",{{.184,.454,.444},{.216,.458,.446},{.238,.45,.437}},.8)
	sculpt(s,hat,32,"fffaf3",{
		{.216,.401,.393,0,.03},{.273,.553,.479,0,.079},
		{.426,.601,.531,.016,.144},{.571,.561,.503,.021,.114},
		{.67,.43,.379,.022,.092},{.717,.24,.229,.025,.06},
	},1,8)
	-- Butter seal on the band.
	local pin=hat*C(0,.126,-.47)*A(0,0,.785)
	patch(s,pin,"d97816",{{-.094,.094},{.094,.094},{.094,-.094},{-.094,-.094}})
	patch(s,pin*C(0,0,-.01),"ffda3b",{{-.066,.066},{.066,.066},{.066,-.066},{-.066,-.066}})
end
local function bake(s: Shell, name: string): Layer
	local mesh=s.mesh
	mesh:RemoveUnused()
	local center=mesh:GetCenter()
	for _,id in mesh:GetVertices() do mesh:SetPosition(id,mesh:GetPosition(id)-center) end
	local p=Assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	p.Name=name
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Material=Enum.Material.SmoothPlastic
	p.Color=Color3.new(1,1,1)
	p:SetAttribute("Triangles",#mesh:GetFaces())
	return {part=p,center=center,size=p.Size}
end
local function build(): {Layer}
	local base,trim,eyes=shell(),shell(),shell()
	butter(base)
	features(trim,eyes)
	topping(trim)
	return {bake(base,"Critter"),bake(trim,"ButterTrim"),bake(eyes,"ButterEyes")}
end

-- Do not yield in the render loop. If mesh APIs are disabled or unavailable,
-- CritterMorph keeps its existing parts for this throw.
local ready: {Layer}?=nil
task.spawn(function()
	local ok,result=pcall(build)
	if ok then ready=result else warn("ButterBlob mesh unavailable: ",result) end
end)

return function(parent: Instance, specialSkin: boolean)
	local layers=ready
	if not layers then return nil end
	local parts: {MeshPart}={}
	local triangles=0
	for i,layer in layers do
		local p=layer.part:Clone()
		p.Transparency=1
		p.Parent=parent
		parts[i]=p
		triangles+=p:GetAttribute("Triangles")
	end
	parent:SetAttribute("ButterTriangles",triangles)
	if specialSkin then parts[1].Reflectance=.14 end
	local function pose(root: CFrame, stretch: Vector3, form: number, hue: Color3, blink: boolean)
		if form<=0 then return end
		parts[1].Color=if specialSkin then hue else Color3.fromHex("ffd93b")
		local scale=stretch*math.max(.02,form)
		for i,p in parts do
			local layer=layers[i]
			local dims=layer.size*scale
			if i==3 and blink then dims*=V(1,.12,1) end
			p.Size=dims
			p.CFrame=root*C(layer.center*scale)
			p.Transparency=1-math.min(1,form*1.7)
		end
	end
	return {body=parts[1],pose=pose}
end

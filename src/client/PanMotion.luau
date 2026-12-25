--!strict
-- Client-only rig targets. Every viewer animates the same confirmed flip.
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local KitColor: {[string]: string}={Hierro="54556a",Cobre="da7a39",Glaciar="4ce3ff"}
local function smooth(t: number): number
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

return function(character: Model, pan: string, initial: CFrame, parent: Model)
	local root=character:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid=character:FindFirstChildOfClass("Humanoid")
	local hand=(character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart
	if not root or not humanoid or not hand then return nil end
	local grip=hand:FindFirstChild("RightGripAttachment") :: Attachment?
	local target=Instance.new("Attachment")
	target.Name,target.Position="PanTarget",V(1.65,-.3,-1.6)
	target.Parent=root
	local upper=character:FindFirstChild("RightUpperArm")
	local ik: IKControl?=nil
	local shoulder=character:FindFirstChild("Right Shoulder",true) :: Motor6D?
	local rest=if shoulder and shoulder:IsA("Motor6D") then shoulder.C0 else nil
	if upper then
		local arm=Instance.new("IKControl")
		arm.Name,arm.Type,arm.SmoothTime="Toss",Enum.IKControlType.Position,.018
		arm.ChainRoot,arm.EndEffector,arm.Target=upper,hand,target
		arm.Weight,arm.Parent=0,humanoid
		ik=arm
	end
	local skillet=Instance.new("Model")
	skillet.Name="HandPan"
	local function part(name: string,cf: CFrame,size: Vector3,color: string,round: boolean?): Part
		local p=Instance.new("Part")
		p.Name,p.Size,p.Color=name,size,Color3.fromHex(color)
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
		p.Material=Enum.Material.SmoothPlastic
		if round then
			p.Shape,p.Material,p.Reflectance=Enum.PartType.Cylinder,Enum.Material.Metal,.075
		end
		p.CFrame=cf
		p.Parent=skillet
		return p
	end
	local rim=KitColor[pan] or KitColor.Hierro
	local flat=A(0,0,math.pi/2)
	part("Grip",C(0,0,-.29),V(.35,.31,2.2),"362433")
	part("Band",C(0,0,-.68),V(.38,.35,.27),rim)
	part("Rim",C(0,0,-2.26)*flat,V(.32,2.88,2.88),rim,true)
	part("Plate",C(0,.16,-2.26)*flat,V(.05,2.55,2.55),"232438",true)
	if pan=="Glaciar" then
		for _,s in {-1,1} do part("Ice",C(s*.22,0,.59)*A(0,0,s*.55),V(.28,.54,.44),"94ffff") end
	end
	skillet.WorldPivot=CFrame.identity
	skillet.Parent=parent
	local function pose(t: number, finish: number): CFrame
		local reach=smooth(t/.21)
		local snap=smooth((t-.29)/.18)
		local recover=smooth((t-.5)/.36)
		local drop=smooth((t-finish+.29)/.27)
		local lift=snap-recover*.65
		target.Position=V(1.6+.27*snap,-.86+2.54*lift+.3*(1-reach),-1.73-.5*math.sin(snap*math.pi))
		if ik then ik.Weight=reach*(1-drop)
		elseif shoulder and rest then shoulder.C0=rest*A(0,0,(.99+lift*1.24)*reach*(1-drop)) end
		local pos=if grip then grip.WorldPosition else hand.CFrame:PointToWorldSpace(V(0,-.76,0))
		local cf=C(pos)*root.CFrame.Rotation*A(-.19+.53*snap-.34*recover,.02,0)
		local home=initial*C(0,-.32,2.26)
		cf=home:Lerp(cf,reach*(1-drop))
		skillet:PivotTo(cf)
		return cf*C(0,.32,-2.26)
	end
	local function clear()
		if ik then ik:Destroy() end
		if rest and shoulder and shoulder.Parent then shoulder.C0=rest end
		target:Destroy()
		skillet:Destroy()
	end
	return {pose=pose,clear=clear}
end

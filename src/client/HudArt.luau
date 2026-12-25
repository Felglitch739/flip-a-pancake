--!strict
local TweenService=game:GetService("TweenService")
local GuiService=game:GetService("GuiService")
local Art={}
local ink=Color3.fromHex("49241f")
local offset=UDim2.fromOffset

function Art.edge(o: GuiObject, width: number, color: Color3?)
	local stroke=Instance.new("UIStroke")
	stroke.ApplyStrokeMode,stroke.Color,stroke.Thickness=Enum.ApplyStrokeMode.Border,color or ink,width
	stroke.Parent=o
end

function Art.glaze(o: GuiObject)
	local grad=Instance.new("UIGradient")
	grad.Rotation=90
	grad.Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,Color3.fromRGB(255,255,255)),
		ColorSequenceKeypoint.new(.79,Color3.fromRGB(255,238,215)),
		ColorSequenceKeypoint.new(.81,Color3.fromRGB(237,193,162)),
		ColorSequenceKeypoint.new(1,Color3.fromRGB(224,161,136)),
	})
	grad.Parent=o
end

-- Original miniature illustrations in a 40 x 40 canvas.
function Art.icon(parent: GuiObject, name: string): Frame
	local icon=Instance.new("Frame")
	icon.AnchorPoint,icon.Size,icon.Name=Vector2.new(.5,.5),offset(40,40),name
	icon.BackgroundTransparency=1
	local function shape(x: number,y: number,w: number,h: number,hex: string,angle: number?,line: number?,radius: number?)
		local f=Instance.new("Frame")
		f.AnchorPoint,f.Position,f.Size=Vector2.new(.5,.5),offset(x,y),offset(w,h)
		f.BackgroundColor3,f.BorderSizePixel,f.Rotation=Color3.fromHex(hex),0,angle or 0
		local c=Instance.new("UICorner")
		c.CornerRadius,c.Parent=UDim.new(0,radius or 30),f
		if line then Art.edge(f,line) end
		f.Parent=icon
	end
	if name=="Gear" then
		shape(29,12,24,7,"743e32",-43,2)
		shape(15,24,30,24,"6a4c56",-18,2)
		shape(15,22,25,18,"332636",-18)
		shape(15,22,19,13,"ffb729",-18,1.5)
		shape(14,20,10,6,"fff595",-22,nil,2)
	elseif name=="Pets" then
		for _,s in {-1,1} do
			shape(20+12*s,10,12,14,"ff9956",26*s,2)
			shape(20+12*s,10,6,7,"ffe4a1")
		end
		shape(20,22,34,28,"ffcb66",0,2)
		shape(20,27,16,11,"fff3d4")
		shape(20,25,6,4,"4f2520")
		for _,s in {-1,1} do
			shape(20+8*s,20,4,6,"412022")
			shape(20+12*s,25,5,3,"fa7758")
		end
	elseif name=="Tower" then
		for j=0,2 do shape(20,30-j*8,34,13,"f4a339",0,2) end
		shape(20,12,32,10,"ba5315")
		shape(20,10,13,7,"fff282",-14,1.2,2)
		for _,s in {-1,1} do shape(20+8*s,21,4,5,"482233") end
		shape(20,23,4,3,"482233")
	elseif name=="Rebirth" then
		shape(20,20,31,31,"9a58dc",0,2)
		shape(20,20,25,25,"ffc94d",45,1.7,5)
		shape(20,19,12,12,"fff8bd",45,nil,2)
		shape(34,6,7,7,"ffffff",45,1,1)
	else
		shape(20,11,12,13,"fff2cb",0,2,4)
		shape(20,24,25,26,"aa4414",0,2,8)
		shape(20,25,25,12,"fff1b9",0,nil,3)
		shape(20,25,8,8,"ef5431",45,nil,2)
		shape(20,5,17,7,"ffa927",0,2,3)
		shape(13,16,6,3,"ffebae",-26)
	end
	icon.Parent=parent
	return icon
end

function Art.press(btn: TextButton)
	local scale=Instance.new("UIScale")
	scale.Parent=btn
	local function animate(to: number)
		if GuiService.ReducedMotionEnabled then return end
		TweenService:Create(scale,TweenInfo.new(.105,Enum.EasingStyle.Quad),{Scale=to}):Play()
	end
	btn.MouseEnter:Connect(function() animate(1.05) end)
	btn.MouseLeave:Connect(function() animate(1) end)
	btn.MouseButton1Down:Connect(function() animate(.94) end)
	btn.MouseButton1Up:Connect(function() animate(1) end)
	btn:GetPropertyChangedSignal("Visible"):Connect(function() scale.Scale=1 end)
end
return Art

local TS,UIS,RS=game:GetService("TweenService"),game:GetService("UserInputService"),game:GetService("RunService")
local env=getgenv and getgenv() or _G
if env.GreenBar then pcall(env.GreenBar) end
local home=UDim2.new(.5,0,0,40)

local function new(c,p,props) local o=Instance.new(c) for k,v in pairs(props) do o[k]=v end o.Parent=p return o end
local parent=(gethui and gethui()) or game:GetService("CoreGui")
local gui=new("ScreenGui",nil,{Name="GreenBar",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=999999})
local h=new("Frame",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,20),Size=UDim2.fromOffset(420,22),BackgroundTransparency=1,Active=true})
local glow=new("ImageLabel",h,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,40,1,40),BackgroundTransparency=1,Image="rbxassetid://5028857084",ImageColor3=Color3.fromRGB(0,140,45),ImageTransparency=1,ScaleType=Enum.ScaleType.Slice,SliceCenter=Rect.new(24,24,276,276)})
local bar=new("Frame",h,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ClipsDescendants=true,ZIndex=2})
new("UIGradient",bar,{Rotation=90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(40,170,70)),ColorSequenceKeypoint.new(.45,Color3.fromRGB(0,100,30)),ColorSequenceKeypoint.new(1,Color3.fromRGB(0,55,18))})})
new("UIStroke",bar,{Color=Color3.fromRGB(0,35,12)})
local sh=new("Frame",bar,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=3})
local sg=new("UIGradient",sh,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.4,1),NumberSequenceKeypoint.new(.5,.75),NumberSequenceKeypoint.new(.6,1),NumberSequenceKeypoint.new(1,1)})})
local title=new("TextLabel",bar,{Position=UDim2.fromOffset(30,0),Size=UDim2.new(1,-30,1,0),BackgroundTransparency=1,Font=Enum.Font.GothamMedium,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=Color3.fromRGB(220,255,225),TextStrokeTransparency=.6,Text="irish.lol",MaxVisibleGraphemes=0,ZIndex=4})
local clover=new("TextLabel",bar,{Position=UDim2.fromOffset(6,0),Size=UDim2.new(0,20,1,0),BackgroundTransparency=1,TextSize=16,Text="🍀",ZIndex=4})
local lbl=new("TextLabel",bar,{Position=UDim2.fromOffset(0,0),Size=UDim2.new(1,-8,1,0),BackgroundTransparency=1,Font=Enum.Font.GothamMedium,TextSize=11,TextXAlignment=Enum.TextXAlignment.Right,RichText=true,TextColor3=Color3.fromRGB(180,230,190),TextStrokeTransparency=.6,Text="",ZIndex=4})
local cs=new("UIScale",clover,{})
local acl=new("Frame",bar,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.fromScale(.5,1),Size=UDim2.new(0,0,0,2),BackgroundColor3=Color3.fromRGB(90,255,120),BorderSizePixel=0,ZIndex=5})
local sc=new("UIScale",h,{})
local cons={}
cons[6]=h.MouseEnter:Connect(function() TS:Create(sc,TweenInfo.new(.15),{Scale=1.06}):Play() end)
cons[7]=h.MouseLeave:Connect(function() TS:Create(sc,TweenInfo.new(.15),{Scale=1}):Play() end)
gui.Parent=parent
TS:Create(h,TweenInfo.new(.5,Enum.EasingStyle.Quint),{Position=home}):Play()
task.spawn(function() for n=1,9 do task.wait(.06) title.MaxVisibleGraphemes=n end end)

local t,fr,acc=0,0,0
local ST=game:GetService("Stats")
cons[1]=RS.RenderStepped:Connect(function(dt) t+=dt fr+=1 acc+=dt
	if acc>=.5 then local ok,pg=pcall(function() return math.floor(ST.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
		local f=fr/acc local c=f>=50 and "#7CFF8A" or f>=30 and "#FFD45A" or "#FF5A5A"
		lbl.Text=('<font color="%s">%d fps</font>  ·  %s ms  ·  %s'):format(c,f,ok and pg or "?",os.date("%H:%M")) fr,acc=0,0 end
	clover.Rotation=(t*180)%360 cs.Scale=1+math.sin(t*4)*.08
	acl.Size=UDim2.new(.3+math.sin(t*2)*.25,0,0,2)
	sg.Offset=Vector2.new((t*.6)%1.6*2-1.6,0)
	glow.ImageTransparency=h.Visible and .55+(math.sin(t*1.5*math.pi)+1)*.15 or 1 end)
cons[2]=UIS.InputBegan:Connect(function(i,p) if not p and i.KeyCode==Enum.KeyCode.RightShift then h.Visible=not h.Visible if not h.Visible then set_menu(false) end end end)
local menu=new("Frame",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,68),Size=UDim2.fromOffset(420,0),BackgroundColor3=Color3.fromRGB(10,30,16),BorderSizePixel=0,ClipsDescendants=true,Visible=false})
new("UIStroke",menu,{Color=Color3.fromRGB(0,100,30)})
local list=new("ScrollingFrame",menu,{Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,1,-16),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=Color3.fromRGB(0,140,45),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()})
new("UIListLayout",list,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
local open=false
local function set_menu(v) open=v
	if v then menu.Visible=true end
	local tw=TS:Create(menu,TweenInfo.new(.25,Enum.EasingStyle.Quint),{Size=UDim2.fromOffset(420,v and 220 or 0)}) tw:Play()
	if not v then tw.Completed:Once(function() if not open then menu.Visible=false end end) end end
cons[3]=h.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then set_menu(not open) end end)
local function toggle(name,cb) local on=false
	local b=new("TextButton",list,{Size=UDim2.new(1,0,0,26),BackgroundColor3=Color3.fromRGB(0,55,18),BorderSizePixel=0,AutoButtonColor=false,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Color3.fromRGB(220,255,225),TextXAlignment=Enum.TextXAlignment.Left,Text="   "..name})
	local dot=new("Frame",b,{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-8,.5,0),Size=UDim2.fromOffset(10,10),BackgroundColor3=Color3.fromRGB(40,40,40),BorderSizePixel=0})
	b.MouseButton1Click:Connect(function() on=not on TS:Create(dot,TweenInfo.new(.15),{BackgroundColor3=on and Color3.fromRGB(90,255,120) or Color3.fromRGB(40,40,40)}):Play() pcall(cb,on) end)
	return b end
env.IrishToggle=toggle
env.GreenBar=function() for _,c in ipairs(cons) do c:Disconnect() end gui:Destroy() end

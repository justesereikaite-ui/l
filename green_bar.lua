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
local G1,G2,G3,TXT=Color3.fromRGB(8,22,12),Color3.fromRGB(0,55,18),Color3.fromRGB(90,255,120),Color3.fromRGB(220,255,225)
local FULL=UDim2.new(.92,0,1,-90)
local menu=new("Frame",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,70),Size=UDim2.new(.92,0,0,0),BackgroundColor3=G1,BackgroundTransparency=.08,BorderSizePixel=0,ClipsDescendants=true,Visible=false})
new("UIStroke",menu,{Color=Color3.fromRGB(0,100,30),Thickness=1.5})
new("UIGradient",menu,{Rotation=90,Transparency=NumberSequence.new(0,.15)})
local side=new("Frame",menu,{Size=UDim2.new(0,150,1,0),BackgroundColor3=Color3.fromRGB(4,14,8),BorderSizePixel=0})
new("TextLabel",side,{Position=UDim2.fromOffset(0,10),Size=UDim2.new(1,0,0,30),BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextSize=18,TextColor3=G3,Text="🍀 irish.lol"})
local tabs=new("Frame",side,{Position=UDim2.fromOffset(10,52),Size=UDim2.new(1,-20,1,-62),BackgroundTransparency=1})
new("UIListLayout",tabs,{Padding=UDim.new(0,4)})
local pages=new("Frame",menu,{Position=UDim2.fromOffset(162,12),Size=UDim2.new(1,-174,1,-24),BackgroundTransparency=1})
local close=new("TextButton",menu,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-8,0,8),Size=UDim2.fromOffset(24,24),BackgroundColor3=G2,BorderSizePixel=0,Font=Enum.Font.GothamBold,TextSize=14,TextColor3=TXT,Text="×",ZIndex=5})
local open,cur=false
local function set_menu(v) open=v
	if v then menu.Visible=true end
	local tw=TS:Create(menu,TweenInfo.new(.35,Enum.EasingStyle.Quint),{Size=v and FULL or UDim2.new(.92,0,0,0)}) tw:Play()
	if not v then tw.Completed:Once(function() if not open then menu.Visible=false end end) end end
close.MouseButton1Click:Connect(function() set_menu(false) end)
local function tab(name)
	local pg=new("ScrollingFrame",pages,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=G3,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),Visible=false})
	new("UIListLayout",pg,{Padding=UDim.new(0,6)})
	new("TextLabel",pg,{Size=UDim2.new(1,0,0,30),BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextSize=20,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=TXT,Text=name})
	local b=new("TextButton",tabs,{Size=UDim2.new(1,0,0,30),BackgroundColor3=G2,BackgroundTransparency=1,BorderSizePixel=0,AutoButtonColor=false,Font=Enum.Font.GothamMedium,TextSize=13,TextColor3=Color3.fromRGB(150,190,160),TextXAlignment=Enum.TextXAlignment.Left,Text="  "..name})
	local bar2=new("Frame",b,{Size=UDim2.new(0,2,1,0),BackgroundColor3=G3,BorderSizePixel=0,Visible=false})
	local function sel() if cur then cur.pg.Visible=false cur.bar.Visible=false TS:Create(cur.b,TweenInfo.new(.15),{BackgroundTransparency=1,TextColor3=Color3.fromRGB(150,190,160)}):Play() end
		cur={pg=pg,b=b,bar=bar2} pg.Visible=true bar2.Visible=true TS:Create(b,TweenInfo.new(.15),{BackgroundTransparency=.3,TextColor3=TXT}):Play() end
	b.MouseButton1Click:Connect(sel) if not cur then sel() end
	local T={}
	function T.toggle(name,cb) local on=false
		local r=new("TextButton",pg,{Size=UDim2.new(1,-6,0,34),BackgroundColor3=G2,BackgroundTransparency=.4,BorderSizePixel=0,AutoButtonColor=false,Font=Enum.Font.GothamMedium,TextSize=13,TextColor3=TXT,TextXAlignment=Enum.TextXAlignment.Left,Text="   "..name})
		local sw=new("Frame",r,{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-10,.5,0),Size=UDim2.fromOffset(34,16),BackgroundColor3=Color3.fromRGB(30,40,32),BorderSizePixel=0})
		local k=new("Frame",sw,{Position=UDim2.fromOffset(2,2),Size=UDim2.fromOffset(12,12),BackgroundColor3=Color3.fromRGB(120,130,120),BorderSizePixel=0})
		r.MouseButton1Click:Connect(function() on=not on local ti=TweenInfo.new(.15)
			TS:Create(k,ti,{Position=UDim2.fromOffset(on and 20 or 2,2),BackgroundColor3=on and G3 or Color3.fromRGB(120,130,120)}):Play()
			TS:Create(sw,ti,{BackgroundColor3=on and Color3.fromRGB(0,90,30) or Color3.fromRGB(30,40,32)}):Play() pcall(cb,on) end) end
	function T.button(name,cb)
		local r=new("TextButton",pg,{Size=UDim2.new(1,-6,0,34),BackgroundColor3=Color3.fromRGB(0,90,30),BorderSizePixel=0,Font=Enum.Font.GothamBold,TextSize=13,TextColor3=TXT,Text=name})
		r.MouseButton1Click:Connect(function() pcall(cb) end) end
	return T end
local TABS={} for _,n in ipairs({"Main","Player","Visuals","Misc","Settings"}) do TABS[n]=tab(n) end
cons[3]=h.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then set_menu(not open) end end)
cons[2]=UIS.InputBegan:Connect(function(i,p) if not p and i.KeyCode==Enum.KeyCode.RightShift then h.Visible=not h.Visible if not h.Visible then set_menu(false) end end end)
env.IrishTabs=TABS
env.GreenBar=function() for _,c in ipairs(cons) do c:Disconnect() end gui:Destroy() end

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
local BG,BG2,BG3,LN,AC,TX,TD=Color3.fromRGB(12,12,12),Color3.fromRGB(18,18,18),Color3.fromRGB(26,26,26),Color3.fromRGB(38,38,38),Color3.fromRGB(70,200,90),Color3.fromRGB(215,215,215),Color3.fromRGB(120,120,120)
local F,FB=Enum.Font.Code,Enum.Font.RobotoMono
local FULL=UDim2.new(.92,0,1,-90)
local QI=TweenInfo.new(.18,Enum.EasingStyle.Quint)
local function tw(o,t,i) TS:Create(o,i or QI,t):Play() end
local function hov(b,o,a,c) b.MouseEnter:Connect(function() tw(o,a) end) b.MouseLeave:Connect(function() tw(o,c) end) end
local function pop(o) local u=o:FindFirstChildOfClass("UIScale") or new("UIScale",o,{}) u.Scale=.85 tw(u,{Scale=1},TweenInfo.new(.35,Enum.EasingStyle.Back)) end
local function box(p,props) local f=new("Frame",p,props) f.BorderSizePixel=0 new("UIStroke",f,{Color=LN}) return f end
local menu=new("CanvasGroup",gui,{GroupTransparency=1,BorderSizePixel=0,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,70),Size=UDim2.new(.92,0,0,0),BackgroundColor3=BG,ClipsDescendants=true,Visible=false})
new("UIGradient",new("Frame",menu,{Size=UDim2.new(1,0,0,2),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=3}),{Color=ColorSequence.new(Color3.fromRGB(0,90,30),AC)})
new("UIStroke",menu,{Color=LN})
local top=new("Frame",menu,{Position=UDim2.fromOffset(0,2),Size=UDim2.new(1,0,0,30),BackgroundColor3=BG2,BorderSizePixel=0})
new("TextLabel",top,{Position=UDim2.fromOffset(10,0),Size=UDim2.new(0,120,1,0),BackgroundTransparency=1,Font=FB,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,RichText=true,TextColor3=TX,Text='irish<font color="#46C85A">.lol</font>'})
local tabs=new("Frame",top,{Position=UDim2.fromOffset(130,0),Size=UDim2.new(1,-170,1,0),BackgroundTransparency=1})
new("UIListLayout",tabs,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,2)})
local close=new("TextButton",top,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-6,0,0),Size=UDim2.fromOffset(24,30),BackgroundTransparency=1,Font=F,TextSize=14,TextColor3=TD,Text="x"})
local pages=new("Frame",menu,{Position=UDim2.fromOffset(8,40),Size=UDim2.new(1,-16,1,-48),BackgroundTransparency=1})
local open,cur=false
local function set_menu(v) open=v
	if v then menu.Visible=true end
	local t1=TS:Create(menu,TweenInfo.new(.45,Enum.EasingStyle.Quint),{Size=v and FULL or UDim2.new(.92,0,0,0),GroupTransparency=v and 0 or 1}) t1:Play()
	tw(sc,{Scale=v and .97 or 1},TweenInfo.new(.2,Enum.EasingStyle.Back))
	if not v then t1.Completed:Once(function() if not open then menu.Visible=false end end) end end
close.MouseButton1Click:Connect(function() set_menu(false) end)
hov(close,close,{TextColor3=Color3.fromRGB(255,90,90),Rotation=90},{TextColor3=TD,Rotation=0})
local function tab(name)
	local pg=new("CanvasGroup",pages,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false})
	local cols={}
	for c=0,1 do local col=new("ScrollingFrame",pg,{Position=UDim2.new(c*.5,c*4,0,0),Size=UDim2.new(.5,-4,1,0),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()})
		new("UIListLayout",col,{Padding=UDim.new(0,8)}) cols[c+1]=col end
	local b=new("TextButton",tabs,{Size=UDim2.new(0,80,1,0),BackgroundColor3=BG,BackgroundTransparency=1,BorderSizePixel=0,AutoButtonColor=false,Font=F,TextSize=13,TextColor3=TD,Text=name:lower()})
	local u=new("Frame",b,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.fromScale(.5,1),Size=UDim2.new(0,0,0,1),BackgroundColor3=AC,BorderSizePixel=0})
	local function sel() if cur then cur.pg.Visible=false TS:Create(cur.u,TweenInfo.new(.15),{Size=UDim2.new(0,0,0,1)}):Play() cur.b.TextColor3=TD cur.b.BackgroundTransparency=1 end
		cur={pg=pg,b=b,u=u} pg.Visible=true pg.GroupTransparency=1 pg.Position=UDim2.fromOffset(0,12) tw(pg,{GroupTransparency=0,Position=UDim2.new()},TweenInfo.new(.35,Enum.EasingStyle.Quint))
		local n=0 for _,col in ipairs(cols) do for _,sc2 in ipairs(col:GetChildren()) do if sc2:IsA("Frame") then n+=1 local u2=sc2:FindFirstChildOfClass("UIScale") or new("UIScale",sc2,{}) u2.Scale=.94 task.delay(n*.04,function() tw(u2,{Scale=1},TweenInfo.new(.4,Enum.EasingStyle.Back)) end) end end end b.TextColor3=TX b.BackgroundTransparency=0 TS:Create(u,TweenInfo.new(.15),{Size=UDim2.new(1,0,0,1)}):Play() end
	b.MouseButton1Click:Connect(sel) if not cur then sel() end
	b.MouseEnter:Connect(function() if cur.b~=b then tw(b,{TextColor3=Color3.fromRGB(170,170,170)}) end end)
	b.MouseLeave:Connect(function() if cur.b~=b then tw(b,{TextColor3=TD}) end end)
	local T={}
	function T.section(title,side)
		local sec=box(cols[side or 1],{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=BG2})
		new("UIPadding",sec,{PaddingTop=UDim.new(0,6),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
		new("UIListLayout",sec,{Padding=UDim.new(0,6)})
		new("TextLabel",sec,{Position=UDim2.fromOffset(0,-16),Size=UDim2.new(1,0,0,14),BackgroundTransparency=1,Font=F,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=AC,Text=title:lower()}).Parent=sec
		local S={}
		function S.toggle(n,cb) local on=false
			local r=new("TextButton",sec,{Size=UDim2.new(1,0,0,16),BackgroundTransparency=1,Font=F,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=TD,Text="      "..n})
			local ck=box(r,{AnchorPoint=Vector2.new(0,.5),Position=UDim2.fromScale(0,.5),Size=UDim2.fromOffset(10,10),BackgroundColor3=BG3})
			hov(r,r,{TextColor3=TX},{TextColor3=TD})
			r.MouseButton1Click:Connect(function() on=not on tw(ck,{BackgroundColor3=on and AC or BG3}) pop(ck) tw(r,{TextColor3=on and AC or TD}) pcall(cb,on) end) end
		function S.slider(n,mn,mx,def,cb) local v=def
			local r=new("Frame",sec,{Size=UDim2.new(1,0,0,28),BackgroundTransparency=1})
			local l=new("TextLabel",r,{Size=UDim2.new(1,0,0,14),BackgroundTransparency=1,Font=F,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=TD,Text=n})
			local vl=new("TextLabel",r,{Size=UDim2.new(1,0,0,14),BackgroundTransparency=1,Font=F,TextSize=12,TextXAlignment=Enum.TextXAlignment.Right,TextColor3=TX,Text=tostring(v)})
			local tr=box(r,{Position=UDim2.fromOffset(0,18),Size=UDim2.new(1,0,0,8),BackgroundColor3=BG3,Active=true})
			local fl=new("Frame",tr,{Size=UDim2.fromScale((v-mn)/(mx-mn),1),BackgroundColor3=AC,BorderSizePixel=0})
			local dn=false
			local function upd(x) local a=math.clamp((x-tr.AbsolutePosition.X)/tr.AbsoluteSize.X,0,1) v=math.floor(mn+(mx-mn)*a+.5) tw(fl,{Size=UDim2.fromScale(a,1)},TweenInfo.new(.08)) vl.Text=tostring(v) pcall(cb,v) end
			tr.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dn=true upd(i.Position.X) end end)
			cons[{}]=(UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dn=false end end))
			cons[{}]=(UIS.InputChanged:Connect(function(i) if dn and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then upd(i.Position.X) end end)) end
		function S.button(n,cb)
			local r=box(sec,{Size=UDim2.new(1,0,0,20),BackgroundColor3=BG3})
			local bt=new("TextButton",r,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Font=F,TextSize=12,TextColor3=TX,Text=n})
			hov(bt,r,{BackgroundColor3=Color3.fromRGB(34,34,34)},{BackgroundColor3=BG3})
			bt.MouseButton1Click:Connect(function() r.BackgroundColor3=AC pop(r) tw(r,{BackgroundColor3=BG3},TweenInfo.new(.4)) pcall(cb) end) end
		return S end
	return T end
local TABS={} for _,n in ipairs({"Main","Player","Visuals","Misc","Settings"}) do TABS[n]=tab(n) end
cons[3]=h.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then set_menu(not open) end end)
cons[2]=UIS.InputBegan:Connect(function(i,p) if not p and i.KeyCode==Enum.KeyCode.RightShift then h.Visible=not h.Visible if not h.Visible then set_menu(false) end end end)
env.IrishTabs=TABS
env.GreenBar=function() for _,c in pairs(cons) do c:Disconnect() end gui:Destroy() end

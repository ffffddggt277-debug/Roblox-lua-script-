-- A small Roblox API mock for lifecycle and control-flow checks; not a game simulation.
table.clear = function(t) for k in pairs(t) do t[k] = nil end end
local function signal()
    local listeners = {}
    return {
        Connect = function(_, fn)
            local item = {fn = fn, connected = true}
            listeners[#listeners + 1] = item
            return {Disconnect = function() item.connected = false end}
        end,
        Fire = function(_, ...) for _, item in ipairs(listeners) do if item.connected then item.fn(...) end end end,
    }
end
local vector = {}
vector.__index = function(v, k)
    if k == "Magnitude" then return math.sqrt(v.X*v.X + v.Y*v.Y + v.Z*v.Z) end
    if k == "Unit" then local n = v.Magnitude; return Vector3.new(v.X/n, v.Y/n, v.Z/n) end
    if k == "Dot" then return function(a, b) return a.X*b.X + a.Y*b.Y + a.Z*b.Z end end
end
vector.__add = function(a,b) return Vector3.new(a.X+b.X, a.Y+b.Y, a.Z+b.Z) end
vector.__sub = function(a,b) return Vector3.new(a.X-b.X, a.Y-b.Y, a.Z-b.Z) end
vector.__mul = function(a,b) return Vector3.new(a.X*b, a.Y*b, a.Z*b) end
Vector3 = {new = function(x,y,z) return setmetatable({X=x,Y=y,Z=z}, vector) end}
Vector2 = {new = function(x,y) return {X=x,Y=y} end}
UDim = {new = function(a,b) return {Scale=a, Offset=b} end}
UDim2 = {new = function(a,b,c,d) return {X=UDim.new(a,b), Y=UDim.new(c,d)} end}
Color3 = {new = function(...) return {...} end, fromRGB = function(...) return {...} end}
local frameMeta = {}
frameMeta.__index = {
    GetComponents=function(frame)
        local p=frame.Position
        return p.X,p.Y,p.Z,1,0,0,0,1,0,0,0,1
    end,
}
frameMeta.__index.LookVector=Vector3.new(0,0,-1)
frameMeta.__add = function(frame, v) return CFrame.new(frame.Position.X+v.X,frame.Position.Y+v.Y,frame.Position.Z+v.Z) end
frameMeta.__mul = function(a, b) return CFrame.new(a.Position.X+b.Position.X,a.Position.Y+b.Position.Y,a.Position.Z+b.Position.Z) end
CFrame = {new = function(x,y,z) return setmetatable({Position=Vector3.new(x,y,z)},frameMeta) end, lookAt = function(position, target) return setmetatable({Position=position},frameMeta) end}
Enum = setmetatable({}, {__index=function(t,k) local v=setmetatable({}, {__index=function(_,n) return n end}); rawset(t,k,v); return v end})
local props = setmetatable({}, {__mode="k"})
local methods = {}
local meta = {
    __index = function(obj,key) return methods[key] or props[obj][key] end,
    __newindex = function(obj,key,value)
        local p = props[obj]
        if key == "Parent" then
            if p.Parent then
                local children = props[p.Parent].children
                for i=#children,1,-1 do if children[i] == obj then table.remove(children,i) end end
            end
            if value then table.insert(props[value].children,obj); if props[value].ChildAdded then props[value].ChildAdded:Fire(obj) end end
        end
        p[key] = value
    end,
}
function methods:IsA(class)
    return self.ClassName == class or (class == "BasePart" and (self.ClassName == "Part" or self.ClassName == "VehicleSeat"))
end
function methods:GetChildren() return props[self].children end
function methods:GetDescendants()
    local result = {}
    local function visit(obj) for _, c in ipairs(obj:GetChildren()) do result[#result+1]=c; visit(c) end end
    visit(self); return result
end
function methods:FindFirstChild(name, recursive)
    for _, c in ipairs(self:GetChildren()) do if c.Name == name then return c end end
    if recursive then
        for _, c in ipairs(self:GetChildren()) do local found=c:FindFirstChild(name,true); if found then return found end end
    end
end
function methods:FindFirstChildWhichIsA(class, recursive)
    for _, c in ipairs(self:GetChildren()) do if c:IsA(class) then return c end end
    if recursive then
        for _, c in ipairs(self:GetChildren()) do local found=c:FindFirstChildWhichIsA(class,true); if found then return found end end
    end
end
function methods:GetPivot() return self.pivot or CFrame.new(0,0,0) end
function methods:FireServer(...) if self.reject then error("rejected") end; self.calls=self.calls or {}; table.insert(self.calls,{...}) end
function methods:FindFirstChildOfClass(class) for _, c in ipairs(self:GetChildren()) do if c:IsA(class) then return c end end end
function methods:WaitForChild(name) return assert(self:FindFirstChild(name),name) end
function methods:GetPropertyChangedSignal() return signal() end
function methods:Destroy() self.Parent=nil; self.destroyed=true end
function methods:PivotTo(target) self.pivot=target end
function methods:ChangeState(state) self.state=state end
function methods:GetStateEnabled(state)
    self.stateEnabled=self.stateEnabled or {}
    if self.stateEnabled[state]==nil then return true end
    return self.stateEnabled[state]
end
function methods:SetStateEnabled(state, enabled)
    self.stateEnabled=self.stateEnabled or {}
    self.stateEnabled[state]=enabled
end
function methods:EquipTool(tool) self.equipped=tool end
function methods:UnequipTools() self.equipped=nil end
function methods:GetAttribute() return nil end
function methods:Play() self.playing=true end
function methods:Pause() self.playing=false end
function methods:Resume() self.playing=true end
function methods:Stop() self.playing=false end
Instance = {new=function(class)
    local obj = setmetatable({},meta)
    props[obj] = {ClassName=class, Name=class, children={}, MouseButton1Click=signal(), InputBegan=signal(), InputEnded=signal(), InputChanged=signal(), CharacterAdded=signal(), ChildAdded=signal(), Idled=signal(), AbsoluteContentSize={X=0,Y=0}}
    return obj
end}
local function child(class,name,parent)
    local obj=Instance.new(class); obj.Name=name; obj.Parent=parent; return obj
end
local localPlayer=child("Player","Local")
localPlayer.DisplayName="Local"
localPlayer.CameraMaxZoomDistance=128; localPlayer.CameraMode="Classic"
local playerGui=child("PlayerGui","PlayerGui",localPlayer)
child("Backpack","Backpack",localPlayer)
local character=child("Model","Character")
local humanoid=child("Humanoid","Humanoid",character)
humanoid.WalkSpeed=16; humanoid.JumpPower=50; humanoid.UseJumpPower=false; humanoid.PlatformStand=false; humanoid.MoveDirection=Vector3.new(0,0,0)
humanoid.HipHeight=2; humanoid.MaxSlopeAngle=60; humanoid.AutoRotate=true; humanoid.CameraOffset=Vector3.new(0,0,0); humanoid.MaxHealth=100
local root=child("Part","HumanoidRootPart",character)
root.CFrame=CFrame.new(0,0,0); root.Position=Vector3.new(0,0,0); root.CanCollide=true; root.LocalTransparencyModifier=0; root.AssemblyLinearVelocity=Vector3.new(0,0,0); root.AssemblyAngularVelocity=Vector3.new(0,0,0)
localPlayer.Character=character
local other=child("Player","Alice"); other.DisplayName="Alice"; other.UserId=7; other.AccountAge=100
local players={LocalPlayer=localPlayer, PlayerAdded=signal(), PlayerRemoving=signal(), GetPlayers=function() return {localPlayer,other} end}
local run={Stepped=signal(), Heartbeat=signal()}
local input={InputBegan=signal(), InputChanged=signal(), InputEnded=signal(), JumpRequest=signal(), GetFocusedTextBox=function() return nil end}
local lighting=child("Lighting","Lighting"); lighting.Brightness=1; lighting.ClockTime=9; lighting.FogEnd=100; lighting.GlobalShadows=true; lighting.Ambient=Color3.new(0,0,0)
local world=child("Workspace","Workspace"); world.DescendantAdded=signal(); world.Gravity=196.2; world.CurrentCamera={CameraSubject=humanoid,FieldOfView=70,CFrame={LookVector=Vector3.new(0,0,-1)}}
local storage=child("ReplicatedStorage","ReplicatedStorage")
local remotes=child("Folder","RE",storage)
local toolRemote=child("RemoteFunction","1Too1l",remotes)
function methods:InvokeServer(action, item)
    assert(action=="PickingTools")
    if not self.reject then child("Tool",item,localPlayer:FindFirstChildOfClass("Backpack")) end
end
local storedText, storedData
local function clone(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for k,v in pairs(value) do out[k] = clone(v) end
    return out
end
local http={}
function http:JSONEncode(value) storedData=clone(value); return "serialized" end
function http:JSONDecode(value) assert(value=="serialized"); return clone(storedData) end
isfile=function(path) assert(path=="BrookhavenHubProfiles.json"); return storedText~=nil end
readfile=function(path) assert(path=="BrookhavenHubProfiles.json"); return storedText end
writefile=function(path,value) assert(path=="BrookhavenHubProfiles.json"); storedText=value end
task={spawn=function(fn) fn() end,wait=function() end}
local services={HttpService=http, ReplicatedStorage=storage, Players=players, RunService=run, UserInputService=input, Lighting=lighting, Workspace=world, VirtualUser={CaptureController=function() end,ClickButton2=function() end}}
game={PlaceId=4924922222,GetService=function(_, name) return assert(services[name],name) end}
local chunk=assert(loadfile("BrookhavenHub.lua")); chunk()
local function findText(text)
    local gui=assert(playerGui:FindFirstChild("BrookhavenHub"))
    for _, obj in ipairs(gui:GetDescendants()) do if obj:IsA("TextButton") and obj.Text == text then return obj end end
    error("Missing UI: "..text)
end
local function click(text) findText(text).MouseButton1Click:Fire() end
local function box(placeholder)
    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("TextBox") and obj.PlaceholderText == placeholder then return obj end
    end
    error("Missing text box: "..placeholder)
end
local function tick() run.Stepped:Fire(); run.Heartbeat:Fire(0.1) end
local function named(name)
    for _, obj in ipairs(playerGui:GetDescendants()) do if obj.Name == name then return obj end end
    error("Missing instance: "..name)
end
assert(findText("Установить скорость"))
named("Group_System").MouseButton1Click:Fire(); assert(named("Command console (local)Page").Visible)
click("Настройки"); assert(named("SettingsPage").Visible)
click("English language")
named("Group_Property").MouseButton1Click:Fire(); assert(named("HousesPage").Visible)
assert(findText("Houses").Visible and not findText("Brookhaven car").Visible)
click("House tools"); assert(named("House toolsPage").Visible)
named("Group_Cars").MouseButton1Click:Fire(); assert(named("Brookhaven carPage").Visible)
local carTabs=0
for _, obj in ipairs(named("Sections"):GetChildren()) do if obj:IsA("TextButton") and obj.Visible then carTabs=carTabs+1 end end
assert(carTabs==1)
named("Group_Property").MouseButton1Click:Fire(); assert(named("House toolsPage").Visible)
named("Group_Navigation").MouseButton1Click:Fire()
named("Sections").CanvasPosition=Vector2.new(40,0)
click("Waypoints"); assert(named("Sections").CanvasPosition.X==40)
named("Group_Cars").MouseButton1Click:Fire()
named("Group_Navigation").MouseButton1Click:Fire(); assert(named("Sections").CanvasPosition.X==40 and named("WaypointsPage").Visible)
named("Group_Motion").MouseButton1Click:Fire()
assert(named("MovementPage").Visible and not named("Brookhaven carPage").Visible)
named("Group_Cars").MouseButton1Click:Fire(); assert(named("Brookhaven carPage").Visible)
click("Brookhaven car"); assert(named("Brookhaven carPage").Visible and not named("MovementPage").Visible)
click("–"); assert(not named("Brookhaven carPage").Visible)
click("+"); assert(named("Brookhaven carPage").Visible)
click("Movement"); assert(named("MovementPage").Visible)
input.InputBegan:Fire({KeyCode="RightShift"}, false); assert(not named("MovementPage").Visible)
input.InputBegan:Fire({KeyCode="RightShift"}, false); assert(named("MovementPage").Visible)
click("Русский язык"); assert(findText("Установить скорость"))
box("Поиск функции или раздела").Text="ТРАНСПОРТ"; click("Найти функции")
assert(named("SearchResult"))
click("Очистить результаты поиска")
click("English language"); assert(findText("Set walk speed"))
local favoriteStar=findText("Noclip: OFF").Parent:FindFirstChild("FavoriteToggle")
assert(favoriteStar); favoriteStar.MouseButton1Click:Fire(); assert(favoriteStar.Text=="★")
named("FavoritesShortcut").MouseButton1Click:Fire(); assert(named("FavoritesPage").Visible and named("FavoriteAction"))
named("FavoriteAction").MouseButton1Click:Fire(); tick(); assert(findText("Noclip: ON") and not root.CanCollide)
named("FavoriteAction").MouseButton1Click:Fire(); tick(); assert(findText("Noclip: OFF") and root.CanCollide)
click("Clear favorites"); assert(favoriteStar.Text=="☆" and named("FavoritesHint").Visible)
click("–"); assert(not named("FavoritesPage").Visible)
named("SearchShortcut").MouseButton1Click:Fire(); assert(named("SearchPage").Visible)
box("Search action or section").Text="noclip"; click("Search hub actions"); named("SearchResult").MouseButton1Click:Fire(); tick(); assert(root.CanCollide==false)
click("Noclip: ON"); assert(root.CanCollide==true); click("Clear search results")
click("Set walk speed"); tick(); assert(humanoid.WalkSpeed==32)
click("Enforce speed: ON"); assert(humanoid.WalkSpeed==16)
humanoid.WalkSpeed=22
click("Enforce speed: OFF"); tick(); assert(humanoid.WalkSpeed==32)
click("Accent: blue"); assert(findText("Enforce speed: ON").BackgroundColor3[1]==39)
click("Accent: green"); assert(findText("Enforce speed: ON").BackgroundColor3[1]==32)
click("Accent: blue")
click("Set jump power"); tick(); assert(humanoid.JumpPower==75 and humanoid.UseJumpPower)
click("Noclip: OFF"); tick(); assert(root.CanCollide==false)
click("Noclip: ON"); assert(root.CanCollide==true)
click("Hide avatar locally: OFF"); tick(); assert(root.LocalTransparencyModifier==1)
click("Hide avatar locally: ON"); assert(root.LocalTransparencyModifier==0)
local head=child("Part","Head",character); head.LocalTransparencyModifier=0
click("Hide head locally: OFF"); assert(head.LocalTransparencyModifier==1)
click("Hide avatar locally: OFF"); assert(findText("Hide avatar locally: OFF"))
click("Restore tracked properties"); assert(head.LocalTransparencyModifier==0)
click("Hide avatar locally: OFF"); tick(); assert(root.LocalTransparencyModifier==1)
click("Hide avatar locally: ON"); assert(root.LocalTransparencyModifier==0)
click("Fullbright: OFF"); assert(lighting.Brightness==3)
click("Fullbright: ON"); assert(lighting.Brightness==1 and lighting.FogEnd==100)
click("Fly (Space / Ctrl): OFF"); tick(); assert(humanoid.PlatformStand==true and root:FindFirstChild("BrookhavenHubFly"))
local flyTouch={UserInputType="Touch"}; findText("Hold to fly UP").InputBegan:Fire(flyTouch); tick(); assert(root:FindFirstChild("BrookhavenHubFly").Velocity.Y>0)
input.InputEnded:Fire(flyTouch); tick(); assert(root:FindFirstChild("BrookhavenHubFly").Velocity.Y==0)
click("Fly (Space / Ctrl): ON"); assert(humanoid.PlatformStand==false and not root:FindFirstChild("BrookhavenHubFly"))
local seat=child("VehicleSeat","Seat"); seat.Position=Vector3.new(0,0,0); seat.MaxSpeed=40; seat.ThrottleFloat=1; seat.SteerFloat=0; seat.CFrame={LookVector=Vector3.new(0,0,-1)}; seat.AssemblyLinearVelocity=Vector3.new(0,0,0)
humanoid.SeatPart=seat
click("Set vehicle speed"); tick(); assert(seat.MaxSpeed==80)
click("Vehicle configuration speed: OFF"); assert(findText("Vehicle configuration speed: OFF"))
local car=child("Model","Car",world); seat.Parent=car; car.pivot=CFrame.new(3,0,5)
click("Save vehicle position"); car.pivot=CFrame.new(55,0,0); click("Return vehicle to saved position"); assert(car.pivot.Position.X==3)
click("Upright vehicle"); assert(car.pivot.Position.Y==3 and seat.AssemblyLinearVelocity.Magnitude==0 and seat.AssemblyAngularVelocity.Magnitude==0)
local config=child("Configuration","Configuration",car)
local configSpeed=child("NumberValue","MaxSpeed",config); configSpeed.Value=50
click("Vehicle configuration speed: OFF"); tick(); assert(configSpeed.Value==80)
configSpeed.Value=10; tick(); assert(configSpeed.Value==80)
click("Restore tracked properties"); tick(); assert(configSpeed.Value==50)
click("Vehicle configuration speed: OFF"); tick(); assert(configSpeed.Value==80)
click("Nitro while accelerating: OFF"); tick(); assert(seat.AssemblyLinearVelocity.Z<0)
click("Fly current car: OFF"); assert(findText("Nitro while accelerating: OFF")); tick(); assert(seat.AssemblyLinearVelocity.Z==-60)
local carTouch={UserInputType="Touch"}; findText("Hold car flight UP").InputBegan:Fire(carTouch); tick(); assert(seat.AssemblyLinearVelocity.Y>0)
input.InputEnded:Fire(carTouch); tick(); assert(seat.AssemblyLinearVelocity.Y==0)
click("Fly (Space / Ctrl): OFF"); assert(findText("Fly current car: OFF")); click("Fly (Space / Ctrl): ON")
click("Fly current car: OFF"); click("Nitro while accelerating: OFF"); assert(findText("Fly current car: OFF")); tick()
click("Fly current car: OFF"); humanoid.SeatPart=nil; tick(); assert(seat.MaxSpeed==40 and configSpeed.Value==50 and findText("Fly current car: OFF"))
click("Fly current car: OFF"); assert(findText("Fly current car: OFF"))
click("Vehicle configuration speed: ON"); assert(configSpeed.Value==50)
local vehicles=child("Folder","Vehicles",world)
local ownCar=child("Model","LocalCar",vehicles)
local seats=child("Folder","Seats",ownCar)
local carSeat=child("VehicleSeat","VehicleSeat",seats); carSeat.Position=Vector3.new(0,0,0)
local maxSpeed=child("NumberValue","MaxSpeed",carSeat); maxSpeed.Value=40
local carTurbo=child("StringValue","Turbo",carSeat); carTurbo.Value="20"
local body=child("Folder","Body",ownCar)
local bodySeat=child("VehicleSeat","VehicleSeat",body); bodySeat.Position=Vector3.new(0,0,0)
local topSpeed=child("IntValue","TopSpeed",bodySeat); topSpeed.Value=60
local bodyTurbo=child("StringValue","Turbo",bodySeat); bodyTurbo.Value="30"
click("Apply Brookhaven car speed and turbo"); assert(maxSpeed.Value==80 and topSpeed.Value==80 and carTurbo.Value=="50" and bodyTurbo.Value=="50")
click("Restore Brookhaven car values"); assert(maxSpeed.Value==40 and topSpeed.Value==60 and carTurbo.Value=="20" and bodyTurbo.Value=="30")
box("Brookhaven speed (1-300)").Text="999"; click("Apply Brookhaven car speed and turbo"); assert(maxSpeed.Value==40)
box("Brookhaven speed (1-300)").Text="80"; ownCar.Parent=nil; click("Apply Brookhaven car speed and turbo"); assert(maxSpeed.Value==40); ownCar.Parent=vehicles
local door=child("Part","Door",world); door.Position=Vector3.new(1,0,0); door.CanCollide=true
click("Disable nearby door collision (local)"); assert(not door.CanCollide)
click("Restore nearby doors"); assert(door.CanCollide)
local lots=child("Folder","001_Lots",world)
local lot=child("Model","Lot42",lots)
local picked=child("Folder","HousePickedByPlayer",lot)
local house=child("Model","HouseModel",picked)
local safe=child("Model","001_Safe",house)
local safeDoor=child("Part","SafeDoor",safe); safeDoor.CFrame=CFrame.new(12,8,4); safeDoor.Position=Vector3.new(12,8,4); safeDoor.CanCollide=true
local houseDoors=child("Folder","001_HouseDoors",house)
local front=child("Part","HouseDoorFront",houseDoors); front.Position=Vector3.new(0,0,0); front.CanCollide=true
local bell=child("Model","001_DoorBell",house); local bellPart=child("Part","TouchBell",bell); local detector=child("ClickDetector","ClickDetector",bellPart)
local rang=false; fireclickdetector=function(item) assert(item==detector); rang=true end
box("Lot name or owner").Text="Lot42"; click("Select house by lot or owner")
click("Teleport to selected house safe"); assert(character.pivot.Position.X==12 and character.pivot.Position.Y==11)
safeDoor.Parent=nil; safe.pivot=CFrame.new(20,7,5); click("Teleport to selected house safe"); assert(character.pivot.Position.X==20 and character.pivot.Position.Y==10); safeDoor.Parent=safe
click("Disable selected house door collision locally"); assert(not front.CanCollide)
click("Restore nearby doors"); assert(front.CanCollide)
click("Ring selected house doorbell"); assert(rang)
fireclickdetector=nil; rang=false; click("Ring selected house doorbell"); assert(not rang)
local houseRemote=child("RemoteEvent","1Player1sHous1e",remotes)
click("Toggle your house garage (request)"); assert(houseRemote.calls[1][1]=="GarageDoor")
click("Toggle your house curtains (request)"); assert(houseRemote.calls[2][1]=="Curtains")
box("House color RGB (0-255)").Text="300, 0, 0"; click("Set your house color (request)"); assert(#houseRemote.calls==2)
box("House color RGB (0-255)").Text="1, 2, 3"; click("Set your house color (request)"); assert(houseRemote.calls[3][1]=="ColorPickHouse")
box("House music asset ID").Text="123"; click("Play house music (request)"); assert(houseRemote.calls[4][1]=="PickHouseMusicText" and houseRemote.calls[4][2]=="123")
game.PlaceId=1; click("Stop house music (request)"); assert(#houseRemote.calls==4); game.PlaceId=4924922222
click("Stop house music (request)"); assert(houseRemote.calls[5][1]=="PickingHouseMusicStop")
houseRemote.reject=true; click("Toggle your house garage (request)"); assert(#houseRemote.calls==5); houseRemote.reject=false
local backpack=localPlayer:FindFirstChildOfClass("Backpack")
local boom=child("Tool","Boombox",backpack)
click("Equip owned boombox"); assert(humanoid.equipped==boom)
click("Save position"); click("Return to saved position"); assert(character.pivot==root.CFrame)
box("Coordinates: X, Y, Z").Text="10, 0, 0"; click("Teleport to coordinates"); assert(character.pivot.Position.X==10)
click("Previous travel position"); assert(character.pivot==root.CFrame)
click("Next travel position"); assert(character.pivot.Position.X==10)
click("Previous travel position"); box("Coordinates: X, Y, Z").Text="20, 0, 0"; click("Teleport to coordinates")
click("Next travel position"); assert(character.pivot.Position.X==20); click("Clear travel history")
box("help, speed 50, fly, tp name ...").Text="speed 90"; click("Run command"); tick(); assert(humanoid.WalkSpeed==90)
named("Group_Pranks").MouseButton1Click:Fire(); assert(named("TrollPage").Visible)
box("Troll target username").Text="missing"; click("Follow target: OFF"); assert(findText("Follow target: OFF")); humanoid.Sit=false; click("Sit beside target"); assert(humanoid.Sit==false)
local trollChar=child("Model","TrollTarget"); local trollRoot=child("Part","HumanoidRootPart",trollChar)
trollRoot.Position=Vector3.new(20,0,0); trollRoot.CFrame=CFrame.new(20,0,0); other.Character=trollChar
box("Troll target username").Text="Alice"; click("Follow target: OFF"); for _=1,4 do tick() end
assert(character.pivot.Position.X==20 and character.pivot.Position.Z==4)
box("Orbit radius (3-15)").Text="2"; click("Orbit target: OFF"); assert(findText("Follow target: ON") and findText("Orbit target: OFF"))
box("Orbit radius (3-15)").Text="6"; click("Orbit target: OFF"); assert(findText("Follow target: OFF") and findText("Orbit target: ON"))
for _=1,4 do tick() end; assert(character.pivot.Position.X~=20)
click("Stop troll movement and return"); assert(character.pivot==root.CFrame and findText("Orbit target: OFF"))
click("Bump target (physics request)"); assert(root.AssemblyLinearVelocity.Z==-60 and root.AssemblyLinearVelocity.Y==5)
click("Jump beside target"); assert(humanoid.state=="Jumping")
click("Appear above target"); assert(character.pivot.Position.Y==6)
click("Sit beside target"); assert(humanoid.Sit==true); humanoid.Sit=false
click("Spin your character"); assert(root.AssemblyAngularVelocity.Y==12)
click("Stop troll spin"); assert(root.AssemblyAngularVelocity.Magnitude==0)
click("Follow target: OFF"); players.PlayerRemoving:Fire(other); assert(findText("Follow target: OFF"))
click("Follow target: OFF"); click("Spin your character"); localPlayer.CharacterAdded:Fire(character)
assert(findText("Follow target: OFF") and root.AssemblyAngularVelocity.Magnitude==0); tick()
click("Player ESP: OFF"); other.Character=child("Model","OtherCharacter"); other.CharacterAdded:Fire(other.Character)
local function highlightCount()
    local count=0
    for _, obj in ipairs(playerGui:GetDescendants()) do if obj:IsA("Highlight") then count=count+1 end end
    return count
end
assert(highlightCount()==1)
players.PlayerRemoving:Fire(other); assert(highlightCount()==0)
other.CharacterAdded:Fire(other.Character); assert(highlightCount()==0)
click("Player ESP: ON")
other.Character=child("Model","LaterCharacter")
click("Player names and distance: OFF")
local otherHead=child("Part","Head",other.Character); otherHead.LocalTransparencyModifier=0
assert(named("BrookhavenNameESP"))
players.PlayerRemoving:Fire(other)
local foundLabel=false
for _, obj in ipairs(playerGui:GetDescendants()) do if obj.Name=="BrookhavenNameESP" then foundLabel=true end end
assert(not foundLabel)
click("Player names and distance: ON")
humanoid:SetStateEnabled("FallingDown",false); humanoid.Sit=true
click("Prevent sitting locally: OFF"); click("Prevent ragdoll locally: OFF"); tick()
assert(not humanoid:GetStateEnabled("Seated") and not humanoid:GetStateEnabled("Ragdoll") and not humanoid.Sit)
click("Limit excessive character velocity: OFF"); root.AssemblyLinearVelocity=Vector3.new(200,0,0); tick(); assert(root.AssemblyLinearVelocity.Magnitude==0)
click("Restore character protections"); assert(humanoid:GetStateEnabled("Seated") and humanoid:GetStateEnabled("Ragdoll") and not humanoid:GetStateEnabled("FallingDown"))
local particle=child("ParticleEmitter","Particle",world); particle.Enabled=true
local decal=child("Decal","WallDecal",world); decal.Transparency=0.25
click("Hide local particles: OFF"); click("Hide local decals: OFF"); assert(particle.Enabled==false and decal.Transparency==1)
local newParticle=child("Trail","Trail",world); newParticle.Enabled=true; world.DescendantAdded:Fire(newParticle); assert(newParticle.Enabled==false)
click("Restore tracked properties"); assert(particle.Enabled==true and newParticle.Enabled==true and decal.Transparency==0.25)
local afterParticle=child("Beam","Beam",world); afterParticle.Enabled=true; world.DescendantAdded:Fire(afterParticle); assert(afterParticle.Enabled==true)
box("Hip height (-5 to 20)").Text="4"; click("Set hip height"); assert(humanoid.HipHeight==4)
click("Restore movement properties"); assert(humanoid.HipHeight==2)
box("Local gravity (0-500)").Text="50"; click("Set local gravity"); assert(world.Gravity==50)
click("Restore gravity"); assert(world.Gravity==196.2)
box("Waypoint name").Text="home"; click("Save named waypoint"); click("Go to named waypoint"); assert(character.pivot==root.CFrame)
click("Delete named waypoint")
box("Field of view (1-120)").Text="90"; click("Set field of view"); assert(world.CurrentCamera.FieldOfView==90)
click("Restore camera field of view"); assert(world.CurrentCamera.FieldOfView==70)
box("Local clock time (0-24)").Text="18"; click("Set local time"); assert(lighting.ClockTime==18)
click("Fullbright: OFF"); assert(lighting.ClockTime==14)
box("help, speed 50, fly, tp name ...").Text="on bright"; click("Run command"); assert(lighting.ClockTime==14)
box("Local clock time (0-24)").Text="6"; click("Set local time"); assert(lighting.ClockTime==14)
click("Fullbright: ON"); assert(lighting.ClockTime==18)
box("Effect saturation (-1 to 1)").Text="-1"; click("Set effect saturation")
assert(lighting:FindFirstChild("BrookhavenHubColor").Saturation==-1)
click("Reset color effect"); assert(not lighting:FindFirstChild("BrookhavenHubColor"))
click("Show crosshair: OFF"); assert(named("BrookhavenHubCrosshair").Text=="+")
click("Crosshair: dot"); assert(named("BrookhavenHubCrosshair").Text=="•")
click("Show crosshair: ON")
click("Show stats overlay: OFF"); for _=1,6 do tick() end; assert(named("BrookhavenHubStats").Text:find("FPS"))
click("Show stats overlay: ON")
click("Request boombox (experimental)"); assert(backpack:FindFirstChild("Boombox"))
toolRemote.reject=true; box("Existing tool name").Text="RejectedTool"; click("Request named Brookhaven tool")
local rejected=false
for _, obj in ipairs(playerGui:GetDescendants()) do
    if obj.Name=="ActivityRow" and obj.Text=="Tool not received; request may be unsupported" then rejected=true end
end
assert(rejected); toolRemote.reject=false
box("Local audio asset ID").Text="1234"; click("Play local audio")
assert(named("BrookhavenHubLocalAudio").SoundId=="rbxassetid://1234")
local speedStar=findText("Enforce speed: ON").Parent:FindFirstChild("FavoriteToggle")
speedStar.MouseButton1Click:Fire(); assert(speedStar.Text=="★")
box("Profile name").Text="test"; click("Save profile"); assert(storedText=="serialized")
speedStar.MouseButton1Click:Fire(); assert(speedStar.Text=="☆"); click("Accent: green")
box("help, speed 50, fly, tp name ...").Text="speed 75"; click("Run command"); tick(); assert(humanoid.WalkSpeed==75)
click("Load profile"); tick(); assert(humanoid.WalkSpeed==90 and speedStar.Text=="★" and findText("Enforce speed: ON").BackgroundColor3[1]==39)
storedData.profiles.legacy=clone(storedData.profiles.test); storedData.profiles.legacy.favorites=nil; storedData.profiles.legacy.theme=nil
box("Profile name").Text="legacy"; click("Load profile"); assert(speedStar.Text=="★")
storedData.profiles.legacy.favorites="invalid"; box("help, speed 50, fly, tp name ...").Text="speed 70"; click("Run command"); tick()
click("Load profile"); tick(); assert(humanoid.WalkSpeed==70 and speedStar.Text=="★")
storedData.profiles.legacy.favorites={unexpected="invalid"}; click("Load profile"); tick(); assert(humanoid.WalkSpeed==70 and speedStar.Text=="★")
storedData.profiles.legacy.favorites=nil; storedData.profiles.legacy.theme="invalid"; click("Load profile"); tick(); assert(humanoid.WalkSpeed==70)
box("Profile name").Text="test"; click("Load profile"); tick(); assert(humanoid.WalkSpeed==90)
storedText="malformed"; click("Save profile"); assert(storedText=="malformed")
local originalIsFile=isfile; isfile=nil; click("List profiles"); assert(storedText=="malformed"); isfile=originalIsFile
storedText="serialized"; click("Delete profile"); assert(storedText=="serialized")
click("Pause local audio"); assert(not named("BrookhavenHubLocalAudio").playing)
click("Resume local audio"); assert(named("BrookhavenHubLocalAudio").playing)
box("Local gravity (0-500)").Text="50"; click("Set local gravity"); assert(world.Gravity==50)
box("Effect brightness (-1 to 1)").Text="0.5"; click("Set effect brightness"); assert(lighting:FindFirstChild("BrookhavenHubColor"))
click("Apply Brookhaven car speed and turbo"); assert(maxSpeed.Value==80 and carTurbo.Value=="50")
click("Spin your character"); assert(root.AssemblyAngularVelocity.Y==12)
click("Hide local particles: OFF"); assert(particle.Enabled==false)
click("Unload hub"); assert(particle.Enabled==true); assert(root.AssemblyAngularVelocity.Magnitude==0); assert(maxSpeed.Value==40 and carTurbo.Value=="20"); assert(not playerGui:FindFirstChild("BrookhavenHub")); assert(humanoid.WalkSpeed==22 and humanoid.JumpPower==50 and humanoid.UseJumpPower==false and lighting.Brightness==1 and lighting.ClockTime==9 and world.Gravity==196.2 and not lighting:FindFirstChild("BrookhavenHubColor"))
tick(); assert(humanoid.WalkSpeed==22)
chunk(); assert(playerGui:FindFirstChild("BrookhavenHub")); click("English language")
click("Set walk speed"); tick(); assert(humanoid.WalkSpeed==32)
chunk(); assert(humanoid.WalkSpeed==22)
assert(playerGui:FindFirstChild("BrookhavenHub")); click("English language"); click("Unload hub")
tick(); assert(humanoid.WalkSpeed==22)
print("smoke: lifecycle and client controls passed")

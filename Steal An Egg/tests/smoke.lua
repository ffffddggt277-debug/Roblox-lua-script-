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
localPlayer.DisplayName="Local"; localPlayer.UserId=123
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
isfile=function(path) assert(path=="StealAnEggHubProfiles.json"); return storedText~=nil end
readfile=function(path) assert(path=="StealAnEggHubProfiles.json"); return storedText end
writefile=function(path,value) assert(path=="StealAnEggHubProfiles.json"); storedText=value end
task={spawn=function(fn) fn() end,wait=function() end}
local services={HttpService=http, ReplicatedStorage=storage, Players=players, RunService=run, UserInputService=input, Lighting=lighting, Workspace=world, VirtualUser={CaptureController=function() end,ClickButton2=function() end}}
game={GameId=10563114921,PlaceId=107778070777162,GetService=function(_, name) return assert(services[name],name) end}
typeof=function(v) if getmetatable(v)==frameMeta then return "CFrame" end return type(v) end
local nativeRequire = require
require=function(v) if type(v)=="table" and v:IsA("ModuleScript") then if v.reject then error("module failed") end return v.module end return nativeRequire(v) end
local client=child("Folder", "Client", storage)
local eggModule=child("ModuleScript", "EggState", client)
local plotModule=child("ModuleScript", "PlotState", client)
local field={Records={
    {Uid="egg_b", State="Slot", AreaId="Forest", NestId="Slot_2", BoundsCFrame=CFrame.new(30,0,0), AssetCategory="Blue"},
    {Uid="FirstAreaEgg_999_Forest:Slot_1", State="Dropped", AreaId="Forest", NestId="Slot_1", BottomCFrame=CFrame.new(10,0,0), AssetCategory="Red"},
    {Uid="ignored", State="Carried", BoundsCFrame=CFrame.new(1,0,0)},
    {Uid="bad", State="Slot", BoundsCFrame="bad"},
}}
local calls, ready={}, {owned1=true,owned2=false}
local owned={owned1={Placement={LocalCFrame=CFrame.new(5,0,0)},AssetCategory="Pet"},owned2={Placement={LocalCFrame=CFrame.new(10,0,0)}}}
eggModule.module={
    ReadFieldEggs=function() if not calls.sync then return {Records={}} end return field end,
    SyncFieldEggs=function() calls.sync=(calls.sync or 0)+1 end,
    SyncOwnedEggs=function() calls.ownedSync=(calls.ownedSync or 0)+1 end,
    CarryFieldEgg=function(uid,slot) calls.carry={uid,slot}; return true end,
    DropFieldEgg=function(reason) calls.drop=reason; return true end,
    ReadOwnerEggs=function(owner) assert(owner==123); return owned end,
    IsReadyToHatch=function(uid) return ready[uid] end,
    BeginHatch=function(uid) calls.began=uid; return true end,
    FinishHatch=function(uid) calls.finished=uid; return true end,
}
local base=child("Folder","MyPlot",world)
local center=child("Part","Center",base); center.CFrame=CFrame.new(100,0,0)
local treadmill=child("Part","TreadmillBottom",base); treadmill.CFrame=CFrame.new(120,0,0)
plotModule.module={ResolvePlot=function() return {CenterPoint=center, PlotFolder=base} end}
local chunk=assert(loadfile("StealAnEggHub.lua")); chunk()
local function named(name)
    for _, obj in ipairs(playerGui:GetDescendants()) do if obj.Name==name then return obj end end
    error("Missing instance: "..name)
end
local function findText(text)
    for _, obj in ipairs(playerGui:GetDescendants()) do if obj:IsA("TextButton") and obj.Text==text then return obj end end
    error("Missing UI: "..text)
end
local function click(text) findText(text).MouseButton1Click:Fire() end
local function statusHas(text)
    assert(named("Status").Text:find(text,1,true), "Unexpected status: "..tostring(named("Status").Text))
end
local function box(placeholder)
    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("TextBox") and obj.PlaceholderText==placeholder then return obj end
    end
    error("Missing input: "..placeholder)
end
assert(named("StealAnEggHub") and named("EggsPage").Visible)
assert(named("BrandSubtitle").Text == "Яйца  /  Яйца")
assert(findText("Найти яйца"))
click("English language")
assert(named("BrandSubtitle").Text == "Eggs  /  Eggs")
assert(findText("Scan field eggs"))
click("Scan field eggs"); statusHas("2 (up to")
box("Egg name or area").Text="Blue"
click("Select nearest matching egg"); statusHas("Blue")
click("Go to nearest matching egg"); assert(character.pivot.Position.X==30)
box("Egg name or area").Text="missing"
click("Select nearest matching egg"); statusHas("No matching field egg found")
box("Egg name or area").Text=""
click("Select nearest matching egg"); statusHas("Enter an egg name or area")
click("Select nearest egg"); statusHas("Red")
click("Teleport near selected egg"); assert(character.pivot.Position.X==10 and character.pivot.Position.Y==3)
click("Request selected egg"); assert(calls.carry[1]=="FirstAreaEgg_999_Forest:Slot_1" and calls.carry[2]=="Forest:Slot_1")
click("Select farthest egg"); statusHas("Blue")
click("Request selected egg"); assert(calls.carry[1]=="egg_b" and calls.carry[2]==nil)
click("Egg markers (refresh manually): OFF"); local marker=assert(world:FindFirstChild("StealAnEggHubMarkers")); assert(#marker:GetChildren()==2)
field.Records[1].State="Carried"
click("Request selected egg"); assert(calls.carry[1]=="egg_b"); statusHas("Selected egg is no longer available")
assert(#world:FindFirstChild("StealAnEggHubMarkers"):GetChildren()==1)
click("Egg markers (refresh manually): ON"); assert(not world:FindFirstChild("StealAnEggHubMarkers"))
calls.carry=nil
root.Position=Vector3.new(-100,0,0)
click("Auto pick up nearby egg (once): OFF")
run.Heartbeat:Fire(3); assert(calls.carry==nil)
click("Auto pick up nearby egg (once): ON")
root.Position=Vector3.new(0,0,0)
run.Heartbeat:Fire(3); assert(calls.carry==nil)
click("Auto pick up nearby egg (once): OFF")
run.Heartbeat:Fire(1); assert(calls.carry==nil)
run.Heartbeat:Fire(1); assert(calls.carry and calls.carry[1]=="FirstAreaEgg_999_Forest:Slot_1")
assert(findText("Auto pick up nearby egg (once): OFF"))
calls.carry=nil; run.Heartbeat:Fire(10); assert(calls.carry==nil)
-- A queued old activation must not act after the user turns it off and on.
local originalSpawn, queued = task.spawn, {}
task.spawn=function(fn) table.insert(queued,fn) end
click("Auto pick up nearby egg (once): OFF"); run.Heartbeat:Fire(2); assert(#queued==1)
click("Auto pick up nearby egg (once): ON"); click("Auto pick up nearby egg (once): OFF")
queued[1](); assert(calls.carry==nil)
run.Heartbeat:Fire(2); assert(#queued==2); queued[2](); assert(calls.carry and calls.carry[1]=="FirstAreaEgg_999_Forest:Slot_1")
task.spawn=originalSpawn
click("Request drop carried egg"); assert(calls.drop=="PlayerRequest")
local syncBefore = calls.sync
click("Refresh field data from game"); assert(calls.sync==syncBefore+1)
local originalSync=eggModule.module.SyncFieldEggs
eggModule.module.SyncFieldEggs=function() error("sync failed") end
click("Refresh field data from game"); statusHas("Egg sync unavailable")
eggModule.module.SyncFieldEggs=originalSync
click("Show own egg counts"); statusHas("Owned eggs: 2"); assert(calls.ownedSync==1)
click("Scan placed eggs"); statusHas("Placed eggs: 2")
click("Select nearest owned egg"); statusHas("Ready to hatch")
click("Go to selected owned egg"); assert(character.pivot.Position.X==105 and character.pivot.Position.Y==3)
click("Hatch selected owned egg"); assert(calls.began=="owned1" and calls.finished=="owned1")
click("Select next ready egg"); statusHas("Ready to hatch")
click("Hatch ready eggs (up to 25)"); assert(calls.began=="owned1" and calls.finished=="owned1")
click("Go to own base"); assert(character.pivot.Position.X==100 and character.pivot.Position.Y==4)
click("Go to own treadmill"); assert(character.pivot.Position.X==120 and character.pivot.Position.Y==4)
plotModule.module.ResolvePlot=function() return nil end
click("Go to own base"); statusHas("Own base is not loaded")
click("Scan placed eggs"); statusHas("Own eggs or base are unavailable")
eggModule.module.CarryFieldEgg=function() return false end
click("Select nearest egg"); click("Request selected egg"); statusHas("Carry request was not confirmed")
eggModule.reject=true; click("Scan field eggs"); statusHas("Could not load game module")
click("Egg markers (refresh manually): OFF"); assert(findText("Egg markers (refresh manually): OFF"))
assert(not world:FindFirstChild("StealAnEggHubMarkers"))
click("Auto pick up nearby egg (once): OFF"); run.Heartbeat:Fire(2)
statusHas("Auto pickup stopped: egg data unavailable"); assert(findText("Auto pick up nearby egg (once): OFF"))
eggModule.reject=false
game.GameId=1; click("Scan field eggs"); statusHas("Open Steal An Egg")
game.GameId=10563114921
click("Set walk speed"); run.Stepped:Fire(); assert(humanoid.WalkSpeed==32)
click("Enforce speed: ON"); assert(humanoid.WalkSpeed==16)
click("Noclip: OFF"); run.Stepped:Fire(); assert(root.CanCollide==false)
click("Noclip: ON"); assert(root.CanCollide==true)
local favorite=findText("Noclip: OFF").Parent:FindFirstChild("FavoriteToggle")
favorite.MouseButton1Click:Fire(); named("FavoritesShortcut").MouseButton1Click:Fire(); assert(named("FavoritesPage").Visible)
box("Profile name").Text="egg-settings"
click("Save profile"); assert(storedText=="serialized")
click("Load profile"); statusHas("Profile loaded: egg-settings")
click("Delete profile"); statusHas("Profile deleted: egg-settings")
named("SearchShortcut").MouseButton1Click:Fire(); assert(named("SearchPage").Visible)
box("Search action or section").Text="selected egg"; click("Search hub actions"); assert(named("SearchResult"))
click("Clear search results")
local panel = named("Panel"); local header = named("Header")
world.CurrentCamera.ViewportSize=Vector2.new(400,300); panel.AbsoluteSize=Vector2.new(300,200)
local drag={UserInputType="Touch",Position=Vector3.new(0,0,0)}
header.InputBegan:Fire(drag); header.InputChanged:Fire(drag)
drag.Position=Vector3.new(-10000,-10000,0); input.InputChanged:Fire(drag); input.InputEnded:Fire(drag)
assert(panel.Position.X.Offset==-102 and panel.Position.Y.Offset==100)
click("Center menu"); assert(panel.Position.X.Scale==0.5)
named("Group_Eggs").MouseButton1Click:Fire(); assert(named("EggsPage").Visible)
click("–"); assert(not named("EggsPage").Visible)
click("+"); assert(named("EggsPage").Visible)
input.InputBegan:Fire({KeyCode="RightShift"},false); assert(not named("EggsPage").Visible)
input.InputBegan:Fire({KeyCode="RightShift"},false); assert(named("EggsPage").Visible)
click("Русский язык"); assert(findText("Найти яйца"))
click("English language")
click("Egg markers (refresh manually): OFF"); assert(world:FindFirstChild("StealAnEggHubMarkers"))
click("Unload hub"); assert(not playerGui:FindFirstChild("StealAnEggHub") and not world:FindFirstChild("StealAnEggHubMarkers"))
print("Steal An Egg mock lifecycle: OK")

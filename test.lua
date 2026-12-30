local p,h=("p"):rep(16),("h"):rep(16)
local hud,shown,hp
local tick,down,held,mission,alert,wrong,heavy,front,switched,blocked
local calls={}
buffer={create=function()return {}end,tostring=function()return switched and ("x"):rep(16) or h end}
vise={story={is_mission_active=function()return mission end},input={is_down=function(k)return down and (action=="both" or k==action) end},
 on_tick=function(f)tick=f end,ui={on_hud=function(f)hud=f end,viewport_size=function()return 1920,1080 end,draw_text=function()shown=true end,draw_rect=function()end},native={handle_valid=function()return true end}}
vise.native.call=function(k,s,a,b)
 if k=="WEAPON::GET_SELECTED_PED_WEAPON" then return hasKnife and 77 or 88 end
 if k=="WEAPON::_IS_WEAPON_KNIFE" then if broken then error("missing") end return a==77 end
 if k=="PED::_GET_PED_GRAPPLER" then return switched and ("x"):rep(16) or p end
 if k=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,1,0 end
 if k=="ENTITY::GET_ENTITY_MAX_HEALTH" then return heavy and 200 or hp end
 if k=="WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED" then return held end
 if k=="PLAYER::PLAYER_PED_ID" then return p end
 if k=="PLAYER::_GET_PARTNER_PED" then return "" end
 if k=="ENTITY::GET_ENTITY_COORDS" then return 0,a==p and (front and 1 or -1) or 0,0 end
 if k=="ENTITY::GET_ENTITY_HEADING" or k=="ENTITY::GET_ENTITY_SPEED" then return 0 end
 if k=="ENTITY::GET_ENTITY_MODEL" then return 10 end
 if k=="ENTITY::GET_ENTITY_HEALTH" then return hp end
 if k=="PED::GET_PED_GRAPPLE_STATE" then return held and 2 or -1 end
 if k=="PED::GET_PED_IS_BEING_GRAPPLED" then return held end
 if k=="PED::_IS_PED_ALERTED" then return alert end
 if k=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" then return wrong end
 if k=="ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then return not blocked end
 if k=="PED::_SET_KNOCKED_OUT_STATE" then assert(a==h and b==true) calls[#calls+1]="KO" return end
 if k=="PAD::SET_CONTROL_VALUE_NEXT_FRAME" then calls[#calls+1]=b return true end
 return k=="PLAYER::IS_PLAYER_PLAYING" or k=="ENTITY::DOES_ENTITY_EXIST" or k=="PED::IS_PED_HUMAN" or k=="PED::GET_CLOSEST_PED"
end
local function frames(n)for i=1,n do tick(.05) hud() end end
local function run(mode,n,key)
 action=key or "F"
 hasKnife=mode=="knife" or mode=="swapweapon" or mode=="broken"
 broken=mode=="broken"
 calls={}
 shown=false
 hp=tonumber(mode) or 100
 down,held,mission,alert,wrong,heavy,front,switched,blocked=mode=="pre",mode=="already",mode=="mission",mode=="alert",mode=="protected",mode=="heavy",mode=="front",false,mode=="wall"
 dofile("scripts/shadow_step.luau")
 frames(5)
 held=mode~="miss"
 frames(n)
 if mode=="rise" then hp=151 end
 switched=mode=="swap"
 if mode=="interrupt" then mission=true end
 if mode=="lost" then held=false end
 if mode=="swapweapon" then hasKnife=false end
 down=true frames(4) if mode=="pre" then assert(#calls==0) end
 down=false frames(3)
 down=true frames(3)
 for _,c in ipairs(calls)do assert(c==(action~="F" and "KO" or mode=="knife" and 0xB2F377E8 or 0xADEAF48C)) end
 return #calls
end
for _,k in ipairs({"front","alert","protected","mission","wall","swap","interrupt","miss","already","heavy","lost"}) do assert(run(k,2)==0,k) end
assert(run("normal",0)==1)
assert(run("150",39)==1 and run("150",40)==0)
assert(run("126",39)==1 and run("126",40)==0)
assert(run("125",59)==1)
assert(run("151",2)==0 and not shown)
assert(run("200",0)==0 and not shown)
assert(run("rise",2)==0 and shown)
assert(run("normal",59)==1 and run("normal",60)==0)
assert(run("pre",0)==1)
assert(run("knife",2)==1)
assert(run("swapweapon",2)==1)
assert(run("broken",2)==1)
assert(run("knife",60)==0)
for _,mode in ipairs({"normal","knife","pre"}) do assert(run(mode,2,"R")==1) end
assert(run("knife",2,"both")==1)
for _,mode in ipairs({"front","mission","wall","swap","lost","151","rise"}) do assert(run(mode,2,"R")==0) end
assert(run("150",40,"R")==0)
print("passed")
local original=vise.native.call
local pending,locked,near,owner,angle
vise.native.call=function(k,...)
 if k=="PED::GET_CLOSEST_PED" then return near end
 if k=="WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED" then return locked end
 if k=="PED::_GET_PED_GRAPPLER" then return owner end
 if k=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return angle,0,0 end
 if k=="ENTITY::GET_ENTITY_COORDS" then local sig,a=... return a==p and -1 or 0,0,0 end
 return original(k,...)
end
for _,delay in ipairs({0,4,10}) do
 calls={} hp=100 heavy=false action="F" down=false held=false
 near=true locked=false owner=nil angle=1 shown=false
 dofile("scripts/shadow_step.luau")
 frames(1)
 near=false locked=true frames(delay)
 held=true frames(2)
 assert(not shown)
 owner=p down=true frames(2)
 assert(#calls==(delay<8 and 1 or 0))
end
print("PASS: lateral approach, temporary input lock, missing nearby result, delayed owner, stale lock expiry")

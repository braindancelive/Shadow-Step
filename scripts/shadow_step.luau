-- Shadow Step 0.6.0-test.1. R requests knockout, F requests a native attack.
local N=vise.native.call
local function flag(k,s,...)
    local v=N(k,s,...)
    if v==true or v==1 then return true end
    if v==false or v==0 then return false end
    error(k)
end
local function ped(k,h) return flag("PED::"..k,"h->b",h) end
local function ok(h)
    return type(h)=="string" and #h==16 and vise.native.handle_valid(h)
        and flag("ENTITY::DOES_ENTITY_EXIST","h->b",h)
        and not flag("ENTITY::IS_ENTITY_DEAD","h->b",h)
        and not ped("IS_PED_INCAPACITATED",h)
        and not flag("PED::IS_PED_IN_ANY_VEHICLE","h,b->b",h,false)
end
local function xyz(h) return N("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true) end
local function rear(h,x,y,d)
    local fx,fy=N("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",h)
    return fx*x+fy*y < -.72*d
end
local function log(s) (vise.log or print)("[Shadow Step] "..s) end
local target,player,model,remaining,duration
local reason,observed="starting",false
local function reject(why)
    reason=why
    return nil
end
local function find()
    observed=false
    local mission
    if vise.story and vise.story.is_mission_active then mission=vise.story.is_mission_active()
    else mission=N("VISE::_IS_MISSION_ACTIVE","->b") end
    if mission~=false and mission~=0 then return reject("mission active or unknown") end
    if not flag("PLAYER::IS_PLAYER_PLAYING","i32->b",0) then return reject("player inactive") end
    local me=N("PLAYER::PLAYER_PED_ID","->h")
    if not ok(me) then return reject("player unavailable") end
    local x,y,z=xyz(me)
    local g=N("PED::GET_PED_GRAPPLE_STATE","h->i32",me)
    observed=type(g)=="number" and g>=0
    local h=target
    if not h then
        local out=buffer.create(16)
        if not flag("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",x,y,z,2.4,true,true,out,false,true,true,true) then
            return reject("no candidate, grapple="..tostring(g))
        end
        h=buffer.tostring(out)
    end
    if h==me or not ok(h) or not ped("IS_PED_HUMAN",h) or ped("IS_PED_A_PLAYER",h)
        or h==N("PLAYER::_GET_PARTNER_PED","->h") then return reject("invalid or protected target") end
    if flag("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h) then return reject("mission entity") end
    local tx,ty,tz=xyz(h)
    local dx,dy=x-tx,y-ty
    local d=math.sqrt(dx*dx+dy*dy)
    if d>2.4 or math.abs(z-tz)>.85 then return reject("out of reach") end
    local held=ped("GET_PED_IS_BEING_GRAPPLED",h)
    local engaged=held or observed
    local paired=false
    if engaged then
        if not target then return reject("grab without prior stealth approach, previous="..(reason:match("^grab without") and "unarmed" or reason)) end
        if held then
            local who=N("PED::_GET_PED_GRAPPLER","h->h",h)
            paired=who==me
            if not paired and type(who)=="string" and #who==16 and vise.native.handle_valid(who) then
                return reject("other grappler")
            end
        end
        reason="grapple="..tostring(g).." held="..tostring(held).." owner="..tostring(paired)
    else
        if flag("WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED","h,u32->b",me,0) then return reject("restricted area") end
        if d<.20 or not rear(h,dx,dy,d) or not rear(me,dx,dy,d) then return reject("angle") end
        if N("ENTITY::GET_ENTITY_SPEED","h->f32",me)>1.65 or ped("_IS_PED_ALERTED",h)
            or ped("IS_PED_FLEEING",h) or flag("PED::IS_PED_IN_COMBAT","h,h->b",h,me)
            or ped("IS_PED_IN_MELEE_COMBAT",me) then return reject("speed or alert") end
        if not flag("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,i32,i32->b",me,h,1,1) then return reject("blocked") end
        reason="approach ready"
    end
    local m=N("ENTITY::GET_ENTITY_MODEL","h->u64",h)
    if not m or m==0 then return reject("missing model") end
    return h,me,m,paired,engaged
end
local function weapon(me)
    local ok,w=pcall(N,"WEAPON::GET_SELECTED_PED_WEAPON","h->u32",me)
    if not ok or type(w)~="number" or w==0 then return false,"unknown" end
    local ready,knife=pcall(flag,"WEAPON::_IS_WEAPON_KNIFE","u32->b",w)
    return ready and knife,tostring(w)..(ready and (knife and " knife" or " other") or " unknown")
end
local before,blade,watch
local function observe(dt)
    if not watch then return end
    watch.time=watch.time-dt
    if not vise.native.handle_valid(watch.h) then watch=nil return end
    local ok,v=pcall(flag,"PED::IS_PED_BEING_STEALTH_KILLED","h->b",watch.h)
    if not ok or v or watch.time<=0 then
        log(not ok and "stealth flag unavailable" or (v and "stealth flag active" or "no stealth flag observed"))
        watch=nil
    end
end
local transition=0
local scan,grace,lastR,lastF=0,0,false,false
local function clear()
    transition=0
    before,blade=nil,false
    target,player,model,remaining=nil,nil,nil,nil
    scan,grace=.05,0
end
local function update(dt)
    local r,f=vise.input.is_down("R"),vise.input.is_down("F")
    local choke=r and not lastR
    local strike=f and not lastF and not r
    lastR,lastF=r,f
    if dt<=0 or dt>.25 then clear() return end
    observe(dt)
    scan=scan-dt
    if not target and scan>0 and not choke and not strike then return end
    scan=.05
    local h,p,m,paired,engaged=find()
    if not h then
        -- A native grab may lock weapon selection before the grapple flags arrive.
        if target and not remaining and reason=="restricted area" and transition>0 then
            transition=transition-dt
            return
        end
        clear() return
    end
    if target and (target~=h or player~=p or model~=m) then clear() return end
    -- Sample before, during and immediately before issuing an attack.
    local hp=N("ENTITY::GET_ENTITY_HEALTH","h->i32",h)
    local max=N("ENTITY::GET_ENTITY_MAX_HEALTH","h,b->i32",h,false)
    if not (hp>0 and hp<=150 and max>0 and max<=150) then
        reason="health "..tostring(hp).."/"..tostring(max)
        clear() return
    end
    if not engaged then
        if remaining then clear() return end
        if not target then local _,name=weapon(p) before=name end
        transition=.35
        target,player,model,grace=h,p,m,.85
        return
    end
    if not target then return end
    if not remaining then
        grace=grace-dt
        if grace<0 then clear() return end
        if not paired then return end
        local current
        blade,current=weapon(p)
        log("before="..tostring(before).." held="..current)
        duration=math.max(hp,max)>125 and 2 or 3
        remaining=duration
    else
        remaining=remaining-dt
        if not paired or remaining<=.00001 then clear() return end
    end
    if choke then
        clear()
        N("PED::_SET_KNOCKED_OUT_STATE","h,b,b->",h,true,false)
        log("R knockout requested")
        return
    end
    if strike then
        local knife,current=weapon(p)
        clear()
        -- One input only. Never force equipment, stack strikes or alter HP.
        local control=knife and 0xB2F377E8 or 0xADEAF48C
        local accepted=flag("PAD::SET_CONTROL_VALUE_NEXT_FRAME","i32,u32,f32->b",0,control,1.0)
        log("F weapon="..current.." input="..(knife and "melee" or "grapple").." accepted="..tostring(accepted))
        if accepted then watch={h=h,time=1.5} end
    end
end
local warned=false
local previous,cooldown=false,0
log("0.6.0-test.1 loaded")
vise.on_tick(function(dt)
    local success,why=pcall(update,dt)
    cooldown=cooldown-dt
    if success and cooldown<=0 and ((observed and not previous) or ((lastR or lastF) and not remaining)) then
        log(reason)
        cooldown=.6
    end
    previous=observed
    if not success then
        clear()
        scan=2
        if not warned then log(tostring(why)) warned=true end
    end
end)
vise.ui.on_hud(function()
    if not remaining then return end
    local w,h=vise.ui.viewport_size()
    local x,y=w*.5-139,h*.78
    vise.ui.draw_rect(x,y,278,35,.04,.05,.06,.82,4)
    vise.ui.draw_text(x+12,y+7,"[R] CHOKE       [F] ASSASSINATE",1,1,1,1)
    vise.ui.draw_rect(x+10,y+29,258*remaining/duration,3,.2,.9,.6,1,1)
end)

-- Keep live text, health and other content in the game tooltip. Only the
-- short, noninteractive afterimage uses our own tooltip and readable text.
local _,U=...
local db,api,ghost,fade
local live,oldScale,ourScale,owner
local hooked=false
local lastInfo,fitIn
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not U.private(v) then return v end
end
local function field(t,k)
    if not U.private(t) and type(t)=="table" and not U.private(t[k]) then return t[k] end
end
local function normal(info)
    if field(info,"getterName")~="GetWorldCursor" or not field(info,"fadeOut") then return false end
    local kind=field(field(info,"tooltipData"),"type")
    return kind==(Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit or 2)
end
local function edge(pos,gap,size,limit,positive)
    local a,b=pos+gap,pos-gap-size
    if not positive then a,b=b,a end
    if (a<3 or a+size>limit-3) and b>=3 and b+size<=limit-3 then a=b end
    return math.max(3,math.min(a,limit-size-3))
end
function U.coordinates(x,y,w,h,width,height)
    local side=db.side
    local right,above=side==1 or side==3,side<=2
    if side==0 then right=x<width/2;above=y<height/2 end
    return edge(x,db.x,w,width,right),edge(y,db.y,h,height,above)
end
-- The native frame can finish sizing before a quest objective wraps.
-- Recompute from the text extents, never add padding to the previous pass.
local sizes={}
local function restoreHeight(t)
    local s=sizes[t]
    sizes[t]=nil
    if s and math.abs(t:GetHeight()-s.set)<.5 then t:SetHeight(s.base) end
end
local function fitLines(t)
    local n,top,name=read(t.NumLines,t),read(t.GetTop,t),read(t.GetName,t)
    if not top or not name or not n or n<1 then return end
    local current=read(t.GetHeight,t)
    if not current then return end
    local old=sizes[t]
    local base=old and math.abs(current-old.set)<.5 and old.base or current
    local need=base
    for i=1,math.min(40,n) do
        for _,side in ipairs({"Left","Right"}) do
            local f=_G[name.."Text"..side..i]
            if f and f:IsShown() then
                local y=read(f.GetTop,f)
                local h=read(f.GetStringHeight,f)
                if y and h and h>0 and y<=top+1 and top-y<current+100 then
                    local lines=read(f.GetNumLines,f)
                    if lines and lines>1 and f.GetFont then
                        local ok,_,px=pcall(f.GetFont,f)
                        if ok and not U.private(px) and type(px)=="number" then h=math.max(h,px*lines) end
                    end
                    need=math.max(need,math.ceil(top-y+h+11))
                end
            end
        end
    end
    if math.abs(need-current)>=.5 then
        t:SetHeight(need)
        sizes[t]=need>base and {base=base,set=need} or nil
    end
end
local function place(t)
    local x,y=GetCursorPosition()
    if U.private(x) or U.private(y) then return end
    local scale=UIParent:GetEffectiveScale()
    local ratio=t:GetEffectiveScale()/scale
    local w,h=t:GetWidth(),t:GetHeight()
    if U.private(w) or U.private(h) or ratio<=0 then return end
    local extra,width=0,w*ratio
    if t==GameTooltip then
        local et,ec=_G.EasyThreatForeverUI,_G.EasyCastForeverUI
        local rows=type(et)=="table" and et.version==1 and read(et.Footprint) or 0
        local spells=type(ec)=="table" and ec.version==1 and read(ec.Footprint) or nil
        local hp=GameTooltipStatusBar or t.StatusBar
        local gap=hp and read(hp.IsShown,hp) and ((read(hp.GetHeight,hp) or 8)*ratio+6) or 2
        api.below=gap
        api.spells=gap+rows
        width=math.max(width,rows>0 and 204 or 0,spells and spells.w or 0)
        api.width=width
        extra=gap+rows+(spells and spells.h or 0)
    end
    local left,bottom=U.coordinates(x/scale,y/scale,width,h*ratio+extra,UIParent:GetWidth(),UIParent:GetHeight())
    if t.SetAnchorType and read(t.GetAnchorType,t)~="ANCHOR_NONE" then t:SetAnchorType("ANCHOR_NONE") end
    t:ClearAllPoints()
    t:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",left/ratio,(bottom+extra)/ratio)
end
local function release(t,restore)
    if not live then return end
    local scale,last=oldScale,ourScale
    live,oldScale,ourScale,owner=nil,nil,nil,nil
    api.active=false;lastInfo=nil;fitIn=nil
    if t.IsForbidden and t:IsForbidden() then return end
    restoreHeight(t)
    if scale and last and math.abs(t:GetScale()-last)<.0001 then t:SetScale(scale) end
    if restore and GameTooltip_SetDefaultAnchor then
        t:ClearAllPoints()
        GameTooltip_SetDefaultAnchor(t,UIParent)
    end
end
local function clear()
    fade=nil
    if ghost then restoreHeight(ghost);ghost:Hide() end
end
local function beginCopy(scale)
    if not ghost then
        ghost=CreateFrame("GameTooltip","EasyToolipAfterglow",UIParent,"GameTooltipTemplate")
        ghost:SetFrameStrata("TOOLTIP")
        ghost:EnableMouse(false)
        if ghost.SetMouseMotionEnabled then ghost:SetMouseMotionEnabled(false) end
        ghost:SetClampedToScreen(true)
    end
    ghost:SetOwner(UIParent,"ANCHOR_NONE")
    ghost:ClearLines();ghost:SetAlpha(1);ghost:SetScale(scale)
end
local function line(name)
    local f=_G[name]
    if not f or not f:IsShown() then return end
    local text=read(f.GetText,f)
    if type(text)~="string" or text=="" then return end
    local r,g,b=f:GetTextColor()
    if U.private(r) or U.private(g) or U.private(b) then r,g,b=1,1,1 end
    return text,r,g,b
end
local function copy(t)
    local n=read(t.NumLines,t)
    if type(n)~="number" or n<1 then return false end
    beginCopy(t:GetScale())
    for i=1,math.min(40,n) do
        local text,r,g,b=line("GameTooltipTextLeft"..i)
        if not text and i==1 then clear();return false end
        if text then
            local right,x,y,z=line("GameTooltipTextRight"..i)
            if right then ghost:AddDoubleLine(text,right,r,g,b,x,y,z)
            else ghost:AddLine(text,r,g,b,true) end
        end
    end
    return true
end
local function showCopy(test)
    ghost:Show();place(ghost);fitLines(ghost);place(ghost)
    fade={age=0,test=test}
end
-- Default world tooltips clear their handler info just before FadeOut.
-- Never redirect an owner change, a plate, an item or a secure line.
local function leaving(t)
    if not live or not db.enabled or not t:IsShown() or (t.IsForbidden and t:IsForbidden()) then return end
    if not owner or read(t.GetOwner,t)~=owner or read(t.GetPrimaryTooltipInfo,t) then return end
    if db.delay+db.fade==0 then t:Hide();release(t,false);return end
    if not copy(t) then return end
    t:Hide()
    release(t,false)
    showCopy(false)
end
local function foreignFocus()
    local f=read(GetMouseFoci)
    if type(f)=="table" then f=f[1] else f=read(GetMouseFocus) end
    return f and f~=WorldFrame and f~=UIParent
end
local function update(dt)
    local t=GameTooltip
    if not t or (t.IsForbidden and t:IsForbidden()) then clear();return end
    local shown=t:IsShown()
    if fade then
        if shown or read(IsMouselooking) or read(SpellIsTargeting)
            or (not fade.test and (read(UnitExists,"mouseover") or foreignFocus())) then clear()
        else
            fade.age=fade.age+dt*1000
            local elapsed=fade.age-db.delay-(fade.test and 1000 or 0)
            if elapsed>=db.fade then clear()
            else
                if db.sticky or (fade.test and fade.age<=1000) then place(ghost) end
                if elapsed>0 then ghost:SetAlpha(1-elapsed/db.fade) end
            end
        end
    end
    if not shown then release(t,false);return end
    local info=read(t.GetPrimaryTooltipInfo,t)
    if not db.enabled then release(t,info==live and live~=nil);return end
    if not normal(info) then
        -- Fallback when no FadeOut hook is available. A native fade may
        -- still follow the pointer, without changing its duration.
        if live and not info and read(t.GetOwner,t)==owner and not read(UnitExists,"mouseover") then
            if not hooked then leaving(t) end
            if live and db.sticky then place(t) end
        else release(t,false) end
        return
    end
    if not live then oldScale=t:GetScale() end
    live,owner=info,read(t.GetOwner,t)
    ourScale=oldScale*db.scale/100
    if math.abs(t:GetScale()-ourScale)>.0001 then t:SetScale(ourScale) end
    if live~=lastInfo or not fitIn or fitIn<=0 then
        fitLines(t);fitIn=.08;lastInfo=live
    else fitIn=fitIn-dt end
    place(t)
    api.active=true
end
function U.preview()
    clear()
    local ok=pcall(function()
        beginCopy(db.scale/100)
        ghost:AddLine(U.L("Waldspinne","Forest spider"),1,.77,.39)
        ghost:AddLine(U.L("Stufe 12  ·  Wildtier","Level 12  ·  Beast"),.91,.92,.89)
        ghost:AddLine(U.L("Vorschau","Preview"),.55,.84,.64)
        showCopy(true)
    end)
    if not ok then clear() end
end
function U.anchor(settings,service)
    db,api=settings,service
    local t=GameTooltip
    if t and t.HookScript then
        t:HookScript("OnHide",function(self) pcall(release,self,false) end)
        t:HookScript("OnShow",clear)
    end
    if t and t.FadeOut and hooksecurefunc then
        hooked=pcall(hooksecurefunc,t,"FadeOut",function(self)
            if not pcall(leaving,self) then clear() end
        end)
    end
    local watcher=CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_LEAVING_WORLD")
    watcher:SetScript("OnEvent",function() clear();pcall(release,t,false) end)
    watcher:SetScript("OnUpdate",function(_,dt)
        if not live and not fade and (not db.enabled or not t or not t:IsShown()) then return end
        if not pcall(update,dt) then clear();pcall(release,t,false) end
    end)
    function api.Refresh()
        clear()
        pcall(update,0)
    end
    function api.Status()
        return hooked,api.active,fade~=nil
    end
end

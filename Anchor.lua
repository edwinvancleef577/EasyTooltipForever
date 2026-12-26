-- Native world tooltip, one unit tooltip per continuous portrait hover,
-- and a noninteractive afterimage containing only readable lines.
local _,U=...
local db,api,ghost,fade
local panel,panelUnit,panelGuid,savedAlpha
local live,oldScale,ourScale,owner,oldAnchor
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
-- GameTooltip may already have a client or UI add-on scale when we
-- take ownership. Never apply the open layout's percentage twice.
function U.unitPreviewScale(kind)
    local t=kind=="portrait" and panel or GameTooltip
    local scale=t and read(t.GetScale,t)
    local effective=t and read(t.GetEffectiveScale,t)
    if not scale or scale<=0 or not effective then return 1 end
    local base=live and api.frame==t and oldScale or scale
    return base*effective/(scale*UIParent:GetEffectiveScale())
end
-- Only default unit frames may supply a portrait context. Ignore other
-- GetUnit users such as nameplates, menus and unit links in chat.
local function unitFrame(f)
    for depth=1,8 do
        if not f or U.private(f) or f==UIParent or f==WorldFrame or read(f.IsForbidden,f) then return end
        local known=f==PlayerFrame or f==TargetFrame or f==PetFrame
        if not known then
            for i=1,4 do
                local m=PartyFrame and PartyFrame["MemberFrame"..i] or _G["PartyMemberFrame"..i]
                if f==m or (m and f==m.PetFrame) or f==_G["PartyMemberFrame"..i.."PetFrame"] then known=true;break end
            end
        end
        if not known and CompactPartyFrame then
            for _,m in pairs(CompactPartyFrame.memberUnitFrames or {}) do if m==f then known=true;break end end
            for _,m in pairs(CompactPartyFrame.petUnitFrames or {}) do if m==f then known=true;break end end
        end
        if known then
            local token=read(f.GetAttribute,f,"unit") or field(f,"unit")
            if type(token)=="string" and read(UnitExists,token) then return token,f end
            return
        end
        if read(f.IsMouseClickEnabled,f) and read(f.GetObjectType,f)~="StatusBar" then return end
        f=read(f.GetParent,f)
    end
end
local function portraitFocus()
    local list=read(GetMouseFoci)
    local f=type(list)=="table" and list[1] or read(GetMouseFocus)
    if f and f~=WorldFrame and f~=UIParent then return unitFrame(f) end
end
local function overrideHeld()
    local ec=_G.EasyCastForeverUI
    return type(ec)=="table" and ec.version==1 and read(ec.OverrideActive) or false
end
-- Inspect the content even when the owner and the tooltip frame are
-- unchanged. GetWorldCursor can describe an item as well as a unit.
local function nativePriority()
    if (ShoppingTooltip1 and read(ShoppingTooltip1.IsShown,ShoppingTooltip1))
        or (ShoppingTooltip2 and read(ShoppingTooltip2.IsShown,ShoppingTooltip2)) then return true end
    local t=GameTooltip
    if not t then return false end
    if read(t.IsForbidden,t) then return true end
    if not read(t.IsShown,t) then return false end
    local info=read(t.GetPrimaryTooltipInfo,t)
    if not info then
        -- A native unit tip can briefly lose its data during FadeOut.
        if read(t.GetItem,t) or read(t.GetSpell,t) then return true end
        local holder=read(t.GetOwner,t)
        return holder~=nil and holder~=UIParent and not unitFrame(holder)
    end
    local getter=field(info,"getterName")
    if getter=="GetWorldCursor" then
        -- The previous world unit can linger while a loot row starts
        -- populating its own tooltip. Allow the handoff to a unit frame.
        local list=read(GetMouseFoci)
        local f=type(list)=="table" and list[1] or read(GetMouseFocus)
        if f and f~=WorldFrame and f~=UIParent and not unitFrame(f) then return true end
    end
    return (getter~="GetWorldCursor" and getter~="GetUnit")
        or field(field(info,"tooltipData"),"type")~=(Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit or 2)
end
-- Some default frames populate GameTooltip only over the name. Use the
-- exact unit button for the missing regions. A frame's own spell, buff,
-- item and other unrelated tips always take priority.
local supplied,attempt
local function ensureUnit(t)
    if not t.SetUnit then return end
    local token,root
    if U.settings("portrait").enabled and not read(IsMouselooking) and not read(SpellIsTargeting) then
        token,root=portraitFocus()
    end
    local et=_G.EasyThreatForeverUI
    local diagnostic=not token and U.settings("world").enabled and InCombatLockdown() and type(et)=="table" and et.debugging
    if diagnostic and read(UnitCanAttack,"player","mouseover") and not read(IsMouselooking) and not read(SpellIsTargeting) then
        local list=read(GetMouseFoci)
        local f=type(list)=="table" and list[1] or read(GetMouseFocus)
        if not f or f==UIParent or f==WorldFrame then token,root="mouseover",UIParent end
    end
    if not token and not supplied then attempt=nil;return end
    local shown=t:IsShown()
    local info=shown and read(t.GetPrimaryTooltipInfo,t)
    local holder=shown and read(t.GetOwner,t)
    local guid=token and read(UnitGUID,token)
    if supplied then
        if not shown or holder~=supplied.root or info~=supplied.info then
            supplied=nil
        elseif token~=supplied.token or root~=supplied.root or guid~=supplied.guid then
            supplied=nil;t:Hide();shown=false
        else return end
    end
    if not token then attempt=nil;return end
    if shown then
        local getter=field(info,"getterName")
        if getter=="GetUnit" then return end
        local staleWorld=getter=="GetWorldCursor" and holder==UIParent and token~="mouseover"
        if not staleWorld and (info or unitFrame(holder)~=token) then return end
    end
    local now=GetTime()
    if attempt and attempt.root==root and attempt.token==token and attempt.guid==guid and now<attempt.retry then return end
    attempt={root=root,token=token,guid=guid,retry=now+.35}
    t:SetOwner(root,"ANCHOR_NONE")
    t:SetUnit(token)
    local current=read(t.GetPrimaryTooltipInfo,t)
    if not current or field(current,"getterName")~="GetUnit" then return end
    t:Show()
    supplied={root=root,token=token,guid=guid,info=current}
    attempt=nil
end
local function foreignFocus()
    local f=read(GetMouseFoci)
    if type(f)=="table" then f=f[1] else f=read(GetMouseFocus) end
    return f and f~=WorldFrame and f~=UIParent
end
local function context(t,info)
    local data=field(info,"tooltipData")
    if field(data,"type")~=(Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit or 2) then return end
    if supplied and supplied.info==info and supplied.token=="mouseover" then return "world","mouseover" end
    local getter=field(info,"getterName")
    if getter=="GetWorldCursor" then
        local anchor=read(t.GetAnchorType,t)
        local holder=read(t.GetOwner,t)
        if field(info,"fadeOut") or (holder==UIParent or holder==WorldFrame) and
            (anchor=="ANCHOR_CURSOR" or anchor=="ANCHOR_CURSOR_RIGHT" or (info==live and api.context=="world")
                or not foreignFocus() and field(data,"guid") and field(data,"guid")==read(UnitGUID,"mouseover")) then
            return "world","mouseover"
        end
    elseif getter=="GetUnit" then
        local token=unitFrame(read(t.GetOwner,t))
        if not token then
            token=portraitFocus()
        end
        if not token and read(t.GetOwner,t)==UIParent and not foreignFocus() and read(UnitExists,"mouseover") then
            local guid=field(data,"guid")
            if guid and guid==read(UnitGUID,"mouseover") then return "world","mouseover" end
        end
        if not token then return end
        local guid,id=field(data,"guid"),read(UnitGUID,token)
        if guid and id and guid~=id then return end
        if not (guid and id) and t.GetUnit then
            local ok,_,unit=pcall(t.GetUnit,t)
            if ok and not U.private(unit) and unit and unit~=token and not read(UnitIsUnit,unit,token) then return end
        end
        return "portrait",token
    end
end
local originalWidth,ourWidth
local function restoreWidth(t)
    local w,last=originalWidth,ourWidth
    originalWidth,ourWidth=nil,nil
    if w and last and math.abs(t:GetWidth()-last)<.6 then t:SetWidth(w) end
end
local function edge(pos,gap,size,limit,positive)
    local a,b=pos+gap,pos-gap-size
    if not positive then a,b=b,a end
    if (a<3 or a+size>limit-3) and b>=3 and b+size<=limit-3 then a=b end
    return math.max(3,math.min(a,limit-size-3))
end
function U.coordinates(x,y,w,h,width,height,settings)
    local db=settings or db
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
local function fitLines(t,space,noText)
    local n,top,name=read(t.NumLines,t),read(t.GetTop,t),read(t.GetName,t)
    if not top or not name or not n then return end
    local current=read(t.GetHeight,t)
    if not current then return end
    local old=sizes[t]
    local base=old and math.abs(current-old.set)<.5 and old.base or current
    local bottom=0
    for i=1,noText and 0 or math.min(40,n) do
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
                    bottom=math.max(bottom,math.ceil(top-y+h))
                end
            end
        end
    end
    -- Reuse the native lower margin for the first section. If the
    -- client cannot expose line bounds, keep the full native extent.
    local need=math.max(base,bottom+11)
    if noText then
        need=space
    elseif space and space>0 then
        need=math.max(base,need+space-(bottom>0 and 11 or 0))
    end
    if math.abs(need-current)>=.5 then t:SetHeight(need) end
    -- A rounded frame can report a different height to the one requested.
    -- Compare the next observation against the measured result.
    sizes[t]=(need>base or (space or 0)>0) and {base=base,set=t:GetHeight(),space=space,noText=noText} or nil
end
local health,nativeBar,nativeAlpha
local function restoreHealth()
    if health then health:Hide() end
    if nativeBar and read(nativeBar.GetAlpha,nativeBar)==0 then pcall(nativeBar.SetAlpha,nativeBar,nativeAlpha) end
    nativeBar,nativeAlpha=nil,nil
end
local function suppress(hp)
    if hp~=nativeBar then
        restoreHealth()
        local a=hp and read(hp.GetAlpha,hp)
        if a then nativeBar,nativeAlpha=hp,a end
    end
    if nativeBar and read(nativeBar.GetAlpha,nativeBar)~=0 then nativeBar:SetAlpha(0) end
end
-- A dark inner keyline, gold bevel and a graduated fill give both
-- resources the appearance of the player frame at tooltip scale.
local function unitTrim(bar)
    local parts={}
    local function strip(edge,y,color)
        local tex=bar:CreateTexture(nil,"OVERLAY",nil,-2)
        tex:SetPoint(edge.."LEFT",0,y);tex:SetPoint(edge.."RIGHT",0,y)
        tex:SetHeight(1);U.color(tex,color)
        parts[#parts+1]=tex
    end
    parts[1]=U.fill(bar,{.29,.17,.06},"BACKGROUND",-7,-2)
    parts[2]=U.fill(bar,{.86,.68,.38},"BACKGROUND",-6,-1.5)
    parts[3]=U.fill(bar,{.06,.04,.02},"BACKGROUND",-5,-.9)
    strip("TOP",0,{.05,.03,0,.45})
    strip("BOTTOM",0,{.03,.02,0,.42})
    strip("TOP",-1,{1,.94,.62,.12})
    local shade=U.fill(bar,{1,1,1,1},"OVERLAY",-3)
    if not (shade.SetGradient and CreateColor and pcall(shade.SetGradient,shade,"HORIZONTAL",
        CreateColor(0,0,0,.47),CreateColor(0,0,0,0))) then shade:SetColorTexture(0,0,0,.08) end
    parts[#parts+1]=shade
    return parts
end
local function unitStyle(bar,unit,power,rim)
    if (unit or rim==2) and not bar.trim then bar.trim=unitTrim(bar) end
    if bar.trim then for i,part in ipairs(bar.trim) do part:SetShown((i<=3 and rim==2) or (i>3 and unit and bar.track>=4)) end end
    bar.rim:SetShown(rim==1)
    if not bar.text then return end
    if unit then
        if STANDARD_TEXT_FONT then pcall(bar.text.SetFont,bar.text,STANDARD_TEXT_FONT,power and 11 or 12,"OUTLINE") end
        bar.text:SetTextColor(1,1,1)
    elseif bar.trim and GameFontHighlightSmall then bar.text:SetFontObject(GameFontHighlightSmall) end
end
-- The sample cards and the live tooltip share the same bar and label.
function U.healthBar(parent)
    local bar=CreateFrame("StatusBar",nil,parent)
    bar:EnableMouse(false)
    bar.rim=U.fill(bar,{.67,.54,.30,.86},"BACKGROUND",-4,-1)
    U.fill(bar,{.04,.10,.065,1},"BACKGROUND",-3)
    bar.shine=bar:CreateTexture(nil,"OVERLAY")
    bar.shine:SetPoint("TOPLEFT");bar.shine:SetPoint("TOPRIGHT");bar.shine:SetHeight(1)
    bar.shine:SetColorTexture(1,1,1,.28)
    bar.text=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    bar.text:SetPoint("CENTER")
    bar.text:SetShadowColor(0,0,0,1);bar.text:SetShadowOffset(1,-1)
    return bar
end
-- Leave room for the label above the narrow track, including when
-- the caller hands opaque values directly to the font string.
function U.healthTrack(d)
    if d.healthHeight>0 then return d.healthHeight end
    return d.barStyle==3 and 5 or d.barStyle==2 and 17 or 15
end
local function alignNumbers(bar,align,above,rim)
    local f=bar.text
    bar.textAlign=align
    f:ClearAllPoints()
    f:SetJustifyH(U.justify[align]);f:SetJustifyV("MIDDLE")
    if above then
        local side=align==1 and "LEFT" or align==3 and "RIGHT" or ""
        f:SetPoint("BOTTOM"..side,bar,"TOP"..side,0,2+rim)
    elseif align==2 then f:SetAllPoints(bar)
    else
        f:SetPoint("TOPLEFT",bar,"TOPLEFT",3,0)
        f:SetPoint("BOTTOMRIGHT",bar,"BOTTOMRIGHT",-3,0)
    end
end
local function shape(bar,d)
    local slim=d.barStyle==3
    local unit=d.barStyle==4
    local rim=d.healthBorder>0 and d.healthBorder-1 or unit and 2 or d.barStyle==2 and 1 or 0
    local framed=d.barStyle==2
    local track=U.healthTrack(d)
    local above=(slim or track<12) and (d.hpAmount or d.hpPercent)
    local pad=rim+(above and 14 or 0)
    if bar.design~=d.barStyle or bar.pad~=pad or bar.track~=track or bar.borderSize~=rim or bar.ink~=d.hpColor or bar.textAlign~=d.hpAlign then
        bar.borderSize,bar.ink=rim,d.hpColor
        bar.design,bar.pad=d.barStyle,pad
        bar.track=track
        bar:SetHeight(bar.track)
        bar:SetStatusBarTexture(framed and "Interface\\TargetingFrame\\UI-StatusBar" or "Interface\\Buttons\\WHITE8X8")
        bar.shine:SetShown(framed and track>2)
        unitStyle(bar,unit,false,rim)
        bar.text:SetTextColor(unpack(U.rgb(d.hpColor,{1,1,1})))
        alignNumbers(bar,d.hpAlign,above,rim)
    end
    return bar.track+pad+rim
end
local function drawHealth(bar,settings,value,limit)
    local fraction=math.min(1,math.max(0,value/limit))
    bar:SetMinMaxValues(0,1);bar:SetValue(fraction)
    if settings.barStyle==4 then bar:SetStatusBarColor(.47,.98,.015)
    else bar:SetStatusBarColor(.68-.55*fraction,.16+.36*fraction,.14) end
    local text=settings.hpAmount and (value.." / "..limit) or ""
    if settings.hpPercent then text=text..(text=="" and "" or "   ")..math.floor(fraction*100+.5).."%" end
    bar.text:SetText(text)
end
function U.sampleHealth(bar,settings)
    bar:SetShown(settings.enabled and settings.health==1 and not settings.hideSection.health)
    if not bar:IsShown() then return 0 end
    local height=shape(bar,settings)
    drawHealth(bar,settings,320,400)
    return height
end
local function updateHealth(settings)
    local value,limit=UnitHealth(api.unit),UnitHealthMax(api.unit)
    local masked,maskedMax=U.private(value),U.private(limit)
    if not masked and type(value)~="number" then return end
    if not maskedMax and (type(limit)~="number" or limit<=0) then return end
    if not masked and not maskedMax then
        drawHealth(health,settings,value,limit)
        return "custom"
    end
    -- Forever can permit display while withholding the numbers from Lua.
    -- Pass opaque values straight to the client widgets. Never calculate
    -- with them, read back their text or save them in the profile.
    local percent=settings.hpPercent and UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100
    if settings.hpPercent and not percent then return end
    health:SetMinMaxValues(0,limit);health:SetValue(value)
    if settings.barStyle==4 then health:SetStatusBarColor(.47,.98,.015)
    else health:SetStatusBarColor(.13,.52,.14) end
    if settings.hpAmount and percent then
        health.text:SetFormattedText("%d / %d   %.0f%%",value,limit,UnitHealthPercent(api.unit,true,percent))
    elseif percent then
        health.text:SetFormattedText("%.0f%%",UnitHealthPercent(api.unit,true,percent))
    elseif settings.hpAmount then health.text:SetFormattedText("%d / %d",value,limit)
    else health.text:SetText("") end
    return "display"
end
local function hpLine(hp,settings)
    if settings.hideSection.health or settings.health==3 then
        api.lastHealth="hidden";suppress(hp);if health then health:Hide() end;return 0
    end
    if settings.health~=1 then api.lastHealth="native";restoreHealth();return 0 end
    if not health then
        health=U.healthBar(UIParent);health:Hide();health:SetFrameStrata("TOOLTIP")
    end
    local height=shape(health,settings)
    local ok,mode=pcall(updateHealth,settings)
    if not ok or not mode then api.lastHealth="fallback";restoreHealth();return 0 end
    api.lastHealth=mode
    suppress(hp)
    return height
end
-- Only touch colors we can restore. A shared tooltip can already have
-- another owner's colors when our unit disappears.
local styles={}
local edges={[2]={.55,.55,.55,.72},[3]={1,1,1,0}}
local centers={[2]={.022,.026,.034,1},[3]={0,0,0,1}}
local previewCenter={.035,.035,.075,.94}
local function background(d,base)
    local c=centers[d.background] or base
    if not c or d.transparency==0 then return c end
    return {c[1],c[2],c[3],c[4]*(100-d.transparency)/100}
end
local function rgba(obj,get)
    if not obj or not obj[get] then return end
    local ok,r,g,b,a=pcall(obj[get],obj)
    if not ok or U.private(r) or U.private(g) or U.private(b) or U.private(a) then return end
    if type(r)=="number" and type(g)=="number" and type(b)=="number" then return {r,g,b,a or 1} end
end
local function same(a,b)
    if not a or not b then return false end
    for i=1,4 do if math.abs(a[i]-b[i])>.005 then return false end end
    return true
end
local function unstyle(t)
    local state=styles[t]
    if not state then return end
    styles[t]=nil
    for _,v in ipairs(state) do
        if same(rgba(v.obj,v.get),v.applied) then pcall(v.set,v.obj,unpack(v.before)) end
    end
end
local function tint(t,obj,part,color)
    if not color or not obj or U.private(obj) then return end
    local get,set="Get"..part.."Color",obj["Set"..part.."Color"]
    local before=rgba(obj,get)
    if not before or not set or not pcall(set,obj,unpack(color)) then return end
    local state=styles[t] or {}
    styles[t]=state
    state[#state+1]={obj=obj,get=get,set=set,before=before,applied=rgba(obj,get) or color}
end
local function style(t,d,unit)
    unstyle(t)
    U.styleIdentity(t,d)
    if not d.enabled then return end
    local slice=t.NineSlice
    if slice then
        tint(t,slice,"Border",edges[d.border])
    else
        tint(t,t,"BackdropBorder",edges[d.border])
    end
    if d.background~=1 or d.transparency>0 then
        local obj,part=t,"Backdrop"
        if slice and slice.GetCenterColor and slice.SetCenterColor then
            obj,part=slice,"Center"
        elseif slice and slice.Center and slice.Center.GetVertexColor then
            obj,part=slice.Center,"Vertex"
        end
        tint(t,obj,part,background(d,rgba(obj,"Get"..part.."Color")))
    end
    if unit and d.classNames and read(UnitIsPlayer,unit) then
        local ok,_,class=pcall(UnitClass,unit)
        local c=ok and not U.private(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        local name=read(t.GetName,t)
        if c and name then tint(t,_G[name.."TextLeft1"],"Text",{c.r,c.g,c.b,1}) end
    end
end
function U.sampleLook(card,name,d,player)
    local edge=d.enabled and edges[d.border]
    local bg=d.enabled and background(d,previewCenter)
    -- Inset edges are solid textures. Match the tint of the WoW border.
    local color=edge and {.72*edge[1],.59*edge[2],.35*edge[3],edge[4]} or {.72,.59,.35}
    for _,tx in ipairs(card.edges) do U.color(tx,color) end
    U.color(card.inside,bg or previewCenter)
    if not name then return end
    if d.enabled and d.classNames and player then name:SetTextColor(.96,.55,.73)
    else name:SetTextColor(1,1,1) end
end
local mana
function U.manaBar(parent)
    local b=CreateFrame("StatusBar",nil,parent)
    b:EnableMouse(false);b:SetHeight(5)
    b.rim=U.fill(b,{.67,.54,.30,.86},"BACKGROUND",-4,-1)
    U.fill(b,{.04,.075,.16,.96},"BACKGROUND")
    b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    b:SetStatusBarColor(.20,.53,.98)
    return b
end
function U.manaNumbers(d)
    if d.manaStyle==1 and not d.manaCustom then return d.health==1 and d.barStyle==4 and d.hpAmount end
    return d.manaNumbers
end
local function manaUnit(d)
    return d.manaStyle==3 or (d.manaStyle==1 and d.health==1 and d.barStyle==4)
end
function U.manaTrack(d)
    if d.manaHeight>0 then return d.manaHeight end
    return (manaUnit(d) or U.manaNumbers(d) or d.manaPercent) and 12 or 5
end
local function drawMana(bar,d,value,limit)
    local unit=manaUnit(d)
    local amount=U.manaNumbers(d)
    local numbers=amount or d.manaPercent
    local track=U.manaTrack(d)
    local rim=d.manaBorder>0 and d.manaBorder-1 or unit and 2 or 0
    local above=track<12 and numbers
    if unit~=bar.unitDesign or track~=bar.track or bar.borderSize~=rim or bar.numbers~=numbers or bar.ink~=d.manaColor or bar.textAlign~=d.manaAlign then
        bar.borderSize,bar.numbers,bar.ink=rim,numbers,d.manaColor
        bar.unitDesign=unit;bar.textAlign=d.manaAlign
        bar.pad=rim+(above and 14 or 0)
        bar.track=track
        bar.extent=bar.track+bar.pad+rim
        bar:SetHeight(bar.track)
        if unit or numbers then
            if not bar.text then
                bar.text=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
                bar.text:SetPoint("CENTER");bar.text:SetShadowColor(0,0,0,1);bar.text:SetShadowOffset(1,-1)
            end
        end
        if unit then bar:SetStatusBarColor(.15,.43,1)
        else bar:SetStatusBarColor(.20,.53,.98) end
        unitStyle(bar,unit,true,rim)
        if bar.text then
            alignNumbers(bar,d.manaAlign,above,rim)
            bar.text:SetTextColor(unpack(U.rgb(d.manaColor,{1,1,1})))
        end
    end
    bar:SetMinMaxValues(0,limit);bar:SetValue(value)
    if bar.text then
        bar.text:Hide()
        if numbers then
            local ok
            if U.private(value) or U.private(limit) then
                if amount then ok=pcall(bar.text.SetFormattedText,bar.text,"%d / %d",value,limit) end
            else
                local label=amount and value.." / "..limit or ""
                if d.manaPercent then label=label..(amount and "   " or "")..math.floor(value/limit*100+.5).."%" end
                bar.text:SetText(label);ok=true
            end
            if ok then bar.text:Show() end
        end
    end
    return bar.extent
end
function U.sampleMana(bar,d)
    bar:SetShown(d.enabled and not U.simple and not d.hideSection.mana)
    if bar:IsShown() then return drawMana(bar,d,65,100) end
end
local function updateMana(settings)
    local id=Enum and Enum.PowerType and Enum.PowerType.Mana or 0
    if read(UnitPowerType,api.unit)~=id then return end
    local limit=UnitPowerMax(api.unit,id)
    if not U.private(limit) and (type(limit)~="number" or limit<=0) then return end
    local value=UnitPower(api.unit,id)
    if not U.private(value) and type(value)~="number" then return end
    if not mana then mana=U.manaBar(UIParent);mana:Hide();mana:SetFrameStrata("TOOLTIP") end
    return drawMana(mana,settings,value,limit)
end
local function manaLine(settings)
    if not U.simple and not settings.hideSection.mana then
        local ok,height=pcall(updateMana,settings)
        if ok and height then return height end
    end
    if mana then mana:Hide() end
    return 0
end
local function positionBar(bar,t,start,offset,height,align)
    if not bar:IsShown() or align or bar.offset~=offset or bar:GetFrameLevel()~=t:GetFrameLevel()+3 then
        bar.offset=offset
        bar:SetSize(api.width,height);bar:SetFrameLevel(t:GetFrameLevel()+3)
        bar:ClearAllPoints();bar:SetPoint("TOPLEFT",t,"BOTTOMLEFT",api.inset,-start-offset)
        bar:Show()
    end
end
local function restoreSize(t)
    restoreHeight(t);restoreWidth(t)
end
local function place(t,settings)
    local x,y=GetCursorPosition()
    if U.private(x) or U.private(y) then return end
    local scale=UIParent:GetEffectiveScale()
    local ratio=t:GetEffectiveScale()/scale
    local w,h=t:GetWidth(),t:GetHeight()
    if U.private(w) or U.private(h) or ratio<=0 then return end
    local extra,width=0,w*ratio
    if t==GameTooltip or t==panel then
        local et,ec=_G.EasyThreatForeverUI,_G.EasyCastForeverUI
        local rows=not U.simple and not settings.hideSection.threat and api.context=="world" and type(et)=="table" and et.version==1 and read(et.Footprint) or 0
        local spells=not U.simple and not settings.hideSection.cast and type(ec)=="table" and ec.version==1 and read(ec.Footprint,api.context) or nil
        local hp=t.StatusBar or t.statusBar or (t==GameTooltip and GameTooltipStatusBar) or _G[t:GetName().."StatusBar"]
        local line=hpLine(hp,settings)
        local gap=line==0 and not settings.hideSection.health and settings.health~=3 and hp and read(hp.IsShown,hp) and ((read(hp.GetHeight,hp) or 8)*ratio+6) or 2
        -- ET and EC remain mouse-transparent siblings. Place their
        -- contents inside the native border and keep the live HP bar free.
        local power=manaLine(settings)
        local threatWidth=rows>0 and read(et.MinWidth) or nil
        local body,minWidth,etOffset,ecOffset,n,hpOffset,manaOffset,before,q=U.measureSections(rows,spells,threatWidth,line,power)
        local allowed,resized=U.positionIdentity(t,settings,api.unit,api.guid,before/ratio,restoreSize,q)
        if not allowed and before>0 then
            body,minWidth,etOffset,ecOffset,n,hpOffset,manaOffset,before=U.measureSections(rows,spells,threatWidth,line,power,true)
        end
        if resized then w,h=t:GetWidth(),t:GetHeight();fitIn=0 end
        local inset=body>0 and settings.outer or 0
        local reserve=body+inset
        if not ourWidth or math.abs(w-ourWidth)>.6 then originalWidth=w end
        local content=math.max(line>0 and 164 or 0,minWidth)
        width=math.min(UIParent:GetWidth()-6,math.max(originalWidth*ratio,settings.minWidth,content+2*inset))
        local desired=width/ratio
        if math.abs(w-desired)>.6 and (w~=ourWidth or api.desired~=desired) then
            t:SetWidth(desired);fitIn=0
        end
        ourWidth=t:GetWidth();api.desired=desired
        local size=sizes[t]
        local block=U.layoutIdentity(t,settings,api.unit,api.guid,before/ratio,
            math.max(30,(width-2*settings.outer)/ratio),ratio,q)
        local noText=U.hideUnitText(t,(block and (block>0 or body>0)) or (settings.hideSection.identity and body>0))
        if block and not noText then U.hideBlock(t);block=nil end
        local space=noText and ((body+2*(block and settings.outer or inset))/ratio+(block or 0))
            or body>before and (reserve-before)/ratio or 0
        if not fitIn or fitIn<=0 or (size and math.abs(size.set-h)>.6)
            or (size and size.space or 0)~=space or (size and size.noText~=noText) then
            fitLines(t,space,noText);fitIn=.08;lastInfo=live
            h=t:GetHeight()
        end
        -- Positions above the native text count down from the top.
        -- Positions below it use the remaining height from the bottom.
        local start=body>0 and -reserve or gap
        local unitHeight=h*ratio-body-inset*2
        local below=start+etOffset-(etOffset<before and unitHeight or 0)
        local spellOffset=start+ecOffset-(ecOffset<before and unitHeight or 0)
        local align=api.inset~=inset or api.width~=width-2*inset or api.spells~=spellOffset or api.below~=below or api.reserve~=reserve
        api.reserve=reserve
        api.inset=inset;api.width=width-2*inset
        api.below=below
        api.spells=spellOffset
        api.healthGap=gap
        U.placeSections(t,-start,n,before,unitHeight)
        if line>0 then positionBar(health,t,start,hpOffset+health.pad-(hpOffset<before and unitHeight or 0),health.track,align) end
        if power>0 then positionBar(mana,t,start,manaOffset+mana.pad-(manaOffset<before and unitHeight or 0),mana.track,align) end
        if align and inset>0 then
            if type(et)=="table" and et.version==1 then read(et.Align) end
            if type(ec)=="table" and ec.version==1 then read(ec.Align) end
        end
        extra=gap
    end
    local left,bottom=U.coordinates(x/scale,y/scale,width,h*ratio+extra,UIParent:GetWidth(),UIParent:GetHeight(),settings)
    if t.SetAnchorType and read(t.GetAnchorType,t)~="ANCHOR_NONE" then t:SetAnchorType("ANCHOR_NONE") end
    t:ClearAllPoints()
    t:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",left/ratio,(bottom+extra)/ratio)
end
local function release(t,restore)
    if not live or api.frame~=t then return end
    unstyle(t)
    if mana then mana:Hide() end
    U.clearSections()
    api.frame=nil
    local scale,last,anchor=oldScale,ourScale,oldAnchor
    live,oldScale,ourScale,owner,oldAnchor=nil,nil,nil,nil,nil
    restoreHealth();api.desired=nil;api.guid=nil;api.active=false;api.context=nil;api.unit=nil;lastInfo=nil;fitIn=nil;api.width=nil;api.spells=nil;api.inset=nil;api.below=nil
    if t.IsForbidden and t:IsForbidden() then return end
    restoreHeight(t);restoreWidth(t);U.restoreIdentity(t)
    if scale and last and math.abs(t:GetScale()-last)<.0001 then t:SetScale(scale) end
    if restore and t.SetAnchorType and (anchor=="ANCHOR_CURSOR" or anchor=="ANCHOR_CURSOR_RIGHT") then
        t:ClearAllPoints()
        t:SetAnchorType(anchor)
    elseif restore and GameTooltip_SetDefaultAnchor then
        t:ClearAllPoints()
        GameTooltip_SetDefaultAnchor(t,UIParent)
    end
end
local function clear()
    fade=nil
    if ghost then unstyle(ghost);U.restoreIdentity(ghost);restoreHeight(ghost);ghost:Hide() end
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
    local prefix=t:GetName()
    beginCopy(t:GetScale())
    for i=1,math.min(40,n) do
        local text,r,g,b=line(prefix.."TextLeft"..i)
        if not text and i==1 then clear();return false end
        if text then
            local right,x,y,z=line(prefix.."TextRight"..i)
            if right then ghost:AddDoubleLine(text,right,r,g,b,x,y,z)
            else ghost:AddLine(text,r,g,b,true) end
        end
    end
    return true
end
local function showCopy(test,settings,width,height)
    ghost:Show()
    style(ghost,settings)
    local ratio=ghost:GetEffectiveScale()/UIParent:GetEffectiveScale()
    if width then ghost:SetSize(width,height)
    elseif ghost:GetWidth()*ratio<settings.minWidth then ghost:SetWidth(settings.minWidth/ratio) end
    place(ghost,settings);fitLines(ghost);place(ghost,settings)
    fade={age=0,test=test,settings=settings}
end
-- Default world tooltips clear their handler info just before FadeOut.
-- Never redirect an owner change, a plate, an item or a secure line.
local function leaving(t,hidden)
    if overrideHeld() or nativePriority() then return end
    if api.frame~=t or not live or (t.IsForbidden and t:IsForbidden()) then return end
    local portrait=api.context=="portrait"
    local settings=U.settings(portrait and "portrait" or "world")
    if not settings.enabled or (hidden and not portrait) then return end
    local info=read(t.GetPrimaryTooltipInfo,t)
    if info and (not portrait or info~=live) then return end
    if not hidden and (not t:IsShown() or not owner or read(t.GetOwner,t)~=owner) then return end
    local instant=settings.hideSection.identity or settings.delay+settings.fade==0
    if not instant and not copy(t) then return end
    local width,height=t:GetWidth(),t:GetHeight()
    release(t,false)
    if not hidden then t:Hide() end
    if not instant then showCopy(false,settings,width,height) end
end
-- Blizzard adds contextual instructions just over the frame name. Keep the
-- unit data independent of those enter/leave events. Never copy or edit them.
-- A native name tooltip can outlive the hover (including after its data
-- provider has cleared). Keep that exact tip transparent until it hides or
-- the owner/content changes. Never attach the native unit tip on the way out.
local maskedOwner,maskedInfo,maskedToken
local function mask(t,hide)
    if hide then
        local alpha=read(t.GetAlpha,t)
        if alpha and alpha>0 then savedAlpha=savedAlpha or alpha;t:SetAlpha(0) end
    elseif savedAlpha then
        if read(t.GetAlpha,t)==0 then t:SetAlpha(savedAlpha) end
        savedAlpha=nil
    end
end
local function cover(t,token)
    local info=read(t.GetPrimaryTooltipInfo,t)
    if not info or field(info,"getterName")=="GetUnit" then
        maskedOwner,maskedInfo,maskedToken=read(t.GetOwner,t),info,token
    else
        maskedOwner,maskedInfo,maskedToken=nil,nil,nil
    end
    mask(t,true)
end
local function stale(t)
    if not maskedToken or not U.settings("portrait").enabled or not t:IsShown() then return false end
    if not maskedOwner or read(t.GetOwner,t)~=maskedOwner then return false end
    local info=read(t.GetPrimaryTooltipInfo,t)
    if not info then return true end
    if field(info,"getterName")~="GetUnit" then return false end
    if info==maskedInfo then return true end
    local guid=field(field(info,"tooltipData"),"guid")
    return guid and guid==field(field(maskedInfo,"tooltipData"),"guid") and unitFrame(maskedOwner)==maskedToken
end
local function inPortrait(t)
    if not U.settings("portrait").enabled or not t.SetUnit or not t.GetAlpha
        or read(IsMouselooking) or read(SpellIsTargeting) then return end
    local token,root=portraitFocus()
    if not token then return end
    if t:IsShown() then
        local info=read(t.GetPrimaryTooltipInfo,t)
        local getter=field(info,"getterName")
        if getter=="GetUnit" then
            local _,unit=context(t,info)
            if unit~=token then return end
        elseif getter~="GetWorldCursor" and (info or unitFrame(read(t.GetOwner,t))~=token) then return end
    end
    return token,root
end
local function dismiss(t,allowFade,keepMasked)
    if panelUnit then
        if allowFade then leaving(panel,true) end
        release(panel,false)
        panelUnit,panelGuid=nil,nil
        panel:Hide()
    end
    if keepMasked then mask(t,true)
    else
        maskedOwner,maskedInfo,maskedToken=nil,nil,nil
        mask(t,false)
    end
end
local function yieldToNative(t)
    local other=nativePriority()
    if not other and not overrideHeld() then return false end
    if not (fade or live or panelUnit or maskedToken or savedAlpha or supplied or attempt) then return true end
    clear()
    dismiss(t,false)
    local info=read(t.GetPrimaryTooltipInfo,t)
    local holder=read(t.GetOwner,t)
    local own=not other and supplied and info==supplied.info and holder==supplied.root
    supplied=nil;attempt=nil
    -- Restore only our own unchanged world unit, never a new item in
    -- the same frame (even when the client reuses its info table).
    local same=not own and info==live and holder==owner and field(info,"getterName")=="GetWorldCursor"
        and field(field(info,"tooltipData"),"type")==(Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit or 2)
    release(t,same)
    if own then t:Hide() end
    return true
end
local function display(t)
    local unit,root=inPortrait(t)
    if unit and not panel then
        panel=CreateFrame("GameTooltip","EasyToolipPortrait",UIParent,"GameTooltipTemplate")
        panel:SetFrameStrata("TOOLTIP")
        panel:EnableMouse(false)
        if panel.SetMouseMotionEnabled then panel:SetMouseMotionEnabled(false) end
        panel:Hide()
    end
    if unit and panel.SetUnit then
        local guid=read(UnitGUID,unit)
        if unit~=panelUnit or guid~=panelGuid or not panel:IsShown() then
            if api.frame then release(api.frame,false) end
            if supplied and supplied.info==read(t.GetPrimaryTooltipInfo,t) then supplied=nil;t:Hide() end
            panelUnit,panelGuid=unit,guid
            panel:SetOwner(UIParent,"ANCHOR_NONE")
            panel:ClearLines()
            panel:SetUnit(unit)
            if read(panel.GetPrimaryTooltipInfo,panel) then panel:Show() end
        end
        if panel:IsShown() and read(panel.GetPrimaryTooltipInfo,panel) then
            if t:IsShown() then cover(t,unit) else mask(t,false) end
            return panel
        end
    end
    local pending=stale(t)
    dismiss(t,(pending or not t:IsShown()) and not foreignFocus(),pending)
    if pending then return end
    ensureUnit(t)
    return t
end
local function update(dt)
    local t=GameTooltip
    if not t or (t.IsForbidden and t:IsForbidden()) then
        U.clearContent()
        if panelUnit then release(panel,false);panel:Hide();panelUnit=nil end
        clear();return
    end
    if yieldToNative(t) then
        if overrideHeld() or not pcall(U.contentTick,t) then U.clearContent() end
        return
    end
    U.clearContent()
    t=display(t)
    local shown=t and t:IsShown()
    if fade then
        local db=fade.settings
        if shown or read(IsMouselooking) or read(SpellIsTargeting)
            or (not fade.test and (read(UnitExists,"mouseover") or foreignFocus())) then clear()
        else
            fade.age=fade.age+dt*1000
            local elapsed=fade.age-db.delay-(fade.test and 1000 or 0)
            if elapsed>=db.fade then clear()
            else
                if db.sticky or (fade.test and fade.age<=1000) then place(ghost,db) end
                if elapsed>0 then ghost:SetAlpha(1-elapsed/db.fade) end
            end
        end
    end
    if not shown then release(t,false);return end
    local info=read(t.GetPrimaryTooltipInfo,t)
    local kind,unit
    if t==panel then kind,unit="portrait",panelUnit else kind,unit=context(t,info) end
    local settings=U.settings(kind or "world")
    if kind and not settings.enabled then api.lastHealth="native";release(t,info==live and live~=nil);return end
    if not kind then
        -- Fallback when no FadeOut hook is available. A native fade may
        -- still follow the pointer, without changing its duration.
        if live and not info and read(t.GetOwner,t)==owner and not read(UnitExists,"mouseover") then
            if not hooked then leaving(t) end
            local last=U.settings(api.context or "world")
            if live and last.sticky then place(t,last) end
        else release(t,false) end
        return
    end
    if live and (api.context~=kind or api.unit~=unit) then release(t,false) end
    if not live then oldScale=t:GetScale();oldAnchor=read(t.GetAnchorType,t) end
    local guid=read(UnitGUID,unit)
    local first=not live or api.guid~=guid
    local refresh=first or api.redraw
    if refresh or live~=info then style(t,settings,unit);api.redraw=nil end
    api.frame=t;api.guid=guid;api.context=kind;api.unit=unit;api.active=true
    live,owner=info,read(t.GetOwner,t)
    ourScale=oldScale*settings.scale/100
    if math.abs(t:GetScale()-ourScale)>.0001 then t:SetScale(ourScale) end
    if refresh then
        api.spells=nil
        local et,ec=_G.EasyThreatForeverUI,_G.EasyCastForeverUI
        if kind=="world" and type(et)=="table" and et.version==1 then read(et.Refresh) end
        if type(ec)=="table" and ec.version==1 then read(ec.Refresh) end
    end
    if live~=lastInfo or not fitIn then fitIn=0 else fitIn=fitIn-dt end
    place(t,settings)
    api.active=true
end
function U.preview(settings)
    local db=settings or db
    clear()
    local ok=pcall(function()
        beginCopy(db.scale/100)
        ghost:AddLine(U.L("Waldspinne","Forest spider"),1,.77,.39)
        ghost:AddLine(U.L("Stufe 12  ·  Wildtier","Level 12  ·  Beast"),.91,.92,.89)
        ghost:AddLine(U.L("Vorschau","Preview"),.55,.84,.64)
        showCopy(true,db)
    end)
    if not ok then clear() end
end
function U.anchor(settings,service)
    db,api=settings,service
    -- EasyCast and EasyThreat honor this display preference without
    -- changing their bindings, target bars or saved options.
    function api.NativePriority() return U.simple or nativePriority() end
    api.PocketTooltip=U.pocketTooltip
    function api.SectionEnabled(id,kind)
        local d=U.settings(kind or api.context or "world")
        return not U.simple and not d.hideSection[id]
    end
    -- Optional overrides only affect the rows inside this tooltip.
    function api.SectionValue(id,key,kind)
        local d=U.settings(kind or api.context or "world")
        local opt=d.sectionOptions[id]
        local n=opt and opt[key]
        if d.enabled and type(n)=="number" and n>0 then return n end
    end
    local t=GameTooltip
    if t and t.HookScript then
        t:HookScript("OnHide",function(self)
            U.dropPocket()
            if savedAlpha then mask(self,false) end
            if api.frame==panel and panelUnit then return end
            -- Crossing from a portrait to its bars is still one hover.
            local ok,unit=pcall(portraitFocus)
            if api.context=="portrait" and (not ok or unit~=api.unit) then pcall(leaving,self,true) end
            supplied=nil
            pcall(release,self,false)
        end)
        t:HookScript("OnShow",function(self)
            U.clearContent()
            if read(self.IsForbidden,self) then return end
            if yieldToNative(self) then return end
            local ok,unit=pcall(inPortrait,self)
            if ok and unit and panel and panel.SetUnit then
                clear();cover(self,unit)
            elseif stale(self) then mask(self,true)
            else clear();mask(self,false) end
        end)
    end
    if t and t.HookScript then pcall(t.HookScript,t,"OnTooltipCleared",U.dropPocket) end
    if t and t.FadeOut and hooksecurefunc then
        hooked=pcall(hooksecurefunc,t,"FadeOut",function(self)
            if not pcall(leaving,self) then clear() end
        end)
    end
    local watcher=CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_LEAVING_WORLD")
    watcher:SetScript("OnEvent",function() supplied=nil;attempt=nil;U.clearContent();clear();pcall(dismiss,t,false);pcall(release,t,false) end)
    watcher:SetScript("OnUpdate",function(_,dt)
        if not live and not fade and (not t or not t:IsShown()) then
            U.clearContent()
            if not t or not t.SetUnit or (not U.settings("portrait").enabled and not InCombatLockdown()) then return end
        end
        if not pcall(update,dt) then U.clearContent();clear();pcall(dismiss,t,false);pcall(release,t,false) end
    end)
    function api.SuppliedWorld()
        return supplied and supplied.token=="mouseover" and supplied.info or nil
    end
    function api.Refresh()
        U.layoutRevision=(U.layoutRevision or 0)+1
        api.redraw=true;fitIn=0;U.invalidateSections();U.clearContent()
        clear()
        pcall(update,0)
    end
    function api.Status()
        return hooked,api.active,fade~=nil
    end
end

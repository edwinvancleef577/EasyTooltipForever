-- The preview and non-unit tooltips use the same measured rows.
-- Unknown or restricted client content always keeps its native tooltip.
local _,U=...
local L=U.L
local white={1,1,1}
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not U.private(v) then return v end
end
local function get(t,k)
    if not U.private(t) and type(t)=="table" and not U.private(t[k]) then return t[k] end
end
local flags={"","OUTLINE","THICKOUTLINE"}
function U.textStyle(label,o,base)
    local n=math.min(24,math.max(9,tonumber(o and o.size) or base))
    if STANDARD_TEXT_FONT then
        local face=({[4]="Fonts\\MORPHEUS.TTF",[5]="Fonts\\skurri.ttf",[6]="Fonts\\ARIALN.TTF"})[o and o.style]
        label:SetFont(face or STANDARD_TEXT_FONT,n,flags[o and o.style or 1] or "")
    end
    label:SetJustifyH(U.justify[o and o.align] or "LEFT")
    return n
end
function U.resetCard(card)
    for _,mark in ipairs(card.rules) do mark:Hide();if mark.gem then mark.gem:Hide() end end
    card.count=0
    if not card.drawRule then
        card.drawRule=function(y,color,fancy)
            local n=card.count+1;card.count=n
            local mark=card.rules[n]
            if not mark then mark=U.line(card,0,0,10,1,color);card.rules[n]=mark end
            local pad=card.outer or 10
            U.rule(card,mark,card:GetWidth()-2*pad,color,fancy)
            mark:ClearAllPoints();mark:SetPoint("TOPLEFT",pad,-y);mark:Show()
        end
    end
end
local function label(card,index)
    local f=card.fonts[index]
    if not f then
        f=U.label(card,"",0,0,180,white)
        f:SetWordWrap(true);f:SetShadowColor(0,0,0,1);f:SetShadowOffset(1,-1)
        card.fonts[index]=f
    end
    return f
end
local function put(f,x,y,width,s,color,opt,size)
    local n=U.textStyle(f,opt,size)
    f:SetWidth(width);f:ClearAllPoints();f:SetPoint("TOPLEFT",x,-y)
    local custom=U.rgb(opt and opt.textColor)
    if custom then s=U.withoutColor(s) end
    f:SetText(s);f:SetTextColor(unpack(custom or color or white));f:Show()
    f.column=x
    f.measured=math.max(n+2,math.ceil(read(f.GetStringHeight,f) or n)+2)
    return f.measured
end
function U.renderContent(card,d,kind,groups,icon,width)
    groups=U.visibleContent(kind,d,groups)
    card:SetWidth(width);card.native:Hide();U.resetCard(card)
    if not card.fonts then card.fonts={};card.badge=U.icon(card,nil,0,0,22,true) end
    card.badge:Hide()
    local pad=d.outer
    card.outer=pad
    local y,used,last=pad,0,nil
    for i,id in ipairs(d.sectionOrder) do
        local lines=groups[id]
        if lines and #lines>0 and not d.hideSection[id] then
            y=U.gap(d,last,i,y,card.drawRule);last=i
            local opt=d.sectionOptions[id]
            local start=y
            local withIcon=id=="title" and d.unitIcon>1
            local iconSize=math.floor(22*d.iconScale/100+.5)
            local first=used+1
            if withIcon then
                card.badge:ClearAllPoints()
                card.badge:SetSize(iconSize,iconSize)
                card.badge:SetTexture(icon or U.icons[kind]);card.badge:Show()
            end
            local x=pad+(withIcon and not d.iconRight and iconSize+d.iconGap or 0)
            local w=width-2*pad-(withIcon and iconSize+d.iconGap or 0)
            for _,data in ipairs(lines) do
                local size=id=="title" and 15 or 12
                local leftOpt,rightOpt=data.leftOpt or opt,data.rightOpt or opt
                local paired=data.right and data.right~=""
                local leftWidth,h=w,0
                local left=label(card,used+1)
                used=used+1
                if paired and data.text=="" then
                    h=put(left,x,y,w,data.right,data.rightColor,rightOpt,size)
                    left:SetJustifyH(U.justify[data.rightAlign] or "RIGHT")
                elseif paired then
                    local right=label(card,used+1)
                    used=used+1
                    local rw=w*.42
                    if id=="title" and not data.rightAlign then
                        U.textStyle(right,rightOpt,size);right:SetText(data.right)
                        rw=math.min(w*.42,(read(right.GetUnboundedStringWidth,right) or #data.right*size*.53)+2)
                    end
                    h=put(right,x+w-rw,y,rw,data.right,data.rightColor,rightOpt,size)
                    right:SetJustifyH(U.justify[data.rightAlign] or "RIGHT")
                    leftWidth=math.max(1,w-rw-4)
                end
                if data.count then
                    local count=label(card,used+1);used=used+1
                    U.textStyle(left,leftOpt,size);left:SetText(data.text)
                    local lw=math.min(leftWidth*.66,(read(left.GetUnboundedStringWidth,left) or #data.text*(leftOpt.size or size)*.56)+2)
                    h=math.max(h,put(count,x+lw+3,y,math.max(1,leftWidth-lw-3),data.count,{.48,.7,1},data.countOpt,size))
                    leftWidth=lw
                end
                if data.text~="" then h=math.max(h,put(left,x,y,leftWidth,data.text,data.color,leftOpt,size)) end
                y=y+h
            end
            if withIcon then
                -- Center both the title and any right-hand rank beside the icon.
                local h=math.max(iconSize,y-start)
                for j=first,used do
                    local f=card.fonts[j]
                    local dy=math.max(0,(h-(f.measured or h))*.5)
                    f:ClearAllPoints();f:SetPoint("TOPLEFT",f.column,-start-dy)
                end
                card.badge:SetPoint("TOPLEFT",d.iconRight and width-pad-iconSize or pad,-start-(h-iconSize)*.5)
                y=start+h
            end
        end
    end
    for i=used+1,#card.fonts do card.fonts[i]:Hide() end
    card:SetHeight(y+pad)
    U.sampleLook(card,nil,d,false)
    return used>0
end

local function enum(group,name,default)
    return Enum and Enum[group] and Enum[group][name] or default
end
local types={}
for k,id in pairs({Item=0,Spell=1,UnitAura=7,Object=4,PetAction=11}) do
    types[enum("TooltipDataType",k,id)]=({Item="item",Object="object",UnitAura="aura"})[k] or "spell"
end
local lineTypes={}
for key,group in pairs({EquipSlot="slot",ItemLevel="slot",ItemBinding="slot",GemSocket="stats",
    ItemEnchantmentPermanent="stats",UsageRequirement="requires",SpellDescription="effect",
    ItemSpellTriggerOnEquip="effect",ItemSpellTriggerOnUse="effect",ItemSpellTriggerOnProc="effect",
    SellPrice="price",FlavorText="flavor",QuestTitle="quest",QuestObjective="quest",AuraCaster="caster"}) do
    local v=enum("TooltipDataLineType",key)
    if v then lineTypes[v]=group end
end
-- A description can mention mana, range, the spell school or an
-- instant effect. Only classify the short metadata rows by their format.
local schools={school=true,["spell school"]=true,magieschule=true,zauberschule=true,schule=true}
local function schoolValue(a,b)
    local raw=U.withoutColor(a):match("^%s*(.-)%s*$")
    local key,value=raw:match("^([^:]+)%s*:%s*(.-)$")
    if schools[(key or raw):lower()] then
        if value and value~="" then return value end
        return b or ""
    end
end
local function spellGroup(text)
    local s=U.withoutColor(text):lower():match("^%s*(.-)%s*$")
    if s=="" then return end
    if s=="instant" or s=="instant cast" or s=="sofort" or s=="spontan" or s=="channeled" or s=="kanalisiert"
        or s:match("^%d[%d%.,]*%s*sec cast$") or s:match("^%d[%d%.,]*%s*sek%.? zauberzeit$")
        or s:match("^zauberzeit:?%s*%d") or s:match("^%d[%d%.,]*%s*[%a%.]+ cooldown$")
        or s:match("^%d[%d%.,]*%s*[%a%.]+ abklingzeit$") or s:match("^abklingzeit:?%s*%d") then return "time" end
    if s=="melee range" or s=="nahkampfreichweite" or s=="self" or s=="selbst" or s=="unlimited range"
        or s:match("^%d[%d%.,%-]*%s*yds? range$") or s:match("^%d[%d%.,%-]*%s*m%a* reichweite$")
        or s:match("^reichweite:?%s*%d") or s:match("^%d+%%%s+of base mana$") or s:match("^%d+%%%s+des grundmanas$") then return "cost" end
    local resource=s:match("^%d[%d%.,]*%%?%s+(%a+)$")
    if resource=="mana" or resource=="energy" or resource=="energie" or resource=="rage" or resource=="wut"
        or resource=="focus" or resource=="fokus" then return "cost" end
end
local function category(kind,left,right,t,previous)
    if kind=="spell" then
        if t==enum("TooltipDataLineType","SpellDescription",34) then return "effect" end
        if schoolValue(left,right)~=nil then return "school" end
        return spellGroup(left) or spellGroup(right) or "effect"
    end
    local s=U.withoutColor(left.." "..right):lower()
    local function has(a,b) return s:find(a,1,true) or (b and s:find(b,1,true)) end
    local key=lineTypes[t]
    if kind=="item" then
        -- Addons can insert lines before the client requirements and
        -- shift the native line indices. Explicit labels win here.
        if s:match("^%s*sell price") or s:match("^%s*verkaufspreis") then return "price" end
        if s:match("^%s*requires ") or s:match("^%s*benötigt ") or s:match("^%s*erfordert ")
            or s:match("^classes:") or s:match("^klassen:") or s:match("^races:") or s:match("^völker:") then return "requires" end
        if s:match("^%d+ armor") or s:match("^%d+ rüstung") or s:match("^item level ") or s:match("^gegenstandsstufe ")
            or s:match("^binds ") or s:match("^soulbound") or s:match("^seelengebunden") then return "slot" end
        if s:match("^use:") or s:match("^equip:") or s:match("^benutzen:") or s:match("^anlegen:") then return "effect" end
        if key and key~="quest" and key~="caster" then return key end
        if has("set:") or (previous=="set" and s:match("^%(")) then return "set" end
        if s:match("^%+") or has("armor","rüstung") then return "stats" end
        if s:match('^"') or s:match("^„") then return "flavor" end
        return "effect"
    elseif kind=="aura" then
        if key=="caster" or has("cast by","gewirkt von") then return "caster" end
        if has("remaining","verbleibend") or has("restzeit") then return "duration" end
    elseif kind=="object" then
        if key=="quest" then return key end
        if key=="requires" or has("requires","benötigt") or has("erfordert") then return "skill" end
        if has("location","gebiet") then return "zone" end
    end
    return "effect"
end
local function nativeLine(f)
    if not f or not f:IsShown() then return "" end
    local v=f:GetText()
    if U.private(v) then error("restricted") end
    if type(v)~="string" then return "" end
    local r,g,b=f:GetTextColor()
    if U.private(r) or U.private(g) or U.private(b) then return v,white end
    return v,{r,g,b}
end
local function collect(t,kind,data,d)
    local n=t:NumLines()
    if U.private(n) or not n or n<1 or n>80 then return end
    local result,byIndex={},{}
    local lines=get(data,"lines")
    if type(lines)=="table" then
        for i,v in ipairs(lines) do byIndex[get(v,"lineIndex") or i]=get(v,"type") end
    end
    local q=(kind=="object" or kind=="item") and U.questieRows(t)
    if (kind=="object" or kind=="item") and not d.hideSection.party then
        local item=kind=="item" and nativeLine(_G.GameTooltipTextLeft1) or nil
        local progress=U.partyProgress(data,nil,q,nil,item)
        if progress then result.party={{text=progress,color=U.ivory}} end
    end
    local prev
    local function collectLine(i,a,b,c,r)
        if not (q and q.moved and q.moved[i]) and (a:find("%S") or b:find("%S")) then
            local id=i==1 and "title" or q and q[i] and "questie" or kind=="item" and U.auctionRow(a) or category(kind,a,b,byIndex[i],prev)
            if id=="school" then
                a=schoolValue(a,b)
                if a==b then c=r end
                b=""
            end
            if a~="" or b~="" then
                result[id]=result[id] or {}
                table.insert(result[id],{text=a,right=b,color=c,rightColor=r,
                    objective=byIndex[i]==enum("TooltipDataLineType","QuestObjective",8)})
                prev=id
            end
        end
    end
    for i=1,n do
        local a,c=nativeLine(_G["GameTooltipTextLeft"..i])
        local b,r=nativeLine(_G["GameTooltipTextRight"..i])
        if i==1 and a=="" then return end
        if kind=="item" and i>1 and b=="" and a:find("\n",1,true) then
            for value in a:gmatch("[^\r\n]+") do collectLine(i,value,b,c,r) end
        else collectLine(i,a,b,c,r) end
    end
    if kind=="spell" and not result.school and not d.hideSection.school then
        local id=get(data,"spellID") or get(data,"id")
        if not id then
            local info=read(t.GetPrimaryTooltipInfo,t)
            if get(info,"getterName")=="GetSpellByID" then id=get(get(info,"getterArgs"),1) end
        end
        if not id and t.GetSpell then
            local ok,_,spell=pcall(t.GetSpell,t)
            if ok and not U.private(spell) then id=spell end
        end
        local school=U.school(data,id)
        if school then
            local value=schoolValue(school) or school
            if value~="" then result.school={{text=value,color=U.gold}} end
        end
    end
    return result
end
local function resolveIcon(t,info,data,kind)
    local image=get(data,"icon") or get(data,"iconID") or get(data,"iconFileID")
    local args=get(info,"getterArgs")
    local function valid(v) return type(v)=="number" and v>0 or type(v)=="string" and v~="" end
    if valid(image) then return image end
    if kind=="item" then
        local id=get(data,"id") or get(data,"hyperlink")
        if not id and t.GetItem then
            local ok,_,link=pcall(t.GetItem,t)
            if ok and not U.private(link) then id=link end
        end
        image=read(C_Item and C_Item.GetItemIconByID or GetItemIcon,id)
    elseif kind=="spell" or kind=="aura" then
        local id=get(data,"spellID") or get(data,"id")
        local getter=get(info,"getterName") or ""
        if kind=="aura" and C_UnitAuras and args then
            local unit,index=get(args,1),get(args,2)
            local aura
            if getter:find("InstanceID") then aura=read(C_UnitAuras.GetAuraDataByAuraInstanceID,unit,index)
            else
                local filter=getter=="GetUnitDebuff" and "HARMFUL" or getter=="GetUnitBuff" and "HELPFUL" or get(args,3)
                aura=read(C_UnitAuras.GetAuraDataByIndex,unit,index,filter)
            end
            local texture=get(aura,"icon")
            if valid(texture) then return texture end
            id=get(aura,"spellId") or id
        end
        if not id and t.GetSpell then
            local ok,_,spell=pcall(t.GetSpell,t)
            if ok and not U.private(spell) then id=spell end
        end
        image=read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,id)
    end
    return valid(image) and image or U.icons[kind]
end
-- Replace only plain, readable GameTooltip content after explicit edits.
-- Do not mask comparisons, embedded rewards or native money widgets.
local card,alpha,lastData,lastInfo,untilTime
function U.clearContent()
    if card and card:IsShown() then card:Hide() end
    local t=GameTooltip
    if alpha and t and read(t.IsForbidden,t) then return end
    if alpha and read(t.GetAlpha,t)==0 then pcall(t.SetAlpha,t,alpha) end
    alpha,lastData,lastInfo,untilTime=nil,nil,nil,nil
end
local function busy(t)
    return (ShoppingTooltip1 and ShoppingTooltip1:IsShown()) or (ShoppingTooltip2 and ShoppingTooltip2:IsShown())
        or (t.shownMoneyFrames and t.shownMoneyFrames>0)
        or (t.ItemTooltip and t.ItemTooltip:IsShown()) or (t.embeddedItemTooltip and t.embeddedItemTooltip:IsShown())
end
local function draw(t,info,data,kind,d)
    local now=GetTime()
    if data~=lastData or info~=lastInfo or not untilTime or now>=untilTime then
        local groups=collect(t,kind,data,d)
        if not groups then return false end
        if not card then
            card=U.sampleCard(UIParent,0,0,258,1)
            card:SetFrameStrata("TOOLTIP");card:EnableMouse(false);card:SetClampedToScreen(true)
            if card.SetMouseMotionEnabled then card:SetMouseMotionEnabled(false) end
        end
        local icon=d.unitIcon>1 and resolveIcon(t,info,data,kind)
        local width=math.max(d.minWidth,math.min(390,t:GetWidth()),180)
        if not U.renderContent(card,d,kind,groups,icon,width) then return false end
        card:SetScale(d.scale/100)
        if card:GetHeight()*d.scale/100>UIParent:GetHeight()-6 then return false end
        lastData,lastInfo,untilTime=data,info,now+.12
    end
    local scale=card:GetScale()
    if d.cursor then
        local x,y=GetCursorPosition()
        local k=UIParent:GetEffectiveScale()
        local a,b=U.coordinates(x/k,y/k,card:GetWidth()*scale,card:GetHeight()*scale,UIParent:GetWidth(),UIParent:GetHeight(),d)
        card:ClearAllPoints();card:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",a/scale,b/scale)
    else
        local ratio=t:GetEffectiveScale()/UIParent:GetEffectiveScale()
        local x,y=t:GetLeft()*ratio,t:GetTop()*ratio
        card:ClearAllPoints();card:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale,y/scale)
    end
    local a=t:GetAlpha()
    if U.private(a) or (a==0 and not alpha) then return false end
    if a~=0 then alpha=a;t:SetAlpha(0) end
    card:SetFrameLevel(t:GetFrameLevel()+2);card:Show()
    return true
end
local pocket
function U.pocketTooltip(owner,kind,id,icon)
    local t=GameTooltip
    if not owner or read(t.GetOwner,t)~=owner or not t:IsShown() then return end
    if kind~="item" and kind~="spell" and kind~="pet" and kind~="macro" then return end
    local info=read(t.GetPrimaryTooltipInfo,t)
    local data=get(info,"tooltipData")
    local k=kind=="item" and "item" or "spell"
    local realID=kind~="pet" and kind~="macro" and id or nil
    local bridge={id=realID,icon=icon,lines=get(data,"lines"),questID=get(data,"questID")}
    if types[get(data,"type")]==k then
        bridge.id=get(data,"spellID") or get(data,"id") or realID
        bridge.schoolMask=get(data,"schoolMask")
    end
    pocket={owner=owner,kind=k,source=info,tooltipData=bridge}
    untilTime=nil
end
function U.dropPocket() pocket=nil;U.clearContent() end
function U.contentTick(t)
    local info=read(t.GetPrimaryTooltipInfo,t)
    local data=get(info,"tooltipData")
    local kind=types[get(data,"type")]
    local getter=get(info,"getterName")
    if pocket then
        if read(t.GetOwner,t)==pocket.owner and info==pocket.source and t:IsShown() then
            kind,info,data=pocket.kind,pocket,pocket.tooltipData
        else pocket=nil end
    end
    if kind=="spell" and type(getter)=="string" and (getter:find("^GetUnitAura") or getter=="GetUnitBuff"
        or getter=="GetUnitDebuff") then kind="aura" end
    local d=kind and U.settings(kind)
    if not d or not d.custom or not d.enabled or not t:IsShown() or busy(t)
        or (type(getter)=="string" and (getter:find("Loot") or getter:find("Trade"))) or
        not draw(t,info,data,kind,d) then U.clearContent() end
end

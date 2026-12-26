-- Only named contributions participate in ordering. The native tooltip
-- owns unit identity, wrapped text, quest objectives and other native lines.
local _,U=...
local L=U.L
local db,api
local providers={}
U.providers=providers
local cache,labels,dividers={},{},{}
local drops,history={},{}
local function readable(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not U.private(v) then return v end
end
local function npc(guid)
    if not U.private(guid) and type(guid)=="string" then
        return guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    end
end
local function lootSlot(slot)
    local guid,qty,other=GetLootSourceInfo(slot)
    if U.private(other) or other~=nil or U.private(qty) or type(qty)~="number" or qty<=0 then return end
    local id=npc(guid)
    if not id then return end
    local link=readable(GetLootSlotLink,slot)
    local name=type(link)=="string" and link:match("|Hitem:%d+.-|h%[(.-)%]|h")
    if not name or name=="" then return end
    if not drops[id] then
        if #history>=100 then drops[table.remove(history,1)]=nil end
        history[#history+1]=id
        drops[id]={}
    end
    local list=drops[id]
    for _,v in ipairs(list) do if v==name then return end end
    table.insert(list,1,name)
    list[4]=nil
    cache={}
end
local function onLoot()
    if U.simple or U.settings("world").hideSection.loot or not GetLootSourceInfo then return end
    local n=readable(GetNumLootItems)
    if type(n)=="number" then for i=1,n do pcall(lootSlot,i) end end
end
local ranks={rare=L("Selten","Rare"),rareelite=L("Selten · Elite","Rare elite"),
    elite="Elite",worldboss=L("Weltboss","World boss")}
local function rank(u)
    local value=readable(UnitClassification,u)
    return ranks[value]
end
local function quest(u)
    local icon=U.questieIcon(u)
    if icon then return "|T"..icon..":14:14|t "..L("Questziel","Quest objective") end
    if readable(C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest,u) or readable(UnitIsQuestBoss,u) then
        return L("Aktive Quest","Active quest")
    end
end
local function hunter(u)
    local _,class=UnitClass("player")
    if U.private(class) or class~="HUNTER" or readable(UnitIsPlayer,u) then return end
    local family=readable(UnitCreatureFamily,u)
    local creature=readable(UnitCreatureType,u)
    if creature~="Beast" and creature~="Wildtier" then return end
    if readable(UnitPlayerControlled,u) then return end
    -- A family alone says nothing about whether this individual can be tamed.
    local lore=L("Mit Wildtierkunde prüfen","Check with Beast Lore")
    local info=readable(C_TooltipInfo and C_TooltipInfo.GetUnit,u)
    if info and not U.private(info.lines) and type(info.lines)=="table" then
        for _,line in ipairs(info.lines) do
            if not U.private(line) then
                local t=line.leftText
                if not U.private(t) and type(t)=="string" then
                    t=t:lower()
                    if t=="cannot be tamed" or t=="not tameable" or t=="nicht zähmbar" then
                        lore=L("Nicht zähmbar","Cannot be tamed");break
                    elseif t=="tameable" or t=="tamable" or t=="can be tamed" or t=="zähmbar" then
                        lore=L("Zähmbar","Tameable");break
                    end
                end
            end
        end
    end
    return (family or creature).." · "..lore
end
local function seen(u)
    local items=drops[npc(readable(UnitGUID,u))]
    if items then return L("Beute gesehen · ","Seen loot · ")..table.concat(items,", ") end
end
function U.forgetLoot() drops,history={},{} end
function U.invalidateSections() cache={} end
local function arrange(d)
    local seen=U.normalizeOrder(d,d.sectionOrder)
    local order=d.sectionOrder
    if not seen.health then table.insert(order,1,"health") end
    if not seen.identity then table.insert(order,1,"identity") end
    if not seen.mana then
        for i,id in ipairs(order) do
            if id=="health" then table.insert(order,i+1,"mana");break end
        end
        d.hideSection.mana=true
    end
end
local function importSpacing(d)
    local order=d.sectionOrder
    -- Import 1.4 and 1.5 gaps once. An explicit divider keeps its
    -- existing total size. Remove the old independent padding source.
    local pad=tonumber(d.padding) or 0
    local old=type(d.spacing)=="table" and d.spacing or {}
    local at
    for i,id in ipairs(order) do
        if id~="identity" and not d.hideSection[id] then at=i;break end
    end
    for i=#order,1,-1 do
        local r=old[order[i]]
        local size=type(r)=="table" and tonumber(r.size) or 0
        local line=type(r)=="table" and r.line
        if line then size=math.max(d.padding and 5 or 1,size) end
        if i==at then size=size+pad end
        if size>0 then U.newSpacer(d,i,size,line) end
    end
    d.padding,d.spacing=nil,nil
end
local function append(settings,id,optional)
    local order=settings.sectionOrder
    for _,v in ipairs(order) do if v==id then return end end
    order[#order+1]=id
    -- Keep previous choices. A newly discovered provider starts in
    -- the library and is never queried until the player adds it.
    if optional then settings.hideSection[id]=true end
end
local function plain(s)
    return not U.private(s) and type(s)=="string" and #s<=256 and s~="" and not s:find("[|%c]")
end
local function register(id,title,fn,color,help,allowPortrait,example)
    if type(id)~="string" or not id:match("^[%w_%-]+$") or #id>48 or id=="spacer" or providers[id] then return false end
    if not plain(title) or (example~=nil and not plain(example)) then return false end
    providers[id]={title=title,fn=fn,color=color or U.ivory,help=help,allowPortrait=allowPortrait,example=example}
    -- Questie contributes lines already visible in the original tooltip.
    append(db,id,fn and id~="questie")
    append(db.portrait,id,fn and id~="questie")
    cache={}
    if U.refreshMenu then U.refreshMenu() end
    return true
end
function U.setupSections(profile,service)
    db,api=profile,service
    local frame=db.portrait
    if type(frame.sectionOrder)~="table" then
        frame.sectionOrder=U.copy(db.sectionOrder)
        frame.sectionOptions=U.copy(db.sectionOptions)
        frame.hideSection=frame.hideSection or U.copy(db.hideSection)
    end
    arrange(db);arrange(frame)
    register("identity",L("Name & Stufe","Name & level"),nil,nil,
        L("Schrift und Zielsymbol anpassen. Der WoW-Text wandert mit.","Adjust fonts and the unit icon. WoW’s unit text moves with this section."),true)
    register("health",L("Gesundheit","Health"),nil,nil,
        L("Eigene LP-Leiste verschieben. WoW-LP bleibt am unteren Rand.",
          "Move the custom bar. WoW health stays below the tooltip."),true)
    register("mana","Mana",nil,nil,L("Schmaler blauer Balken für Einheiten mit Mana.",
        "A slim blue bar for units that use mana."),true)
    register("rank",L("Seltenheit","Rare and elite"),rank,{.83,.69,1},
        L("Selten, Elite und Weltboss nach Spielangabe.","Show rare, elite and world boss classifications reported by the game."))
    register("quest",L("Questbezug","Quest relevance"),quest,U.gold,
        L("Nur bei einem Hinweis auf eine aktive Quest.","Show a marker when the game links this unit to an active quest."))
    register("party",L("Questfortschritt der Gruppe","Party quest progress"),function(unit,context)
        local info=readable(GameTooltip.GetPrimaryTooltipInfo,GameTooltip)
        local opt=U.settings(context).sectionOptions.party
        return U.partyProgress(info and info.tooltipData,unit,cache.questie,opt and opt.memberMode,nil,context)
    end,U.ivory,L("Fortschritt pro Gruppenmitglied ohne dich selbst.","Show each other party member’s progress on this quest."),true)
    register("questie","Questie",function() return U.questieText(cache.questie) end,U.gold,
        L("Lesbare Questie-Titel und Ziele in diesem Tooltip.","Quest titles and objectives supplied by Questie on this tooltip."))
    register("class",L("Jäger","Hunter"),hunter,U.green,
        L("Tierfamilie und bestätigte Zähmbarkeit für Jäger.","Hunters see the family and confirmed taming information when available."))
    register("loot",L("Gesehene Beute","Seen loot"),seen,U.ivory,
        L("Bis zu drei einzeln zugeordnete Funde dieser Sitzung. Keine Beutegarantie.",
          "Up to three items seen on this creature type this session. Single-source drops only."))
    register("threat","EasyThreat",nil,nil,L("Balken unter /et einstellen.","Adjust threat bars in /et."))
    register("cast","EasyCast",nil,nil,L("Zauber unter /ec hints einstellen.","Adjust spell icons in /ec hints."),true)
    importSpacing(db);importSpacing(frame)
    if not db.layoutVersion then
        if not db.hasWorld then
            local d=db.portrait
            for i=#d.sectionOrder,1,-1 do
                local id=d.sectionOrder[i]
                if id=="cast" or id=="health" then U.newSpacer(d,i,id=="cast" and 9 or 5,id=="cast") end
            end
        end
        db.layoutVersion=2
    end
    function api.RegisterSection(id,title,fn,example)
        if type(fn)~="function" then return false end
        return register(id,title,fn,nil,nil,true,example)
    end
    local f=CreateFrame("Frame")
    if pcall(f.RegisterEvent,f,"LOOT_OPENED") then f:SetScript("OnEvent",onLoot) end
end
local function collect(settings)
    local now=GetTime()
    local source=api.context=="world" and not U.simple and U.hasQuestie() and api.frame
    local count=source and readable(source.NumLines,source)
    if cache.unit==api.unit and cache.guid==api.guid and cache.kind==api.context and cache.simple==U.simple and
        cache.source==source and cache.count==count and now<cache.untilTime then return end
    cache={unit=api.unit,guid=api.guid,kind=api.context,simple=U.simple,untilTime=now+.4,text={},source=source,count=count}
    if U.simple then return end
    -- Resolve party lines first, independent of the chosen display order.
    if source then cache.questie=U.questieRows(source,true) end
    if not settings.hideSection.party then
        cache.text.party=readable(providers.party.fn,api.unit,api.context)
    end
    for _,id in ipairs(settings.sectionOrder) do
        local p=providers[id]
        if id~="party" and p and p.fn and not settings.hideSection[id] and (api.context=="world" or p.allowPortrait) then
            local value=readable(p.fn,api.unit,api.context)
            if plain(value) or (id=="questie" or id=="quest") and type(value)=="string" then cache.text[id]=value end
        end
    end
    cache.parts={}
    for _,id in ipairs({"party","questie"}) do
        cache.parts[id]=U.progressRows(id,cache.text[id],settings.sectionOptions[id])
    end
end
function U.clearSections()
    cache={}
    for _,row in ipairs(labels) do row:Hide() end
    for _,line in ipairs(dividers) do line:Hide() end
end
local count=0
local function markDivider(y,color,fancy)
    count=count+1
    local mark=dividers[count]
    if not mark then
        mark=CreateFrame("Frame",nil,UIParent);dividers[count]=mark
        mark:SetFrameStrata("TOOLTIP");mark:EnableMouse(false);mark.fill=U.fill(mark,color)
    end
    if mark.tint~=color then mark.tint=color;U.color(mark.fill,color) end
    mark.offset=y;mark.fancy=fancy
end
-- Unit tooltips and their preview share the same progress columns.
function U.paintProgress(frame,rows,color)
    local used,y,w=0,0,0
    local fonts=frame.parts or {}
    frame.parts=fonts
    local function put(value,opt,x,align)
        used=used+1
        local f=fonts[used]
        if not f then f=U.small(frame,"",0,0,1);fonts[used]=f end
        U.textStyle(f,opt,12)
        if align then f:SetJustifyH(align) end
        local custom=U.rgb(opt.textColor)
        f:SetTextColor(unpack(custom or color))
        f:SetText(custom and U.withoutColor(value) or value)
        f:ClearAllPoints();f:SetPoint("TOPLEFT",x,-y-1);f:SetPoint("TOPRIGHT",0,-y-1)
        f:Show()
        return math.ceil(readable(f.GetUnboundedStringWidth,f) or #value*6)+8
    end
    for _,line in ipairs(rows or {}) do
        local size=0
        if line.text~="" then
            size=put(line.text,line.leftOpt,0)
            if line.right then
                local f=fonts[used]
                size=math.min(size,105)
                f:ClearAllPoints();f:SetPoint("TOPLEFT",0,-y-1);f:SetWidth(size)
            end
        end
        if line.right then
            size=size+put(line.right,line.rightOpt,size,U.justify[line.rightAlign] or "RIGHT")
        end
        w=math.max(w,size);y=y+line.height
    end
    for i=used+1,#fonts do fonts[i]:Hide() end
    return math.min(338,w)
end
-- Offsets from the bottom of the native unit text, in UIParent units.
function U.measureSections(rows,spells,threatWidth,line,power,pinned)
    local settings=U.settings(api.context)
    collect(settings)
    local before,previous=0,nil
    local height,width,et,ec,n,hp,mp=0,0,nil,nil,0,nil,nil
    count=0
    for i,id in ipairs(settings.sectionOrder) do
        local text=cache.text[id]
        local opt=settings.sectionOptions[id]
        local px=math.max(9,math.min(24,tonumber(opt and opt.size) or 12))
        local h=id=="health" and line or id=="mana" and power or id=="threat" and rows or id=="cast" and spells and spells.h or text and px+4 or 0
        local parts=cache.parts and cache.parts[id]
        if parts then h=parts.height
        elseif (id=="party" or id=="questie") and text then h=h*(1+select(2,text:gsub("\n",""))) end
        if h>0 or (id=="identity" and not pinned and not settings.hideSection.identity) then
            height=U.gap(settings,previous,i,height,markDivider)
            previous=i
            if id=="identity" then before=height
            elseif id=="health" then hp=height
            elseif id=="mana" then mp=height
            elseif id=="threat" then et=height;width=math.max(width,threatWidth or 204)
            elseif id=="cast" then ec=height;width=math.max(width,spells.w)
            else
                n=n+1
                local row=labels[n]
                if not row then
                    row=CreateFrame("Frame",nil,UIParent);labels[n]=row
                    row:SetFrameStrata("TOOLTIP");row:EnableMouse(false)
                    row.text=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
                    row.text:SetAllPoints(row);row.text:SetJustifyH("LEFT");row.text:SetWordWrap(false)
                    row.text:SetShadowColor(0,0,0,1);row.text:SetShadowOffset(1,-1)
                end
                if row.id~=id or row.msg~=text or row.opt~=opt or row.revision~=U.layoutRevision then
                    row.revision=U.layoutRevision
                    row.opt=opt;row.h=h;U.textStyle(row.text,opt,12)
                    row.id,row.msg=id,text
                    row.text:SetShown(not parts)
                    if parts or row.parts then row.width=U.paintProgress(row,parts,providers[id].color) end
                    if not parts then
                        local c=U.rgb(opt and opt.textColor)
                        if c and id=="questie" then text=U.withoutColor(text) end
                        row.text:SetText(text);row.text:SetTextColor(unpack(c or providers[id].color))
                        row.width=math.min(338,math.ceil(readable(row.text.GetUnboundedStringWidth,row.text) or #text*6)+8)
                    end
                end
                row.offset=height;width=math.max(190,width,row.width)
            end
            height=height+h
        end
    end
    for i=n+1,#labels do labels[i]:Hide() end
    for i=count+1,#dividers do dividers[i].offset=nil;dividers[i]:Hide() end
    return height,width,et or ec or 0,ec or height,n,hp,mp,before,cache.questie
end
function U.placeSections(t,top,n,before,unitHeight)
    for _,line in ipairs(dividers) do
        if not line.offset then break end
        local y=top-line.offset+(line.offset<before and unitHeight or 0)
        if line.host~=t or line.y~=y or line.wanted~=api.width or line.showGem~=line.fancy or line.lastTint~=line.tint or not line:IsShown() then
            line.host,line.y,line.wanted=t,y,api.width
            line.showGem,line.lastTint=line.fancy,line.tint
            U.rule(line,line.fill,api.width,line.tint,line.fancy)
            line:SetSize(api.width,1);line:SetFrameLevel(t:GetFrameLevel()+3)
            line:ClearAllPoints();line:SetPoint("TOPLEFT",t,"BOTTOMLEFT",api.inset,y)
            line:Show()
        end
    end
    for i=1,n do
        local row=labels[i]
        local y=top-row.offset+(row.offset<before and unitHeight or 0)
        if t~=row.host or row.y~=y or row.wanted~=api.width or row.height~=row.h or not row:IsShown() then
            row.host,row.y,row.wanted=t,y,api.width
            row.height=row.h;row:SetSize(api.width,row.h);row:SetFrameLevel(t:GetFrameLevel()+3)
            row:ClearAllPoints();row:SetPoint("TOPLEFT",t,"BOTTOMLEFT",api.inset,y)
            row:Show()
        end
    end
end

function U.sampleCard(parent,x,y,w,h)
    local card=CreateFrame("Frame",nil,parent)
    card:SetPoint("TOPLEFT",x,-y);card:SetSize(w,h)
    card.rules={}
    -- A full-size border texture would show through a transparent center.
    card.edges={}
    for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        local tx=card:CreateTexture(nil,"BACKGROUND",nil,-3)
        if side=="TOP" or side=="BOTTOM" then
            tx:SetPoint(side.."LEFT");tx:SetPoint(side.."RIGHT");tx:SetHeight(1)
        else
            tx:SetPoint("TOP"..side,0,-1);tx:SetPoint("BOTTOM"..side,0,1);tx:SetWidth(1)
        end
        card.edges[#card.edges+1]=tx
    end
    card.inside=U.fill(card,{.035,.035,.075,.94},"BACKGROUND",-2,1)
    card.native=U.line(card,0,0,w,5,{.08,.82,.08})
    card.native:ClearAllPoints();card.native:SetPoint("TOPLEFT",card,"BOTTOMLEFT",0,-2)
    return card
end
-- Keep a small fallback for older versions of EasyCast.
function U.sampleCast(parent)
    local ec=_G.EasyCastForeverUI
    if ec and ec.SampleHints then
        local row=readable(ec.SampleHints,parent)
        if row and row.render then return row end
    end
    local row=CreateFrame("Frame",nil,parent)
    row:SetSize(204,24)
    local friendly,hostile={135907,135966,136052,135953},{135812,136048,135846,136197}
    local spells={}
    for i,button in ipairs({"LeftButton","RightButton","MiddleButton","Button4"}) do
        local x=(i-1)*51
        if _G.EasyCastForeverUI then
            U.icon(row,"Interface\\AddOns\\EasyCastForever\\Media\\"..button,x,2,20)
        else U.small(row,({"L","R","M","4"})[i],x,6,18,U.gold,"CENTER") end
        spells[i]=U.icon(row,nil,x+21,0,24,true)
    end
    function row.render(portrait)
        for i,texture in ipairs(spells) do texture:SetTexture((portrait and friendly or hostile)[i]) end
    end
    return row
end

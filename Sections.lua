-- Only named contributions participate in ordering. The native tooltip
-- owns unit identity, wrapped text, quest objectives and other native lines.
local _,U=...
local L=U.L
local db,api,menu
local providers,order,hidden={},{},{}
local cache,labels={},{}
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
    if hidden.loot or not GetLootSourceInfo then return end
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
local function register(id,title,fn,color,help,allowPortrait)
    if type(id)~="string" or not id:match("^[%w_%-]+$") or #id>48 or providers[id] then return false end
    if type(title)~="string" or title=="" then return false end
    providers[id]={title=title,fn=fn,color=color or U.ivory,help=help,allowPortrait=allowPortrait}
    local found=false
    for _,v in ipairs(order) do if v==id then found=true;break end end
    if not found then order[#order+1]=id end
    cache={}
    if menu and menu:IsShown() then menu.paint() end
    return true
end
function U.setupSections(profile,service)
    db,api=profile,service
    local used={}
    if type(db.sectionOrder)=="table" then
        for _,id in ipairs(db.sectionOrder) do
            if type(id)=="string" and not used[id] then order[#order+1]=id;used[id]=true end
        end
    end
    if type(db.hideSection)=="table" then hidden=db.hideSection end
    db.sectionOrder,db.hideSection=order,hidden
    register("rank",L("Seltenheit","Rare and elite"),rank,{.83,.69,1},
        L("Selten, Elite und Weltboss nach Spielangabe.","Show rare, elite and world boss classifications reported by the game."))
    register("quest",L("Questbezug","Quest relevance"),quest,U.gold,
        L("Nur bei einem Hinweis auf eine aktive Quest.","Show a marker when the game links this unit to an active quest."))
    register("class",L("Jäger","Hunter"),hunter,U.green,
        L("Tierfamilie und bestätigte Zähmbarkeit für Jäger.","Hunters see the family and confirmed taming information when available."))
    register("loot",L("Gesehene Beute","Seen loot"),seen,U.ivory,
        L("Bis zu drei einzeln zugeordnete Funde dieser Sitzung. Keine Beutegarantie.",
          "Up to three items seen on this creature type this session. Single-source drops only."))
    register("threat","EasyThreat",nil,nil,L("Balken unter /et einstellen.","Adjust threat bars in /et."))
    register("cast","EasyCast",nil,nil,L("Zauber unter /ec hints einstellen.","Adjust spell icons in /ec hints."))
    function api.RegisterSection(id,title,fn)
        if type(fn)~="function" then return false end
        return register(id,title,fn,nil,nil,true)
    end
    local f=CreateFrame("Frame")
    if pcall(f.RegisterEvent,f,"LOOT_OPENED") then f:SetScript("OnEvent",onLoot) end
end
local function collect()
    local now=GetTime()
    if cache.unit==api.unit and cache.guid==api.guid and cache.kind==api.context and now<cache.untilTime then return end
    cache={unit=api.unit,guid=api.guid,kind=api.context,untilTime=now+.4,text={}}
    for _,id in ipairs(order) do
        local p=providers[id]
        if p and p.fn and not hidden[id] and (api.context=="world" or p.allowPortrait) then
            local value=readable(p.fn,api.unit,api.context)
            if type(value)=="string" and #value<=256 and value~="" and not value:find("[|%c]") then
                cache.text[id]=value
            end
        end
    end
end
function U.clearSections()
    cache={}
    for _,row in ipairs(labels) do row:Hide() end
end
-- Offsets from the first line below health, in UIParent units.
function U.measureSections(rows,spells,threatWidth)
    collect()
    local height,width,et,ec,n=0,0,nil,nil,0
    for _,id in ipairs(order) do
        local text=cache.text[id]
        local h=id=="threat" and rows or id=="cast" and spells and spells.h or text and 16 or 0
        if h>0 then
            if height>0 then height=height+5 end
            if id=="threat" then et=height;width=math.max(width,threatWidth or 204)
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
                if row.id~=id or row.msg~=text then
                    row.id,row.msg=id,text
                    row.text:SetText(text);row.text:SetTextColor(unpack(providers[id].color))
                    row.width=math.min(338,math.ceil(readable(row.text.GetUnboundedStringWidth,row.text) or #text*6)+8)
                end
                row.offset=height;width=math.max(190,width,row.width)
            end
            height=height+h
        end
    end
    for i=n+1,#labels do labels[i]:Hide() end
    return height,width,et or ec or 0,ec or height,n
end
function U.placeSections(t,top,n)
    for i=1,n do
        local row=labels[i]
        local y=top-row.offset
        if t~=row.host or row.y~=y or row.wanted~=api.width or not row:IsShown() then
            row.host,row.y,row.wanted=t,y,api.width
            row:SetSize(api.width,16);row:SetFrameLevel(t:GetFrameLevel()+3)
            row:ClearAllPoints();row:SetPoint("TOPLEFT",t,"BOTTOMLEFT",api.inset,y)
            row:Show()
        end
    end
end

local sectionIcons={rank=134400,quest=134939,class="Interface\\Icons\\Ability_Hunter_Pet_Wolf",loot=133632,
    threat=132349,cast=135907}
local function sectionExample(parent)
    local box=U.inset(parent,364,55,292,309)
    U.icon(box,sectionIcons.class,12,12,36,true)
    U.label(box,L("Dünenpirscher","Dune Stalker"),58,12,219,U.red)
    U.small(box,L("Stufe 14  ·  Wildtier","Level 14  ·  Beast"),58,33,218,U.ivory)
    U.line(box,13,61,266,16,{.04,.12,.08})
    U.line(box,13,61,213,16,{.1,.48,.21})
    U.small(box,"320 / 400     80%",13,63,266,{1,1,1},"CENTER")
    local samples={
        rank=L("Selten","Rare"),quest=L("Die Jagd    3 / 5","The Hunt    3 / 5"),
        class=L("Zähmbar","Tameable"),loot=L("Gesehene Beute · Wolfspelz","Seen loot · Wolf pelt")
    }
    local rows={}
    for id,title in pairs(samples) do
        local row=CreateFrame("Frame",nil,box);rows[id]=row
        row:SetSize(266,23)
        U.icon(row,sectionIcons[id],0,0,18,true)
        U.label(row,title,26,2,235,providers[id].color)
    end
    local threat=CreateFrame("Frame",nil,box);rows.threat=threat
    threat:SetSize(266,57)
    for i,tag in ipairs({L("NAH","NEAR"),"AGGRO"}) do
        local y=(i-1)*25
        U.line(threat,0,y,266,22,i==1 and {.14,.1,.05} or U.green,"BACKGROUND")
        U.line(threat,1,y+1,i==1 and 248 or 264,20,i==1 and {.57,.27,.05} or {.12,.29,.45})
        U.icon(threat,i==1 and 132349 or 132110,2,y+2,18,true)
        U.label(threat,i==1 and "Rook" or "Borin",26,y+4,55)
        U.small(threat,tag,82,y+5,57,i==1 and U.gold or U.green)
        U.small(threat,i==1 and "94%   10,340" or "100%   10,000",143,y+5,116,U.ivory,"RIGHT")
    end
    local cast=CreateFrame("Frame",nil,box);rows.cast=cast
    cast:SetSize(266,36)
    for i,texture in ipairs({135812,136048,135846}) do
        local x=(i-1)*74
        U.small(cast,({"L","R","M"})[i],x,7,14,U.gold)
        U.icon(cast,texture,x+17,0,26,true)
    end
    return function()
        local y=91
        for _,id in ipairs(order) do
            local row=rows[id]
            if row then
                local visible=not providers[id].fn or not hidden[id]
                row:SetShown(visible)
                if visible then
                    row:ClearAllPoints();row:SetPoint("TOPLEFT",13,-y)
                    y=y+row:GetHeight()
                end
            end
        end
        box:SetHeight(y+7)
    end
end

function U.sectionPage(parent)
    local f=CreateFrame("Frame",nil,parent)
    menu=f
    f:SetPoint("TOPLEFT",0,-72);f:SetSize(676,460)
    U.line(f,348,9,1,392,U.brass)
    U.label(f,L("Reihenfolge","Section order"),18,9,316,U.gold)
    U.small(f,L("Einheit und Gesundheit bleiben oben.","Unit text and health stay at the top."),18,34,319,U.ivory)
    U.label(f,L("Vorschau","Preview"),364,9,277,U.gold)
    U.small(f,L("Beispiel mit EasyThreat und EasyCast","Example with EasyThreat and EasyCast"),364,34,294)
    local draw=sectionExample(f)
    local offset,slots=0,{}
    local function move(index,step)
        local k=index+step
        while order[k] and not providers[order[k]] do k=k+step end
        if not order[k] then return end
        order[k],order[index]=order[index],order[k]
        f.paint();api.Refresh()
    end
    local dragging
    f:SetScript("OnHide",function() dragging=nil end)
    for i=1,7 do
        local y=59+(i-1)*41
        local slot={}
        slots[i]=slot
        local handle=CreateFrame("Button",nil,f)
        slot.handle=handle;handle:SetPoint("TOPLEFT",17,-y);handle:SetSize(174,30)
        U.fill(handle,{1,.82,.39,.11},"HIGHLIGHT")
        for j=0,2 do U.line(handle,1,9+j*5,8,2,U.brass) end
        slot.icon=U.icon(handle,nil,15,3,23,true)
        slot.name=U.label(handle,"",44,8,129,U.ivory)
        handle:RegisterForDrag("LeftButton")
        handle:SetScript("OnDragStart",function()
            dragging=slot.index;handle:SetAlpha(.5)
        end)
        handle:SetScript("OnDragStop",function()
            handle:SetAlpha(1)
            local source=dragging;dragging=nil
            if not source or not f:IsVisible() then return end
            for _,dest in ipairs(slots) do
                if dest.index and dest.handle:IsMouseOver() and dest.index~=source then
                    local id=table.remove(order,source)
                    table.insert(order,dest.index,id)
                    f.paint();api.Refresh();return
                end
            end
        end)
        slot.toggle=U.choice(f,"",193,y+2,75,26,function()
            local id=order[slot.index]
            if not providers[id].fn then
                local cmd=id=="cast" and SlashCmdList.EASYCASTFOREVER or id=="threat" and SlashCmdList.EASYTHREATFOREVER
                if type(cmd)=="function" then parent:Hide();cmd(id=="cast" and "hints" or "settings")
                else U.say(providers[id].title..L(" ist nicht geladen."," is not loaded.")) end
                return
            end
            hidden[id]=not hidden[id] or nil
            if id=="loot" and hidden[id] then drops,history={},{} end
            cache={};f.paint();api.Refresh()
        end)
        for j,key in ipairs({"up","down"}) do
            local b=U.choice(f,"",274+(j-1)*32,y+2,28,26,function() move(slot.index,j==1 and -1 or 1) end)
            local label=j==1 and L("Hoch","Up") or L("Runter","Down")
            U.tip(b,label,L("Reihenfolge der Tooltip-Bereiche ändern.","Move this section one place."))
            U.icon(b,"Interface\\ChatFrame\\UI-ChatIcon-Scroll"..(j==1 and "Up" or "Down").."-Up",2,1,24)
            slot[key]=b
        end
    end
    local prev=U.choice(f,"<",17,354,37,24,function() offset=math.max(0,offset-7);f.paint() end)
    local count=U.small(f,"",58,359,236,U.gold,"CENTER")
    local nextPage=U.choice(f,">",297,354,37,24,function() offset=offset+7;f.paint() end)
    function f.paint()
        local list={}
        for i,id in ipairs(order) do if providers[id] then list[#list+1]=i end end
        if offset>=#list then offset=0 end
        for i,slot in ipairs(slots) do
            local pos=i+offset
            slot.index=list[pos]
            local id=order[slot.index]
            local p=providers[id]
            slot.handle:SetShown(p~=nil);slot.toggle:SetShown(p~=nil)
            slot.handle:SetAlpha(1)
            slot.up:SetShown(p~=nil and pos>1);slot.down:SetShown(p~=nil and pos<#list)
            slot.up.raiseSection=id;slot.down.lowerSection=id;slot.handle.dragSection=id
            if p then
                slot.icon:SetTexture(sectionIcons[id] or 134939)
                slot.name:SetText(p.title)
                local text=id=="cast" and "/ec hints" or id=="threat" and "/et"
                slot.toggle.text:SetText(text or (hidden[id] and L("Aus","Off") or L("An","On")))
                U.active(slot.toggle,p.fn~=nil and not hidden[id])
                U.tip(slot.toggle,p.title,p.help or L("Zusatzzeile ein- oder ausblenden.","Show or hide this additional line."))
            end
        end
        draw()
        count:SetText((offset+1).." – "..math.min(offset+7,#list).." / "..#list)
        prev:SetShown(offset>0);nextPage:SetShown(offset+7<#list)
    end
    U.line(f,17,407,640,1,U.brass)
    U.small(f,L("Namen ziehen oder Pfeile verwenden. EasyThreat und EasyCast haben eigene Optionen.",
        "Drag a name onto another name or use the arrows. EasyThreat and EasyCast have their own settings."),18,426,640)
    return f
end

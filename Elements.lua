-- Text elements use stable roles rather than indices. Missing lines and
-- other addons inserting rows must not move an override to the next value.
local _,U=...
local L=U.L
local fields={
    name="Name",rank=L("Rang","Rank"),extra=L("Zusatz","Extra text"),
    cost=L("Kosten","Cost"),range=L("Reichweite","Range"),cast=L("Zauberzeit","Cast time"),
    cooldown=L("Abklingzeit","Cooldown"),slot=L("Platz","Slot"),kind=L("Typ","Type"),
    armor=L("Rüstung","Armor"),binding=L("Bindung","Binding"),itemlevel=L("Gegenstandsstufe","Item level"),
    level=L("Benötigte Stufe","Required level"),skill=L("Beruf","Skill"),classes=L("Klassen","Classes"),
    races=L("Völker","Races"),other=L("Weitere Angaben","Other text"),
    label=L("Bezeichnung","Label"),amount=L("Betrag","Amount"),count=L("Stapelgröße","Stack count"),
    age=L("Alter","Age"),mean=L("Durchschnitt","Average"),
    use=L("Benutzen","Use"),equip=L("Anlegen","Equip"),hit=L("Trefferchance","Chance on hit"),
    bonus=L("Setbonus","Set bonus"),quest=L("Questtitel","Quest title"),objective=L("Ziel","Objective"),
    strength=L("Stärke","Strength"),agility=L("Beweglichkeit","Agility"),stamina=L("Ausdauer","Stamina"),
    intellect=L("Intelligenz","Intellect"),spirit=L("Willenskraft","Spirit"),defense=L("Verteidigung","Defense"),
    socket=L("Sockel","Sockets"),member=L("Mitglied","Member"),progress=L("Fortschritt","Progress"),
}
U.elementLabels=fields
local quest={"quest","objective"}
local party={"member","progress","quest"}
local definitions={
    world={questie=quest,party=party},portrait={questie=quest,party=party},
    spell={title={"name","rank"},cost={"cost","range"},time={"cast","cooldown"}},
    item={title={"name","extra"},slot={"slot","kind","armor","binding","itemlevel"},
        stats={"strength","agility","stamina","intellect","spirit","defense","socket","other"},
        requires={"level","skill","classes","races","other"},effect={"use","equip","hit","other"},
        set={"name","bonus"},vendor={"label","count","amount"},auction={"label","count","amount","mean","age"},
        price={"label","amount"},questie=quest,party=party},
    aura={title={"name","rank"}},object={title={"name","extra"},quest=quest,questie=quest,party=party},
}
function U.elements(kind,id)
    local group=definitions[kind]
    return group and group[id]
end
function U.rightElement(id,key)
    return key=="rank" or key=="extra" or key=="kind" or key=="amount" or key=="range" or key=="cooldown" or key=="progress"
end
function U.elementStyle(opt,key)
    local parts=opt and opt.parts
    local part=parts and parts[key]
    if not part then return opt end
    return {size=part.size or opt.size,style=part.style or opt.style,align=part.align or opt.align,
        textColor=part.textColor or opt.textColor,hidden=part.hidden}
end
local function roles(kind,id,line,index)
    local s=U.withoutColor(line.text):lower()
    local function has(a,b) return s:find(a,1,true) or s:find(b,1,true) end
    if id=="title" then return "name",(kind=="spell" or kind=="aura") and "rank" or "extra" end
    if id=="cost" then return (s=="self" or s=="selbst" or has("range","reichweite")) and "range" or "cost","range" end
    if id=="time" then return has("cooldown","abklingzeit") and "cooldown" or "cast","cooldown" end
    if id=="requires" then
        if has("requires level","benötigt stufe") or has("erfordert stufe","required level") then return "level" end
        if has("classes","klassen") then return "classes" end
        if has("races","völker") then return "races" end
        if has("requires ","benötigt ") or has("erfordert ","fertigkeit") then return "skill" end
        return "other"
    end
    if id=="slot" then
        if has("armor","rüstung") then return "armor" end
        if has("item level","gegenstandsstufe") then return "itemlevel" end
        if has("bind","gebunden") or has("bound","geb. beim") then return "binding" end
        return "slot","kind"
    end
    if id=="stats" then
        if has("strength","stärke") then return "strength" end
        if has("agility","beweglichkeit") then return "agility" end
        if has("stamina","ausdauer") then return "stamina" end
        if has("intellect","intelligenz") then return "intellect" end
        if has("spirit","willenskraft") then return "spirit" end
        if has("defense","verteidigung") then return "defense" end
        if has("socket","sockel") then return "socket" end
        return "other"
    end
    if id=="effect" then
        if has("use:","benutzen:") then return "use" end
        if has("equip:","anlegen:") then return "equip" end
        if has("chance on hit","trefferchance") then return "hit" end
        return "other"
    end
    if id=="set" then return index==1 and "name" or "bonus" end
    if id=="party" then
        if line.right then return "member","progress" end
        return "quest"
    end
    if id=="questie" or id=="quest" then
        return (line.objective or s:match("^%s%s") or s:match("%d+/%d+")) and "objective" or "quest"
    end
    if id=="auction" then
        if has("auction age","auktionsalter") then return "age" end
        if has("mean","durchschnitt") or has("average","mittelwert") then return "mean" end
    end
    return "label","amount"
end
local function splitLine(kind,id,line,index,opt)
    local a,b=line.text,line.right
    local left,right=roles(kind,id,line,index)
    right=right or left
    local l,r=U.elementStyle(opt,left),U.elementStyle(opt,right)
    if id=="price" and (not b or b=="") then
        local label,amount=a:match("^(.-:)%s*(.+)$")
        if label then a,b=label,amount end
    end
    local count,quantity
    if (id=="vendor" or id=="auction") and left=="label" then
        local raw=U.withoutColor(a)
        local title,stack=raw:match("^(.-)%s+([xX×]+%d+)%s*$")
        if stack and (opt.parts.count or l.hidden) then
            a=title;quantity=U.elementStyle(opt,"count")
            if not quantity.hidden then count=stack end
        end
    end
    if l.hidden then a="" end
    if r.hidden then b=nil end
    if a=="" and count then a,count,l=count,nil,quantity end
    if a=="" and (not b or b=="") then return end
    local custom=opt.parts[right]
    if (not b or b=="") and U.rightElement(id,left) then
        return {text="",right=a,rightColor=line.color,rightOpt=l,rightAlign=custom and custom.align}
    end
    return {text=a,right=b,color=line.color,rightColor=line.rightColor,leftOpt=l,rightOpt=r,
        rightAlign=custom and custom.align,count=count,countOpt=quantity}
end
-- Party rows use a fixed separator between name and progress. Never
-- store a player's name or a quest ID as a layout key.
function U.progressRows(id,text,opt)
    if not text or not (opt and opt.parts and next(opt.parts)) then return end
    local rows={height=0}
    for raw in text:gmatch("[^\n]+") do
        local name,progress
        if id=="party" then name,progress=raw:match("^(%S+)%s%s+(.+)$") end
        local row=splitLine("world",id,{text=name or raw,right=progress},#rows+1,opt)
        if row then
            row.height=math.max(row.text~="" and (row.leftOpt.size or 12) or 0,
                row.right and (row.rightOpt.size or 12) or 0)+4
            rows.height=rows.height+row.height
            rows[#rows+1]=row
        end
    end
    return rows
end
-- Filter before measuring gaps. Never discard the native sell price if
-- the addon is missing or its vendor amount is hidden or unavailable.
function U.visibleContent(kind,d,groups)
    local visible={}
    for id,lines in pairs(groups) do
        if not d.hideSection[id] then
            local opt=d.sectionOptions[id]
            if id=="party" and lines[1] and opt and opt.parts and next(opt.parts) then
                visible[id]=U.progressRows(id,lines[1].text,opt)
            elseif U.elements(kind,id) and opt and opt.parts and next(opt.parts) then
                local output={}
                for i,line in ipairs(lines) do
                    local part=splitLine(kind,id,line,i,opt)
                    if part then output[#output+1]=part end
                end
                visible[id]=output
            else visible[id]=lines end
        end
    end
    if kind=="item" and visible.vendor and visible.price and not (d.sectionOptions.price or {}).both then
        for _,line in ipairs(visible.vendor) do
            local value=line.right and U.withoutColor(line.right)
            if value and value:gsub("|T.-|t",""):gsub("|A.-|a",""):find("%d") then visible.price=nil;break end
        end
    end
    return visible
end

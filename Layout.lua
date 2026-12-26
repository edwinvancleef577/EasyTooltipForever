-- Layouts contain a stable section order. Only spacers have instance IDs.
-- Their ":" prefix is outside the public provider ID alphabet.
local _,U=...
local L=U.L
local db
U.types={"portrait","world","spell","item","aura","object"}
U.justify={"LEFT","CENTER","RIGHT"}
U.names={portrait=L("Porträts","Unit frames"),world=L("Welt","World units"),
    spell=L("Zauber & Fähigkeiten","Spells & abilities"),item=L("Gegenstände","Items"),
    aura=L("Buffs & Debuffs","Buffs & debuffs"),object=L("Weltobjekte","World objects")}
U.icons={identity=135995,health=135943,mana=134850,rank=134400,quest=134939,class="Interface\\Icons\\Ability_Hunter_Pet_Wolf",
    loot=133632,threat=132349,cast=135907,spell=135846,item=133645,aura=135940,object=133633,
    portrait=135995,world=134269,cost=134850,time=134376,skill=136248,zone=134269,price=133784,slot=132632}
U.groups={
    spell={"title","cost","time","effect","school"},
    item={"title","slot","stats","requires","effect","flavor","set","vendor","auction","price","questie","party"},
    aura={"title","effect","duration","caster"},
    object={"title","skill","effect","quest","party","zone","questie"},
}
local names={spacer=L("Abstand","Spacer"),cost=L("Kosten & Reichweite","Cost & range"),party=L("Questfortschritt der Gruppe","Party quest progress"),
    time=L("Zauberzeit & Abklingzeit","Cast & cooldown"),effect=L("Beschreibung","Description"),
    school=L("Magieschule","School"),slot=L("Platz & Rüstung","Slot & armor"),stats=L("Werte","Stats"),
    requires=L("Anforderungen","Requirements"),flavor=L("Zusatztext","Flavor text"),set=L("Setboni","Set bonuses"),
    price=L("Verkaufspreis · WoW","Sell price · WoW"),duration=L("Restdauer","Time remaining"),caster=L("Zaubernder","Caster"),
    skill=L("Sammelberuf","Gathering skill"),zone=L("Gebiet","Location"),quest=L("Questfortschritt","Quest progress")}
local titles={spell=L("Zaubername","Spell name"),item=L("Gegenstandsname","Item name"),
    aura=L("Effektname","Effect name"),object=L("Objektname","Object name")}
function U.isSpacer(id) return type(id)=="string" and id:match("^:%d+$")~=nil end
function U.sectionName(kind,id)
    if id=="questie" then return "Questie" end
    if kind=="item" and (id=="auction" or id=="vendor") then
        local name=U.auctionAddon()
        return (id=="auction" and L("Auktion","Auction") or L("Händler","Vendor"))..(name and " · "..name or "")
    end
    if U.isSpacer(id) or id=="spacer" then return names.spacer end
    if U.groups[kind] then return id=="title" and titles[kind] or names[id] end
    return U.providers[id] and U.providers[id].title
end
function U.copy(v)
    if type(v)~="table" then return v end
    local out={}
    for k,item in pairs(v) do out[k]=U.copy(item) end
    return out
end
function U.saved(kind)
    if kind=="world" then return db.linkWorld and db.portrait or db end
    if kind=="portrait" then return db.portrait end
    return db.tooltips[kind] or db
end
local liveBase,liveDraft
function U.live(base,draft)
    liveBase,liveDraft=base,draft
end
function U.settings(kind)
    local original=U.saved(kind)
    if liveDraft and liveBase==original then return liveDraft end
    return original
end
local keys={"sectionOrder","hideSection","sectionOptions","nextSpacer"}
local function transfer(src,dest)
    for k in pairs(U.defaults) do dest[k]=U.copy(src[k]) end
    for _,k in ipairs(keys) do dest[k]=U.copy(src[k]) end
end
function U.draft(d)
    local draft={};transfer(d,draft);return draft
end
function U.commit(d,draft)
    transfer(draft,d)
end
function U.toggleWorld()
    if db.linkWorld and not db.hasWorld then
        transfer(db.portrait,db);db.hasWorld=true
    end
    db.linkWorld=not db.linkWorld
end
function U.newSpacer(d,at,size,line)
    repeat d.nextSpacer=d.nextSpacer+1 until not d.sectionOptions[":"..d.nextSpacer]
    local id=":"..d.nextSpacer
    d.sectionOptions[id]={size=math.max(1,math.min(24,math.floor(tonumber(size) or 8))),line=not not line,color=1}
    table.insert(d.sectionOrder,at,id)
    return id
end
function U.options(d,id)
    local o=d.sectionOptions[id]
    if type(o)~="table" then o={};d.sectionOptions[id]=o end
    return o
end
-- Explicit gaps replace the compact default. Flush them only between
-- actual content rows, so hidden sections cannot leave a trailing rule.
local colors={{.78,.65,.41,.8},{.72,.8,.88,.8},{.55,.5,.4,.46}}
function U.spaces(o)
    local h=math.floor(math.max(1,math.min(48,tonumber(o.size) or 8)))
    local a=math.min(32,math.max(0,tonumber(o.before) or math.floor(h/2)))
    local b=math.min(32,math.max(0,tonumber(o.after) or h-a-1))
    return a,b,h
end
function U.gap(d,from,to,offset,draw)
    if not from then return offset end
    for j=from+1,to-1 do
        local id=d.sectionOrder[j]
        if U.isSpacer(id) then
            local o=d.sectionOptions[id]
            local a,b,h=U.spaces(o)
            if o.line then
                local middle=o.ornament and 9 or 1
                draw(offset+a+math.floor(middle/2),colors[o.color] or colors[1],o.ornament)
                h=a+middle+b
            end
            offset=offset+h
        end
    end
    return offset
end
function U.normalizeOrder(d,previous)
    local order,seen={},{}
    d.sectionOptions=type(d.sectionOptions)=="table" and d.sectionOptions or {}
    for key,opt in pairs(d.sectionOptions) do
        if type(opt)~="table" then d.sectionOptions[key]=nil
        else
            if not U.justify[opt.align] then opt.align=opt.center and 2 or nil end
            opt.center=nil
            if opt.memberMode and not ({true,true,true,true})[opt.memberMode] then opt.memberMode=nil end
            if type(opt.parts)~="table" then opt.parts=nil
            else
                for name,part in pairs(opt.parts) do
                    if type(part)~="table" then opt.parts[name]=nil
                    elseif part.size then part.size=math.max(9,math.min(24,tonumber(part.size) or 12)) end
                end
            end
        end
    end
    d.hideSection=type(d.hideSection)=="table" and d.hideSection or {}
    d.nextSpacer=math.floor(math.max(0,tonumber(d.nextSpacer) or 0))
    if type(previous)=="table" then
        for _,id in ipairs(previous) do
            if type(id)=="string" and not seen[id] and (id:match("^[%w_%-]+$") or U.isSpacer(id)) then
                if U.isSpacer(id) then
                    U.options(d,id);d.nextSpacer=math.max(d.nextSpacer,tonumber(id:sub(2)) or 0)
                end
                order[#order+1]=id;seen[id]=true
            end
        end
    end
    d.sectionOrder=order
    return seen
end
function U.startLayouts(profile,fresh)
    db=profile
    if type(db.linkWorld)~="boolean" then db.linkWorld=fresh end
    if type(db.hasWorld)~="boolean" then db.hasWorld=not fresh end
    if type(db.tooltips)~="table" then db.tooltips={} end
    for kind,list in pairs(U.groups) do
        local d=db.tooltips[kind]
        if type(d)~="table" then d={} end
        db.tooltips[kind]=d
        if d.scale==nil then d.scale=100 end
        if d.minWidth==nil then d.minWidth=258 end
        if d.outer==nil then d.outer=10 end
        U.normalize(d)
        local seen=U.normalizeOrder(d,d.sectionOrder)
        for _,id in ipairs(list) do
            if not seen[id] then
                local at=#d.sectionOrder+1
                if id=="vendor" or id=="auction" then
                    for j,k in ipairs(d.sectionOrder) do if k=="price" then at=j;break end end
                end
                table.insert(d.sectionOrder,at,id)
                if id=="party" then d.hideSection[id]=true end
            end
        end
    end
end
function U.addRow(d,id,before)
    local order=d.sectionOrder
    if id=="spacer" then
        return U.newSpacer(d,before or #order+1)
    end
    for i,k in ipairs(order) do
        if k==id then
            if d.hideSection[id] then
                d.hideSection[id]=nil
                table.remove(order,i);order[#order+1]=id
            end
            return id
        end
    end
end
function U.removeRow(d,id)
    if U.isSpacer(id) then
        for i,k in ipairs(d.sectionOrder) do if id==k then table.remove(d.sectionOrder,i);break end end
        d.sectionOptions[id]=nil
    else
        d.hideSection[id]=true
        if id=="loot" and d==U.settings("world") then U.forgetLoot() end
    end
end

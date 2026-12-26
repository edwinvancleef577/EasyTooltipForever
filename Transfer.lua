-- Only settings travel between characters. No Lua evaluation, addon data,
-- frame positions, unit names, observed prices or quest history.
local _,U=...
local L=U.L
local global={linkWorld=false,hasWorld=false,mini=true}
local legacy={linkWorld=false,hasWorld=false,simple=false,mini=true}
local options={size=48,before=32,after=32,color=3,columns=7,style=7,align=3,line=true,ornament=true,center=true,textColor="auto",both=true,memberMode=4}
local elementOptions={size=24,style=6,align=3,textColor="auto",hidden=true}
local function fields(source,schema,skip)
    local list={}
    for k in pairs(schema) do
        local v=source[k]
        if v~=nil and (not skip or v~=schema[k]) then
            list[#list+1]=k.."="..(type(v)=="boolean" and (v and "1" or "0") or tostring(v))
        end
    end
    table.sort(list)
    return table.concat(list,",")
end
function U.exportLayout(db)
    local out={"ETT112",fields(db,global)}
    for _,kind in ipairs(U.types) do
        local d=kind=="world" and db or U.saved(kind)
        out[#out+1]="@"..kind..(d.custom and "1" or "0")..","..fields(d,U.defaults,true)
        for _,id in ipairs(d.sectionOrder) do
            local opt=fields(d.sectionOptions[id] or {},options)
            out[#out+1]=(d.hideSection[id] and "-" or "+")..id..(opt=="" and "" or ","..opt)
            local parts=d.sectionOptions[id] and d.sectionOptions[id].parts
            if parts then
                for _,key in ipairs(U.elements(kind,id) or {}) do
                    local value=parts[key] and fields(parts[key],elementOptions)
                    if value and value~="" then out[#out+1]="~"..key..","..value end
                end
            end
        end
    end
    out[#out+1]="END"
    return table.concat(out,";")
end
local function readFields(s,schema,limited)
    local out={}
    if s=="" then return out end
    for part in (s..","):gmatch("(.-),") do
        local k,v=part:match("^(%a+)=([%w%-]+)$")
        local base=schema[k]
        assert(base~=nil and out[k]==nil)
        if type(base)=="number" then
            v=tonumber(v)
            assert(v and v%1==0 and v>=((k=="x" or k=="y") and -50 or 0) and v<=(limited and base or 5000))
        elseif type(base)=="boolean" then
            assert(v=="1" or v=="0");v=v=="1"
        else assert(v=="auto" or U.rgb(v)) end
        out[k]=v
    end
    return out
end
local function parse(text)
    assert(type(text)=="string" and #text<=60000)
    local ver,header,body=text:match("^%s*ETT(%d+);([^;]+);(.-);END%s*$")
    local elements=ver=="111" or ver=="112"
    assert(body and (ver=="17" or ver=="18" or ver=="110" or elements))
    local flags=readFields(header,elements and global or legacy)
    flags.simple=nil
    for k in pairs(global) do assert(flags[k]~=nil) end
    local layouts,kind,d,seen={},nil,nil,nil
    for row in (body..";"):gmatch("(.-);") do
        if row:sub(1,1)=="@" then
            local key,custom,s=row:match("^@(%a+)([01]),(.*)$")
            assert(key and U.names[key] and not layouts[key])
            kind=key;d=readFields(s,U.defaults)
            assert(not d.transparency or d.transparency<=100)
            d.custom=custom=="1"
            U.normalize(d)
            d.hideSection={};d.sectionOrder={};d.sectionOptions={};seen={}
            layouts[kind]=d
        elseif row:sub(1,1)=="~" then
            local part,s=row:match("^~(%a+),(.+)$")
            local id=d and d.sectionOrder[#d.sectionOrder]
            local allowed=false
            for _,key in ipairs(U.elements(kind,id) or {}) do if key==part then allowed=true end end
            assert(elements and allowed)
            local opt=U.options(d,id)
            opt.parts=opt.parts or {}
            assert(not opt.parts[part])
            local values=readFields(s,elementOptions,true)
            assert((not values.align or U.justify[values.align]) and (not values.size or values.size>=9))
            opt.parts[part]=values
        else
            local op,id,sep,values=row:match("^([+-])([%w_:%-]+)(,?)(.*)$")
            assert(d and id and #id<=48 and not seen[id] and #d.sectionOrder<256 and (sep=="," or values==""))
            assert(id~="spacer" and (id:match("^[%w_%-]+$") or (U.isSpacer(id) and #id<=10 and op=="+")))
            if U.groups[kind] and not U.isSpacer(id) then
                local known=false
                for _,key in ipairs(U.groups[kind]) do if key==id then known=true end end
                assert(known)
            end
            seen[id]=true
            d.sectionOrder[#d.sectionOrder+1]=id
            if op=="-" then d.hideSection[id]=true end
            local opt=readFields(values,options,true)
            assert(not opt.memberMode or (ver=="112" and id=="party" and not U.groups[kind] and opt.memberMode>=1))
            assert(not opt.align or U.justify[opt.align])
            if next(opt) or U.isSpacer(id) then d.sectionOptions[id]=opt end
        end
    end
    for _,key in ipairs(U.types) do
        local v=layouts[key]
        assert(v and #v.sectionOrder>0)
        local found=U.normalizeOrder(v,v.sectionOrder)
        if key=="item" and not found.party and ver~="112" then
            v.sectionOrder[#v.sectionOrder+1]="party";v.hideSection.party=true;found.party=true
        end
        if ver=="17" and not found.questie and (not U.groups[key] or key=="object" or key=="item") then
            v.sectionOrder[#v.sectionOrder+1]="questie";found.questie=true
        end
        if U.groups[key] then
            for _,id in ipairs(U.groups[key]) do assert(found[id]) end
        else
            assert(found.identity and found.health)
            for id in pairs(U.providers) do
                if not found[id] then v.sectionOrder[#v.sectionOrder+1]=id;v.hideSection[id]=true end
            end
        end
    end
    return {flags=flags,layouts=layouts}
end
function U.importLayout(db,text)
    local ok,record=pcall(parse,text)
    if not ok then return false end
    for kind,layout in pairs(record.layouts) do
        local dest=kind=="world" and db or U.saved(kind)
        U.commit(dest,layout)
        if U.groups[kind] then dest.custom=layout.custom end
    end
    for key,v in pairs(record.flags) do db[key]=v end
    if U.saved("world").hideSection.loot then U.forgetLoot() end
    U.minimap()
    return true
end
function U.sharePanel(menu,db,api)
    local f=CreateFrame("Frame",nil,menu)
    f:SetAllPoints(menu);f:EnableMouse(true);f:SetFrameLevel(menu:GetFrameLevel()+600)
    U.fill(f,{0,0,0,.7})
    local panel=U.inset(f,168,173,580,207)
    U.banner(panel,7,5,566,33)
    local title=U.label(panel,"",20,15,540,U.gold,nil,"CENTER")
    local help=U.small(panel,"",25,57,530,U.ivory)
    local box=CreateFrame("EditBox",nil,panel,"InputBoxTemplate")
    box:SetPoint("TOPLEFT",29,-86);box:SetSize(524,26);box:SetMaxLetters(60000)
    box:SetAutoFocus(false);box:SetMultiLine(false)
    local message=U.small(panel,"",25,123,535,U.gold)
    local prior
    local function apply(text)
        if not U.importLayout(db,text) then
            message:SetText(L("Ungültige Einstellungen. Nichts geändert.","Invalid settings. No changes applied."));return
        end
        menu.select("portrait");api.Refresh();f:Hide()
        return true
    end
    local load=U.button(panel,L("Übernehmen","Apply import"),398,155,157,30,function()
        local old=U.exportLayout(db)
        if apply(box:GetText()) then prior=old end
    end)
    local undo=U.button(panel,L("Import zurück","Undo import"),155,155,155,30,function()
        if prior and apply(prior) then prior=nil end
    end)
    U.button(panel,L("Schließen","Close"),24,155,119,30,function() f:Hide() end)
    box:SetScript("OnEscapePressed",function() f:Hide() end)
    f:SetScript("OnHide",function() box:ClearFocus() end)
    function f.open(importing)
        f:Show();message:SetText("")
        load:SetShown(importing);undo:SetShown(importing and prior~=nil)
        title:SetText(importing and L("Layout importieren","Import settings") or L("Layout exportieren","Export settings"))
        help:SetText(importing and L("Strg+V. Ersetzt alle sechs Layouts im aktuellen Profil.","Paste with Ctrl+V. This replaces all six layouts in the current profile.")
            or L("Mit Strg+C alle sechs Layouts des Profils kopieren.","Press Ctrl+C to copy all six layouts in this profile."))
        box:SetText(importing and "" or U.exportLayout(db));box:SetFocus();box:HighlightText()
    end
    f:Hide();return f
end

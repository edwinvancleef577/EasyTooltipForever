local _,U=...
local L=U.L
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not U.private(v) then return v end
end
local function field(t,k)
    if not U.private(t) and type(t)=="table" and not U.private(t[k]) then return t[k] end
end
local function prop(t,k)
    local v=field(t,k)
    if v~=nil then return v end
    local args=field(t,"args")
    if type(args)=="table" then
        for _,a in ipairs(args) do
            if field(a,"field")==k then return field(a,"intVal") or field(a,"stringVal") or field(a,"guidVal") end
        end
    end
end
local function clean(t)
    if type(t)~="string" then return "" end
    return (U.withoutColor(t):gsub("|T.-|t",""):gsub("|A.-|a",""):gsub("[%c|]",""):match("^%s*(.-)%s*$"))
end
function U.auctionAddon()
    local loaded=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if Auctionator or read(loaded,"Auctionator") then return "Auctionator" end
    if AucAdvanced or Auctioneer or read(loaded,"Auc-Advanced") or read(loaded,"Auctioneer") then return "Auctioneer" end
end
function U.auctionRow(text)
    if not U.auctionAddon() then return end
    local s=clean(text):lower()
    local function starts(label)
        if not label or type(label)~="string" or label=="" then return false end
        local k=clean(label):lower()
        return k~="" and s:sub(1,#k)==k and (s:sub(#k+1,#k+1)=="" or s:sub(#k+1,#k+1):match("[%s:%(]"))
    end
    if starts(AUCTIONATOR_L_VENDOR) or starts("Vendor") or starts("Händler") then return "vendor" end
    if starts(AUCTIONATOR_L_AUCTION) or starts(AUCTIONATOR_L_AUCTION_AGE) or starts(AUCTIONATOR_L_AUCTION_MEAN)
        or starts("Auction") or starts("Auctioneer") or starts("Auctionator") or starts("Auktion") or starts("Auktionsalter")
        or starts("Market value") or starts("Marktwert") or starts("AH") then return "auction" end
end

-- Some client builds expose a mask, others only supply a localized name.
-- Use known class spell IDs for those clients. Resolve other ranks by the
-- client's localized names. Never infer a school from damage in a description.
local ids={
    [1]={78,100,772,676,6343,845,871,6572,5308,6552,6673,7384,7386,23922,1752,53,2098,1784,1766,1856,5277,19434,75,2973,2643,1494,6603},
    [2]={7328,10322,10324,20772,20773,635,19750,20473,21084,20271,19740,19742,20217,498,642,1022,1044,1152,853,879,2812,633,26573,19876,465,7294,19746,20164,20165,20166,20154,20066,20925,20911,24275,10326,4987,2050,2061,2060,596,724,139,17,2006,585,14914,1243,527,528,10060,586,14752,21562,10955},
    [4]={133,11366,2136,2948,2120,11113,543,348,5676,5740,6353,1949,17962,1535,3599,8190,8050,8024,13795,13813},
    [8]={403,421,8042,331,8004,1064,2008,526,2825,324,370,2484,2645,546,556,5176,5185,774,8936,20484,740,339,29166,467,770,1126,2782,2893,16914,2637,2908,1978,19386,3043,136,982},
    [16]={116,122,10,120,168,7302,6143,11426,11958,12472,45438,8056,8033,1499,13809},
    [32]={686,172,980,702,5782,1120,689,755,1454,17877,18265,6789,5484,1098,6201,693,698,688,697,712,691,589,8092,15407,8122,453,605,15473,15286,2944},
    [64]={1459,5143,1449,118,1953,2139,1463,130,475,3561,3562,3563,3565,3566,3567,1008,12042,12051,10138,5504,587,8921,2912,3044},
}
local masks,byName={},{}
for mask,list in pairs(ids) do for _,id in ipairs(list) do masks[id]=mask end end
local schools={[1]=L("Körperlich","Physical"),[2]=L("Heilig","Holy"),[4]=L("Feuer","Fire"),
    [8]=L("Natur","Nature"),[16]=L("Frost","Frost"),[32]=L("Schatten","Shadow"),[64]=L("Arkan","Arcane")}
local indexed
local function lookup(id)
    if masks[id] then return masks[id] end
    local getName=C_Spell and C_Spell.GetSpellName or GetSpellInfo
    local name=read(getName,id)
    if not name or type(name)~="string" then return end
    if not indexed then
        for spell,mask in pairs(masks) do
            local key=read(getName,spell)
            if type(key)=="string" and key~="" then
                if byName[key] and byName[key]~=mask then byName[key]=-1 else byName[key]=mask end
            end
        end
        indexed=true
    end
    return byName[name]
end
function U.school(data,id)
    local mask=prop(data,"schoolMask") or prop(data,"spellSchoolMask") or prop(data,"spellSchool")
    local lines=field(data,"lines")
    if not mask and type(lines)=="table" then
        for _,line in ipairs(lines) do
            mask=prop(line,"schoolMask") or prop(line,"spellSchoolMask")
            if mask then break end
        end
    end
    if type(mask)=="string" and mask~="" then return clean(mask) end
    if type(id)=="number" and not mask then
        local info=read(C_Spell and C_Spell.GetSpellInfo,id)
        mask=field(info,"schoolMask") or field(info,"spellSchoolMask") or lookup(id)
    end
    if type(mask)=="number" and mask>0 and mask<=127 then
        local value=read(C_Spell and C_Spell.GetSchoolString or GetSchoolString,mask)
        return type(value)=="string" and value~="" and value or schools[mask]
    end
end

-- Use only quest IDs from this hover and the client's party progress.
-- There is no message exchange, saved roster or requirement on party members.
local function questID(line)
    local id=prop(line,"questID") or prop(line,"questId")
    local types=Enum and Enum.TooltipDataLineType
    if not id and field(line,"type")==((types and types.QuestTitle) or 17) then id=prop(line,"id") end
    if type(id)=="number" and id>0 then return id end
end
local function matchLogTitle(title)
    if not C_QuestLog or title=="" then return end
    local n=read(C_QuestLog.GetNumQuestLogEntries)
    if type(n)~="number" then return end
    local id
    for i=1,math.min(100,n) do
        local info=read(C_QuestLog.GetInfo,i)
        if info and not field(info,"isHeader") and field(info,"title")==title then
            if id then return end
            id=questID(info)
        end
    end
    return id
end
-- Questie's public API supplies an objective marker. Its own tooltip
-- renderer supplies the titles and lines. Leave its DB and hooks alone.
function U.hasQuestie()
    return type(Questie)=="table" or type(QuestieLoader)=="table"
        or read(C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded,"Questie")==true
end
function U.questieIcon(unit)
    local api=field(Questie,"API")
    if not api or field(api,"isReady")==false then return end
    local guid=read(UnitGUID,unit)
    if type(guid)~="string" or not guid:match("^Creature%-") then return end
    local icon=read(field(api,"GetQuestObjectiveIconForUnit"),guid)
    if type(icon)=="string" and icon~="" and not icon:find("[|%c]") then return icon end
end
local function questieRows(t,unit)
    if not U.hasQuestie() or not t or read(t.IsForbidden,t) then return end
    local prefix,n=t:GetName(),t:NumLines()
    if U.private(n) or not prefix or not n or n<2 or n>(unit and 40 or 80) then return end
    local lines,indent,marker={},{},{}
    for i=1,n do
        for _,side in ipairs({"Left","Right"}) do
            local f=_G[prefix.."Text"..side..i]
            if f and f:IsShown() then
                local s=f:GetText()
                if U.private(s) or unit and not read(f.GetAlpha,f) then return end
                if side=="Left" and type(s)=="string" then lines[i]=s
                elseif s and s~="" then lines[i]=nil end
            end
        end
        local text=lines[i] or ""
        indent[i]=text:match("^   |c%x%x%x%x%x%x%x%x") or text:match("^   %d+/%d+ ")
        marker[i]=text:lower():gsub("\\","/"):find("|tinterface/addons/questie/icons/",1,true)
    end
    local q={values={},titles={},members={}}
    local active
    for i=2,n do
        local raw=lines[i]
        if not raw then active=nil
        elseif active and indent[i] then
            local objective,who=clean(raw):match("^(.-)%s+%(([^()]+)%)%s*$")
            if who and objective~="" then
                q.members[#q.members+1]={index=i,title=#q.titles,name=who,objective=objective}
            end
        else
            active=nil
            -- A colored level alone could be a requirement or item stat.
            -- Require the indented objective, a log match or a Questie texture.
            if marker[i] or indent[i+1] and raw:find("|c",1,true) then
                local title=clean(raw)
                local bare,count=title:gsub("^%[%d+[^%]]*%]%s*","")
                bare=bare:gsub("%s+%(%d+%)$","")
                if marker[i] or count>0 or matchLogTitle(bare) then
                    active=true;q.titles[#q.titles+1]=bare
                end
            end
        end
        if active then q[i]=true;q.values[i]=raw end
    end
    if #q.titles>0 then q.n=n;return q end
end
function U.questieRows(t,unit) return read(questieRows,t,unit) end
function U.questieText(q)
    if not q then return end
    local out={}
    for i=2,q.n do
        if q[i] and not (q.moved and q.moved[i]) then out[#out+1]=q.values[i] end
    end
    if #out>0 then return table.concat(out,"\n") end
end
-- Only enumerate the character's active quests when a party member has
-- no quest ID on their tooltip, or an item needs an objective match.
local log,expires,progress={},0,{}
local watcher=CreateFrame("Frame")
for _,event in ipairs({"QUEST_LOG_UPDATE","GROUP_ROSTER_UPDATE","PLAYER_LEAVING_WORLD"}) do
    pcall(watcher.RegisterEvent,watcher,event)
end
watcher:SetScript("OnEvent",function() expires=0;progress={} end)
local function objectives()
    local now=GetTime()
    if now<expires then return log end
    local api=C_QuestLog or {}
    log={};expires=now+4
    local n=read(api.GetNumQuestLogEntries) or 0
    for i=1,math.min(100,n) do
        local info=read(api.GetInfo,i)
        local id=questID(info)
        if id and not field(info,"isHeader") and not field(info,"isHidden") then
            log[#log+1]={id=id,title=clean(field(info,"title"))}
        end
    end
    return log
end
local function objectiveName(text)
    return clean(text):gsub("%d+%s*/%s*%d+",""):gsub("^[:%s%-]+",""):gsub("[:%s%-]+$",""):lower()
end
local function matchesItem(quest,item,id)
    if not quest.items then
        quest.items={}
        local entries=read(C_QuestLog and C_QuestLog.GetQuestObjectives,quest.id)
        if type(entries)=="table" then
            for _,objective in ipairs(entries) do
                if field(objective,"type")=="item" then
                    local key=field(objective,"itemID") or field(objective,"objectID") or objectiveName(field(objective,"text"))
                    if key~="" then quest.items[key]=true end
                end
            end
        end
    end
    return quest.items[item] or quest.items[id]
end
local function memberInfo(tooltip,id)
    local now=GetTime()
    local saved=progress[id]
    if not saved or now>=saved.untilTime then
        saved={untilTime=now+2,data=read(tooltip.GetQuestPartyProgress,id,true,true)}
        progress[id]=saved
    end
    return saved.data
end
local function remaining(msg)
    local a,b=msg:match("(%d+)%s*/%s*(%d+)")
    if not a then return end
    local n=tonumber(b)-tonumber(a)
    if n<=0 then return end
    local text=msg:gsub("%d+%s*/%s*%d+",""):gsub("^[:%s%-]+",""):gsub("[:%s%-]+$","")
    return (text~="" and text.."  " or "")..L("noch "..n,n.." left")
end
local function partyText(data,unit,q,mode,item,context)
    if not read(IsInGroup) or read(IsInRaid) then return end
    local tooltip=C_TooltipInfo or {}
    local party={}
    local function member(token)
        local name=read(UnitName,token)
        if type(name)=="string" and name~="" then
            party[#party+1]={unit=token,name=name,guid=read(UnitGUID,token)}
        end
    end
    member("player")
    if #party==0 then return end
    for i=1,4 do
        local token="party"..i
        if read(UnitExists,token) and not read(UnitIsUnit,token,"player") then member(token) end
    end
    if #party==1 then return end
    local subject
    if unit then
        local id=read(UnitGUID,unit)
        for _,v in ipairs(party) do
            if unit==v.unit or read(UnitIsUnit,unit,v.unit) or id and v.guid==id then subject=v;break end
        end
        if subject and (subject.unit=="player" or mode==4) then return end
        if not subject and (context=="portrait" or read(UnitIsPlayer,unit)) then return end
    end
    local focus=subject and mode~=3 and subject
    local missing=focus and (not mode or mode==1)
    local types=Enum and Enum.TooltipDataLineType or {}
    local ids,titles={},{}
    local function add(id,title)
        if id and titles[id]=="" and title then titles[id]=title end
        if id and not titles[id] and #ids<(subject and 100 or 6) then
            ids[#ids+1]=id;titles[id]=title or ""
        end
    end
    local function scan(input)
        add(questID(input))
        local lines=field(input,"lines")
        if type(lines)~="table" then return end
        for _,line in ipairs(lines) do
            local kind=field(line,"type")
            local title=kind==(types.QuestTitle or 17) and clean(field(line,"leftText")) or ""
            local id=questID(line) or (title~="" and matchLogTitle(title))
            add(id,title)
        end
    end
    scan(data)
    if #ids==0 and unit and not subject then scan(read(tooltip.GetUnit,unit)) end
    local itemName=item and objectiveName(item)
    if subject or itemName and itemName~="" and #ids==0 then
        for _,quest in ipairs(objectives()) do
            if subject or matchesItem(quest,itemName,field(data,"id")) then add(quest.id,quest.title) end
        end
    end
    local out,questieByID={},{}
    if q then
        local keys={}
        for i,title in ipairs(q.titles) do
            keys[i]=matchLogTitle(title)
            add(keys[i],title)
        end
        q.moved={}
        for _,row in ipairs(q.members) do
            local title=q.titles[row.title]
            local key=keys[row.title]
            -- A party member can have a quest missing from our own log.
            -- Group those rows by their displayed title, never query a guessed ID.
            if not key then
                for id,name in pairs(titles) do if name==title and name~="" then key=id;break end end
                key=key or ("questie"..row.title)
                add(key,title)
            end
            local rows=questieByID[key] or {}
            rows[#rows+1]=row;questieByID[key]=rows
        end
    end
    local function owner(line,left,right)
        local guid=prop(line,"guid") or prop(line,"playerGUID") or prop(line,"unitGUID")
        local who=prop(line,"playerName") or prop(line,"unitName") or prop(line,"unitToken")
        if guid or who then
            for _,v in ipairs(party) do
                if guid and v.guid==guid or not guid and (who==v.unit or who==v.name) then return v end
            end
            return
        end
        for _,v in ipairs(party) do
            for _,s in ipairs({left,right}) do
                local n=#v.name
                if s:sub(1,n)==v.name and (s==v.name or s:sub(n+1,n+1):match("[%s:%-]")) then return v end
            end
        end
    end
    -- Some world-object hovers carry only inline QuestPlayer rows.
    if #ids==0 then ids[1]=false end
    for _,id in ipairs(ids) do
        if #out>=12 then break end
        local info
        if type(id)=="number" then
            if subject then info=memberInfo(tooltip,id)
            else info=read(tooltip.GetQuestPartyProgress,id,true,true) end
        end
        local current,seen,native=nil,{},{}
        local function emit(who,msg,fromClient)
            if not who or who.unit=="player" or focus and who~=focus or #out>=12 then return end
            if fromClient and msg~="" then native[who.unit]=true end
            if missing then msg=remaining(msg) end
            if not msg or msg=="" then return end
            local label=who.name.."  "..msg
            if not seen[label] then seen[label]=true;out[#out+1]=label end
            return true
        end
        local function extract(lines,direct)
            if type(lines)~="table" then return end
            local scope
            for _,line in ipairs(lines) do
                local k=field(line,"type")
                local a,b=clean(field(line,"leftText")),clean(field(line,"rightText"))
                local v=owner(line,a,b)
                local header=k==(types.QuestPlayer or 18)
                local objective=k==(types.QuestObjective or 8)
                if k==(types.QuestTitle or 17) then
                    current=nil;scope=questID(line) or matchLogTitle(a)
                elseif header or v or prop(line,"playerGUID") or prop(line,"playerName") then
                    current=v
                elseif not direct and not objective then current=nil
                end
                local matches=questID(line) or scope
                if current and current.unit~="player" and (direct or ((header or objective) and
                    (matches==id or not matches and #ids==1))) then
                    local name=current.name
                    local msg=(a.." "..b):gsub("^%s+",""):gsub("%s+$","")
                    local done,total=prop(line,"numFulfilled"),prop(line,"numRequired")
                    if objective and type(done)=="number" and type(total)=="number" and total>0 and not msg:match("%d+%s*/%s*%d+") then
                        msg=done.."/"..total..(msg~="" and " "..msg or "")
                    end
                    if msg:sub(1,#name)==name then msg=msg:sub(#name+1):gsub("^%-[^%s:]+",""):gsub("^[:%s]+","") end
                    if msg:sub(-#name)==name then msg=msg:sub(1,-#name-1):gsub("%s+$","") end
                    emit(current,msg,true)
                end
            end
        end
        local start=#out
        extract(field(info,"lines"),true)
        if #out==start then current=nil;extract(field(data,"lines"),false) end
        -- Client counts win for a given person and quest, even if Questie
        -- uses different wording. Keep the local player's Questie line intact.
        for _,row in ipairs(questieByID[id] or {}) do
            local who=owner({playerName=row.name},"","")
            if who and who.unit~="player" then
                if native[who.unit] or emit(who,row.objective) then q.moved[row.index]=true end
            end
        end
        if #out>start and (#ids>1 or subject) then
            local title=titles[id] or ""
            if title=="" and type(id)=="number" then title=clean(read(C_QuestLog and C_QuestLog.GetTitleForQuestID,id)) end
            if title~="" then table.insert(out,start+1,title) end
        end
    end
    if #out>0 then return table.concat(out,"\n") end
end
function U.partyProgress(data,unit,q,mode,item,context)
    return read(partyText,data,unit,q,mode,item,context)
end

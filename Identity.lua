-- Leave restricted lines to WoW. Only filter readable text when requested.
local _,U=...
local L=U.L
local flags={[2]="",[3]="OUTLINE",[4]="THICKOUTLINE"}
local symbol="Interface\\Icons\\Ability_Hunter_SniperShot"
local function font(f)
    if not f or not f.GetFont then return end
    local ok,path,px,style=pcall(f.GetFont,f)
    if ok and not U.private(path) and not U.private(px) and not U.private(style)
        and type(path)=="string" and type(px)=="number" then return {path,px,style or ""} end
end
local faces={[5]="Fonts\\MORPHEUS.TTF",[6]="Fonts\\skurri.ttf",[7]="Fonts\\ARIALN.TTF"}
local function apply(f,original,px,style)
    if not original or not f.SetFont then return end
    local path=faces[style] or original[1]
    local size=px>0 and px or original[2]
    local effect=faces[style] and (style==6 and "OUTLINE" or "") or flags[style] or original[3]
    local ok,valid=pcall(f.SetFont,f,path,size,effect)
    if not ok or valid==false then pcall(f.SetFont,f,original[1],size,effect) end
end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not U.private(v) then return v end
end
local function add(list,str,key,color)
    if type(str)=="string" and str~="" then list[#list+1]={text=str,key=key,color=color} end
end
local white={1,1,1}
local function details(rows,d,level,race,class,color)
    local parts={}
    if d.showLevel and level and level~="" then parts[#parts+1]=level end
    if d.showRace and race and race~="" then parts[#parts+1]=race end
    if d.showClass and class and class~="" then parts[#parts+1]=class end
    add(rows,table.concat(parts,"  "),"level",color)
end
local function example(d,player)
    local rows={}
    if d.showName then add(rows,player and "Mira" or L("Dünenpirscher","Dune Stalker"),"name",
        player and d.classNames and {.96,.55,.73} or player and {.4,1,.4} or {1,.42,.3}) end
    if player and d.showGuild then add(rows,L("<Abendrot>","<Sunset>"),"detail") end
    details(rows,d,L("Stufe 14","Level 14"),player and L("Mensch","Human"),player and "Paladin" or L("Wildtier","Beast"))
    if d.showFaction and player then add(rows,L("Allianz","Alliance"),"detail") end
    if d.showPvP and player then add(rows,"PvP","detail") end
    if d.showOther and not player then add(rows,L("Questziel","Quest target"),"detail",U.gold) end
    return rows
end
local function iconSize(d)
    return math.floor(20*d.iconScale/100+.5)
end
function U.sampleIdentity(parent)
    local f=CreateFrame("Frame",nil,parent)
    local icon=U.icon(f,nil,0,0,20,true)
    local labels={}
    local function label(i)
        if not labels[i] then
            local item=U.label(f,"",0,0,200,white,i==1 and "GameTooltipHeaderText" or "GameTooltipText")
            item:SetWordWrap(true)
            item.base=font(item)
            labels[i]=item
        end
        return labels[i]
    end
    f.name=label(1);f.icon=icon
    function f.render(d,player,w,rows,unit)
        rows=rows or example(d,player)
        local mode=d.enabled and d.unitIcon or 1
        local n=iconSize(d)
        local gutter=mode>1 and n+d.iconGap or 0
        local x=d.iconRight and 0 or gutter
        local y=0
        for i,row in ipairs(rows) do
            local fs=label(i)
            local size=d[row.key.."Size"] or 0
            local style=d[row.key.."Style"] or 1
            apply(fs,fs.base,size,style)
            fs:SetJustifyH(U.justify[d[row.key.."Align"]] or "LEFT")
            fs:SetWidth(math.max(10,w-gutter))
            local c=U.rgb(d[row.key.."Color"])
            local text=row.text
            if c then text=U.withoutColor(text) end
            fs:SetText(text);fs:SetTextColor(unpack(c or row.color or white));fs:Show()
            fs.y=y
            y=y+math.max(read(fs.GetStringHeight,fs) or 0,size>0 and size or row.key=="name" and 14 or 12)+2
        end
        for i=#rows+1,#labels do labels[i]:Hide() end
        local height=math.max(y,mode>1 and n or 0)
        for i=1,#rows do
            local fs=labels[i]
            fs:ClearAllPoints();fs:SetPoint("TOPLEFT",x,-fs.y-(height-y)/2)
        end
        icon:SetShown(mode>1)
        if mode>1 then
            icon:SetSize(n,n);icon:ClearAllPoints();icon:SetPoint("TOPLEFT",d.iconRight and w-n or 0,-(height-n)/2)
            icon:SetTexture(mode==3 and symbol or player and 135995 or "Interface\\Icons\\Ability_Hunter_Pet_Wolf")
            if mode==2 and unit and SetPortraitTexture then pcall(SetPortraitTexture,icon,unit) end
        end
        f:SetSize(w,math.max(1,height));f:SetShown(height>0)
        return height
    end
    return f
end
-- Opt in to a compact block only when native lines need filtering or
-- custom spacing. The original strings always stay in the native tooltip.
local function compact(d,q)
    return not d.hideSection.identity and (q or not (d.showName and d.showLevel and d.showClass and d.showRace
        and d.showGuild and d.showFaction and d.showPvP and d.showOther)
        or d.outer~=7 or d.iconScale~=100 or d.iconGap~=6 or d.nameColor~="auto"
        or d.levelColor~="auto" or d.detailColor~="auto"
        or d.nameAlign~=1 or d.levelAlign~=1 or d.detailAlign~=1)
end
local function nativeRows(t,d,unit,q)
    local count=t:NumLines()
    local prefix=t:GetName()
    if not prefix or U.private(count) or count<1 or count>40 then return end
    local me=read(UnitIsPlayer,unit)
    local race=me and read(UnitRace,unit)
    local class=me and read(UnitClass,unit) or read(UnitCreatureType,unit)
    local guild=me and read(GetGuildInfo,unit)
    local faction=read(UnitFactionGroup,unit)
    local rows={}
    local hasLevel=false
    local function line(side,i)
        local f=_G[prefix.."Text"..side..i]
        if not f or not f:IsShown() then return "" end
        local text=f:GetText()
        if U.private(text) then error("protected") end
        local r,g,b=f:GetTextColor()
        if U.private(r) or U.private(g) or U.private(b) then return text or "" end
        return text or "",{r,g,b}
    end
    for i=1,count do
        local raw,color=line("Left",i)
        local right=line("Right",i)
        local text=raw:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("^%s*(.-)%s*$")
        local level=text:match("^([Ll]evel%s+[%d%?]+)") or text:match("^([Ss]tufe%s+[%d%?]+)")
        if i==1 then
            if text=="" then return end
            if d.showName then add(rows,raw,"name",color) end
        elseif level then
            hasLevel=true
            if d.showLevel and d.showRace and d.showClass then
                add(rows,raw..(right~="" and "  "..right or ""),"level",color)
            else
                details(rows,d,level,race,class or right,color)
            end
        elseif text==guild or text:match("^<.*>$") then
            if d.showGuild then add(rows,raw,"detail",color) end
        elseif text==faction or text=="Alliance" or text=="Allianz" or text=="Horde" or text=="Neutral" then
            if d.showFaction then add(rows,raw,"detail",color) end
        elseif text:match("^PvP") or text:match("^PVP") then
            if d.showPvP then add(rows,raw,"detail",color) end
        elseif d.showOther and not (q and q[i]) then
            add(rows,raw..(right~="" and "  "..right or ""),"detail",color)
        end
    end
    if not hasLevel and me then
        local n=read(UnitLevel,unit)
        if type(n)=="number" and n>0 then details(rows,d,L("Stufe ","Level ")..n,race,class) end
    end
    return rows
end
local blocks={}
local function hideBlock(t)
    local block=blocks[t]
    if block then block:Hide();block.unit=nil end
end
function U.layoutIdentity(t,d,unit,guid,before,w,ratio,q)
    if not compact(d,q) then hideBlock(t);return end
    local block=blocks[t]
    local now=GetTime()
    if not block then block=U.sampleIdentity(t);blocks[t]=block end
    if block.d~=d or block.unit~=unit or block.guid~=guid or block.questie~=q or now>=(block.next or 0) or block.width~=w or block.revision~=U.layoutRevision then
        local rows=read(nativeRows,t,d,unit,q)
        if not rows then hideBlock(t);return end
        block.questie=q
        block.height=block.render(d,false,w,rows,unit)
        block.d,block.unit,block.guid,block.width=d,unit,guid,w
        block.next,block.revision=now+.2,U.layoutRevision
    end
    if block.top~=before or block.pad~=d.outer/ratio then
        block.top,block.pad=before,d.outer/ratio
        block:ClearAllPoints();block:SetPoint("TOPLEFT",t,"TOPLEFT",block.pad,-before-block.pad)
    end
    return block.height
end
U.hideBlock=hideBlock

local changed={}
local function restoreFonts(t)
    local state=changed[t]
    if not state then return end
    changed[t]=nil
    for f,v in pairs(state) do
        local now=font(f)
        if now and v.applied and now[1]==v.applied[1] and now[2]==v.applied[2] and now[3]==v.applied[3] then
            pcall(f.SetFont,f,unpack(v.original))
        end
    end
end
function U.styleIdentity(t,d)
    restoreFonts(t)
    if not d.enabled or (d.nameSize==0 and d.levelSize==0 and d.nameStyle==1 and d.levelStyle==1) then return end
    local prefix=t:GetName()
    if not prefix then return end
    local function set(f,px,style)
        if px==0 and style==1 then return end
        local original=font(f)
        if not original then return end
        apply(f,original,px,style)
        changed[t]=changed[t] or {}
        changed[t][f]={original=original,applied=font(f)}
    end
    set(_G[prefix.."TextLeft1"],d.nameSize,d.nameStyle)
    if d.levelSize==0 and d.levelStyle==1 then return end
    -- A guild, title or NPC role can come before the level. Never style
    -- the second line blindly or inspect a restricted string.
    local ok,n=pcall(t.NumLines,t)
    if not ok or U.private(n) or type(n)~="number" then return end
    for i=2,math.min(8,n) do
        local f=_G[prefix.."TextLeft"..i]
        if f and f:IsShown() then
            local ok,text=pcall(f.GetText,f)
            if ok and not U.private(text) and type(text)=="string" then
                local line=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):lower()
                if line:match("^%s*level%s") or line:match("^%s*stufe%s") then
                    set(f,d.levelSize,d.levelStyle)
                    break
                end
            end
        end
    end
end

-- Existing tooltip padding belongs to the client. Apply only the space
-- above the unit block and the icon gutter, relative to that baseline.
local padding,icons={},{}
local function current(t)
    if not t.GetPadding or not t.SetPadding then return end
    local ok,r,b,l,u=pcall(t.GetPadding,t)
    if not ok or U.private(r) or U.private(b) or U.private(l) or U.private(u) then return end
    if type(r)=="number" and type(b)=="number" and type(l)=="number" and type(u)=="number" then return r,b,l,u end
end
local function same(a,b) return math.abs(a-b)<.01 end
local function reset(t)
    if icons[t] then icons[t]:Hide() end
    local p=padding[t]
    if not p then return end
    padding[t]=nil
    local r,b,l,u=current(t)
    if r and same(r,p.right) and same(l,p.left) and same(u,p.top) then pcall(t.SetPadding,t,p.r,b,p.l,p.u) end
end
-- Hide only the native text while other rows still identify the tooltip.
-- Leave the frame, its status bar and other addons' widgets alone.
local suppressed={}
local function unsuppress(t)
    local old=suppressed[t]
    if not old then return end
    suppressed[t]=nil
    for f,a in pairs(old) do
        local ok,alpha=pcall(f.GetAlpha,f)
        if ok and not U.private(alpha) and alpha==0 then pcall(f.SetAlpha,f,a) end
    end
end
local function suppress(t)
    local prefix,n=t:GetName(),t:NumLines()
    if not prefix or U.private(n) or not n or n>80 then return end
    local old=suppressed[t] or {}
    suppressed[t]=old
    for i=1,n do
        for _,side in ipairs({"Left","Right"}) do
            local f=_G[prefix.."Text"..side..i]
            if f and f:IsShown() then
                local a=f:GetAlpha()
                if U.private(a) or type(a)~="number" then return end
                if a~=0 then old[f]=a;f:SetAlpha(0) end
            end
        end
    end
    return true
end
function U.hideUnitText(t,hide)
    if hide then
        local ok,done=pcall(suppress,t)
        if ok and done then return true end
    end
    unsuppress(t)
    return false
end
function U.restoreIdentity(t)
    unsuppress(t)
    hideBlock(t);reset(t);restoreFonts(t)
end
function U.positionIdentity(t,d,unit,guid,before,restoreSize,q)
    local mode=d.hideSection.identity and 1 or d.unitIcon
    if compact(d,q) then before,mode=0,1 end
    local p=padding[t]
    if before==0 and mode==1 then
        if p then restoreSize(t);reset(t);return true,true end
        return true
    end
    local r,b,l,u=current(t)
    if not r then reset(t);return false end
    if p and same(r,p.right) and same(l,p.left) and same(u,p.top) then r,l,u=p.r,p.l,p.u end
    local gutter=mode>1 and 24 or 0
    local right=r+(d.iconRight and gutter or 0)
    local left,top=l+(d.iconRight and 0 or gutter),u+before
    local resized=not p or not same(p.right,right) or not same(p.left,left) or not same(p.top,top) or p.l~=l or p.u~=u or p.r~=r
    if resized then
        restoreSize(t)
        if not pcall(t.SetPadding,t,right,b,left,top) then reset(t);return false,true end
        local actualRight,_,actualLeft,actualTop=current(t)
        if not actualLeft or not same(actualLeft,left) or not same(actualTop,top) or not same(actualRight,right) then
            pcall(t.SetPadding,t,r,b,l,u);reset(t);return false,true
        end
        padding[t]={l=l,u=u,r=r,left=left,top=top,right=right}
    end
    local icon=icons[t]
    if mode==1 then
        if icon then icon:Hide() end
    elseif resized or not icon or not icon:IsShown() or icon.mode~=mode or icon.unit~=unit or icon.guid~=guid then
        if not icon then
            icon=U.icon(t,nil,0,0,20)
            icon:ClearAllPoints();icon:SetDrawLayer("OVERLAY");icons[t]=icon
        end
        local prefix=t:GetName()
        local name=prefix and _G[prefix.."TextLeft1"]
        icon:ClearAllPoints()
        if d.iconRight then icon:SetPoint("TOPRIGHT",t,"TOPRIGHT",-r-8,-top-8)
        elseif name then icon:SetPoint("TOPRIGHT",name,"TOPLEFT",-4,0)
        else icon:SetPoint("TOPLEFT",l+8,-top-8) end
        icon.mode,icon.unit,icon.guid=mode,unit,guid
        icon:SetTexCoord(0,1,0,1);icon:SetTexture(nil)
        local ok,valid
        if mode==2 and SetPortraitTexture then ok,valid=pcall(SetPortraitTexture,icon,unit) end
        if not ok or U.private(valid) or valid==false then
            icon:SetTexture(symbol);icon:SetTexCoord(.07,.93,.07,.93)
        end
        icon:Show()
    end
    return true,resized
end

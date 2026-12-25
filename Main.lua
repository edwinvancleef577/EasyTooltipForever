local addon,U=...
local L=U.L
local icon=U.media.."EasyTooltipIcon"
local db,menu
local api={version=1,active=false}
local defaults={side=0,x=112,y=0,scale=70,delay=0,fade=250,enabled=true,sticky=true,minWidth=0,padding=0,health=1,hpAmount=true,hpPercent=true}
local modes={L("LP-Leiste","Health bar"),L("WoW-LP","WoW health"),L("LP aus","Hide health")}
local positions={[0]=L("Automatisch","Automatic"),L("Rechts oben","Upper right"),L("Links oben","Upper left"),
    L("Rechts unten","Lower right"),L("Links unten","Lower left")}
local fields={
    {"x",L("Horizontal","Horizontal"),-50,250,1,""},
    {"y",L("Vertikal","Vertical"),-50,250,1,""},
    {"scale",L("Größe","Size"),60,180,5,"%"},
    {"delay",L("Verweildauer","Hold time"),0,5000,100," ms"},
    {"fade",L("Ausblendzeit","Fade time"),0,3000,50," ms"},
    {"minWidth",L("Mindestbreite","Min. width"),0,380,10,""},
    {"padding",L("Abstand unten","Bottom padding"),0,24,1,""},
}
local function normalize(d)
    for k,v in pairs(defaults) do if type(d[k])~=type(v) then d[k]=v end end
    if not modes[d.health] then d.health=1 end
    if not positions[d.side] then d.side=defaults.side end
    for _,field in ipairs(fields) do
        local k=field[1]
        d[k]=math.floor(math.max(field[3],math.min(field[4],d[k])))
    end
end
local function minimap()
    local button=_G[addon.."Mini"]
    if button then button:SetShown(db.mini) end
end
-- The menu uses a private illustration. It never takes ownership of GameTooltip.
local function unitSample(page)
    local box=U.inset(page,318,33,338,157)
    local picture=U.icon(box,"Interface\\Icons\\Ability_Hunter_Pet_Wolf",11,47,63,true)
    local pointer=U.icon(box,icon,48,88,30,true)
    pointer:SetDrawLayer("OVERLAY")
    local card=U.inset(box,88,18,224,112)
    local name=U.label(card,"",10,10,205,U.red)
    local detail=U.small(card,"",10,31,205,U.ivory)
    local hp=CreateFrame("Frame",nil,card)
    hp:SetSize(204,16);hp:SetPoint("TOPLEFT",10,-52)
    U.fill(hp,{.05,.14,.08})
    U.line(hp,0,0,163,16,{.11,.48,.21})
    local value=U.small(hp,"",0,2,204,{1,1,1},"CENTER")
    local spells=CreateFrame("Frame",nil,card)
    spells:SetSize(202,26)
    local actions={}
    for i=1,3 do
        local x=9+(i-1)*63
        U.small(spells,({L("L","L"),"R","M"})[i],x,6,16,U.gold)
        actions[i]=U.icon(spells,nil,x+17,0,24,true)
    end
    return function(d,frame)
        local friendly={135907,135966,136052}
        local hostile={135812,136048,135846}
        for i,art in ipairs(actions) do art:SetTexture((frame and friendly or hostile)[i]) end
        picture:SetTexture(frame and 135995 or "Interface\\Icons\\Ability_Hunter_Pet_Wolf")
        name:SetText(frame and "Mira" or L("Dünenpirscher","Dune Stalker"))
        name:SetTextColor(unpack(frame and U.green or U.red))
        detail:SetText(frame and L("Stufe 14  ·  Priesterin","Level 14  ·  Priest") or L("Stufe 14  ·  Wildtier","Level 14  ·  Beast"))
        value:SetText(d.health~=1 and "" or (d.hpAmount and "320 / 400" or "")..(d.hpPercent and (d.hpAmount and "   80%" or "80%") or ""))
        hp:SetShown(d.health~=3)
        spells:ClearAllPoints();spells:SetPoint("TOPLEFT",0,d.health==3 and -52 or -76)
        local scale=math.min(1.04,.60+d.scale/360)
        local w=math.max(224,math.min(236,d.minWidth))
        local h=(d.health==3 and 88 or 112)+d.padding
        card:SetSize(w,h);card:SetScale(scale)
        local left=d.side==2 or d.side==4
        local x=left and 8 or 81
        x=math.max(6,math.min(332-w*scale,x+(left and -1 or 1)*d.x*.09))
        local y=(157-h*scale)/2+(d.side>=3 and 1 or -1)*d.y*.12
        y=math.max(5,math.min(152-h*scale,y))
        card:ClearAllPoints();card:SetPoint("TOPLEFT",box,"TOPLEFT",x/scale,-y/scale)
        picture:ClearAllPoints();picture:SetPoint("TOPLEFT",left and 264 or 10,-47)
        pointer:ClearAllPoints();pointer:SetPoint("TOPLEFT",left and 257 or 46,-88)
    end
end
local function build()
    menu=U.window(db,"settings","EasyTooltip",676,548,-338,274,icon,10)
    menu:EnableMouse(true)
    U.button(menu.bar,"X",643,3,24,24,function() menu:Hide() end)
    local page=CreateFrame("Frame",nil,menu)
    page:SetPoint("TOPLEFT",0,-72);page:SetSize(676,460)
    local sections=U.sectionPage(menu)
    local tabs,sliders={},{}
    local d,expanded=db,false
    local mode,side,sticky,mini,health,amount,percent,more
    local preview=unitSample(page)
    local function paint()
        mode.text:SetText(d.enabled and L("Am Mauszeiger","At cursor") or L("WoW-Standard","WoW default"))
        U.active(mode,d.enabled)
        health.text:SetText(modes[d.health])
        U.active(amount,d.health==1 and d.hpAmount);U.active(percent,d.health==1 and d.hpPercent)
        side.text:SetText(positions[d.side])
        for _,field in ipairs(fields) do
            local k=field[1]
            sliders[k]:display(d[k],k=="minWidth" and d[k]==0 and "Auto" or d[k]..field[6])
        end
        U.active(sticky,d.sticky);U.active(mini,db.mini)
        preview(d,d~=db)
        minimap();api.Refresh()
    end
    function menu.select(context)
        local view=context=="sections" and 3 or context=="portrait" and 2 or 1
        for i,b in ipairs(tabs) do U.active(b,view==i) end
        page:SetShown(view~=3);sections:SetShown(view==3)
        if view==3 then sections.paint();return end
        d=view==2 and db.portrait or db
        paint()
    end
    menu.paint=paint
    for i,title in ipairs({L("Welt","World"),L("Porträts","Unit frames"),L("Bereiche","Sections")}) do
        tabs[i]=U.choice(menu,title,66+(i-1)*188,33,181,30,function()
            menu.select(({"world","portrait","sections"})[i])
        end,({134269,135995,134939})[i])
    end
    U.line(menu,16,66,644,1,U.brass)
    U.line(page,303,7,1,394,U.brass)
    U.label(page,"Position",18,11,101,U.gold)
    mode=U.choice(page,"",126,4,160,27,function() d.enabled=not d.enabled;paint() end)
    U.tip(mode,L("Anker","Anchor"),L("Wechselt zwischen Mauszeiger und WoW-Standard.","Switch between cursor placement and the WoW default."))
    U.label(page,L("Anker","Anchor"),18,48,103)
    side=U.dropdown(page,126,41,160,{positions[0],positions[1],positions[2],positions[3],positions[4]},function(i)
        d.enabled=true;d.side=i-1;paint()
    end)
    U.tip(side,L("Position","Position"),L("Am Rand wechselt die Seite automatisch.","The tooltip flips near screen edges."))
    U.label(page,L("Zeitverhalten","Timing"),18,236,262,U.gold)
    local extra=CreateFrame("Frame",nil,page)
    extra:SetPoint("TOPLEFT",319,-323);extra:SetSize(337,84);extra:Hide()
    local y={82,131,180,261,308,0,43}
    for i,field in ipairs(fields) do
        local k=field[1]
        sliders[k]=U.slider(i>5 and extra or page,i>5 and 0 or 18,y[i],i>5 and 335 or 268,
            field[2],field[3],field[4],field[5],function(v)
                d[k]=v;d.enabled=true;paint()
            end)
    end
    sticky=U.check(page,L("Beim Ausblenden folgen","Follow during fade"),17,363,274,function() d.sticky=not d.sticky;paint() end)
    U.label(page,L("Vorschau","Preview"),319,9,142,U.gold)
    U.small(page,L("Verkleinertes Beispiel","Scaled example"),460,10,196,U.quiet,"RIGHT")
    U.label(page,L("Lebenspunkte","Health"),319,206,149,U.gold)
    health=U.dropdown(page,468,199,187,modes,function(i) d.health=i;paint() end)
    U.tip(health,L("Lebenspunkte","Health"),L("Zahlen aktivieren die eigene Leiste.","Selecting a number format activates the custom bar."))
    amount=U.check(page,L("Zahlen","Numbers"),318,239,155,function() d.health=1;d.hpAmount=not d.hpAmount;paint() end)
    percent=U.check(page,L("Prozent","Percent"),481,239,164,function() d.health=1;d.hpPercent=not d.hpPercent;paint() end)
    local disclosure=L("Breite und Abstand","Width and padding")
    more=U.choice(page,"+   "..disclosure,319,281,336,27,function()
        expanded=not expanded;extra:SetShown(expanded);U.active(more,expanded)
        more.text:SetText((expanded and "−   " or "+   ")..disclosure)
    end)
    U.line(page,16,413,642,1,U.brass)
    mini=U.check(page,L("Minimap-Symbol","Minimap icon"),18,425,191,function() db.mini=not db.mini;paint() end)
    U.choice(page,L("Ausblenden testen","Test fade"),234,425,203,27,function() U.preview(d) end,icon)
    U.button(page,L("Standardwerte","Defaults"),467,425,188,27,function()
        for k,v in pairs(defaults) do d[k]=v end
        db.mini=true;paint()
    end)
end
function api.Open(context)
    if not menu then build() end
    menu:Show();menu.select(context)
end
local function toggle()
    if menu and menu:IsShown() then menu:Hide() else api.Open() end
end
U.login(function()
    if _G.EasyToolipAPI then return end
    db=U.profile()
    normalize(db)
    if type(db.portrait)~="table" then db.portrait={} end
    normalize(db.portrait)
    if type(db.mini)~="boolean" then db.mini=true end
    U.setupSections(db,api)
    U.anchor(db,api)
    _G.EasyToolipAPI=api
    U.mini(db,"EasyTooltip",icon,5.07,toggle,L("Einheitentooltip einstellen","Adjust the unit tooltip"))
    minimap()
    U.commands("EASYTOOLIP","ett",function(msg)
        if msg=="test" then U.preview(db)
        elseif msg=="portrait" or msg=="portraits" then api.Open("portrait")
        elseif msg=="sections" then api.Open("sections")
        elseif msg=="world" then api.Open("world")
        elseif msg=="reset" then U.reset()
        elseif msg=="icon" then db.mini=not db.mini;minimap();if menu and menu:IsShown() then menu.paint() end
        elseif msg=="status" then
            local function status(d)
                return (d.enabled and positions[d.side] or "WoW").."  "..d.x.."/"..d.y.."  "..d.scale.."%  "..d.delay.." + "..d.fade.." ms"
            end
            U.say("1.2  ·  "..status(db).."  ·  "..L("Porträts","Portraits").."  "..status(db.portrait))
        else toggle() end
    end)
    SLASH_EASYTOOLIP3="/easytoolip";SLASH_EASYTOOLIP4="/easytooltip"
    U.say(L("/ett · Tooltip einstellen","/ett · Tooltip settings"))
end)

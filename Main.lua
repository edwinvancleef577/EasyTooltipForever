local addon,U=...
local L=U.L
local icon=U.media.."EasyTooltipIcon"
local db,menu
local api={version=1,active=false,sectionSpacing=true}
local defaults={side=0,x=112,y=0,scale=70,delay=0,fade=250,enabled=true,sticky=true,minWidth=0,health=1,hpAmount=true,hpPercent=true}
defaults.barStyle=1;defaults.border=1;defaults.background=1;defaults.classNames=false
defaults.nameSize=0;defaults.levelSize=0;defaults.nameStyle=1;defaults.levelStyle=1;defaults.unitIcon=1
defaults.iconRight=false;defaults.healthHeight=0;defaults.manaHeight=0;defaults.manaStyle=1;defaults.cursor=false
defaults.manaNumbers=true;defaults.manaPercent=false;defaults.manaCustom=false
defaults.iconScale=100;defaults.iconGap=6;defaults.outer=7;defaults.transparency=0
defaults.healthBorder=0;defaults.manaBorder=0
defaults.nameAlign=1;defaults.levelAlign=1;defaults.detailAlign=1
defaults.hpAlign=2;defaults.manaAlign=2
for _,k in ipairs({"showName","showLevel","showClass","showRace","showFaction","showGuild","showPvP","showOther"}) do defaults[k]=true end
for _,k in ipairs({"nameColor","levelColor","detailColor","hpColor","manaColor"}) do defaults[k]="auto" end
U.defaults=defaults
local borders={"WoW",L("Dezent","Subtle"),L("Ohne","None")}
local backgrounds={"WoW",L("Dunkel","Dark"),L("Schwarz","Black")}
local positions={[0]=L("Automatisch","Automatic"),L("Rechts oben","Upper right"),L("Links oben","Upper left"),
    L("Rechts unten","Lower right"),L("Links unten","Lower left")}
local fields={
    {"x",L("Horizontal","Horizontal"),-50,250,1,""},
    {"y",L("Vertikal","Vertical"),-50,250,1,""},
    {"scale",L("Größe","Size"),60,180,5,"%"},
    {"delay",L("Verweildauer","Hold time"),0,5000,100," ms"},
    {"fade",L("Ausblendzeit","Fade time"),0,3000,50," ms"},
    {"minWidth",L("Mindestbreite","Min. width"),0,380,10,""},
}
local function normalize(d)
    for k,v in pairs(defaults) do if type(d[k])~=type(v) then d[k]=v end end
    if d.health~=2 and d.health~=3 then d.health=1 end
    if U.rgb(d.nameColor) then d.classNames=false end
    for _,k in ipairs({"nameAlign","levelAlign","detailAlign","hpAlign","manaAlign"}) do
        if not U.justify[d[k]] then d[k]=defaults[k] end
    end
    for _,k in ipairs({"barStyle","nameStyle","levelStyle","unitIcon"}) do
        local max=k=="unitIcon" and 3 or k=="barStyle" and 4 or 7
        if d[k]<1 or d[k]>max or d[k]%1~=0 then d[k]=1 end
    end
    for _,k in ipairs({"nameSize","levelSize"}) do
        d[k]=d[k]>=9 and math.min(24,math.floor(d[k])) or 0
    end
    d.healthHeight=math.max(0,math.min(36,math.floor(d.healthHeight)))
    d.manaHeight=math.max(0,math.min(32,math.floor(d.manaHeight)))
    for k,bounds in pairs({iconScale={35,250},iconGap={0,24},outer={1,32},transparency={0,100},healthBorder={0,3},manaBorder={0,3}}) do
        d[k]=math.floor(math.max(bounds[1],math.min(bounds[2],d[k])))
    end
    if d.manaStyle~=2 and d.manaStyle~=3 then d.manaStyle=1 end
    if not borders[d.border] then d.border=1 end
    if not backgrounds[d.background] then d.background=1 end
    if not positions[d.side] then d.side=defaults.side end
    for _,field in ipairs(fields) do
        local k=field[1]
        d[k]=math.floor(math.max(field[3],math.min(field[4],d[k])))
    end
end
U.normalize=normalize
function U.minimap()
    local button=_G[addon.."Mini"]
    if button then button:SetShown(db.mini) end
end
function api.Open(context)
    if not menu then menu=U.menu(db,api,icon) end
    menu:Show();menu.select(context)
end
local function toggle()
    if menu and menu:IsShown() then menu:Hide() else api.Open() end
end
U.login(function()
    if _G.EasyToolipAPI then return end
    db=U.profile()
    local fresh=next(db)==nil
    normalize(db)
    if type(db.portrait)~="table" then db.portrait={} end
    normalize(db.portrait)
    if type(db.mini)~="boolean" then db.mini=true end
    -- A temporary shortcut must never hide saved sections on the next login.
    db.simple=nil;U.simple=false
    U.startLayouts(db,fresh)
    U.setupSections(db,api)
    U.anchor(db,api)
    _G.EasyToolipAPI=api
    U.mini(db,"EasyTooltip",icon,5.07,toggle,L("Einheitentooltip einstellen","Adjust the unit tooltip"))
    U.minimap()
    U.commands("EASYTOOLIP","ett",function(msg)
        if msg=="test" then U.preview(U.settings("world"))
        elseif msg=="simple" then
            U.simple=not U.simple
            if menu and menu:IsShown() then menu.paint() end;api.Refresh()
            U.say(U.simple and L("Nur Text und Gesundheit bis zum Neuladen. Mit /ett simple zurück.",
                "Only unit text and health until reload. Use /ett simple to restore sections.")
                or L("Bereiche wieder eingeblendet.","Sections restored."))
        elseif msg=="portrait" or msg=="portraits" then api.Open("portrait")
        elseif msg=="sections" or msg=="frames" then api.Open("portrait")
        elseif U.groups[msg] then api.Open(msg)
        elseif msg=="spells" or msg=="abilities" then api.Open("spell")
        elseif msg=="buffs" or msg=="debuffs" then api.Open("aura")
        elseif msg=="items" then api.Open("item")
        elseif msg=="objects" then api.Open("object")
        elseif msg=="world" then api.Open("world")
        elseif msg=="reset" then U.reset()
        elseif msg=="icon" then db.mini=not db.mini;U.minimap();if menu and menu:IsShown() then menu.paint() end
        elseif msg=="status" then
            local function status(d)
                return (d.enabled and positions[d.side] or "WoW").."  "..d.x.."/"..d.y.."  "..d.scale.."%  "..d.delay.." + "..d.fade.." ms"
            end
            local label={custom=L("eigene Leiste","custom"),display=L("WoW-Werte","client display"),
                native=L("WoW-Leiste","native"),fallback=L("WoW-Ersatz","native fallback"),hidden=L("aus","hidden")}
            U.say("1.12.1  ·  "..status(U.settings("world")).."  ·  "..L("Porträts","Portraits").."  "..status(db.portrait)
                .."  ·  "..L("Letzte LP-Anzeige","Last health bar").." "..(label[api.lastHealth] or "-"))
        else toggle() end
    end)
    SLASH_EASYTOOLIP3="/easytoolip";SLASH_EASYTOOLIP4="/easytooltip"
    U.say(L("/ett · Tooltip einstellen","/ett · Tooltip settings"))
end)

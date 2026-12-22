local addon,U=...
local L=U.L
local icon=U.media.."EasyTooltipIcon"
local db,menu
local api={version=1,active=false}
local defaults={side=0,x=112,y=0,scale=70,delay=0,fade=250,enabled=true,sticky=true,mini=true}
local positions={[0]=L("Automatisch","Automatic"),L("Rechts oben","Upper right"),L("Links oben","Upper left"),
    L("Rechts unten","Lower right"),L("Links unten","Lower left")}
local fields={
    {"x",L("Abstand X","Horizontal gap"),-50,250,1,""},
    {"y",L("Abstand Y","Vertical gap"),-50,250,1,""},
    {"scale",L("Größe","Size"),60,180,5,"%"},
    {"delay",L("Verweildauer","Hold time"),0,5000,100," ms"},
    {"fade",L("Ausblendzeit","Fade time"),0,3000,50," ms"},
}
local function setup()
    db=U.profile()
    db.initialized=true
    for k,v in pairs(defaults) do if type(db[k])~=type(v) then db[k]=v end end
    if not positions[db.side] then db.side=defaults.side end
    for _,field in ipairs(fields) do
        local k=field[1]
        db[k]=math.floor(math.max(field[3],math.min(field[4],db[k])))
    end
end
local function minimap()
    local button=_G[addon.."Mini"]
    if button then button:SetShown(db.mini) end
end
local function build()
    menu=U.window(db,"settings","EasyTooltip",360,414,-180,205,icon,10)
    menu:EnableMouse(true)
    U.button(menu.bar,"X",326,3,24,24,function() menu:Hide() end)
    U.small(menu,L("Einheiten in der Welt","World units"),16,54,324,U.gold)
    local mode,side,sticky,mini
    local values,sliders={},{}
    local syncing=false
    local function paint()
        mode.text:SetText(db.enabled and L("Am Mauszeiger","At cursor") or L("WoW-Standard","WoW default"))
        U.active(mode,db.enabled)
        side.text:SetText(positions[db.side])
        syncing=true
        for _,field in ipairs(fields) do
            local k=field[1]
            values[k]:SetText(db[k]..field[6])
            if sliders[k] then sliders[k]:SetValue(db[k]) end
        end
        syncing=false
        sticky.text:SetText(db.sticky and L("Folgt beim Ausblenden","Follow during fade") or L("Bleibt beim Ausblenden","Stay during fade"))
        mini.text:SetText(db.mini and L("Symbol an","Icon on") or L("Symbol aus","Icon off"))
        U.active(sticky,db.sticky);U.active(mini,db.mini)
        minimap();api.Refresh()
    end
    menu.paint=paint
    mode=U.button(menu,"",15,72,160,27,function() db.enabled=not db.enabled;paint() end)
    side=U.button(menu,"",181,72,164,27,function() db.enabled=true;db.side=(db.side+1)%5;paint() end)
    U.tip(side,L("Position","Position"),L("Klicken zum Wechseln. Am Rand wechselt die Seite automatisch.",
        "Click to cycle corners. Flips at screen edges."))
    local function row(field,y)
        local k=field[1]
        U.label(menu,field[2],18,y+6,125)
        if k=="x" or k=="y" then
            local slider=CreateFrame("Slider",nil,menu)
            sliders[k]=slider
            slider:SetPoint("TOPLEFT",144,-y-3);slider:SetSize(150,19)
            slider:SetOrientation("HORIZONTAL")
            slider:SetMinMaxValues(field[3],field[4]);slider:SetValueStep(1)
            if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
            U.line(slider,0,8,150,3,U.brass)
            U.line(slider,25,5,1,9,U.ivory)
            local thumb=slider:CreateTexture(nil,"OVERLAY")
            thumb:SetSize(10,18);U.color(thumb,U.gold)
            slider:SetThumbTexture(thumb)
            values[k]=U.label(menu,"",298,y+6,47,U.gold,nil,"RIGHT")
            slider:SetScript("OnValueChanged",function(_,v)
                if syncing then return end
                local n=math.max(-50,math.min(250,math.floor(v+.5)))
                if n==db[k] then return end
                db[k]=n;db.enabled=true
                values[k]:SetText(n)
                mode.text:SetText(L("Am Mauszeiger","At cursor"));U.active(mode,true)
                api.Refresh()
            end)
            return
        end
        local function step(sign)
            db.enabled=true
            db[k]=math.max(field[3],math.min(field[4],db[k]+sign*field[5]))
            paint()
        end
        U.button(menu,"–",183,y,31,25,function() step(-1) end)
        values[k]=U.label(menu,"",214,y+6,100,U.gold,nil,"CENTER")
        U.button(menu,"+",314,y,31,25,function() step(1) end)
    end
    for i,field in ipairs(fields) do row(field,108+(i-1)*32) end
    sticky=U.button(menu,"",15,274,202,26,function() db.enabled=true;db.sticky=not db.sticky;paint() end)
    mini=U.button(menu,"",222,274,123,26,function() db.mini=not db.mini;paint() end)
    U.small(menu,L("Nach dem Verlassen bleibt der Text kurz sichtbar.","After leaving a unit, its text stays briefly."),17,315,325)
    U.small(menu,L("0 ms für beide Zeiten blendet sofort aus.","Set both times to 0 ms to hide immediately."),17,334,325)
    U.button(menu,L("Vorschau","Preview"),15,365,160,28,U.preview)
    U.button(menu,L("Standardwerte","Defaults"),181,365,164,28,function()
        for k,v in pairs(defaults) do db[k]=v end
        paint()
    end)
    paint()
end
function api.Open()
    if not menu then build() else menu:Show();menu.paint() end
end
local function toggle()
    if menu and menu:IsShown() then menu:Hide() else api.Open() end
end
U.login(function()
    if _G.EasyToolipAPI then return end
    setup()
    U.anchor(db,api)
    _G.EasyToolipAPI=api
    U.mini(db,"EasyTooltip",icon,5.07,toggle,L("Einheitentooltip einstellen","Adjust the world unit tooltip"))
    minimap()
    U.commands("EASYTOOLIP","ett",function(msg)
        if msg=="test" then U.preview()
        elseif msg=="reset" then U.reset()
        elseif msg=="icon" then db.mini=not db.mini;minimap();if menu then menu.paint() end
        elseif msg=="status" then
            local hook,active,fade=api.Status()
            U.say("0.2.0  ·  "..(db.enabled and positions[db.side] or "WoW").."  "..db.x.."/"..db.y.."  "..db.scale.."%  "
                ..db.delay.." + "..db.fade.." ms  ·  sticky="..tostring(db.sticky).."  hook="..tostring(hook)
                .."  active="..tostring(active).."  fade="..tostring(fade))
        else toggle() end
    end)
    SLASH_EASYTOOLIP3="/easytoolip";SLASH_EASYTOOLIP4="/easytooltip"
    U.say(L("/ett · Tooltip einstellen","/ett · Tooltip settings"))
end)

local _,U=...
local L=U.L
local styles={"WoW",L("Normal","Plain"),L("Kontur","Outline"),L("Dicke Kontur","Thick outline"),"Morpheus","Skurri","Arial"}
local icons={L("Aus","Off"),L("Porträt","Portrait"),L("Ziel","Target symbol")}
local health={L("Flache Leiste","Flat bar"),L("Mit Rahmen","Framed bar"),L("Schmale Leiste","Slim bar"),
    L("Einheitenfenster","Unit frame"),L("WoW-LP","WoW health"),L("LP aus","Hide health")}
local borders={"WoW",L("Dezent","Subtle"),L("Ohne","None")}
local backgrounds={"WoW",L("Dunkel","Dark"),L("Schwarz","Black")}
local corners={L("Automatisch","Automatic"),L("Rechts oben","Upper right"),L("Links oben","Upper left"),
    L("Rechts unten","Lower right"),L("Links unten","Lower left")}

-- Pages are constructed once per field set and pane width. Rebinding
-- a page never writes the previous values into the new section.
function U.editor(menu,mode,width,parts)
    local f=CreateFrame("Frame",nil,menu)
    f:SetPoint("TOPLEFT",19,-42);f:SetSize(width,492)
    local d,opt,refresh,kind,sectionID,selected
    local callbacks={}
    U.banner(f,0,-3,width,33)
    local title=U.label(f,"",2,6,width-8,U.gold,nil,"CENTER")
    U.line(f,1,32,width-2,1,U.brass)
    local function onPaint(fn) callbacks[#callbacks+1]=fn end
    local function target(localOption)
        if not localOption then return d end
        return selected and U.elementStyle(opt,selected) or opt
    end
    local function write(localOption)
        if not selected or not localOption then return target(localOption) end
        opt.parts=opt.parts or {}
        opt.parts[selected]=opt.parts[selected] or {}
        return opt.parts[selected]
    end
    function f.resetElement()
        if not selected then return false end
        if opt.parts then opt.parts[selected]=nil end
        return true
    end
    local function changed() refresh() end
    local function choice(y,label,key,values,default,localOption,get,set,when,x,w)
        w=w or width
        local box=CreateFrame("Frame",nil,f);box:SetPoint("TOPLEFT",x or 0,0);box:SetSize(w,448)
        local col=math.floor(w*.36)
        U.label(box,label,2,y+6,col-6)
        local b=U.dropdown(box,col,y,w-col-2,values,function(i)
            if set then set(i) else write(localOption)[key]=i end
            changed()
        end)
        b.field=key
        onPaint(function()
            box:SetShown(not when or when())
            b.text:SetText(values[get and get() or target(localOption)[key] or default] or values[default])
        end)
    end
    local function toggle(y,label,key,localOption,get,set,x,w)
        local b=U.check(f,label,x or 1,y,w or width-4,function()
            local owner=target(localOption)
            if set then set() else owner[key]=not owner[key] end
            changed()
        end)
        b.field=key
        onPaint(function()
            local value=target(localOption)[key]
            if get then value=get() end
            U.active(b,value)
        end)
    end
    local function inherited(key)
        if key=="healthHeight" then return U.healthTrack(d) end
        if key=="manaHeight" then return U.manaTrack(d) end
        if mode=="cast" then
            local icons,columns=24,3
            if EasyCastForeverUI.HintDefaults then icons,columns=EasyCastForeverUI.HintDefaults() end
            return key=="size" and icons or columns
        end
        if mode=="threat" then return EasyThreatForeverUI.SampleHeight and EasyThreatForeverUI.SampleHeight() or 23 end
        local face=key=="nameSize" and GameTooltipHeaderText or GameTooltipText
        if face and face.GetFont then
            local _,px=face:GetFont()
            if px then return math.floor(px+.5) end
        end
        return key=="nameSize" and 14 or 12
    end
    local function slider(y,key,label,lo,hi,step,default,suffix,localOption,auto,x,w,when)
        local container=f
        if when then
            container=CreateFrame("Frame",nil,f);container:SetSize(width,420);container:SetPoint("TOPLEFT",0,0)
            onPaint(function() container:SetShown(when()) end)
        end
        -- Zero is an inheritance flag, never a hidden detent below the minimum.
        local reset
        x,w=x or 2,w or width-5
        if auto and lo>0 then
            local buttonWidth=auto=="WoW" and 48 or 102
            w=w-buttonWidth-7
            reset=U.choice(container,auto,x+w+7,y+10,buttonWidth,26,function()
                target(localOption)[key]=0;changed()
            end)
            reset.inheritField=key
        end
        local b=U.slider(container,x,y,w,label,lo,hi,step,function(v)
            write(localOption)[key]=v
            changed()
        end)
        b.field=key
        onPaint(function()
            local v=tonumber(target(localOption)[key]) or default
            if reset then
                U.active(reset,v==0)
                if v==0 then v=math.min(hi,math.max(lo,inherited(key))) end
            end
            b:display(math.max(v,lo),auto and v==0 and auto or v..suffix)
        end)
    end
    local function alignment(y,x,w)
        choice(y,w and L("Seite","Icon side") or L("Symbolposition","Icon position"),"iconRight",{L("Links","Left"),L("Rechts","Right")},1,false,
            function() return d.iconRight and 2 or 1 end,function(i) d.iconRight=i==2 end,nil,x,w)
    end
    local function textAlign(y,key,label,x,w)
        x,w=x or 2,w or width-5
        local lead=label and 54 or 166
        U.label(f,label or L("Ausrichtung","Text alignment"),x,y+6,lead-2)
        local col=math.floor((w-lead)/3)
        for i,name in ipairs({L("Links","Left"),L("Mitte","Center"),L("Rechts","Right")}) do
            local b=U.choice(f,name,x+lead+(i-1)*col,y,col-2,25,function()
                write(key=="align")[key]=i;changed()
            end)
            b.field=key..i
            onPaint(function()
                local default=target(key=="align")[key] or 1
                if U.rightElement(sectionID,selected) then
                    local own=opt.parts and opt.parts[selected]
                    default=own and own.align or 3
                end
                U.active(b,default==i)
            end)
        end
    end
    local half=math.floor(width/2)-11
    local second=half+20
    local function color(y,label,key,localOption,x,w)
        local b=U.colorControl(f,label,x or 2,y,w or width-5,function(hex,originalMode)
            if key=="nameColor" then d.classNames=originalMode or false end
            write(localOption)[key]=hex
            changed()
        end)
        b.field=key
        onPaint(function()
            local fallback
            if key=="nameColor" and d.classNames then fallback={.96,.55,.73}
            elseif key=="textColor" then
                if kind=="item" and sectionID=="title" then fallback={.8,.58,1}
                elseif kind=="spell" and (sectionID=="effect" or sectionID=="school") then fallback=U.gold
                elseif U.providers[sectionID] then fallback=U.providers[sectionID].color end
            end
            b.paint(target(localOption)[key],fallback,key=="nameColor" and d.classNames)
        end)
    end
    local function iconScale(y)
        slider(y,"iconScale",L("Symbolgröße","Icon scale"),35,250,5,100,"%",false,nil,2,half)
        slider(y,"iconGap",L("Textabstand","Text gap"),0,24,1,6," px",false,nil,second,half)
    end
    local function rim(y,key)
        choice(y,L("Leistenrand","Bar border"),key,{L("Wie Stil","Match style"),L("Ohne","None"),L("Dünn","Thin"),L("Goldrahmen","Gold frame")},1,false,
            function() return d[key]+1 end,function(n) d[key]=n-1 end)
    end
    if mode=="spacer" then
        onPaint(function()
            if opt.line and (opt.before==nil or opt.after==nil) then
                local a,b=U.spaces(opt);opt.before=a;opt.after=b
            end
        end)
        choice(53,L("Stil","Style"),"line",{L("Leerraum","Blank space"),L("Trennlinie","Divider"),L("Ornament","Ornate divider")},1,true,
            function() return opt.line and (opt.ornament and 3 or 2) or 1 end,
            function(i) opt.line=i>1;opt.ornament=i==3 end)
        slider(105,"size",L("Abstand","Space"),1,48,1,8," px",true,nil,nil,nil,function() return not opt.line end)
        slider(105,"before",L("Davor","Before"),0,32,1,0," px",true,nil,nil,nil,function() return opt.line end)
        slider(163,"after",L("Danach","After"),0,32,1,0," px",true,nil,nil,nil,function() return opt.line end)
        choice(228,L("Linienfarbe","Line color"),"color",{L("Gold","Gold"),L("Silber","Silver"),L("Dezent","Subtle")},1,true,nil,nil,
            function() return opt.line end)
        local note=U.small(f,"",2,276,width-8)
        onPaint(function()
            note:SetShown(opt.line)
            if not opt.line then return end
            note:SetText(L("Gesamthöhe  ","Total height  ")..(opt.before+opt.after+(opt.ornament and 9 or 1)).." px")
        end)
    elseif mode=="identity" then
        for i,k in ipairs({"showName","showLevel","showClass","showRace","showGuild","showFaction","showPvP","showOther"}) do
            local titles={"Name",L("Stufe","Level"),L("Klasse","Class"),L("Volk","Race"),L("Gilde","Guild"),L("Fraktion","Faction"),"PvP",L("Weitere","Other")}
            toggle(39+math.floor((i-1)/4)*30,titles[i],k,false,nil,nil,1+(i-1)%4*117,115)
        end
        slider(105,"nameSize",L("Namensgröße","Name size"),9,24,1,0," px",false,"WoW",2,half)
        slider(105,"levelSize",L("Stufengröße","Level size"),9,24,1,0," px",false,"WoW",second,half)
        choice(151,L("Name","Name"),"nameStyle",styles,1,false,nil,nil,nil,2,half)
        choice(151,L("Stufe","Level"),"levelStyle",styles,1,false,nil,nil,nil,second,half)
        color(183,L("Name","Name"),"nameColor",false,2,half)
        color(183,L("Stufe","Level"),"levelColor",false,second,half)
        textAlign(215,"nameAlign","Name",2,half)
        textAlign(215,"levelAlign",L("Stufe","Level"),second,half)
        color(248,L("Weitere","Details"),"detailColor",false,2,half)
        textAlign(248,"detailAlign",L("Weitere","Details"),second,half)
        toggle(280,L("Klassenfarbe","Class-colored player names"),"classNames",false,nil,function()
            d.classNames=not d.classNames
            if d.classNames then d.nameColor="auto" end
        end)
        U.line(f,1,313,width-2,1,U.brass)
        choice(325,L("Zielsymbol","Unit icon"),"unitIcon",icons,1,false,nil,nil,nil,2,half)
        alignment(325,second,half)
        iconScale(366)
    elseif mode=="health" then
        choice(54,L("Lebenspunkte","Health"),"health",health,1,false,
            function() return d.health==1 and d.barStyle or d.health+3 end,
            function(i) if i<=4 then d.health=1;d.barStyle=i else d.health=i-3 end end)
        rim(96,"healthBorder")
        slider(145,"healthHeight",L("Balkenhöhe","Bar height"),1,36,1,0," px",false,L("Standard","Default"))
        toggle(203,L("Zahlen","Numbers"),"hpAmount")
        toggle(241,L("Prozent","Percent"),"hpPercent")
        color(288,L("Textfarbe","Text color"),"hpColor")
        textAlign(327,"hpAlign")
        U.small(f,L("Bei schmalen Balken steht der Text darüber.","Slim and bars under 12 px show numbers above the track."),2,375,width-6)
    elseif mode=="mana" then
        choice(54,L("Stil","Style"),"manaStyle",{L("Wie LP","Match health"),L("Flach","Flat"),L("Einheitenfenster","Unit frame")},1)
        rim(96,"manaBorder")
        slider(145,"manaHeight",L("Balkenhöhe","Bar height"),1,32,1,0," px",false,L("Standard","Default"))
        toggle(203,L("Manawerte","Mana numbers"),"manaNumbers",false,function() return U.manaNumbers(d) end,
            function() d.manaNumbers=not U.manaNumbers(d);d.manaCustom=true end)
        toggle(241,L("Prozent","Percent"),"manaPercent")
        color(288,L("Textfarbe","Text color"),"manaColor")
        textAlign(327,"manaAlign")
        U.small(f,L("Nur sichtbar, wenn die Einheit Mana hat.","Visible only on units that use mana."),2,375,width-6)
    elseif mode=="cast" or mode=="threat" then
        local cast=mode=="cast"
        if cast then
            slider(54,"size",L("Symbolgröße","Icon size"),EasyCastForeverUI.HintDefaults and 12 or 16,40,2,0," px",true,"EasyCast")
            slider(111,"columns",L("Pro Zeile","Icons per row"),1,7,1,0,"",true,"EasyCast")
        else slider(54,"size",L("Balkenhöhe","Bar height"),16,34,2,0," px",true,"EasyThreat") end
        U.small(f,cast and L("Nur für angehängte Zauber. Belegung und Abstände in EasyCast.","Only attached spells change. Manage keys and grid spacing in EasyCast.")
            or L("Nur Tooltip-Balken. Sichtbarkeit und Zielbalken in EasyThreat.","Only tooltip bars change. Manage visibility and target bars in EasyThreat."),2,185,width-4)
        U.choice(f,cast and "/ec hints" or "/et",2,219,180,30,function()
            local fn=SlashCmdList[cast and "EASYCASTFOREVER" or "EASYTHREATFOREVER"]
            if fn then menu:Hide();fn(cast and "hints" or "settings") end
        end)
    elseif mode=="style" or mode=="nativeStyle" then
        local unit=mode=="style"
        if unit then
            toggle(42,L("Am Mauszeiger","At cursor"),"enabled")
        else
            toggle(42,L("Eigenes Layout aktivieren","Use custom layout"),"enabled")
            toggle(75,L("Am Mauszeiger","At cursor"),"cursor")
        end
        local y=unit and 76 or 107
        choice(y,L("Anker","Anchor"),"side",corners,1,false,function() return d.side+1 end,function(v) d.side=v-1 end)
        local w=math.floor(width/2)-13
        slider(y+37,"x","Horizontal",-50,250,1,112,"",false,nil,2,w)
        slider(y+37,"y",L("Vertikal","Vertical"),-50,250,1,0,"",false,nil,w+21,w)
        slider(y+88,"scale",L("Größe","Size"),60,180,5,70,"%",false,nil,2,w)
        slider(y+88,"minWidth",L("Mindestbreite","Min. width"),0,380,10,0," px",false,"Auto",w+21,w)
        choice(y+137,L("Rand","Border"),"border",borders,1)
        choice(y+174,L("Hintergrund","Background"),"background",backgrounds,1,false,nil,nil,nil,2,half)
        slider(y+170,"transparency",L("Transparenz","Transparency"),0,100,1,0,"%",false,nil,second,half)
        slider(342,"outer",L("Außenabstand","Outer spacing"),1,32,1,unit and 7 or 10," px",false,nil,second,half)
        if unit then
            slider(294,"delay",L("Verweildauer","Hold time"),0,5000,100,0," ms",false,nil,2,w)
            slider(294,"fade",L("Ausblendzeit","Fade time"),0,3000,50,250," ms",false,nil,w+21,w)
            toggle(342,L("Beim Ausblenden folgen","Follow during fade"),"sticky",false,nil,nil,2,half)
            U.choice(f,L("Ausblenden testen","Test fade"),2,384,185,28,function() U.preview(d) end)
        end
    else
        if mode=="title" then
            toggle(48,L("Symbol anzeigen","Show icon"),"unitIcon",false,function() return d.unitIcon>1 end,
                function() d.unitIcon=d.unitIcon>1 and 1 or 2 end)
            alignment(90);iconScale(133)
        end
        local y=mode=="title" and 194 or 54
        if parts then
            local names={L("Gesamter Bereich","Whole section")}
            for _,part in ipairs(parts) do names[#names+1]=U.elementLabels[part] end
            local top=mode=="title" and 180 or 49
            U.label(f,L("Textelement","Text element"),2,top+6,117)
            local selector=U.dropdown(f,122,top,227,names,function(i)
                selected=parts[i-1];changed()
            end)
            selector.field="element"
            local show=U.check(f,L("Anzeigen","Show"),361,top,104,function()
                local part=write(true)
                part.hidden=not part.hidden or nil
                if not next(part) then opt.parts[selected]=nil end
                changed()
            end)
            show.field="showElement"
            onPaint(function()
                selector.text:SetText(selected and U.elementLabels[selected] or names[1])
                show:SetShown(selected~=nil);U.active(show,not target(true).hidden)
            end)
            y=top+43
        end
        slider(y,"size",L("Schriftgröße","Text size"),9,24,1,mode=="title" and 15 or 12," px",true)
        choice(y+55,L("Stil","Style"),"style",{L("Normal","Plain"),L("Kontur","Outline"),L("Dicke Kontur","Thick outline"),"Morpheus","Skurri","Arial"},1,true)
        color(y+140,L("Textfarbe","Text color"),"textColor",true)
        textAlign(y+99,"align")
        if mode=="title" then
            local quality=U.check(f,L("Farbe nach Gegenstandsqualität","Use item quality color"),2,y+177,width-5,function()
                write(true).textColor=U.rgb(target(true).textColor) and "auto" or "FFFFFF"
                changed()
            end)
            quality.field="itemQuality"
            onPaint(function()
                quality:SetShown(kind=="item" and (not selected or selected=="name"))
                U.active(quality,not U.rgb(target(true).textColor))
            end)
        elseif parts then
            local both=U.check(f,L("Auch neben dem Händlerpreis anzeigen","Show even when the vendor price is visible"),2,y+184,width-5,function()
                opt.both=not opt.both or nil;changed()
            end)
            both.field="bothPrices"
            if parts[1]=="member" then
                choice(y+181,L("Gruppenmitglieder","On party members"),"memberMode",
                    {L("Nur fehlende Menge","Still needed by this member"),L("Fortschritt dieser Person","This member's progress"),
                    L("Gesamte Gruppe","All party members"),L("Ausblenden","Hide on party members")},1,true,
                    function() return opt.memberMode or 1 end,function(i) opt.memberMode=i end,
                    function() return not U.groups[kind] end)
                U.small(f,L("Gegenstände und Questziele zeigen alle außer dir.",
                    "Items and quest targets show everyone except you."),2,y+221,width-6)
            end
            onPaint(function()
                both:SetShown(sectionID=="price")
                U.active(both,opt.both)
            end)
        end
    end
    U.line(f,1,430,width-2,1,U.brass)
    U.choice(f,L("Abbrechen","Cancel"),1,447,108,30,function() menu.finish(false) end)
    U.choice(f,L("Standardwerte","Defaults"),118,447,132,30,function() menu.defaults() end)
    local b=U.choice(f,L("Speichern","Save"),width-116,447,115,30,function() menu.finish(true) end)
    U.active(b,true)
    function f.bind(draft,section,heading,redraw,layout,id)
        if d~=draft then selected=nil end
        d,opt,refresh,kind,sectionID=draft,section,redraw,layout,id
        title:SetText(heading)
        for _,fn in ipairs(callbacks) do fn() end
    end
    return f
end

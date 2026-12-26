local _,U=...
local L=U.L
-- 32 px tiles from the settings artwork. Content icons use game textures.
local sheet=U.media.."Sections"
local symbols={portrait=0,identity=0,caster=0,world=1,zone=1,spell=2,skill=2,item=3,price=3,party=6,questie=6,vendor=3,auction=5,
    aura=4,object=5,loot=5,quest=6,book=6,eye=7,health=8,mana=9,cost=9,spacer=10,
    divider=11,threat=12,style=13,time=14,duration=14,rank=16,school=16,slot=17,set=17,back=18}
local function glyph(tex,key)
    if key=="cast" or key=="class" then
        tex:SetTexture(U.icons[key]);tex:SetTexCoord(.07,.93,.07,.93)
    else
        local n=symbols[key] or 15
        local x,y=(n%8)/8,math.floor(n/8)/4
        tex:SetTexture(sheet);tex:SetTexCoord(x,x+1/8,y,y+1/4)
    end
end
local function optional(id)
    if id=="cast" then return _G.EasyCastForeverUI~=nil end
    if id=="threat" then return _G.EasyThreatForeverUI~=nil end
    return true
end
local function linked(db,kind) return kind=="world" and db.linkWorld end
local function visible(db,kind,id)
    if id=="questie" and not U.hasQuestie() then return false end
    if U.isSpacer(id) then return true end
    if not U.sectionName(kind,id) then return false end
    if kind=="item" and (id=="vendor" or id=="auction") then return U.auctionAddon()~=nil end
    if U.groups[kind] then return true end
    local provider=U.providers[id]
    return provider and optional(id) and (kind=="world" or db.linkWorld or provider.allowPortrait)
end
local function editorKind(kind,id)
    if not id then return U.groups[kind] and "nativeStyle" or "style" end
    if U.isSpacer(id) then return "spacer" end
    if U.groups[kind] then return id=="title" and "title" or "text" end
    if U.providers[id].fn then return "text" end
    return id
end
local fields={
    identity={"nameSize","nameStyle","levelSize","levelStyle","unitIcon","iconRight","iconScale","iconGap","classNames","showName","showLevel","showClass","showRace","showFaction","showGuild","showPvP","showOther","nameColor","levelColor","detailColor","nameAlign","levelAlign","detailAlign"},
    health={"health","barStyle","hpAmount","hpPercent","healthHeight","healthBorder","hpColor","hpAlign"},
    mana={"manaStyle","manaHeight","manaNumbers","manaPercent","manaCustom","manaBorder","manaColor","manaAlign"},
    title={"unitIcon","iconRight","iconScale","iconGap"},
    style={"enabled","side","x","y","scale","delay","fade","sticky","minWidth","border","background","transparency","outer"},
    nativeStyle={"enabled","side","x","y","scale","minWidth","border","background","transparency","outer","cursor"},
}
function U.menu(db,api,icon)
    local f=U.window(db,"settings","EasyTooltip",916,558,-458,279,icon,10)
    f:EnableMouse(true)
    U.button(f.bar,"X",880,2,26,25,function() f:Hide() end)
    local pane=U.previewPane(f)
    local tabs=CreateFrame("Frame",nil,f);tabs:SetSize(916,43);tabs:SetPoint("TOPLEFT",0,-36)
    local page=CreateFrame("Frame",nil,f);page:SetSize(470,446);page:SetPoint("TOPLEFT",18,-85)
    local general=CreateFrame("Frame",nil,f);general:SetSize(470,446);general:SetPoint("TOPLEFT",18,-85)
    local inGeneral=false
    U.decorate(page,-8,39,486,322)
    local kind,d,mode,edited,draft,editor,library,dragging,undo
    local currentList,hovered={},nil
    local offset,maxOffset,orderOffset=0,0,0
    local editors,choices,slots={},{},{}
    local function refresh()
        if U.groups[kind] then d.custom=true end
        f.paint();api.Refresh()
    end
    local function editorMode(id)
        draft=U.draft(d);edited=id;mode=editorKind(kind,id)
        if id and draft.hideSection[id] then U.addRow(draft,id) end
        if id=="party" then pane.partyExample(kind) end
        if kind=="item" and (id=="price" or id=="vendor" or id=="auction") then pane.priceExample() end
        if id then U.options(draft,id) end
        f.paint()
    end
    function f.finish(save)
        if save and draft then U.commit(d,draft);undo=nil end
        draft=nil;mode=nil;edited=nil;U.live()
        if save then refresh() else f.paint();api.Refresh() end
    end
    function f.defaults()
        if editor and editor.resetElement() then f.paint();return end
        for _,k in ipairs(fields[mode] or {}) do draft[k]=U.defaults[k] end
        if mode=="nativeStyle" then draft.scale=100;draft.minWidth=258;draft.outer=10 end
        if edited then draft.sectionOptions[edited]=mode=="spacer" and {size=8,line=false,color=1} or {} end
        f.paint()
    end
    function f.select(key)
        if draft then U.live();api.Refresh() end
        kind=key=="world" and "world" or U.groups[key] and key or "portrait"
        mode,edited,draft,dragging,undo=nil,nil,nil,nil,nil
        library=false;inGeneral=false;offset=0;f.paint()
    end
    local transfer=U.sharePanel(f,db,api)
    local restoreSimple=U.choice(f.bar,L("Bereiche einblenden","Restore sections"),167,1,181,24,function()
        U.simple=false;f.paint();api.Refresh()
    end)
    local generalTitle=L("Allgemeine Einstellungen","General settings")
    local gear=U.choice(f.bar,"",639,1,29,24,function()
        inGeneral=not inGeneral;dragging=nil;f.paint()
    end)
    gear.generalSettings=true
    U.icon(gear,"Interface\\Icons\\Trade_Engineering",4,2,20,true)
    U.tip(gear,generalTitle,L("Für alle Tooltips.","Applies to all tooltips."))
    U.banner(general,0,2,325,35)
    U.label(general,generalTitle,10,13,303,U.gold,nil,"CENTER")
    local back=U.choice(general,L("Zurück","Back"),338,6,131,28,function()
        inGeneral=false;f.paint()
    end,sheet)
    glyph(back.emblem,"back")
    local mini=U.check(general,L("Minimap-Symbol","Minimap icon"),6,55,450,function()
        db.mini=not db.mini;U.minimap();f.paint()
    end)
    U.small(general,L("Mit /ett öffnest du die Einstellungen auch ohne Symbol.",
        "You can always open settings with /ett."),34,85,425)
    local export=U.button(f.bar,L("Export","Export"),677,1,93,24,function() transfer.open(false) end)
    local import=U.button(f.bar,L("Import","Import"),775,1,93,24,function() transfer.open(true) end)
    local x=18
    for i,k in ipairs(U.types) do
        local w=({136,134,176,124,151,137})[i]
        choices[k]=U.choice(tabs,U.names[k],x,2,w,32,function() f.select(k) end,sheet)
        glyph(choices[k].emblem,k)
        x=x+w+4
    end
    U.line(tabs,18,40,879,1,U.brass)
    U.banner(page,0,2,325,35)
    local heading=U.label(page,"",10,13,303,U.gold,nil,"CENTER")
    local lib=U.choice(page,"",0,6,131,28,function()
        if library then offset=orderOffset else orderOffset=offset;offset=0 end
        library=not library;dragging=nil;f.paint()
    end,sheet)
    U.active(lib,true)
    local useUnit=U.check(page,L("Einstellungen der Porträts verwenden","Use unit frame settings"),1,42,455,function()
        U.toggleWorld();undo=nil;offset=0;f.paint();api.Refresh()
    end)
    local style=U.choice(page,L("Stil & Position","Style & position"),1,397,155,30,function() editorMode() end,sheet)
    glyph(style.emblem,"style")
    local prices={}
    for i,id in ipairs({"vendor","auction"}) do
        local b=U.choice(page,"",162+(i-1)*155,397,152,30,function() editorMode(id) end,sheet)
        glyph(b.emblem,id);b.priceEditor=id;prices[id]=b
    end
    local hint=U.small(page,"",2,374,343)
    local restore=U.choice(page,L("Rückgängig","Undo"),0,360,114,27,function()
        if undo then
            U.commit(d,undo)
            if U.groups[kind] then d.custom=undo.custom end
            undo=nil;f.paint();api.Refresh()
        end
    end)
    local scrollBox=CreateFrame("Frame",nil,page);scrollBox:SetPoint("TOPLEFT",0,-40);scrollBox:SetSize(463,317)
    local function scroll(n)
        local at=math.max(0,math.min(maxOffset,n))
        if at~=offset then offset=at;f.paint() end
    end
    scrollBox:EnableMouseWheel(true);scrollBox:SetScript("OnMouseWheel",function(_,v) scroll(offset-v) end)
    local rail=U.scrollBar(page,460,79,273,scroll)
    local function reposition(b,x,y)
        b:ClearAllPoints();b:SetPoint("TOPLEFT",x,-y)
    end
    local function move(from,to)
        if not from or not to or from==to or linked(db,kind) then return end
        local order=d.sectionOrder
        local a,b
        for i,k in ipairs(order) do
            if from==k then a=i end
            if to==k then b=i end
        end
        if a and b then
            table.remove(order,a);table.insert(order,b,from)
            for i,id in ipairs(currentList) do
                if id==to then offset=math.max(i-7,math.min(i-1,offset));break end
            end
            undo=nil;refresh()
        end
    end
    local function setRow(slot)
        local id=slot.id
        if not id or linked(db,kind) then return end
        if library then
            local before,seen
            if id=="spacer" then
                for i,key in ipairs(d.sectionOrder) do
                    if visible(db,kind,key) and not d.hideSection[key] and not U.isSpacer(key) then
                        if seen then before=i end
                        seen=true
                    end
                end
            end
            local added=U.addRow(d,id,before)
            library=false;offset=0;undo=nil
            local index=0
            for _,key in ipairs(d.sectionOrder) do
                if visible(db,kind,key) and not d.hideSection[key] then index=index+1 end
                if key==added then break end
            end
            offset=math.max(0,index-7);refresh()
        else editorMode(id) end
    end
    local function stepRow(slot,delta)
        if library or linked(db,kind) then return end
        move(slot.id,currentList[slot.index+delta])
    end
    local function dropTarget()
        for _,dest in ipairs(slots) do
            if dest.id and dest.frame:IsShown() and (dest.frame:IsMouseOver() or dest.handle:IsMouseOver()) then return dest end
        end
    end
    local function finishDrag()
        if not dragging then return end
        local source=dragging;dragging=nil
        local target=dropTarget()
        if hovered then hovered.target:Hide();hovered=nil end
        if target and f:IsVisible() then move(source,target.id) end
        f.paint()
    end
    for i=1,7 do
        local s={};slots[i]=s
        local row=CreateFrame("Frame",nil,scrollBox)
        row:SetPoint("TOPLEFT",0,0);row:SetSize(450,37);s.frame=row
        U.skin(row,{.32,.26,.17},{.075,.066,.055,.95})
        local stripe=U.stripe(row);stripe:SetShown(i%2==1)
        s.target=U.fill(row,{1,.74,.18,.22},"BORDER");s.target:Hide()
        local handle=CreateFrame("Button",nil,row)
        handle:SetPoint("TOPLEFT",2,-1);handle:SetSize(31,35);s.handle=handle
        U.fill(handle,{1,.82,.39,.12},"HIGHLIGHT")
        for j=0,2 do U.line(handle,8,11+j*5,15,2,{.76,.58,.34}) end
        handle:EnableMouse(true);handle:RegisterForDrag("LeftButton")
        local function start(_,button)
            if (button and button~="LeftButton") or linked(db,kind) or library or dragging then return end
            dragging=s.id;row:SetAlpha(.55)
        end
        handle:SetScript("OnMouseDown",start)
        handle:SetScript("OnDragStart",start)
        handle:SetScript("OnMouseUp",finishDrag)
        handle:SetScript("OnDragStop",finishDrag)
        s.up=U.arrow(row,true,0,6,function() stepRow(s,-1) end)
        s.down=U.arrow(row,false,0,6,function() stepRow(s,1) end)
        s.icon=U.icon(row,nil,37,7,23,true)
        s.name=U.label(row,"",71,11,220,U.ivory)
        s.edit=U.choice(row,"",0,5,85,27,function() setRow(s) end)
        s.x=U.choice(row,"X",0,5,32,27,function()
            if not s.id or linked(db,kind) or library then return end
            undo=U.draft(d);undo.custom=d.custom;U.removeRow(d,s.id);refresh()
        end)
        U.color(s.x.edge,{.49,.27,.19});U.color(s.x.inside,{.16,.085,.066})
        s.x.text:SetTextColor(1,.76,.64)
        U.tip(s.x,L("Entfernen","Remove"),L("Diesen Bereich aus dem Layout entfernen.","Remove this section from the layout."))
        s.added=U.small(row,L("Hinzugefügt","Added"),0,12,105,U.green,"RIGHT")
    end
    local function fillList(w)
        local locked=linked(db,kind)
        local list,added={},{}
        if library then list[1]="spacer" end
        for _,id in ipairs(d.sectionOrder) do
            if visible(db,kind,id) then
                if library and not U.isSpacer(id) then
                    local t=d.hideSection[id] and list or added
                    t[#t+1]=id
                elseif not library and not d.hideSection[id] then list[#list+1]=id end
            end
        end
        for _,id in ipairs(added) do list[#list+1]=id end
        currentList=list
        maxOffset=math.max(0,#list-7);offset=math.max(0,math.min(maxOffset,offset))
        local world=kind=="world" and not library
        local y=world and 75 or 46
        local step=world and 40 or 44
        reposition(scrollBox,0,y);scrollBox:SetSize(w,7*step)
        rail.place(w-15,y,7*step-3);rail.sync(offset,maxOffset)
        local width=w-(maxOffset>0 and 25 or 0)
        for i,s in ipairs(slots) do
            local id=list[i+offset]
            s.id=id;s.index=i+offset;s.frame:SetShown(id~=nil);s.frame:SetAlpha(dragging==id and id and .55 or 1)
            if id then
                local spacer=U.isSpacer(id) or id=="spacer"
                local line=spacer and d.sectionOptions[id] and d.sectionOptions[id].line
                local title=U.sectionName(kind,id)
                local installed=library and not spacer and not d.hideSection[id]
                local drag=not library and not locked
                local left=drag and 37 or 12
                s.frame:SetWidth(width);reposition(s.frame,0,(i-1)*step)
                s.handle:SetShown(drag);s.handle.dragSection=id
                reposition(s.icon,left,7)
                glyph(s.icon,spacer and (line and "divider" or "spacer") or id=="title" and kind or id)
                local suffix=line and d.sectionOptions[id].ornament and L("  ·  Ornament","  ·  Ornate") or line and L("  ·  Trennlinie","  ·  Divider") or library and spacer and L("  ·  Mehrfach","  ·  Repeatable") or ""
                local provider=not U.groups[kind] and U.providers[id]
                if provider and not provider.allowPortrait and kind=="portrait" then suffix=L("  ·  Welt","  ·  World only") end
                s.name:SetText(title..suffix);s.name:SetWidth(width-left-(drag and 216 or 150));reposition(s.name,left+32,11)
                s.edit:SetShown(not locked and not installed);s.edit.sectionID=id
                s.up:SetShown(drag and s.index>1);s.down:SetShown(drag and s.index<#list)
                s.up.upSection=id;s.down.downSection=id
                reposition(s.up,width-175,6);reposition(s.down,width-148,6)
                s.edit:SetWidth(library and 85 or 71);s.edit.text:SetWidth(library and 83 or 69)
                reposition(s.edit,width-(library and 96 or 117),5)
                s.edit.text:SetText(library and L("+ Dazu","+ Add") or L("Ändern","Edit"))
                U.tip(s.edit,title,spacer and L("Leerraum oder Trennlinie.","Blank space or a divider.") or provider and provider.help or L("Einstellungen für diesen Bereich.","Settings for this section."))
                s.x:SetShown(drag);s.x.removeSection=id;reposition(s.x,width-41,5)
                s.added:SetShown(installed);reposition(s.added,width-118,12)
            end
        end
        hint:SetText(locked and L("Zum Anpassen Häkchen entfernen.","Uncheck to customize world units separately.")
            or library and L("Nur Abstand ist mehrfach verfügbar.","Only Spacer can be added more than once.")
            or #list==0 and L("Bereiche in der Bibliothek auswählen.","Choose sections from the Library.")
            or undo and L("Bereich entfernt.","Section removed.")
            or L("Zum Sortieren am Griff links ziehen.","Drag the handles to reorder."))
    end
    function f.paint()
        if not kind then return end
        d=U.saved(kind)
        local locked=linked(db,kind)
        local w=470
        local showing=not mode
        tabs:SetShown(showing and not library);page:SetShown(showing and not inGeneral)
        general:SetShown(showing and inGeneral);U.active(mini,db.mini)
        gear:SetShown(showing and not library);U.active(gear,inGeneral)
        restoreSimple:SetShown(U.simple)
        export:SetShown(showing);import:SetShown(showing)
        if draft then
            if U.groups[kind] then draft.custom=true end
            U.live(d,draft)
        end
        local parts=mode and U.elements(kind,edited)
        local key=mode and mode..w..(parts and table.concat(parts,"_") or "")
        if editor and editors[key]~=editor then editor:Hide();editor=nil end
        if mode then
            if not editors[key] then editors[key]=U.editor(f,mode,w,parts) end
            editor=editors[key]
            editor:Show()
            local label=edited and U.sectionName(kind,edited) or L("Stil & Position","Style & position")
            editor.bind(draft,edited and draft.sectionOptions[edited],U.names[kind].."  /  "..label,f.paint,kind,edited)
        else
            for k,b in pairs(choices) do U.active(b,kind==k and not inGeneral) end
            heading:SetText(library and U.names[kind].."  /  "..L("Bibliothek","Library") or L("Reihenfolge","Section order"))
            lib:SetShown(not locked);reposition(lib,w-132,6)
            glyph(lib.emblem,library and "back" or "book")
            lib.text:SetText(library and L("Zurück","Back to order") or L("Bibliothek","Library"))
            useUnit:SetShown(kind=="world" and not library);U.active(useUnit,db.linkWorld)
            style:SetShown(not locked and not library)
            for id,b in pairs(prices) do
                local active=kind=="item" and not library and U.auctionAddon()
                b:SetShown(not not active)
                if active then
                    local title=id=="vendor" and L("Händlerpreis","Vendor price") or L("Auktionspreis","Auction price")
                    b.text:SetText((d.hideSection[id] and "+ " or "")..title)
                    U.tip(b,U.sectionName(kind,id),L("Bezeichnung, Stapelgröße und Betrag bearbeiten.","Edit the label, stack count and amount."))
                end
            end
            restore:SetShown(not library and undo~=nil and not locked);reposition(restore,w-115,364)
            fillList(w)
        end
        local provider=edited and not U.groups[kind] and U.providers[edited]
        local worldOnly=provider and not provider.allowPortrait and db.linkWorld
        pane.paint(worldOnly and "world" or kind,draft or d,db,mode)
        if draft then api.Refresh() end
    end
    f:HookScript("OnUpdate",function()
        if not dragging then return end
        if not IsMouseButtonDown("LeftButton") then finishDrag();return end
        local target=dropTarget()
        if target~=hovered then
            if hovered then hovered.target:Hide() end
            hovered=target
            if hovered and hovered.id~=dragging then hovered.target:Show() end
        end
    end)
    f:HookScript("OnHide",function()
        dragging=nil;transfer:Hide()
        if hovered then hovered.target:Hide();hovered=nil end
        if draft then draft=nil;mode=nil;U.live();api.Refresh() end
    end)
    U.refreshMenu=function() if f:IsShown() then f.paint() end end
    return f
end

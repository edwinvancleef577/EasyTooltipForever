local _,U=...
local L=U.L
local examples={
    portrait={L("Gruppenmitglied","Party member"),L("Begleiter","Pet")},
    world={L("Zauberwirker","Hostile caster"),L("Questziel","Quest target"),L("Gruppenmitglied","Party member")},
    spell={L("Heilzauber","Healing spell"),L("Angriff","Attack ability")},
    item={L("Ausrüstung","Equipment"),L("Langer Gegenstand","Long item"),L("Questgegenstand","Quest item"),L("Trankstapel","Potion stack")},
    aura={"Buff","Debuff"},
    object={L("Erzvorkommen","Mining node"),L("Schatztruhe","Treasure chest")}
}
local function example(kind,alt,stack,questItem)
    local rows={}
    local function add(id,text,color,right)
        rows[id]=rows[id] or {}
        table.insert(rows[id],{text=text,color=color,right=right})
    end
    if kind=="spell" then
        add("title",alt and L("Schildstoß","Shield strike") or L("Morgenlicht","Dawnlight"),nil,L("Rang 1","Rank 1"))
        add("cost",alt and L("10 Wut","10 Rage") or "65 Mana",nil,alt and L("Nahkampf","Melee") or L("40 Meter","40 yd range"))
        add("time",alt and L("Sofort","Instant") or L("1,5 Sek. Zauberzeit","1.5 sec cast"),nil,alt and L("6 Sek. Abklingzeit","6 sec cooldown") or nil)
        add("effect",alt and L("Unterbricht den Gegner.","Interrupts the target.") or L("Heilt das Ziel um 113 bis 145.","Restores 113 to 145 health."),U.gold)
        add("school",alt and L("Körperlich","Physical") or L("Heilig","Holy"),U.gold)
    elseif kind=="item" and questItem then
        add("title",L("Wolfsfell","Wolf Pelt"))
        add("effect",L("Questgegenstand","Quest item"),U.gold)
        add("effect",L("Wolfsjagd   2/8","Wolf hunt   2/8"))
        add("party","Mira   3/8\nRyn   6/8")
    elseif kind=="item" and stack then
        add("title",L("Hurtigkeitstrank","Swiftness Potion"),{1,1,1})
        add("effect",L("Benutzen: Erhöht das Bewegungstempo 15 Sek. lang um 50 %.","Use: Increases run speed by 50% for 15 sec."),U.green)
        add("requires",L("Benötigt Stufe 5","Requires Level 5"))
        if U.auctionAddon() then
            add("vendor",L("Händler","Vendor").." |cff79abffx2|r",U.gold,"50c")
            add("auction",L("Auktion","Auction").." |cff79abffx2|r",U.gold,"88s 00c")
        end
        add("price",L("Verkaufspreis","Sell price"),U.gold,"50c")
    elseif kind=="item" then
        add("title",alt and L("Sternenpanzer","Starfall Battlemail") or L("Handschuhe des Tals","Gloves of the Vale"),{.8,.58,1})
        add("slot",alt and L("Brust","Chest") or L("Hände","Hands"),nil,alt and L("Platte","Plate") or L("Leder","Leather"))
        add("slot",alt and L("426 Rüstung","426 Armor") or L("54 Rüstung","54 Armor"))
        add("stats",L("+6 Beweglichkeit","+6 Agility"));add("stats",L("+4 Ausdauer","+4 Stamina"))
        if alt then
            add("stats",L("+11 Intelligenz","+11 Intellect"))
            add("stats",L("+8 Willenskraft","+8 Spirit"))
            add("stats",L("+14 Ausdauer","+14 Stamina"))
            add("stats",L("+18 Stärke","+18 Strength"))
            add("stats",L("+11 Verteidigung","+11 Defense"))
            add("stats",L("Roter Sockel","Red socket"),U.red)
            add("stats",L("Blauer Sockel","Blue socket"),{.44,.68,1})
            add("stats",L("Sockelbonus · +4 Stärke","Socket bonus · +4 Strength"))
            add("effect",L("Anlegen: Erhöht die Blockchance um 2 %.","Equip: Increases your chance to block by 2%."),U.green)
            add("effect",L("Benutzen: Absorbiert 10 Sekunden lang bis zu 500 Schaden.","Use: Absorbs up to 500 damage for 10 seconds."),U.green)
            add("set",L("Gewänder des Tals","Vestments of the Vale"),U.gold)
            add("set",L("2 Teile · +10 Ausdauer","2 pieces · +10 Stamina"))
            add("set",L("4 Teile · +8 Beweglichkeit","4 pieces · +8 Agility"))
            add("flavor",L("Im Morgenlicht geschmiedet.","Forged at dawn."),U.gold)
        end
        add("requires",alt and L("Benötigt Stufe 60","Requires level 60") or L("Benötigt Stufe 21","Requires level 21"))
        add("effect",L("Anlegen: Erhöht die Ausweichchance.","Equip: Improves your chance to dodge."),U.green)
        if U.auctionAddon() then
            add("vendor",L("Händler","Vendor"),U.gold,"12s 50c")
            add("auction",L("Auktion","Auction"),U.gold,"28s 20c")
        end
        add("price",L("Verkaufspreis","Sell price"),U.gold,"12s 50c")
    elseif kind=="aura" then
        add("title",alt and L("Frostbiss","Frostbite") or L("Lichtschild","Bright Ward"),alt and U.red or U.green)
        add("effect",alt and L("Bewegung um 30 % verringert.","Movement speed reduced by 30%.") or L("Absorbiert 90 Schaden.","Absorbs the next 90 damage."))
        add("duration",alt and L("8 Sek. verbleibend","8 seconds remaining") or L("4 Min. verbleibend","4 minutes remaining"),U.gold)
        add("caster",L("Gewirkt von Mira","Cast by Mira"),U.quiet)
    else
        add("title",alt and L("Alte Truhe","Weathered Chest") or L("Kupferader","Copper Vein"),U.gold)
        if alt then add("quest",L("Vorräte sammeln · 2/5","Gather supplies · 2/5"))
        else add("skill",L("Benötigt Bergbau (1)","Requires Mining (1)"),U.green) end
        add("effect",L("Rechtsklick zum Benutzen","Right-click to interact"))
        add("party","Mira   3/8\nRyn   6/8")
        add("zone",L("Rotkammgebirge","Redridge Mountains"),U.quiet)
    end
    if (kind=="object" or kind=="item" and not questItem) and U.hasQuestie() then
        add("questie",L("[21] Vorräte sammeln","[21] Gathering supplies"),U.gold)
        add("questie",L("   2/5 Kisten","   2/5 Crates"))
    end
    return rows
end

local function unitRows(card)
    local rows={identity=U.sampleIdentity(card),health=U.healthBar(card),mana=U.manaBar(card),cast=U.sampleCast(card)}
    local threat=CreateFrame("Frame",nil,card);rows.threat=threat;threat:SetSize(220,23)
    U.fill(threat,{.41,.2,.08})
    U.label(threat,"Mira",7,4,91);U.small(threat,"78.0%   10.3k",106,5,107,U.ivory,"RIGHT")
    return rows
end
local sampleText={questie=L("[21] Wolfsjagd\n   2/5 Wölfe","[21] Wolf hunt\n   2/5 Wolves"),party="Mira   3/8\nRyn   6/8",rank=L("Selten","Rare"),quest=L("Aktive Quest","Active quest"),
    class=L("Wolf · Zähmbar","Wolf · Tameable"),loot=L("Beute · Wolfspelz","Loot · Wolf pelt")}
local function renderUnits(card,kind,d,index,simple,scale)
    local rows=card.rows
    local portrait=kind=="portrait"
    local w=card:GetWidth()*scale-2*d.outer
    local y,last=d.outer,nil
    card.outer=d.outer/scale
    U.resetCard(card)
    local player=portrait and index==1 or kind=="world" and index==3
    local friendly=portrait or player
    U.sampleLook(card,rows.identity.name,d,player)
    card.native:SetWidth(card:GetWidth())
    card.native:SetShown(not d.enabled or (d.health==2 and not d.hideSection.health))
    rows.cast.render(friendly,d.sectionOptions.cast,w)
    for _,row in pairs(rows) do row:Hide() end
    for i,id in ipairs(d.sectionOrder) do
        local p=U.providers[id]
        local mode=id=="party" and player and ((d.sectionOptions.party or {}).memberMode or 1)
        if p and not d.hideSection[id] and (not friendly or p.allowPortrait) and (id~="questie" or U.hasQuestie())
            and (id~="party" or (mode~=4 and (player or not portrait))) then
            local row,h=rows[id]
            if id=="identity" then h=row.render(d,player,w/scale)*scale
            elseif d.enabled then
                if id=="health" then row:SetWidth(w);h=U.sampleHealth(row,d)
                elseif not simple then
                    if id=="mana" and index~=2 then row:SetWidth(w);h=U.sampleMana(row,d)
                    elseif id=="cast" and _G.EasyCastForeverUI then h=row:GetHeight()
                    elseif id=="threat" and _G.EasyThreatForeverUI then
                        local size=tonumber(d.sectionOptions.threat and d.sectionOptions.threat.size) or 0
                        local et=_G.EasyThreatForeverUI
                        h=size>0 and math.max(16,math.min(34,size)) or et.SampleHeight and et.SampleHeight() or 23
                        row:SetSize(w,h)
                    elseif p.fn then
                        if not row then
                            row=CreateFrame("Frame",nil,card);rows[id]=row
                            row.label=U.small(row,sampleText[id] or p.example or p.title,0,1,w,p.color)
                            row.label:SetWordWrap(false)
                        end
                        local parts
                        local text=sampleText[id] or p.example or p.title
                        if mode then
                            text=L("Wolfsjagd","Wolf hunt").."\n"..(mode==1 and L("Mira  noch 5 Felle","Mira  5 pelts left") or mode==2 and "Mira  3/8" or sampleText.party)
                        end
                        row.label:SetText(text)
                        if id=="party" or id=="questie" then
                            parts=U.progressRows(id,text,d.sectionOptions[id])
                            if parts or row.parts then U.paintProgress(row,parts,p.color) end
                        end
                        row.label:SetShown(not parts)
                        h=U.textStyle(row.label,d.sectionOptions[id],12)+4
                        if parts then h=parts.height
                        elseif id=="party" or id=="questie" then h=h*(1+select(2,text:gsub("\n",""))) end
                        row.label:SetTextColor(unpack(U.rgb(d.sectionOptions[id] and d.sectionOptions[id].textColor,p.color)))
                        row:SetSize(w,h);row.label:SetWidth(w)
                    end
                end
            end
            if h and h>0 then
                y=U.gap(d,last,i,y,function(at,color,fancy) card.drawRule(at/scale,color,fancy) end);last=i
                local ratio=id=="identity" and scale or 1
                row:SetScale(ratio/scale)
                row:ClearAllPoints();row:SetPoint("TOPLEFT",d.outer/ratio,(-y-(row.pad or 0))/ratio);row:Show()
                y=y+h
            end
        end
    end
    card:SetHeight((y+d.outer)/scale)
    return last~=nil
end
function U.previewPane(menu)
    local pane=CreateFrame("Frame",nil,menu)
    pane:SetPoint("TOPLEFT",504,-83);pane:SetSize(394,458)
    U.line(pane,0,4,1,434,U.brass)
    U.banner(pane,12,4,156,34)
    U.label(pane,L("Vorschau","Preview"),15,14,150,U.gold,nil,"CENTER")
    local box=U.inset(pane,12,49,382,365)
    U.decorate(box,0,0,382,365)
    local viewport=CreateFrame("ScrollFrame",nil,box)
    local vw,vh=343,331
    viewport:SetPoint("TOPLEFT",10,-10);viewport:SetSize(vw,vh)
    local child=CreateFrame("Frame",nil,viewport)
    child:SetSize(vw,vh);viewport:SetScrollChild(child)
    local unit=U.sampleCard(child,0,0,242,100);unit.rows=unitRows(unit)
    local other=U.sampleCard(child,0,0,242,100)
    local cursor=U.icon(child,"Interface\\Cursor\\Point",0,0,22)
    local empty=U.small(child,L("Keine sichtbaren Bereiche","No visible sections"),1,146,vw-2,U.quiet,"CENTER")
    local note=U.small(pane,"",14,427,380,U.quiet,"CENTER")
    local selection,limit,offset,lastKind={},0,0,nil
    local rail
    local function scroll(n)
        offset=math.max(0,math.min(limit,n));viewport:SetVerticalScroll(offset)
        rail.sync(offset,limit)
    end
    rail=U.scrollBar(box,358,10,332,scroll,vh,32)
    local horizontal=CreateFrame("Slider",nil,box)
    horizontal:SetOrientation("HORIZONTAL");horizontal:SetSize(vw,13);horizontal:SetPoint("TOPLEFT",10,-344)
    U.line(horizontal,0,5,vw,3,U.brass)
    local thumb=horizontal:CreateTexture(nil,"OVERLAY");thumb:SetSize(30,9);U.color(thumb,U.gold);horizontal:SetThumbTexture(thumb)
    horizontal:SetScript("OnValueChanged",function(_,v) viewport:SetHorizontalScroll(v) end)
    local xMax=0
    viewport:EnableMouseWheel(true);viewport:SetScript("OnMouseWheel",function(_,delta)
        if xMax>0 and (limit==0 or IsShiftKeyDown()) then
            local current=viewport.GetHorizontalScroll and viewport:GetHorizontalScroll() or 0
            horizontal:SetValue(math.max(0,math.min(xMax,current-delta*36)))
        else scroll(offset-delta*36) end
    end)
    local cycle=U.choice(pane,"",176,7,217,28,function(_,button)
        local step=button=="RightButton" and -1 or 1
        selection[lastKind]=((selection[lastKind] or 1)-1+step)%#examples[lastKind]+1
        offset=0;menu.paint()
    end)
    cycle:RegisterForClicks("LeftButtonUp","RightButtonUp")
    U.tip(cycle,L("Beispiel wechseln","Change example"),
        L("Linksklick vor, Rechtsklick zurück.","Left-click for the next example. Right-click for the previous one."))
    function pane.partyExample(kind)
        selection[kind]=(kind=="world" or kind=="item") and 3 or 1
        offset=0
    end
    function pane.priceExample()
        if selection.item==3 then selection.item=4;offset=0 end
    end
    function pane.paint(kind,d,db,mode)
        if kind~=lastKind then offset=0;lastKind=kind end
        local index=selection[kind] or 1
        cycle.text:SetText("<   "..examples[kind][index].."   >")
        local unitView=not U.groups[kind]
        local card=unitView and unit or other
        unit:Hide();other:Hide()
        local scale=d.enabled and d.scale/100 or 1
        local w=math.max(180,d.minWidth)
        local shown
        if unitView then
            scale=scale*U.unitPreviewScale(kind)
            -- Native text is scaled by GameTooltip. Sibling bars are in
            -- UIParent units, as in Anchor.place, even at 70% tooltip size.
            local min=math.max(176*scale,d.minWidth,164+2*d.outer)
            if not U.simple and not d.hideSection.cast and EasyCastForeverUI then min=math.max(min,204+2*d.outer) end
            if kind=="world" and index~=3 and not U.simple and not d.hideSection.threat and EasyThreatForeverUI then
                min=math.max(min,(EasyThreatForeverUI.MinWidth and EasyThreatForeverUI.MinWidth() or 204)+2*d.outer)
            end
            w=min/scale;unit:SetWidth(w)
            shown=renderUnits(card,kind,d,index,U.simple,scale)
        else
            w=math.max(242,w)
            shown=U.renderContent(card,d,kind,example(kind,index==2,index==4,index==3),U.icons[kind],w)
        end
        empty:SetShown(not shown)
        card:SetScale(scale);card:ClearAllPoints()
        local ww,hh=w*scale,card:GetHeight()*scale
        local at=shown and d.enabled and (mode=="style" or mode=="nativeStyle" and d.cursor)
        local right,above=d.side==0 or d.side==1 or d.side==3,d.side<=2
        local gx,gy=at and d.x or 0,at and d.y or 0
        local cw,ch=math.max(vw,ww+16+math.max(0,gx)),math.max(vh,hh+16+math.max(0,gy))
        local left,top=(cw-ww)/2,(ch-hh)/2
        if at then
            left=math.max(6,math.min(cw-ww-6,left+(right and gx or -gx)*.5))
            top=math.max(6,math.min(ch-hh-6,top+(above and -gy or gy)*.5))
            cursor:ClearAllPoints();cursor:SetPoint("TOPLEFT",right and left-gx or left+ww+gx,-(above and top+hh+gy or top-gy))
        end
        cursor:SetShown(at)
        card:SetPoint("TOPLEFT",child,"TOPLEFT",left/scale,-top/scale)
        card:SetShown(shown);child:SetSize(cw,ch)
        xMax=math.ceil(cw-vw);limit=math.ceil(ch-vh)
        horizontal:SetShown(xMax>0);horizontal:SetMinMaxValues(0,math.max(1,xMax))
        horizontal:SetValue(at and right and xMax or 0)
        scroll(at and not above and limit or offset)
        note:SetText((d.enabled and d.scale or 100).."%   ·   "..(unitView and db.linkWorld and L("Gemeinsames Layout","Shared unit layout") or L("Beispieldaten","Sample data")))
    end
    return pane
end

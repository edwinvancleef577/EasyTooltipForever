local _,U=...
local L=U.L
function U.rgb(hex,auto)
    if type(hex)~="string" or not hex:match("^%x%x%x%x%x%x$") then return auto end
    return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5),16)/255}
end
-- Both numeric and named WoW color escapes override SetTextColor.
-- Leave inline icons, links and coin textures intact.
function U.withoutColor(s)
    return (s:gsub("|cn[%w_]+:",""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))
end
-- The editor is a fullscreen dialog. Keep the shared picker above it
-- only while one of our swatches is open.
local pickerOwner,originalStrata,hookedPicker
local function showPicker(owner,options)
    local picker=ColorPickerFrame
    if not picker or not picker.SetupColorPickerAndShow then return end
    if not hookedPicker and picker.HookScript then
        hookedPicker=true
        picker:HookScript("OnHide",function()
            if originalStrata and picker:GetFrameStrata()=="TOOLTIP" then picker:SetFrameStrata(originalStrata) end
            pickerOwner,originalStrata=nil,nil
        end)
    end
    picker:SetupColorPickerAndShow(options)
    if hookedPicker and picker.GetFrameStrata and picker:IsShown() then
        pickerOwner=owner
        originalStrata=originalStrata or picker:GetFrameStrata()
        picker:SetFrameStrata("TOOLTIP")
    end
end
function U.colorControl(parent,label,x,y,w,change)
    local f=CreateFrame("Frame",nil,parent)
    f:SetPoint("TOPLEFT",x,-y);f:SetSize(w,26)
    local current,ink,automatic
    U.label(f,label,1,6,w-114)
    local swatch=U.choice(f,"",w-110,0,31,25,function()
        if not ColorPickerFrame or not ColorPickerFrame.SetupColorPickerAndShow then return end
        local c=ink
        local original,originalMode=current,automatic
        local function apply()
            if not f:IsVisible() then return end
            local r,g,b=ColorPickerFrame:GetColorRGB()
            change(("%02X%02X%02X"):format(math.floor(255*r+.5),math.floor(255*g+.5),math.floor(255*b+.5)))
        end
        showPicker(f,{r=c[1],g=c[2],b=c[3],swatchFunc=apply,
            cancelFunc=function() if f:IsVisible() then change(original,originalMode) end end})
    end)
    f:SetScript("OnHide",function() if pickerOwner==f then ColorPickerFrame:Hide() end end)
    U.tip(swatch,label,L("Farbe wählen oder rechts sechs Hex-Zeichen eingeben.","Choose a color or enter a six-digit hex value."))
    local chip=U.line(swatch,5,4,21,17,U.ivory)
    local edit=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
    edit:SetPoint("TOPLEFT",w-67,-1);edit:SetSize(63,23);edit:SetMaxLetters(6);edit:SetAutoFocus(false)
    edit:SetScript("OnTextChanged",function(self,userInput)
        if not userInput or not f:IsVisible() then return end
        local text=self:GetText()
        if U.rgb(text) and text:upper()~=current then change(text:upper()) end
    end)
    edit:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    edit:SetScript("OnEscapePressed",function(self) self:SetText(current=="auto" and "" or current);self:ClearFocus() end)
    edit:SetScript("OnEditFocusLost",function(self)
        if not f:IsVisible() then return end
        local text=self:GetText() or ""
        if U.rgb(text) and text:upper()~=current then change(text:upper())
        else self:SetText(current=="auto" and "" or current) end
    end)
    function f.paint(hex,fallback,mode)
        current=hex or "auto"
        automatic=mode
        ink=U.rgb(current,fallback or {1,1,1})
        U.color(chip,ink)
        local value=current=="auto" and "" or current
        if edit:GetText()~=value then edit:SetText(value) end
    end
    return f
end
local function atlas(tex,name)
    if not tex.SetAtlas or not C_Texture or not C_Texture.GetAtlasInfo or not C_Texture.GetAtlasInfo(name) then return false end
    return pcall(tex.SetAtlas,tex,name,false)
end
function U.arrow(p,up,x,y,fn)
    local b=CreateFrame("Button",nil,p)
    b:SetSize(24,25);b:SetPoint("TOPLEFT",x,-y);b:SetScript("OnClick",fn)
    local a=b:CreateTexture(nil,"ARTWORK")
    a:SetSize(16,12);a:SetPoint("CENTER")
    if not atlas(a,"minimal-scrollbar-arrow-"..(up and "top" or "bottom")) then
        a:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-Scroll"..(up and "Up" or "Down").."-Up")
        a:SetSize(21,21)
    end
    U.fill(b,{1,.81,.41,.15},"HIGHLIGHT")
    U.tip(b,up and L("Hoch","Move up") or L("Runter","Move down"),L("Um eine Zeile verschieben.","Move this section one row."))
    return b
end
-- MinimalScrollBar owns its own thumb, steppers and press-and-hold repeat.
function U.scrollBar(parent,x,y,height,changed,page,step)
    local ignore,limit
    local mix=ScrollBarMixin
    if mix and mix.Event and mix.Event.OnScroll then
        local ok,bar=pcall(CreateFrame,"EventFrame",nil,parent,"MinimalScrollBar")
        if ok and bar and bar.Init and bar.RegisterCallback and bar.SetScrollPercentage then
            function bar.place(a,b,h)
                bar:ClearAllPoints();bar:SetPoint("TOPLEFT",a+3,-b);bar:SetHeight(h)
            end
            bar.place(x,y,height)
            bar:RegisterCallback(mix.Event.OnScroll,function(_,pct)
                if not ignore and limit and limit>0 then changed(math.floor((pct or bar:GetScrollPercentage())*limit+.5)) end
            end,bar)
            function bar.sync(n,max)
                ignore=true
                if max~=limit then
                    limit=max
                    bar:Init((page or 7)/((page or 7)+max),math.min(1,(step or 1)/math.max(1,max)))
                end
                bar:SetShown(max>0)
                if max>0 then bar:SetScrollPercentage(n/max,true) end
                ignore=false
            end
            bar:Hide();return bar
        elseif ok and bar then bar:Hide() end
    end
    local rail=CreateFrame("Slider",nil,parent)
    rail:SetPoint("TOPLEFT",x,-y);rail:SetSize(14,height)
    rail:SetOrientation("VERTICAL");rail:SetValueStep(1);rail:EnableMouse(true)
    local track=U.line(rail,5,0,4,height,U.brass,"BACKGROUND")
    local thumb=rail:CreateTexture(nil,"OVERLAY")
    thumb:SetSize(10,30);U.color(thumb,U.gold);rail:SetThumbTexture(thumb)
    local value=0
    local up=U.arrow(parent,true,x-5,y,function() changed(value-(step or 1)) end)
    local down=U.arrow(parent,false,x-5,y+height-25,function() changed(value+(step or 1)) end)
    function rail.place(a,b,h)
        up:ClearAllPoints();up:SetPoint("TOPLEFT",a-5,-b)
        down:ClearAllPoints();down:SetPoint("TOPLEFT",a-5,-b-h+25)
        rail:ClearAllPoints();rail:SetPoint("TOPLEFT",a,-b-26);rail:SetHeight(h-52)
        track:SetHeight(h-52)
    end
    rail.place(x,y,height)
    function rail.sync(n,max)
        ignore=true;value=n
        up:SetShown(max>0);down:SetShown(max>0);rail:SetShown(max>0)
        rail:SetMinMaxValues(0,math.max(1,max));rail:SetValue(n)
        ignore=false
    end
    rail:SetScript("OnValueChanged",function(_,v) if not ignore then changed(math.floor(v+.5)) end end)
    rail:Hide();up:Hide();down:Hide()
    return rail
end
function U.decorate(p,x,y,w,h)
    local bg=p:CreateTexture(nil,"BACKGROUND",nil,2)
    bg:SetPoint("TOPLEFT",x,-y);bg:SetSize(w,h)
    if not atlas(bg,"UI-Character-Info-Stat-BG") then bg:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Background") end
    bg:SetAlpha(.8)
    local frame=p:CreateTexture(nil,"BORDER")
    frame:SetPoint("TOPLEFT",x,-y);frame:SetSize(w,h)
    if atlas(frame,"common-insideframe") then return frame end
    local border=CreateFrame("Frame",nil,p,BackdropTemplateMixin and "BackdropTemplate" or nil)
    border:SetPoint("TOPLEFT",x,-y);border:SetSize(w,h);border:EnableMouse(false)
    if border.SetBackdrop then
        border:SetBackdrop({edgeFile="Interface\\DialogFrame\\UI-DialogBox-Gold-Border",edgeSize=17})
        border:SetBackdropBorderColor(.65,.48,.31,.9)
    end
    return border
end
function U.banner(p,x,y,w,h)
    local bg=p:CreateTexture(nil,"BACKGROUND",nil,5)
    bg:SetPoint("TOPLEFT",x,-y);bg:SetSize(w,h)
    if not atlas(bg,"UI-Character-Info-Title") then U.color(bg,{.19,.12,.07,.85}) end
end
function U.stripe(p)
    local tex=p:CreateTexture(nil,"BACKGROUND",nil,2)
    tex:SetPoint("TOPLEFT",1,-1);tex:SetPoint("BOTTOMRIGHT",-1,1)
    if not atlas(tex,"UI-Character-Info-Line-Bounce2") then U.color(tex,{.48,.3,.14,.23}) end
    return tex
end
function U.rule(parent,mark,w,color,fancy)
    mark:SetWidth(w);U.color(mark,color)
    if fancy and not mark.gem then
        local jewel=U.icon(parent,U.media.."Sections",0,0,27)
        if atlas(jewel,"common-framedivider") then jewel:SetSize(64,9)
        else jewel:SetTexCoord(3/8,4/8,1/4,2/4) end
        jewel:ClearAllPoints();jewel:SetPoint("CENTER",mark,"CENTER")
        mark.gem=jewel
    end
    if mark.gem then mark.gem:SetShown(fancy==true);mark.gem:SetVertexColor(color[1],color[2],color[3]) end
end

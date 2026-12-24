-- Rhuul Voice Alerts 2.4.1 / WoW Forever
local _, class=UnitClass("player")
local media=LibStub and LibStub("LibSharedMedia-3.0",true)
local paths={}
for i,label in ipairs({"Shield Block","Shield Slam","Sunder","Demo Shout","Thunder Clap"}) do
    paths[i]="Interface\\AddOns\\RhuulVoiceAlerts\\"..label:gsub(" ","")..".ogg"
    if media then media:Register("sound","Rhuul - "..label,paths[i]) end
end
if class~="WARRIOR" then return end
local function play(i)
    local ok=PlaySoundFile(paths[i],"Master")
    if ok==false then print("Rhuul - unable to play "..paths[i]) end
end
local version=(C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("RhuulVoiceAlerts","Version")) or "2.4.1"
local info,showInfo
local function welcome()
    local msg="|cffffb74d[Rhuul Voice Alerts]|r |cff54dfbcv"..version.." ready|r   |cff88ff77/rva|r Settings   |cff88ff77/rva info|r Guide"
    local chat=DEFAULT_CHAT_FRAME or ChatFrame1
    if chat and chat.AddMessage then chat:AddMessage(msg) else print(msg) end
end
local function registerOptions()
    local panel=CreateFrame("Frame","RhuulVoiceSettingsPanel",UIParent)
    panel.name="Rhuul Voice Alerts"
    panel:Hide()
    local function line(y,style,label)
        local t=panel:CreateFontString(nil,"ARTWORK",style)
        t:SetPoint("TOPLEFT",20,-y);t:SetText(label)
    end
    line(20,"GameFontNormalLarge",panel.name.."  v"..version)
    line(58,"GameFontHighlight","Sunder Armor, Demoralizing Shout and Thunder Clap")
    line(84,"GameFontHighlightSmall","Configure your Warrior timers outside combat. Settings are saved per character.")
    local function action(y,title,cmd)
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetSize(226,30);b:SetPoint("TOPLEFT",20,-y);b:SetText(title)
        b:SetScript("OnClick",function()
            if InCombatLockdown() then print("Rhuul - open settings after combat.");return end
            local parent=SettingsPanel or InterfaceOptionsFrame
            if parent and parent:IsShown() then
                if HideUIPanel then HideUIPanel(parent) else parent:Hide() end
            end
            SlashCmdList.RHUULVOICE(cmd)
        end)
    end
    action(125,"Open Settings","")
    action(165,"Info & Changelog","info")
    action(205,"Unlock All Bars","unlock")
    line(270,"GameFontHighlightSmall","/rva    Settings       /rva info    Guide       /rva test    Sound check")
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category=Settings.RegisterCanvasLayoutCategory(panel,panel.name)
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel) end
end
local login=CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:RegisterEvent("PLAYER_ENTERING_WORLD")
local greeted=false
login:SetScript("OnEvent",function(self,event)
    self:UnregisterEvent(event)
    if event=="PLAYER_LOGIN" then registerOptions()
    elseif not greeted then
        greeted=true
        C_Timer.After(1.5,welcome)
    end
end)
local configs={
 {id=11597,key="Sunder",label="Sunder Armor",short="Sunder",duration=30,ids={[7386]=true,[7405]=true,[8380]=true,[11596]=true,[11597]=true}},
 {id=11556,key="Demo",label="Demo Shout",short="Demo Shout",duration=45,ids={[11556]=true}},
 {id=11581,key="Clap",label="Thunder Clap",short="Thunder Clap",duration=30,ids={[11581]=true}}
}
local pages,active={},1
local anchor,strip,coords,selected
local editing=false
local function editAll(on,returnMenu)
    if on and InCombatLockdown() then return end
    editing=on
    for _,page in ipairs(pages) do page.move(on) end
    if on then
        selected=active
        strip:Show()
    else
        strip:Hide()
        if returnMenu and not InCombatLockdown() then pages[active].open() end
    end
end
local function switch(i)
    if InCombatLockdown() or not pages[i].ready() then return end
    if editing then editAll(false,false) end
    if active~=i then pages[active].close();active=i end
    pages[i].open()
end
local speechReady=0
local function tracker(index,cfg)
local ids=cfg.ids
local style="Rhuul"..cfg.key
local function cue(valid)
    local function send()
        if valid and not valid() then return end
        play(index+2)
    end
    local now=GetTime()
    local wait=math.max(0,speechReady-now)
    speechReady=now+wait+.95
    if wait>0 then C_Timer.After(wait,send) else send() end
end
local secret=issecretvalue or function() return false end
local defaults={x=0,y=-105,width=270,height=36,font=15,opacity=100,
    normal=2,warning=1,threshold=10,icon=true,bar=true,label=true,voice=true,
    stacks=true,strict=false,off=false,reverse=false,segments=false}
local colors={{1,.24,.19},{1,.65,.16},{.27,.84,.69},{.32,.69,1},{.76,.53,1},{.97,.97,1}}
local gold,light,muted=colors[2],{.98,.99,1},{.73,.79,.86}
local dark,card,edge={.044,.064,.10},{.087,.119,.174},{.18,.23,.31}
local mint,teal={.33,.91,.82},{.035,.29,.30}
local art="Interface\\AddOns\\RhuulVoiceAlerts\\"
local P,root,view,window,ghost,sample,grip,status
local unlocked,dragging,refresh=false,false
local controls,records,unknown={},{},{}
local ticker,last,testing,mode=nil,nil,0,"Idle"
local white="Interface\\Buttons\\WHITE8X8"
local function rect(parent,c,layer,a)
    local q=parent:CreateTexture(nil,layer or "BACKGROUND")
    q:SetColorTexture(c[1],c[2],c[3],a or 1)
    return q
end
local function shape(p,asset,c,layer)
    local t=p:CreateTexture(nil,layer or "BACKGROUND")
    t:SetTexture(art..asset..".tga");t:SetVertexColor(unpack(c))
    return t
end
local function box(p,x,y,w,h,c)
    local f=CreateFrame("Frame",nil,p)
    f:SetSize(w,h);f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    shape(f,w>400 and "Wide" or "Card",c):SetAllPoints()
    return f
end
local function text(p,s,size,c,x,y)
    local l=p:CreateFontString(nil,"OVERLAY")
    l:SetFont(STANDARD_TEXT_FONT,size,"");l:SetTextColor(unpack(c));l:SetText(s)
    l:SetShadowColor(0,0,0,.5);l:SetShadowOffset(0,-1)
    if x then l:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y) else l:SetPoint("CENTER") end
    return l
end
local function button(p,s,x,y,w,h,fn)
    local b=CreateFrame("Button",nil,p)
    b:SetSize(w,h);b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    local asset=w<=36 and "Chip" or "Button"
    local rim=shape(b,asset,edge);rim:SetAllPoints()
    local bg=shape(b,asset,edge,"BORDER");bg:SetSize(w-3,h-3);bg:SetPoint("CENTER")
    local t=text(b,s,13,light)
    local hover=shape(b,asset,light,"HIGHLIGHT");hover:SetAllPoints();hover:SetAlpha(.09)
    b:SetScript("OnClick",fn)
    function b:paint(active,caption)
        if caption then t:SetText(caption) end
        rim:SetVertexColor(unpack(active and mint or edge))
        bg:SetVertexColor(unpack(active and teal or edge))
    end
    return b
end
local function movable(p)
    p:SetMovable(true);p:EnableMouse(true);p:SetClampedToScreen(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart",function(self) self:StartMoving() end)
    p:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
end
local function place()
    root:ClearAllPoints();root:SetPoint("CENTER",UIParent,"CENTER",P.x,P.y)
end
-- A nameplate can show an aura even when Lua cannot read its duration.
-- Bind a separate target slot to the bar. Only the engine shows its children
-- while that spell is present. Never infer hits from proximity or plate count.
local function bindAreaBar(v)
    local ak=EllesmereUI.AuraKit
    local keyName=style.."TargetDuration"
    local layer=CreateFrame("Frame",nil,v.b)
    layer:SetAllPoints(v.b)
    layer:EnableMouse(false)
    layer:Hide()
    local function paint(_,d)
        local b=d.rvaBar
        if not b then return end
        local col=colors[P.normal]
        b:SetStatusBarColor(col[1]*.61,col[2]*.61,col[3]*.61,1)
        b:SetReverseFill(P.reverse)
        local fs=math.min(P.font,P.height-5)
        d.rvaLabel:SetFont(STANDARD_TEXT_FONT,math.min(fs,math.floor((P.width-76)/7.8)),"OUTLINE")
        d.rvaLabel:SetShown(P.label)
        d.rvaTimer:SetFont(STANDARD_TEXT_FONT,fs,"OUTLINE")
        for i,q in ipairs(d.rvaLines) do
            q:SetShown(P.segments)
            q:ClearAllPoints()
            q:SetSize(2,P.height)
            q:SetPoint("CENTER",b,"LEFT",P.width*i/5,0)
        end
        local f=P.threshold/cfg.duration
        d.rvaMarker:ClearAllPoints()
        d.rvaMarker:SetSize(2,P.height)
        d.rvaMarker:SetPoint("CENTER",b,"LEFT",P.width*(P.reverse and 1-f or f),0)
    end
    local function bind(button,d)
        if button.SetMouseClickEnabled then button:SetMouseClickEnabled(false) end
        if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end
        button:SetAllPoints(layer)
        local b=CreateFrame("StatusBar",nil,button)
        b:Hide()
        b:SetAllPoints(button)
        b:SetStatusBarTexture(white)
        rect(b,dark):SetAllPoints()
        local timer=text(b,"",14,light)
        timer:ClearAllPoints();timer:SetPoint("RIGHT",b,"RIGHT",-9,0)
        local label=text(b,cfg.label,14,light)
        label:ClearAllPoints();label:SetPoint("LEFT",b,"LEFT",9,0)
        d.rvaLabel,d.rvaTimer=label,timer
        d.rvaLines={}
        for i=1,4 do d.rvaLines[i]=rect(b,dark,"ARTWORK",.65) end
        d.rvaMarker=rect(b,light,"ARTWORK",.9)
        local opts={}
        if Enum and Enum.StatusBarTimerDirection then opts.direction=Enum.StatusBarTimerDirection.RemainingTime end
        if Enum and Enum.StatusBarInterpolation then opts.interpolation=Enum.StatusBarInterpolation.Immediate end
        if not pcall(button.SetDurationBar,button,b,opts) and not pcall(button.SetDurationBar,button,b,{}) then return end
        local fmt=ak.GetDurationFormatter and ak.GetDurationFormatter(true)
        local args=ak.BuildDurationTextOpts and ak.BuildDurationTextOpts(fmt) or {}
        if not ak.SetDurationTextSafe(button,timer,args) then return end
        d.rvaBar=b
        paint(button,d)
        b:Show()
    end
    ak.styles[keyName]={width=1,height=1,noRegions=true,applyExtra=paint}
    v.areaContainer=ak.CreateContainer(layer,"target",{
        point={"CENTER",layer,"CENTER",0,0},
        slots={{key=keyName,style=keyName,filter={"HARMFUL"},
            candidateFilters={includeSpellIDs=ids},
            sortMethod=AuraContainerSortMethod.ImportantOnly,
            extraInit=function(button,d) pcall(bind,button,d) end}}})
    v.areaLayer=layer
    v.areaStyle=keyName
end
local function makeView(parent,real)
    local v={host=parent}
    local b=CreateFrame("StatusBar",nil,parent)
    v.b=b;b:SetStatusBarTexture(white);b:SetMinMaxValues(0,cfg.duration)
    rect(b,dark):SetAllPoints()
    v.label=text(b,cfg.label,14,light)
    v.timer=text(b,"",14,light)
    v.label:ClearAllPoints();v.label:SetPoint("LEFT",b,"LEFT",9,0)
    v.timer:ClearAllPoints();v.timer:SetPoint("RIGHT",b,"RIGHT",-9,0)
    if index==1 then
        v.stacks=text(b,"",15,gold)
        v.stacks:ClearAllPoints()
        v.stacks:SetPoint("RIGHT",b,"RIGHT",-58,0)
    end
    v.lines={}
    for i=1,4 do v.lines[i]=rect(b,dark,"ARTWORK",.65) end
    v.marker=rect(b,light,"ARTWORK",.9)
    v.icon=CreateFrame("Frame",nil,parent)
    v.icon:SetSize(54,54)
    if real then
        local ok=pcall(function()
            local ak=EllesmereUI.AuraKit
            ak.styles[style]={width=54,height=54,durationFontSize=index==1 and 17 or 20,
                durationPoint="CENTER",durationRelPoint="CENTER",durationX=0,durationY=index==1 and 11 or 2,
                stackFontSize=index==1 and 23 or 16,stackX=-2,stackY=1,stackColor={r=1,g=.83,b=.22}}
            v.native=ak.CreateContainer(v.icon,"target",{point={"CENTER",v.icon,"CENTER",0,0},
                groups={{key=style,filter={"HARMFUL"},maxFrameCount=1,
                candidateFilters={includeSpellIDs=ids},style=style,
                sortMethod=AuraContainerSortMethod.ImportantOnly,
                layout={elementWidth=54,elementHeight=54,elementSpacing=0,lineSpacing=0}}}})
        end)
        if not ok then print("Rhuul: AuraKit icon unavailable. Timer bar still enabled.") end
    end
    if real and index~=1 then pcall(bindAreaBar,v) end
    v.fake=CreateFrame("Frame",nil,v.icon)
    v.fake:SetAllPoints(v.icon)
    local icon=v.fake:CreateTexture(nil,"ARTWORK")
    icon:SetAllPoints();icon:SetTexture(C_Spell.GetSpellTexture(cfg.id) or 132363)
    icon:SetTexCoord(.07,.93,.07,.93)
    v.count=text(v.fake,index==1 and "5" or "",17,gold)
    v.count:ClearAllPoints();v.count:SetPoint("BOTTOMRIGHT",-2,2)
    v.fake:SetShown(not real);b:Hide()
    return v
end
local function layout(v)
    if v.areaStyle and not InCombatLockdown() then
        pcall(EllesmereUI.AuraKit.Restyle,v.areaStyle)
    end
    local h=P.height
    local size=math.max(36,h)
    local hasBar=P.bar or (v==view and not v.native)
    local gap=P.icon and size+5 or 0
    local w=hasBar and P.width+gap or size
    v.host:SetSize(w,size);v.host:SetAlpha(P.opacity/100)
    v.icon:SetScale(size/54);v.icon:ClearAllPoints();v.icon:SetPoint("LEFT",v.host,"LEFT",0,0)
    v.icon:SetShown(P.icon)
    v.b:ClearAllPoints();v.b:SetPoint("RIGHT",v.host,"RIGHT",0,0);v.b:SetSize(P.width,h)
    v.b:SetReverseFill(P.reverse)
    local fs=math.min(P.font,h-5)
    v.label:SetFont(STANDARD_TEXT_FONT,math.min(fs,math.floor((P.width-76)/7.8)),"OUTLINE")
    v.timer:SetFont(STANDARD_TEXT_FONT,fs,"OUTLINE")
    v.label:SetShown(P.label)
    if v.stacks then
        v.stacks:SetShown(P.stacks)
        v.stacks:SetFont(STANDARD_TEXT_FONT,math.min(fs,16),"OUTLINE")
        if P.stacks then
            v.label:SetText(P.width<222 and "Sunder" or cfg.label)
            v.label:SetFont(STANDARD_TEXT_FONT,math.min(fs,P.width<222 and 12 or 15),"OUTLINE")
            v.timer:SetFont(STANDARD_TEXT_FONT,math.min(fs,16),"OUTLINE")
        else v.label:SetText(cfg.label) end
    end
    for i,q in ipairs(v.lines) do
        q:ClearAllPoints();q:SetSize(2,h);q:SetPoint("CENTER",v.b,"LEFT",P.width*i/5,0)
        q:SetShown(P.segments)
    end
    v.marker:ClearAllPoints();v.marker:SetSize(2,h)
    v.marker:SetPoint("CENTER",v.b,"LEFT",P.width*(P.reverse and 1-P.threshold/cfg.duration or P.threshold/cfg.duration),0)
end
local function stackDisplay(v,n)
    if not v.stacks or not P.stacks then return end
    local c=not n and muted or n==5 and mint or n<=1 and colors[1] or gold
    v.stacks:SetText(n and (n.."/5") or "?/5")
    v.stacks:SetTextColor(unpack(c))
end
local function draw(v,left,estimated,n)
    if v.areaLayer and not left then v.areaLayer:Hide() end
    v.b:SetShown(left~=nil and (P.bar or (v==view and not v.native)))
    if not left then return end
    stackDisplay(v,n or (v~=view and 5 or nil))
    local col=colors[left<=P.threshold and P.warning or P.normal]
    v.b:SetStatusBarColor(col[1]*.61,col[2]*.61,col[3]*.61,1)
    v.b:SetValue(left)
    v.timer:SetText((estimated and "~" or "")..math.ceil(left).."s")
end

-- Nameplate tokens are unique only until NAME_PLATE_UNIT_REMOVED.
local plate,settleUntil=nil,0
local function matchesTarget(unit)
    local same=UnitIsUnit(unit,"target")
    return not secret(same) and same
end
local function findPlate()
    plate=nil
    if not UnitExists("target") then return end
    local id=UnitGUID("target")
    if not secret(id) and id then return end
    for i=1,40 do
        local token="nameplate"..i
        if UnitExists(token) and matchesTarget(token) then plate=token;return end
    end
end
local function key()
    local id=UnitGUID("target")
    if secret(id) or not id then
        if plate and matchesTarget(plate) then return plate end
        return unknown
    end
    return id
end
local function readAura()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
    local name=C_Spell.GetSpellName(cfg.id)
    if secret(name) or not name then return end
    local a=C_UnitAuras.GetAuraDataBySpellName("target",name,"HARMFUL")
    if secret(a) then return end
    if not a then return 0 end
    local count
    if index==1 then
        local n=a.applications
        if not secret(n) and type(n)=="number" and n>=0 and n<=5 then
            count=math.max(1,n)
        end
    end
    if secret(a.expirationTime) then return nil,count end
    if not a.expirationTime or a.expirationTime<=0 then return nil,count end
    return a.expirationTime,count
end
-- A successful cast is not proof of a hit. Keep each old timer intact
-- until the target aura confirms the result or a short grace period ends.
local pending,failed={},{}
local lastAreaCast=nil
local pruneAt=0
local failures={MISS=true,DODGE=true,PARRY=true,IMMUNE=true,RESIST=true}
local function solo()
    return not IsInGroup() and not UnitExists("pet")
end
local function empty(state,caption,n)
    stackDisplay(view,n)
    if view.areaLayer then view.areaLayer:Show() end
    mode=state
    view.b:SetShown(P.bar or not view.native)
    view.b:SetValue(0)
    view.timer:SetText(caption)
end
local function update()
    if not root or unlocked then return end
    if P.off or not UnitAffectingCombat("player") or UnitIsDeadOrGhost("player")
        or not UnitExists("target") or not UnitCanAttack("player","target") or UnitIsDeadOrGhost("target") then
        draw(view,nil);mode="Idle";return
    end
    local k,now=key(),GetTime()
    if now>=pruneAt then
        pruneAt=now+5
        for unit,t in pairs(failed) do if now-t>1 then failed[unit]=nil end end
        for unit,x in pairs(records) do if now>=x.ends then records[unit]=nil end end
        for unit,x in pairs(pending) do if now>=x.at+cfg.duration then pending[unit]=nil end end
    end
    local r=records[k]
    local ok,expires,count=pcall(readAura)
    local live=ok and expires and expires>now
    local absent=ok and expires==0 and solo()
    local cast=pending[k]
    local waiting=cast and now<cast.at+.45
    if live then
        if not r or math.abs(expires-r.ends)>.5 then r={};records[k]=r end
        r.ends=expires
        r.real=true
        pending[k]=nil
    else
        if cast and not waiting then
            pending[k]=nil
            if not absent and not P.strict and not (r and r.real and r.ends>now) then
                r={ends=cast.at+cfg.duration}
                records[k]=r
            end
        end
        if r and (now>=r.ends or (absent and now>=settleUntil and not waiting)) then
            records[k]=nil
            r=nil
        end
    end
    if not live and (not r or P.strict) then
        if now<settleUntil or waiting then empty("Updating","...",count)
        elseif absent then empty("Missing","--",0)
        else empty("Unavailable","?",count) end
        return
    end
    local left=r.ends-now
    mode=live and "Aura" or "Estimate"
    draw(view,left,not live,count)
    -- A later AoE on another target may have refreshed this old estimate.
    local stale=not live and lastAreaCast and r.ends<lastAreaCast+cfg.duration-.5
    if view.areaLayer then view.areaLayer:SetShown(stale==true) end
    if stale then return end
    if not live and (waiting or now<settleUntil) then return end
    if left<=P.threshold and not r.warned then
        r.warned=true
        if P.voice then cue(function()
            return P.voice and not P.off and UnitAffectingCombat("player") and key()==k
                and records[k]==r and r.ends>GetTime() and view.b and not UnitIsDeadOrGhost("target")
        end) end
    end
end
local function sync()
    if ticker then ticker:Cancel();ticker=nil end
    if not P.off and UnitAffectingCombat("player") then ticker=C_Timer.NewTicker(.1,update) end
    update()
end
local function demo()
    if InCombatLockdown() or unlocked then return end
    testing=testing+1
    local id=testing
    root:Show();view.icon:Hide();ghost.host:Show();draw(ghost,P.threshold,false)
    C_Timer.After(4,function()
        if id~=testing or unlocked then return end
        ghost.host:Hide();view.icon:SetShown(P.icon);root:SetShown(not P.off);update()
    end)
end
local function savePosition()
    if dragging then root:StopMovingOrSizing();dragging=false end
    local x,y=root:GetCenter()
    local cx,cy=UIParent:GetCenter()
    if x and cx then P.x=math.floor(x-cx+.5);P.y=math.floor(y-cy+.5) end
    place()
end
local function edit(on,returnMenu)
    if on and InCombatLockdown() then return end
    if unlocked then savePosition() end
    testing=testing+1;unlocked=on
    if on then
        window:Hide();root:Show();view.icon:Hide();view.b:Hide();ghost.host:Show()
        ghost.host:SetAlpha(1);ghost.label:SetShown(true);root:SetAlpha(1);draw(ghost,math.max(17,P.threshold+1),false)
        grip:Show()
    else
        ghost.label:SetShown(P.label);root:SetAlpha(P.opacity/100);grip:Hide();ghost.host:Hide();view.icon:SetShown(P.icon)
        root:SetShown(not P.off);update()
        if returnMenu and not InCombatLockdown() then window:Show();refresh() end
    end
end
local function slider(p,label,k,x,y,lo,hi,unit)
    text(p,label,13,light,x,y)
    local value=text(p,"",13,mint)
    value:ClearAllPoints();value:SetPoint("TOPRIGHT",p,"TOPLEFT",x+245,-y)
    local s=CreateFrame("Slider",nil,p)
    s:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y-17);s:SetSize(245,19)
    s:SetOrientation("HORIZONTAL");s:SetMinMaxValues(lo,hi);s:SetValueStep(1)
    s:SetObeyStepOnDrag(true)
    local bg=rect(s,edge);bg:SetSize(245,4);bg:SetPoint("CENTER")
    local fill=rect(s,mint,"ARTWORK");fill:SetPoint("LEFT",bg,"LEFT");fill:SetHeight(4)
    s:SetThumbTexture(art.."Dot.tga")
    local th=s:GetThumbTexture();th:SetSize(14,14);th:SetVertexColor(.93,1,1)
    s:SetScript("OnValueChanged",function(_,v)
        local n=math.floor(v+.5)
        if P[k]~=n then P[k]=n;refresh() end
    end)
    controls[#controls+1]=function()
        s:SetValue(P[k]);value:SetText(P[k]..unit)
        fill:SetWidth(math.max(.01,245*(P[k]-lo)/(hi-lo)))
    end
end
local function toggle(p,name,k,x,y,w)
    local b=CreateFrame("Button",nil,p)
    b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y);b:SetSize(w,28)
    local t=text(b,name,13,light,0,7)
    local track=shape(b,"Switch",edge);track:SetSize(32,17);track:SetPoint("RIGHT")
    local knob=shape(b,"Dot",light,"ARTWORK");knob:SetSize(13,13)
    b:SetScript("OnClick",function()
        P[k]=not P[k]
        if not P.bar and not P.icon then P[k=="bar" and "icon" or "bar"]=true end
        refresh()
    end)
    controls[#controls+1]=function()
        track:SetVertexColor(unpack(P[k] and mint or {.29,.36,.45}))
        knob:ClearAllPoints();knob:SetPoint("CENTER",track,"CENTER",P[k] and 7 or -7,0)
        knob:SetVertexColor(unpack(P[k] and dark or light))
        t:SetTextColor(unpack(P[k] and light or muted))
    end
end
local function palette(p,label,k,y)
    text(p,label,13,light,18,y+5)
    for i,c in ipairs(colors) do
        local j=i
        local b=CreateFrame("Button",nil,p)
        b:SetSize(24,24);b:SetPoint("TOPLEFT",p,"TOPLEFT",100+(i-1)*28,-y)
        local rim=shape(b,"Chip",light);rim:SetAllPoints()
        local inset=shape(b,"Chip",dark,"BORDER");inset:SetSize(20,20);inset:SetPoint("CENTER")
        local q=shape(b,"Chip",c,"ARTWORK");q:SetSize(17,17);q:SetPoint("CENTER")
        b:SetScript("OnClick",function() P[k]=j;refresh() end)
        controls[#controls+1]=function() rim:SetShown(P[k]==j) end
    end
end
local function bindMenuDrag(frame)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",function() anchor:StartMoving() end)
    local function saveMenu()
        anchor:StopMovingOrSizing()
        local x,y=anchor:GetCenter()
        local cx,cy=UIParent:GetCenter()
        local ratio=UIParent:GetEffectiveScale()/anchor:GetEffectiveScale()
        if x and cx then
            local dx,dy=x-cx*ratio,y-cy*ratio
            RhuulVoicePrefs.menuX=dx;RhuulVoicePrefs.menuY=dy
            anchor:ClearAllPoints();anchor:SetPoint("CENTER",UIParent,"CENTER",dx,dy)
        end
    end
    frame:SetScript("OnDragStop",saveMenu)
    frame:SetScript("OnHide",function() anchor:StopMovingOrSizing() end)
end
if index==1 then
    local panels,tabs={},{}
    showInfo=function(n)
        if InCombatLockdown() or not root then return end
        if editing then editAll(false,false) end
        pages[active].close()
        if not info then
            info=CreateFrame("Frame","RhuulVoiceInfo",anchor)
            info:SetAllPoints(anchor);info:EnableMouse(true);bindMenuDrag(info)
            table.insert(UISpecialFrames,"RhuulVoiceInfo")
            shape(info,"Card",dark):SetAllPoints()
            text(info,"Rhuul Voice Alerts",23,light,24,20)
            text(info,"Rhuul Stoneoath   /   Combustion Chamber     v"..version,13,mint,25,51)
            button(info,"X",558,20,36,32,function() info:Hide() end)
            for j,title in ipairs({"Description","Changelog","Previews"}) do
                local dest=j
                tabs[j]=button(info,title,24+(j-1)*194,86,184,35,function() showInfo(dest) end)
                panels[j]=box(info,24,134,572,384,card)
            end
            local function section(i,y,heading,line1,line2)
                local p=panels[i]
                text(p,heading,17,gold,22,y)
                text(p,line1,14,light,22,y+30)
                text(p,line2,14,muted,22,y+54)
            end
            section(1,24,"Warrior debuffs","Track Sunder Armor, Demoralizing Shout and Thunder Clap.","Each bar follows your current hostile target in combat.")
            section(1,142,"Voice alerts","Choose a warning time and color for each ability.","Use /rva test to hear the sound samples.")
            section(1,260,"Reading the bars","~ estimated time     -- absent     ? unavailable     ... updating","Aura Only hides estimates. Use /rva unlock to move all bars.")
            section(2,24,"v"..version.."   /   Area debuffs","Tab to another affected enemy to see its own remaining time.","Thunder Clap and Demo Shout can use the game timer directly.")
            section(2,142,"v2.4.0   /   Sunder stacks","Track target stacks from any Warrior. ?/5 means unknown.","A cast alone never increases the stack count. No new sounds.")
            section(2,260,"v2.3.3   /   Settings and login","Open Options > AddOns > Rhuul Voice Alerts.","Drag the guide to move it with the settings window.")
            local p=panels[3]
            text(p,"Example timers",18,light,22,24)
            text(p,"Default colors and a 10-second warning",14,muted,22,55)
            for j,c in ipairs(configs) do
                local seconds=({23,34,6})[j]
                local bar=CreateFrame("StatusBar",nil,p)
                bar:SetSize(526,46);bar:SetPoint("TOPLEFT",p,"TOPLEFT",22,-94-(j-1)*63)
                bar:SetStatusBarTexture(white);bar:SetMinMaxValues(0,c.duration)
                rect(bar,dark):SetAllPoints()
                local col=colors[seconds<=10 and 1 or (j==2 and 4 or 2)]
                bar:SetStatusBarColor(col[1]*.61,col[2]*.61,col[3]*.61,1)
                bar:SetValue(seconds)
                text(bar,j==1 and "Sunder Armor     5/5" or c.label,16,light,12,14)
                local t=text(bar,seconds.."s",16,light)
                t:ClearAllPoints();t:SetPoint("RIGHT",bar,"RIGHT",-12,0)
            end
            text(p,"Thunder Clap is inside the warning window.",15,gold,22,301)
            text(p,"Open Settings to preview your own colors and sizes.",14,muted,22,333)
            button(info,"Settings",24,539,160,36,function() info:Hide();switch(active) end):paint(true)
            button(info,"Done",456,539,140,36,function() info:Hide() end)
        end
        for i,p in ipairs(panels) do p:SetShown(i==n);tabs[i]:paint(i==n) end
        info:Show()
    end
end
local function buildMenu()
    if not anchor then
        anchor=CreateFrame("Frame",nil,UIParent)
        anchor:SetSize(620,600);anchor:SetFrameStrata("DIALOG")
        anchor:SetScale(math.min(1,(UIParent:GetHeight()-20)/600,(UIParent:GetWidth()-20)/620))
        anchor:SetMovable(true);anchor:SetClampedToScreen(true);anchor:EnableMouse(false)
        anchor:SetPoint("CENTER",UIParent,"CENTER",RhuulVoicePrefs.menuX or 0,RhuulVoicePrefs.menuY or 0)
    end
    window=CreateFrame("Frame","RhuulAlertsOptions"..cfg.key,anchor)
    window:Hide();window:SetAllPoints(anchor);window:EnableMouse(true)
    bindMenuDrag(window)
    table.insert(UISpecialFrames,"RhuulAlertsOptions"..cfg.key)
    shape(window,"Card",dark):SetAllPoints()
    text(window,"RHUUL   /   VOICE ALERTS",11,mint,21,9)
    for i,opt in ipairs(configs) do
        local dest=i
        button(window,opt.short,20+(i-1)*140,27,134,29,function() switch(dest) end):paint(index==i)
    end
    button(window,"Unlock All",452,25,105,32,function() editAll(true) end):paint(true)
    button(window,"X",566,25,34,32,function() window:Hide() end)
    local top=box(window,20,68,580,120,{.075,.132,.18})
    text(top,"LIVE PREVIEW",12,mint,18,17)
    local phase=false
    local function preview()
        draw(sample,phase and math.max(1,P.threshold-2) or math.max(21,P.threshold+1),false,phase and 2 or 5)
        if index==1 then sample.count:SetText(phase and "2" or "5") end
    end
    local normal=button(top,"Normal",394,10,78,26,function() phase=false;refresh() end)
    local sw=button(top,"Warning",476,10,88,26,function() phase=true;refresh() end)
    local demoHost=CreateFrame("Frame",nil,top);demoHost:SetPoint("CENTER",top,"CENTER",0,-15)
    sample=makeView(demoHost,false)
    local a=box(window,20,200,284,328,card)
    local b=box(window,316,200,284,328,card)
    text(a,"Size & position",16,light,18,16)
    slider(a,"Width","width",18,55,160,460," px")
    slider(a,"Height","height",18,110,24,60," px")
    slider(a,"Text size","font",18,165,11,22," px")
    slider(a,"Opacity","opacity",18,220,25,100,"%")
    button(a,"Reset position",18,280,127,31,function() P.x=0;P.y=-105;place();refresh() end)
    status=text(a,"",12,muted,154,289)
    text(b,"Style & alerts",16,light,18,16)
    palette(b,"Normal","normal",45);palette(b,"Warning","warning",75)
    toggle(b,"Bar","bar",18,110,113);toggle(b,"Icon","icon",151,110,113)
    toggle(b,"Label","label",18,141,113);toggle(b,"Segments","segments",151,141,113)
    toggle(b,"Reverse","reverse",18,172,113);toggle(b,"Voice","voice",151,172,113)
    slider(b,"Warn at","threshold",18,214,3,20," s")
    toggle(b,"Aura Only","strict",18,260,index==1 and 113 or 246)
    if index==1 then toggle(b,"Stacks","stacks",151,260,113) end
    text(b,"Hide estimated timers marked with ~",12,muted,18,294)
    local enable=button(window,"",20,542,116,34,function() P.off=not P.off;refresh();sync() end)
    button(window,"Test voice",146,542,128,34,function() cue();phase=true;refresh();demo() end)
    button(window,"Reset style",284,542,121,34,function()
        for _,k in ipairs({"normal","warning","width","height","opacity","font","label","bar","icon","reverse","segments"}) do P[k]=defaults[k] end
        refresh()
    end)
    button(window,"Info",415,542,82,34,function() showInfo(1) end)
    button(window,"Done",507,542,93,34,function() window:Hide() end):paint(true)
    refresh=function()
        for _,fn in ipairs(controls) do fn() end
        layout(sample);layout(view);layout(ghost)
        if not unlocked then
            root:SetShown(not P.off);view.icon:SetShown(P.icon and not ghost.host:IsShown())
        end
        normal:paint(not phase);sw:paint(phase)
        enable:paint(not P.off,P.off and "Disabled" or "Enabled")
        status:SetText("X "..P.x.."   Y "..P.y)
        preview();update()
    end
end

local function init()
    if root then return end
    RhuulVoicePrefs=RhuulVoicePrefs or {}
    P=RhuulVoicePrefs
    if index~=1 then
        if not P[cfg.key] then
            local extra={}
            for k,v in pairs(defaults) do
                extra[k]=P[k]
                if extra[k]==nil then extra[k]=v end
            end
            local step=math.max(36,extra.height)+10
            local direction=(extra.y<0 and 1 or -1)
            extra.y=extra.y+direction*(index-1)*step
            extra.normal=index==2 and 4 or 5
            P[cfg.key]=extra
        end
        P=P[cfg.key]
    end
    for k,v in pairs(defaults) do if P[k]==nil then P[k]=v end end
    root=CreateFrame("Frame",nil,UIParent)
    root:SetFrameStrata("MEDIUM");root:SetMovable(true);root:SetClampedToScreen(true)
    root:EnableMouse(false);place()
    view=makeView(root,true)
    local gp=CreateFrame("Frame",nil,root)
    gp:SetPoint("CENTER");ghost=makeView(gp,false);gp:Hide()
    grip=CreateFrame("Frame",nil,root)
    grip:SetAllPoints(root);grip:SetFrameStrata("DIALOG");grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function()
        if unlocked then selected=index;root:StartMoving();dragging=true end
    end)
    grip:SetScript("OnDragStop",function() if dragging then savePosition() end end)
    grip:Hide()
    if not strip then
        strip=CreateFrame("Frame",nil,UIParent);strip:SetSize(474,60)
        strip:SetFrameStrata("FULLSCREEN_DIALOG");strip:SetPoint("TOP",UIParent,"TOP",0,-60)
        movable(strip);shape(strip,"Wide",dark):SetAllPoints()
        text(strip,"Drag each bar to position it",14,light,15,9)
        coords=text(strip,"",12,muted,15,33)
        strip:SetScript("OnUpdate",function()
            if not selected then return end
            local x,y=pages[selected].center()
            local a,b=UIParent:GetCenter()
            if x and a then coords:SetText(string.format("%s    X %.0f    Y %.0f",configs[selected].short,x-a,y-b)) end
        end)
        button(strip,"Stack bars",246,12,103,36,function()
            local a,b=UIParent:GetCenter()
            local x,y=pages[1].center()
            if not x then return end
            local gap=8
            for _,page in ipairs(pages) do gap=math.max(gap,page.height()+8) end
            local dir=y>b and -1 or 1
            for i,page in ipairs(pages) do page.position(x-a,y-b+dir*(i-1)*gap) end
        end)
        button(strip,"Lock All",358,12,101,36,function() editAll(false,true) end):paint(true)
        strip:Hide()
    end
    buildMenu();refresh()
end
local f=CreateFrame("Frame")
for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_TARGET_CHANGED","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED"}) do
    f:RegisterEvent(e)
end
f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player")
f:RegisterUnitEvent("UNIT_AURA","target")
pcall(f.RegisterUnitEvent,f,"UNIT_COMBAT","target")
f:SetScript("OnEvent",function(_,event,unit,castGUID,spell)
    if event=="PLAYER_ENTERING_WORLD" then
        init();records,pending,failed,lastAreaCast={},{},{},nil;findPlate();sync()
    elseif not root then return
    elseif event=="PLAYER_REGEN_DISABLED" then
        if info then info:Hide() end
        if editing then editAll(false,false) end
        findPlate();window:Hide();edit(false,false);sync()
        if not ticker and not P.off then ticker=C_Timer.NewTicker(.1,update) end
    elseif event=="PLAYER_REGEN_ENABLED" then
        records,pending,failed,lastAreaCast={},{},{},nil
        if ticker then ticker:Cancel();ticker=nil end
        draw(view,nil);mode="Idle"
    elseif event=="PLAYER_TARGET_CHANGED" then
        records[unknown],pending[unknown],failed[unknown]=nil,nil,nil
        settleUntil=GetTime()+.35
        findPlate()
        update()
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        records[unit],pending[unit],failed[unit]=nil,nil,nil
        if plate==unit then plate=nil;update() end
    elseif event=="NAME_PLATE_UNIT_ADDED" then
        if not plate and key()==unknown and matchesTarget(unit) then
            plate=unit
            pending[unit],pending[unknown]=pending[unknown],nil
            records[unit]=records[unknown]
            records[unknown]=nil
            update()
        end
    elseif event=="UNIT_AURA" then
        if unit=="target" and ticker then update() end
    elseif event=="UNIT_COMBAT" then
        -- The event has no attacker or spell ID. Never attribute raid misses.
        if unit=="target" and solo() and not secret(castGUID) and failures[castGUID] then
            local k,now=key(),GetTime()
            failed[k]=now
            if pending[k] and now-pending[k].at<=.22 then pending[k]=nil end
        end
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" and unit=="player" and not secret(spell)
        and ids[spell] and UnitExists("target") and UnitCanAttack("player","target") then
        local k,now=key(),GetTime()
        if index~=1 then lastAreaCast=now end
        if not (failed[k] and now-failed[k]<=.12 and solo()) then
            pending[k]={at=now}
        end
    end
end)
local function command(msg)
    if not root then return end
    local cmd=msg:lower():match("^%s*(.-)%s*$")
    local x,y=cmd:match("^pos%s+([%-]?%d+)%s+([%-]?%d+)$")
    if cmd=="test" then
        for i=1,5 do
            local n=i
            C_Timer.After((n-1)*1.15,function() play(n) end)
        end
    elseif cmd=="sunder" then cue();demo()
    elseif InCombatLockdown() then print("Rhuul - open settings after combat.")
    elseif cmd=="lock" or unlocked and cmd=="" then editAll(false,true)
    elseif cmd=="unlock" then editAll(true)
    elseif editing then print("Rhuul - Lock All before changing settings.")
    elseif x or cmd=="reset" then
        edit(false,false);P.x=tonumber(x) or 0;P.y=tonumber(y) or -105;place();refresh();demo()
    elseif cmd=="on" or cmd=="off" or cmd=="strict" then
        edit(false,false);P.off=cmd=="off"
        if not P.off then P.strict=cmd=="strict" end
        refresh();sync()
    elseif cmd=="status" then print("Rhuul "..cfg.short,P.off and "OFF" or mode)
    elseif window:IsShown() then window:Hide()
    else edit(false,true) end
end

return {ready=function() return root~=nil end,command=command,
    move=function(on) window:Hide();edit(on,false) end,
    center=function() return root:GetCenter() end,
    height=function() return math.max(P.height,36) end,
    position=function(x,y) P.x=math.floor(x+.5);P.y=math.floor(y+.5);place() end,
    open=function() edit(false,true) end,
    close=function() window:Hide();edit(false,false) end}
end
for i,cfg in ipairs(configs) do pages[i]=tracker(i,cfg) end
SLASH_RHUULVOICE1="/rva"
SlashCmdList.RHUULVOICE=function(msg)
    local cmd=msg:lower():match("^%s*(.-)%s*$")
    if cmd=="info" or cmd=="changes" or cmd=="previews" then
        if InCombatLockdown() then print("Rhuul - open the guide after combat.");return end
        showInfo(cmd=="changes" and 2 or cmd=="previews" and 3 or 1)
        return
    end
    if info then info:Hide() end
    if cmd=="demo" then switch(2)
    elseif cmd=="clap" then switch(3)
    elseif cmd=="armor" then switch(1)
    elseif cmd=="sunder" then pages[1].command(cmd)
    else pages[active].command(cmd) end
end

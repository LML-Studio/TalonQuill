local _, ns = ...
local ui = ns.ui
local W,H = 664,512
local ROWS, SOURCES, MAX = 5,5,24
local ink = {0.018,0.059,0.081}
local deep = {0.028,0.094,0.116}
local well = {0.039,0.135,0.15}
local grid = {0.105,0.23,0.25}
local mint, gold, white, dim = ui.live, ui.gold, ui.paper, ui.muted
local blue = {0.44,0.8,1}
local closePoint, trend, priorRate
local frame, data, scope, filter, dirty = nil, nil, "session", nil, true
local page, groupPage, order, ascending = 1,1,"value",false
local tiles, sourceRows, itemRows, headings, graph, tabs = {},{},{},{},{},{}
local clockText, subhead, status, coverage, listTitle, sourceTitle, emptyItems, emptyChart, emptySource
local left, right, pager, prevGroup, nextGroup, reset, highText, endText
local refresh

local function label(parent, text, x,y,w,h,size,color,face,align)
    return ui.label(parent, text, x,y,w,h,size,color or white,face or "body",align)
end

local function compact(value)
    if value == nil then return "—" end
    local n = math.floor(value+0.5)
    if n == 0 then return "0g" end
    if n >= 1e10 then return ("%.2fM g"):format(n/1e10) end
    if n >= 1e8 then return ("%.1fk g"):format(n/1e7) end
    if n >= 10000 then return ("%.2fg"):format(n/10000) end
    if n >= 100 then return ("%.2fs"):format(n/100) end
    return n .. "c"
end

local function coins(n)
    if not n then return "No price" end
    n = math.floor(n+0.5)
    return ("%dg %02ds %02dc"):format(math.floor(n/10000),math.floor(n/100)%100,n%100)
end

local function duration(t)
    t = math.max(0,math.floor(t))
    return ("%02d:%02d:%02d"):format(math.floor(t/3600),math.floor(t/60)%60,t%60)
end

local function cut(region, value)
    local measure = region.GetUnboundedStringWidth or region.GetStringWidth
    region:SetText(value)
    while measure(region) > region:GetWidth()-1 and #value > 0 do
        local shorter = value:gsub("[^\128-\191][\128-\191]*$", "")
        if shorter == value then break end
        value = shorter
        region:SetText(value .. "…")
    end
end

local function button(parent,name,caption,x,y,w,h,action,tip)
    local b = ui.place(CreateFrame("Button",name,parent), parent,x,y,w,h)
    b.caption = label(b,caption,0,0,w,h,11,dim,"bold","CENTER")
    ui.hover(b,tip)
    b:SetScript("OnClick", action)
    return b
end

local function changed()
    if not data then return end
    dirty = true
    refresh()
end

local function changeScope(key,reverse)
    if key == "past" then
        local count = ns.HistoryCount()
        if count == 0 then return end
        if type(scope) ~= "number" then scope = reverse and count or 1
        else scope = (scope-1+(reverse and -1 or 1))%count+1 end
    else scope = key end
    page,groupPage,filter = 1,1,nil
    changed()
end

local function makeHeader()
    ui.box(frame,0,0,W,H,ink,.985)
    ui.box(frame,0,0,W,2,ui.brass)
    ui.box(frame,0,H-2,W,2,ui.brass)
    ui.box(frame,0,2,W,51,deep,1,"BORDER")
    ui.box(frame,0,53,W,1,grid)
    ui.picture(frame,"Wings",10,9,87,35)
    label(frame,"Talonquill",102,5,110,24,18,white,"title")
    label(frame,"L O O T   R E P O R T",103,28,114,17,10,gold,"bold")
    local grip = ui.place(CreateFrame("Frame",nil,frame),frame,4,3,204,46)
    ns.WireGrip(grip)
    local defs = {{"session","Session",218,69},{"past","History",288,78},{"all","All time",367,70}}
    for _, def in ipairs(defs) do
        local key = def[1]
        local b = button(frame, "TalonquillRange"..key, def[2],def[3],10,def[4],34,
            function(_,mouse) changeScope(key,mouse=="RightButton") end,
            key=="past" and "Last 12 hunts with loot. Click for older, right-click for newer." or nil)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.strip = ui.box(b,5,31,def[4]-10,2,mint,1,"BORDER")
        b.fill = ui.box(b,3,3,def[4]-6,28,mint,.075)
        tabs[key]=b
    end
    subhead=label(frame,"",437,7,146,15,10,dim,"bold","RIGHT")
    clockText=label(frame,"",437,20,146,23,15,gold,"bold","RIGHT")
    ui.button(frame,"x",W-36,16,23,23,ns.CloseReport,false,"Return to your last hunting view")
end

local function makeMetrics()
    local specs = {
        {"GOLD LOOTED",gold,"Coins received from watched enemies. Gold per hour uses elapsed logged-in time."},
        {"AUCTION EST.",blue,"Item value at Auctionator's last scanned unit prices, before fees. No assumed sale for unpriced items."},
        {"VENDOR EST.",ui.colors[3],"Item quantities times NPC sell prices. Known zero-price items are included."},
        {"EST. TOTAL",mint,"Coins plus the higher available quote per item. Auction and vendor prices are alternatives. Sales and fees are not tracked."},
    }
    for i,def in ipairs(specs) do
        local b = ui.place(CreateFrame("Button",nil,frame),frame,12+(i-1)*161,58,157,72)
        tiles[i]=b
        if i>1 then ui.box(b,0,9,1,54,grid) end
        ui.box(b,8,11,5,5,def[2],1,"BORDER"):SetRotation(math.pi/4)
        label(b,def[1],20,4,135,18,11,dim,"bold")
        b.amount=label(b,"",7,21,149,28,22,def[2],"bold")
        b.note=label(b,"",8,49,146,17,11,dim)
        ui.hover(b,function(self) ui.tip(self,def[1].."  ·  "..coins(self.copper),def[3]) end)
    end
end

local function setClock()
    if not data then return end
    local elapsed = ns.Elapsed(scope)
    clockText:SetText(duration(elapsed))
    local function hourly(value)
        if elapsed < 1 then return "— / h" end
        return compact(value*3600/elapsed) .. " / h"
    end
    tiles[1].note:SetText(hourly(data.cash).."  in coins")
    tiles[4].note:SetText(hourly(data.estimated).."  est.")
    if priorRate and elapsed>=60 and (data.cash>0 or data.quantity>0) then
        local delta=100*(data.estimated/elapsed/priorRate-1)
        local move=math.abs(delta)<.05 and "Flat" or delta>=10000 and "> +9999%" or ("%+.1f%%"):format(delta)
        trend:SetText("Est. / h   "..move.."   vs prior hunt")
        trend:SetTextColor(unpack(math.abs(delta)<.05 and dim or delta>0 and mint or ui.warn))
    else
        trend:SetText("")
    end
end

local function drawMetrics()
    local active = type(scope) == "number" and "past" or scope
    for key,b in pairs(tabs) do
        b.strip:SetShown(key==active)
        b.fill:SetShown(key==active)
        b.caption:SetTextColor(unpack(key==active and mint or dim))
    end
    tabs.past:SetEnabled(ns.HistoryCount()>0)
    tabs.past:SetAlpha(ns.HistoryCount()>0 and 1 or .48)
    if active=="past" then
        local when = date and date("%d %b %H:%M", data.start) or ""
        subhead:SetText(when.."   "..scope.."/"..ns.HistoryCount())
    else subhead:SetText(active=="all" and "TOTAL PLAY TIME" or "SESSION TIME") end
    local function set(i,value,detail)
        tiles[i].copper=value
        tiles[i].amount:SetText(compact(value))
        if detail then tiles[i].note:SetText(detail) end
    end
    set(1,data.cash)
    set(2,data.ahKnown>0 and data.ah or nil,data.auctionator and
        (data.ahKnown.." / "..data.quantity.." priced") or "Auctionator off")
    set(3,data.vendorKnown>0 and data.vendor or nil,data.vendorKnown.." / "..data.quantity.." known")
    set(4,data.estimated)
    setClock()
end

-- The step plot changes only at an observed interval. Shaded bands show
-- cumulative estimated value. The thin amber line shows actual looted coins.
local X,Y,PW,PH=67,178,314,90
local function rect(t,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",frame,"TOPLEFT",x,-y)
    t:SetSize(math.max(.1,w),math.max(.1,h))
end

local function makePlot()
    ui.box(frame,13,134,382,160,deep,1,"BORDER")
    label(frame,"Hunt yield",24,138,129,24,15,white,"bold")
    ui.box(frame,160,150,11,2,mint,1,"ARTWORK")
    label(frame,"Est. total",176,139,64,23,11,mint)
    ui.box(frame,244,150,11,2,gold,1,"ARTWORK")
    label(frame,"Coins",260,139,46,23,11,gold)
    for i=1,3 do ui.box(frame,306+i*4,157-i*4,3,i*4,blue,.75,"ARTWORK") end
    label(frame,"Items",326,139,54,23,11,blue)
    for j=0,3 do ui.box(frame,X,Y+j*PH/3,PW,1,grid,.85,"ARTWORK") end
    for j=0,6 do ui.box(frame,X+j*PW/6,Y,1,PH,grid,.55,"ARTWORK") end
    highText=label(frame,"",15,Y-9,48,18,10,dim,"body","RIGHT")
    label(frame,"0",16,Y+PH-8,46,16,10,dim,"body","RIGHT")
    label(frame,"Start",X,Y+PH+2,60,18,10,dim)
    endText=label(frame,"",X+PW-100,Y+PH+2,100,18,10,dim,"body","RIGHT")
    for i=1,MAX do
        local part = {}
        graph[i]=part
        for _,k in ipairs({"area","vertical","line","cash","cashUp","volume"}) do
            local cash = k=="cash" or k=="cashUp"
            part[k]=ui.box(frame,0,0,1,1,cash and gold or k=="volume" and blue or mint,
                k=="area" and .12 or k=="volume" and .32 or 1,"OVERLAY")
        end
        part.hit = CreateFrame("Button",nil,frame)
        part.hit:SetSize(10,PH)
        ui.hover(part.hit,function(b)
            ui.tip(b,b.title.."  –  "..duration(math.min(b.finish,ns.Elapsed(scope))),b.text)
        end)
    end
    closePoint=ui.box(frame,X+PW-3,Y-3,6,6,mint,1,"OVERLAY")
    closePoint:SetRotation(math.pi/4)
    emptyChart=label(frame,"No loot recorded",X+3,Y+25,PW-6,40,13,dim,"body","CENTER")
end

local function drawPlot()
    local total = #data.curve
    local peak = math.max(1,data.estimated)
    local maxQty,sum,cash = 1,0,0
    for _,v in ipairs(data.curve) do maxQty=math.max(maxQty,v.quantity) end
    local any = data.quantity>0 or data.cash>0
    highText:SetText(compact(data.estimated))
    endText:SetText(duration(data.elapsed))
    emptyChart:SetShown(not any)
    closePoint:SetShown(data.estimated>0)
    local width = PW / total
    for i,p in ipairs(graph) do
        local v = data.curve[i]
        for _,t in pairs(p) do t:SetShown(any and v~=nil) end
        if any and v then
            local x = X + (i-1)*width
            local lower = Y+PH-sum*PH/peak
            local prevCash = Y+PH-cash*PH/peak
            sum,cash = math.min(peak,sum+v.estimated),math.min(peak,cash+v.cash)
            local y,cy = Y+PH-sum*PH/peak, Y+PH-cash*PH/peak
            local volume = v.quantity*20/maxQty
            rect(p.area,x,y,width,Y+PH-y)
            rect(p.volume,x+width*.15,Y+PH-volume,width*.7,volume)
            p.volume:SetShown(volume>0)
            rect(p.vertical,x,y,1.7,lower-y+1)
            rect(p.line,x,y,width+.4,1.8)
            rect(p.cashUp,x,cy,1,prevCash-cy+1)
            rect(p.cash,x,cy,width+.4,1)
            rect(p.hit,x,Y,width,PH)
            p.hit.title=duration((i-1)*data.step)
            p.hit.finish=i*data.step
            p.hit.text="Added  "..coins(v.estimated).."\nLooted  "..coins(v.cash).."\nItems  "..v.quantity.."\nRunning estimate  "..coins(sum)
        end
    end
end

local function chooseSource(id)
    filter, page = id, 1
    changed()
end

local function makeSources()
    ui.box(frame,401,134,250,160,deep,1,"BORDER")
    sourceTitle=label(frame,"Enemy value",411,138,116,24,14,white,"bold")
    reset=button(frame,nil,"All",527,138,43,23,function() chooseSource(nil) end,"Include all enemies and presets")
    prevGroup=button(frame,nil,"<",582,138,28,23,function() groupPage=groupPage-1; changed() end)
    nextGroup=button(frame,nil,">",613,138,28,23,function() groupPage=groupPage+1; changed() end)
    for i=1,SOURCES do
        local b = ui.place(CreateFrame("Button",nil,frame),frame,410,164+(i-1)*25,230,25)
        sourceRows[i] = b
        b.seal=ui.seal(b,1,1,0,17)
        b.nameLabel=label(b,"",22,0,120,18,12,white)
        b.value=label(b,"",143,0,86,19,12,mint,"bold","RIGHT")
        ui.box(b,1,19,228,3,grid)
        b.bar=ui.box(b,1,19,1,3,mint,1,"ARTWORK")
        b:SetScript("OnClick",function(self)
            if filter == self.entry.key then chooseSource(nil) else chooseSource(self.entry.key) end
        end)
        ui.hover(b,function(self)
            local e=self.entry
            ui.tip(self,e.name.."  ·  "..e.preset,"Coins  "..coins(e.cash).."\nItems  "..e.quantity
                .."\nEst. total  "..coins(e.value).."\n\nClick to filter the chart and ledger.")
        end)
    end
    emptySource=label(frame,"Loot a watched enemy to begin.",410,191,232,57,13,dim,"body","CENTER")
    emptySource:SetWordWrap(true)
end

local function drawSources()
    local count = #data.sources
    local last = math.max(1,math.ceil(count/SOURCES))
    groupPage = math.min(last,math.max(1,groupPage))
    ui.pageArrows(prevGroup,nextGroup,groupPage,last)
    emptySource:SetShown(count==0)
    reset.caption:SetTextColor(unpack(filter and gold or mint))
    local selected
    for _,e in ipairs(data.sources) do if e.key == filter then selected=e end end
    for i,b in ipairs(sourceRows) do
        local index = (groupPage-1)*SOURCES+i
        local e = data.sources[index]
        b.entry=e
        b:SetShown(e~=nil)
        if e then
            local slot
            for i,name in ipairs(ns.db.presets[e.preset] or {}) do
                if name == e.name then slot = i; break end
            end
            local color = ui.colors[slot] or dim
            ui.sealCell(b.seal,slot or 6)
            cut(b.nameLabel,e.name)
            b.nameLabel:SetTextColor(unpack(filter == e.key and gold or white))
            b.value:SetText(compact(e.value))
            b.value:SetTextColor(unpack(color))
            b.bar:SetColorTexture(unpack(color))
            b.bar:SetWidth(math.max(.1,228*e.value/math.max(1,data.sources[1].value)))
            b.bar:SetShown(e.value>0)
            b:SetAlpha((not filter or filter == e.key) and 1 or .58)
        end
    end
    cut(listTitle,selected and (selected.name.."  /  "..selected.preset) or "Loot ledger")
    if selected then
        cut(subhead, (type(scope)=="number" and ("#" .. scope .. "  ·  ") or "ONLY  ·  ")..selected.name)
    end
    subhead:SetTextColor(unpack(selected and gold or dim))
end

local function sortValue(row,key)
    if key=="name" then return row.item.name:lower() end
    return row[key]
end

local function itemSort(a,b)
    local x,y = sortValue(a,order),sortValue(b,order)
    if x==y then return a.key < b.key end
    if x==nil then return false end
    if y==nil then return true end
    if ascending then return x<y end
    return x>y
end

local function itemTip(b)
    local r=b.entry
    local i=r.item
    local lines={"Quantity  "..r.quantity, "AH unit  "..(i.restricted and "Bound" or coins(i.ah)),
        "Vendor unit  "..coins(i.vendor), "Best gross value  "..coins((i.ah or i.vendor) and r.value or nil)}
    for _,source in ipairs(r.sources) do
        lines[#lines+1] = source.preset.."  /  "..source.name.."  × "..source.quantity
    end
    ui.tip(b,i.name.."  ·  #"..i.id,table.concat(lines,"\n"))
end

local function drawRows()
    local last = math.max(1,math.ceil(#data.rows/ROWS))
    page = math.min(last,math.max(1,page))
    table.sort(data.rows,itemSort)
    for k,btn in pairs(headings) do
        btn.caption:SetTextColor(unpack(k==order and mint or dim))
        for j,t in ipairs(btn.arrow) do
            t:SetShown(k==order)
            if k==order then t:SetWidth(ascending and (2*j-1) or (9-2*j)) end
        end
    end
    pager:SetText(page.." / "..last)
    ui.pageArrows(left,right,page,last)
    coverage:SetText(#data.rows.." types  ·  "..data.quantity.." items")
    emptyItems:SetShown(#data.rows==0)
    for i,b in ipairs(itemRows) do
        local row = data.rows[(page-1)*ROWS+i]
        b:SetShown(row~=nil)
        b.entry = row
        if row then
            local item = row.item
            b.icon:SetTexture(item.icon or 134400)
            local rarity = ({[0]=ui.dim,[2]=mint,[3]=blue,[4]=ui.colors[3],[5]=gold})[item.quality]
            b.nameLabel:SetTextColor(unpack(rarity or white))
            cut(b.nameLabel,item.name)
            b.qty:SetText(tostring(row.quantity))
            b.ah:SetText(item.restricted and "Bound" or compact(row.ah))
            b.vendor:SetText(compact(row.vendor))
            b.best:SetText((row.ah or row.vendor) and compact(row.value) or "—")
            local ratio = row.value / math.max(1,data.estimated-data.cash)
            b.share:SetWidth(math.max(.1,52*ratio))
            b.share:SetShown(ratio>0)
        end
    end
end

local function turn(delta)
    if not data then return end
    page=page+delta
    drawRows()
end

local function makeRows()
    listTitle=label(frame,"Loot ledger",18,297,295,27,15,white,"bold")
    coverage=label(frame,"",305,298,231,26,11,dim,"body","RIGHT")
    left=button(frame,nil,"<",545,298,28,25,function() turn(-1) end)
    pager=label(frame,"",573,298,45,25,11,white,"bold","CENTER")
    right=button(frame,nil,">",619,298,28,25,function() turn(1) end)
    ui.box(frame,13,326,638,23,well,1,"BORDER")
    for _,def in ipairs({
        {"name","Item",27,189},{"quantity","Qty",217,60},{"ah","AH est.",280,100},
        {"vendor","Vendor",385,95},{"value","Best",480,94},
    }) do
        local key,x,w=def[1],def[3],def[4]
        local b=button(frame,nil,def[2],x,326,w,23,function()
            if order==key then ascending=not ascending else ascending=key=="name" end
            order,page=key,1
            drawRows()
        end,"Sort by "..def[2])
        b.text=def[2]
        b.caption:SetJustifyH(key=="name" and "LEFT" or "RIGHT")
        b.arrow={}
        for j=1,4 do
            local t=ui.box(b,0,0,1,1.15,mint,1,"OVERLAY")
            t:ClearAllPoints()
            t:SetPoint("TOP",b,"TOPLEFT",key=="name" and 34 or w-#b.text*6.7-6,-8-j)
            b.arrow[j]=t
        end
        headings[key]=b
    end
    label(frame,"Share",584,326,58,23,11,dim,"bold","CENTER")
    for i=1,ROWS do
        local b=ui.place(CreateFrame("Button",nil,frame),frame,13,350+(i-1)*25,638,25)
        itemRows[i]=b
        ui.box(b,0,0,638,24,deep,i%2==1 and .95 or .45)
        b.icon=b:CreateTexture(nil,"ARTWORK")
        ui.place(b.icon,b,9,3,18,18)
        b.icon:SetTexCoord(.07,.93,.07,.93)
        b.nameLabel=label(b,"",35,0,168,24,12,white)
        b.qty=label(b,"",205,0,59,24,12,white,"body","RIGHT")
        b.ah=label(b,"",268,0,99,24,12,blue,"body","RIGHT")
        b.vendor=label(b,"",373,0,94,24,12,dim,"body","RIGHT")
        b.best=label(b,"",468,0,93,24,12,mint,"bold","RIGHT")
        ui.box(b,573,10,52,4,grid)
        b.share=ui.box(b,573,10,1,4,mint,1,"ARTWORK")
        ui.hover(b,itemTip,"FlightLight")
        ui.wheel(b,turn)
    end
    emptyItems=label(frame,"Collected items will appear here.",28,387,608,53,13,dim,"body","CENTER")
    ui.box(frame,14,476,636,1,grid)
    status=label(frame,"",19,479,337,27,11,dim)
    trend=label(frame,"",358,479,182,27,11,mint,"bold","RIGHT")
    ui.button(frame,"Reprice",552,479,95,26,function()
        ns.RefreshPrices()
        changed()
    end,false,"Read current Auctionator scan data and vendor values again. No auction scan is started.")
end

refresh = function()
    if not frame or not frame:IsVisible() then return end
    data=ns.LootReport(scope,filter)
    if not data then return end
    dirty=false
    filter=data.filter
    -- Compare like-for-like at today's prices, excluding partial minutes
    -- and sources that did not contribute to both hunts.
    priorRate=nil
    local priorIndex=scope=="session" and 1 or type(scope)=="number" and scope+1
    if priorIndex and priorIndex<=ns.HistoryCount() then
        local prior=ns.LootReport(priorIndex,filter)
        if prior.filter==filter and prior.elapsed>=60 and prior.estimated>0 then
            priorRate=prior.estimated/prior.elapsed
        end
    end
    drawMetrics()
    drawPlot()
    drawSources()
    drawRows()
    local msg = data.auctionator and "Auctionator  ·  gross estimates before fees" or "Vendor values only  ·  Auctionator unavailable"
    if data.missing>0 then msg=msg.."    /    "..data.missing.." with no quote" end
    status:SetText(msg)
end

function ns.ReportChanged()
    dirty = true
end

function ns.BuildReport(parent)
    frame=ui.place(CreateFrame("Frame","TalonquillReport",parent),parent,0,0,W,H)
    frame:Hide()
    frame:EnableMouse(true)
    makeHeader()
    makeMetrics()
    makePlot()
    makeSources()
    makeRows()
    frame:SetScript("OnShow",function()
        ns.RefreshPrices()
        refresh()
    end)
    local dt=0
    frame:SetScript("OnUpdate",function(_,elapsed)
        dt=dt+elapsed
        if dt<0.25 then return end
        dt=0
        if dirty or not data or math.floor(data.elapsed/60)~=math.floor(ns.Elapsed(scope)/60) then
            refresh()
        elseif ns.Elapsed(scope)~=data.elapsed then
            data.elapsed=ns.Elapsed(scope)
            setClock()
            endText:SetText(duration(data.elapsed))
        end
    end)
    return frame
end

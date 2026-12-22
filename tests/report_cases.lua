-- Exercise actual visible controls, using simulated receipts and price feeds.
local cases = {}
local wolf, miner = "Timber Wolf", "Kobold Miner"

local function open()
    SlashCmdList.TALONQUILL("report")
    assert(TalonquillReport:IsVisible() and ns.db.view == "report")
end

local function matches(field)
    local out = {}
    for _,f in ipairs(frames) do
        if f.parent == TalonquillReport and f:IsVisible() and f[field] then
            out[#out+1] = f
        end
    end
    return out
end

local function button(text, index)
    index = index or 1
    for _,b in ipairs(matches("caption")) do
        if b.text == text or b.caption:GetText() == text then
            index = index - 1
            if index == 0 then return b end
        end
    end
    error("Missing report control " .. text)
end

local function shows(text)
    for _,f in ipairs(frames) do
        if f.kind == "FontString" and f:IsVisible() and f:GetText():find(text,1,true) then return true end
    end
    return false
end

local function prices(vendor, market, bound)
    C_Item = {GetItemInfo = function(id)
        return "Drop "..(100-id), "item:"..id, 2, nil,nil,nil,nil,nil,nil,134400,vendor[id],nil,nil,
            id == bound and 1 or 0
    end}
    if market then
        Auctionator = {API = {v1 = {GetAuctionPriceByItemID = function(caller, id)
            assert(caller == "Talonquill")
            return market[id]
        end}}}
    end
end

local function items(id, n, who)
    assert(ns.RecordLoot(who or wolf, id, nil, n, 0))
end

local function money(copper, who)
    assert(ns.RecordLoot(who or wolf, nil, nil, 0, copper))
end

local function totals(cash, ah, vendor, best)
    local cards = matches("amount")
    assert(#cards == 4 and cards[1].copper == cash and cards[2].copper == ah)
    assert(cards[3].copper == vendor and cards[4].copper == best)
    return cards
end

function cases.report_first_drop_and_hourly_rate()
    loginPatrol()
    open()
    assert(not TalonquillRangepast:IsEnabled() and TalonquillRangesession.strip:IsVisible())
    assert(#matches("qty") == 0 and #matches("bar") == 0)
    assert(shows("No loot recorded"))
    totals(0,nil,nil,0)
    now = now + 3600
    money(25000)
    tick()
    local cards = totals(25000,nil,nil,25000)
    assert(cards[1].note:GetText():find("2.50g / h",1,true) and shows("01:00:00"))
    assert(#matches("bar") == 1 and not shows("No loot recorded"))
    assert(#matches("qty") == 0 and shows("Collected items"))
    click(button("x"), true)
    assert(ns.db.view == "watch" and not TalonquillReport:IsVisible())
    money(12500)
    tick()
    open()
    totals(37500,nil,nil,37500)
end

function cases.report_hidden_reload_and_combat_updates()
    TalonquillDB = {active="Lake",presets={Lake={"Murloc"}},view="report",hidden=true}
    login(true)
    assert(ns.db.view == "report" and not TalonquillReport:IsVisible())
    money(125,"Murloc")
    tick()
    SlashCmdList.TALONQUILL("loot")
    tick()
    assert(TalonquillReport:IsVisible() and not ns.db.hidden)
    totals(125,nil,nil,125)
    local grip
    for _,f in ipairs(frames) do
        if f.parent == TalonquillReport and f:GetScript("OnDragStart") then grip=f end
    end
    local scale = TalonquillPanel:GetScale()
    grip:GetScript("OnMouseWheel")(grip,1)
    assert(ns.db.scale > scale)
    combat = true
    event("PLAYER_REGEN_DISABLED")
    grip:GetScript("OnMouseWheel")(grip,-1)
    assert(ns.db.scale > scale)
    money(100,"Murloc")
    tick()
    totals(225,nil,nil,225)
    assert(TalonquillReport:IsVisible() and not TalonquillViewButton:IsEnabled())
    combat = false
    event("PLAYER_REGEN_ENABLED")
    click(button("x"),true)
    assert(TalonquillSlot1:IsVisible() and ns.db.view == "watch")
end

function cases.report_vendor_only_then_scan_and_reprice()
    loginPatrol()
    local vendor, market = {[25]=30,[26]=80}, {[25]=70,[26]=100}
    prices(vendor,nil,26)
    items(25,2)
    items(26,1)
    items(27,3)
    open()
    totals(0,nil,140,140)
    assert(shows("Auctionator off") and shows("3 with no quote"))
    local rows = matches("qty")
    assert(rows[1].ah:GetText()=="Bound" and rows[2].ah:GetText()=="—")
    assert(rows[3].best:GetText()=="—" and not rows[3].share:IsVisible())
    prices(vendor,market,26)
    event("ADDON_LOADED","Auctionator")
    tick()
    totals(0,140,140,220)
    assert(shows("2 / 6 priced") and not shows("Auctionator off"))
    market[25] = 95
    click(button("Reprice"), true)
    totals(0,190,140,270)
    market[25] = 10
    event("AUCTION_HOUSE_CLOSED")
    tick()
    totals(0,20,140,140)
    assert(rows[1].entry.item.id == 26)
end

function cases.report_sort_and_scroll_with_missing_prices()
    loginPatrol()
    prices({1,2,3,4,5,6},{[1]=10,[4]=60})
    for i=1,6 do items(i,i) end
    open()
    local function expect(...)
        local rows = matches("qty")
        for index,id in ipairs({...}) do assert(rows[index].entry.item.id == id) end
        return rows
    end
    expect(4,6,5)
    click(button("Qty"), true)
    expect(6,5,4,3,2)
    click(button("Qty"), true)
    local first = expect(1,2,3,4,5)[1]
    first:GetScript("OnMouseWheel")(first,-1)
    assert(#expect(6) == 1 and not button(">",2):IsEnabled())
    first:GetScript("OnMouseWheel")(first,-1)
    assert(#expect(6) == 1)
    first:GetScript("OnMouseWheel")(first,1)
    assert(#expect(1) == 5 and not button("<",2):IsEnabled())
    click(button(">",2),true)
    assert(#expect(6) == 1)
    click(button("Item"),true)
    expect(6,5,4)
    click(button("AH est."),true)
    expect(4,1)
    click(button("AH est."),true)
    expect(1,4)
    click(button("Vendor"),true)
    expect(6,5,4)
    click(button("Best"),true)
    expect(4,6,5)
end

function cases.report_filter_separates_presets_and_pages_sources()
    loginPatrol()
    prices({10,20,30,40,50})
    local names = {wolf,miner,"Bear","Coyote","Owl"}
    assert(ns.SavePreset("Hills", names))
    for i,name in ipairs(names) do items(i,1,name) end
    assert(ns.LoadPreset("Forest patrol"))
    items(1,6)
    money(100)
    open()
    totals(100,nil,210,310)
    local sources = matches("bar")
    assert(#sources == 5 and sources[1].entry.name == wolf)
    click(sources[1], true)
    totals(100,nil,60,160)
    assert(#matches("qty") == 1 and shows("Forest patrol"))
    click(button(">"),true)
    assert(#matches("bar") == 1 and sources[1].entry.name == wolf)
    click(sources[1],true)
    totals(0,nil,10,10)
    assert(shows("Hills") and not button(">"):IsEnabled())
    click(sources[1],true)
    totals(100,nil,210,310)
    click(sources[1],true)
    click(button("All"),true)
    assert(#matches("qty") == 5)
    click(sources[1],true)
    click(TalonquillRangeall,true)
    totals(100,nil,210,310)
    assert(#matches("bar") == 5 and TalonquillRangeall.strip:IsVisible())
end

function cases.report_archived_scopes_and_right_click()
    local function book(cash, elapsed)
        return {start=1700000000, elapsed=elapsed, step=60, sources={
            ["Lake\031Murloc"]={name="Murloc",preset="Lake",totals={coin=cash},bins={{coin=cash}}},
        }}
    end
    TalonquillDB = {active="Lake", presets={Lake={"Murloc"}}, loot={
        schema=1, sessions=2, items={}, current=book(700,120), all=book(980,180),
        history={book(280,60)},
    }}
    login()
    money(45,"Murloc")
    open()
    totals(45,nil,nil,45)
    local past = TalonquillRangepast
    assert(past:IsEnabled() and past.registeredClicks.RightButtonUp)
    click(past,true)
    totals(700,nil,nil,700)
    assert(past.strip:IsVisible() and shows("00:02:00"))
    click(past,true)
    totals(280,nil,nil,280)
    now = now + 20
    tick()
    assert(shows("00:01:00"))
    past:GetScript("OnClick")(past,"RightButton")
    totals(700,nil,nil,700)
    click(TalonquillRangeall,true)
    totals(1025,nil,nil,1025)
    click(TalonquillRangesession,true)
    totals(45,nil,nil,45)
end

function cases.report_item_and_chart_tooltips_follow_filter()
    loginPatrol()
    prices({100},{120})
    items(1,2)
    items(1,3,miner)
    open()
    local title, detail
    GameTooltip = {
        SetOwner = function() end, Show = function() end,
        SetText = function(_,s) title=s end, AddLine = function(_,s) detail=s end,
    }
    local function hover(row)
        title,detail=nil,nil
        row:GetScript("OnEnter")(row)
        assert(title and detail)
    end
    hover(matches("qty")[1])
    assert(detail:find(wolf,1,true) and detail:find(miner,1,true))
    hover(matches("title")[1])
    assert(detail:find("Items  5",1,true))
    click(matches("bar")[1],true)
    hover(matches("qty")[1])
    assert(not detail:find(wolf,1,true) and detail:find(miner,1,true))
    hover(matches("title")[1])
    assert(detail:find("Items  3",1,true))
end

function cases.report_direct_toggle_and_deferred_combat_return()
    loginPatrol()
    ns.SetView("seals")
    IsShiftKeyDown=function() return true end
    click(TalonquillViewButton,true)
    assert(ns.db.view=="report" and ns.db.huntView=="seals")
    click(TalonquillViewButton,true)
    assert(ns.db.view=="seals")
    ns.SetView("minimal")
    click(TalonquillViewButton,true)
    combat=true
    event("PLAYER_REGEN_DISABLED")
    click(button("x"),true)
    assert(ns.db.view=="report" and not TalonquillReport:IsVisible())
    combat=false
    event("PLAYER_REGEN_ENABLED")
    assert(ns.db.view=="minimal" and TalonquillSlot1:IsVisible())
end

function cases.report_scan_callback_coalesced()
    loginPatrol()
    local market={[5]=420}
    prices({[5]=5},market)
    local registrations,update=0,nil
    function Auctionator.API.v1.RegisterForDBUpdate(caller,cb)
        assert(caller=="Talonquill")
        registrations,update=registrations+1,cb
    end
    event("ADDON_LOADED","Auctionator")
    event("PLAYER_ENTERING_WORLD",false,false)
    assert(registrations==1)
    items(5,2)
    open()
    totals(0,840,10,840)
    market[5]=710
    update()
    update()
    tick()
    totals(0,840,10,840)
    tick()
    totals(0,1420,10,1420)
end

function cases.report_prior_rate_comparison()
    TalonquillDB={active="A",presets={A={wolf}},loot={schema=1,items={},sessions=1,
        current={start=1700000000,step=60,elapsed=120,sources={
            ["A\031Timber Wolf"]={name=wolf,preset="A",totals={coin=40},bins={{coin=40}}},
        }}
    }}
    login()
    money(30)
    open()
    assert(not shows("prior hunt"))
    now=now+60
    tick()
    assert(shows("+50.0%") and shows("vs prior hunt"))
    click(TalonquillRangeall,true)
    assert(not shows("vs prior hunt"))
end

return cases

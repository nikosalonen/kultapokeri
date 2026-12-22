local T = require("tests.lib")
local Dealer = require("src.dealer")
local Picture = require("src.picture")
local test, eq, truthy, hand = T.test, T.eq, T.truthy, T.hand

local HAND = hand("2c 5d 9h Ks 7c")

-- Runs until the movement ends. Returns how long it took.
local function finish(dealer)
    local seconds = 0
    while dealer:busy() do
        dealer:update(1 / 60)
        seconds = seconds + 1 / 60
        truthy(seconds < 20, "movement ends")
    end
    return seconds
end

local function dealt()
    local dealer = Dealer.new()
    dealer:deal(HAND)
    finish(dealer)
    return dealer
end

local function atRest(dealer)
    eq(#dealer.flyers, 0, "no loose cards")
    eq(dealer.deck.x, Picture.DECK_X, "deck x"); eq(dealer.deck.y, Picture.DECK_Y, "deck y")
    truthy(dealer.deck.visible, "deck visible")
end

test("deal ends with five cards face up and the deck back in its place", function()
    local dealer = dealt()
    for i = 1, 5 do
        eq(dealer.slots[i].card, HAND[i], "card " .. i)
        eq(dealer.slots[i].back, false, "face up " .. i)
    end
    atRest(dealer)
end)

test("no card shows its face before it is turned", function()
    local dealer = Dealer.new()
    dealer:deal(HAND)
    dealer:update(1.9)
    truthy(dealer.slots[1], "first card has landed")
    eq(dealer.slots[1].back, true)
end)

test("draw replaces only the given slots", function()
    local dealer = dealt()
    local after = hand("2c Ad 9h Kh 7c")
    dealer:replace(after, { 2, 4 })
    finish(dealer)
    eq(dealer.slots[1].card, HAND[1]); eq(dealer.slots[2].card, after[2])
    eq(dealer.slots[4].card, after[4]); eq(dealer.slots[4].back, false)
    atRest(dealer)
end)

test("suspense makes the last card slower", function()
    local quick, slow = dealt(), dealt()
    quick:replace(HAND, { 5 })
    slow:replace(HAND, { 5 }, nil, { suspense = true })
    truthy(finish(slow) > finish(quick) + 1.5, "slower")
end)

test("a draw with every card held moves nothing", function()
    local dealer = dealt()
    dealer:replace(HAND, {})
    finish(dealer)
    for i = 1, 5 do eq(dealer.slots[i].card, HAND[i]) end
end)

test("double-up leaves one hidden card in the middle, then shows it", function()
    local dealer = dealt()
    dealer:startDouble()
    finish(dealer)
    for _, i in ipairs({ 1, 2, 4, 5 }) do eq(dealer.slots[i], nil, "slot " .. i) end
    eq(dealer.slots[3].back, true); eq(dealer.slots[3].card, nil)
    atRest(dealer)

    dealer:revealDouble(HAND[4])
    finish(dealer)
    eq(dealer.slots[3].card, HAND[4]); eq(dealer.slots[3].back, false)

    dealer:startDouble()   -- doubling again starts from the single card
    finish(dealer)
    eq(dealer.slots[3].back, true)
    atRest(dealer)
end)

test("hurry speeds up only the current movement", function()
    local dealer, normal = Dealer.new(), Dealer.new()
    dealer:deal(HAND); normal:deal(HAND)
    dealer:hurry()
    local normalTime = finish(normal)
    truthy(finish(dealer) < normalTime / 3, "faster")
    dealer:deal(HAND)
    truthy(math.abs(finish(dealer) - normalTime) < 0.05, "back to normal speed")
end)

test("the callback runs once, after the movement, and may start another", function()
    local dealer, calls = Dealer.new(), 0
    dealer:deal(HAND, function()
        calls = calls + 1
        eq(dealer:busy(), false, "movement is over")
        dealer:startDouble()
    end)
    finish(dealer)
    eq(calls, 1)
    eq(dealer.slots[3].back, true, "second movement ran")
end)

test("one very long frame does not break a movement", function()
    local dealer = Dealer.new()
    dealer:deal(HAND)
    dealer:update(10)
    eq(dealer:busy(), false)
    atRest(dealer)
end)

test("clear stops a movement and does not call back", function()
    local dealer, called = Dealer.new(), false
    dealer:deal(HAND, function() called = true end)
    dealer:update(1.8)
    dealer:clear()
    dealer:update(5)
    eq(called, false)
    eq(next(dealer.slots), nil, "no cards")
    atRest(dealer)
end)

-- Steps through a movement and calls look(flyer) for every loose card.
local function watch(dealer, look)
    while dealer:busy() do
        dealer:update(1 / 120)
        for _, flyer in ipairs(dealer.flyers) do look(flyer) end
    end
end

test("the shuffle takes a card off the top and puts it back under the deck", function()
    local dealer = Dealer.new()
    dealer:run(function() dealer:shuffle(1) end)
    local wentOut, cameBack, lastX = false, false, Picture.DECK_X
    watch(dealer, function(flyer)
        if flyer.x > lastX then
            truthy(not flyer.under, "leaves from the top"); wentOut = true
        elseif flyer.x < lastX then
            truthy(flyer.under, "returns underneath"); cameBack = true
        end
        lastX = flyer.x
    end)
    truthy(wentOut and cameBack, "moved both ways")
    atRest(dealer)
end)

test("dealt cards always come off the top of the deck", function()
    local dealer = Dealer.new()
    dealer:deal(HAND, nil, { noShuffle = true })
    watch(dealer, function(flyer) truthy(not flyer.under, "deal") end)
    dealer:replace(HAND, { 1, 5 })
    watch(dealer, function(flyer) truthy(not flyer.under, "draw") end)
end)

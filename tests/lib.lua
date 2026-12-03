-- Tiny test runner for plain LuaJIT (no LÖVE needed).
local T = { tests = {}, failures = 0 }

function T.test(name, fn)
    table.insert(T.tests, { name = name, fn = fn })
end

function T.eq(actual, expected, label)
    if actual ~= expected then
        error(string.format("%sexpected %s, got %s",
            label and (label .. ": ") or "", tostring(expected), tostring(actual)), 2)
    end
end

function T.truthy(value, label)
    if not value then error((label or "value") .. " should be truthy", 2) end
end

function T.run()
    for _, t in ipairs(T.tests) do
        local ok, err = pcall(t.fn)
        if ok then
            print("  ok   " .. t.name)
        else
            T.failures = T.failures + 1
            print("  FAIL " .. t.name .. "\n       " .. tostring(err))
        end
    end
    print(string.format("%d tests, %d failed", #T.tests, T.failures))
    os.exit(T.failures == 0 and 0 or 1)
end

-- "Ah Kd 10s JO" -> list of cards. JO is the joker. Ranks: 2-10, J, Q, K, A (A = 14).
local RANKS = { J = 11, Q = 12, K = 13, A = 14 }
function T.hand(text)
    local cards = {}
    for token in text:gmatch("%S+") do
        if token == "JO" then
            table.insert(cards, { joker = true })
        else
            local rank, suit = token:match("^(%w-)([hdcs])$")
            table.insert(cards, { rank = RANKS[rank] or tonumber(rank), suit = suit })
        end
    end
    return cards
end

return T

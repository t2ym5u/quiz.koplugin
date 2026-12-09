-- A question bank in Lua (the player's own, in KOReader's folder, or the
-- bundled one) runs with nothing in reach: it can only return data, not
-- delete or write files (audit 2026-12-08, L14).
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"

local QuizBank = dofile(DIR .. "quiz_bank.lua")

describe("QuizBank.loadLua", function()
    local tmp, victim

    setup(function()
        tmp = os.tmpname()
        victim = os.tmpname()
        local f = assert(io.open(victim, "w")); f:write("keep me"); f:close()
    end)

    teardown(function()
        os.remove(tmp)
        os.remove(victim)
    end)

    local function bank(src)
        local f = assert(io.open(tmp, "w")); f:write(src); f:close()
        return QuizBank.loadLua(tmp)
    end

    it("loads a bank that only returns data", function()
        local data = bank('return { Animals = { { question = "Q?", answer = "A" } } }')
        assert.is_table(data)
        assert.equals("A", data.Animals[1].answer)
    end)

    it("still loads the bundled banks", function()
        for _i, lang in ipairs({ "fr", "en" }) do
            local data = QuizBank.loadLua(DIR .. "quiz_questions_" .. lang .. ".lua")
            assert.is_table(data, lang)
            assert.is_not_nil(next(data), lang)
        end
    end)

    it("gives a bank no access to os, io or require", function()
        assert.is_nil(bank(string.format(
            'os.remove(%q)\nreturn { Animals = { { question = "Q?", answer = "A" } } }', victim)))
        assert.is_nil(bank(string.format(
            'local f = io.open(%q, "w"); f:write("gone"); f:close()\nreturn { Animals = {} }', victim)))
        assert.is_nil(bank('return { Animals = { { question = require("os").getenv("HOME") } } }'))
        local f = assert(io.open(victim, "r"))
        assert.equals("keep me", f:read("*a"))
        f:close()
    end)

    it("refuses a precompiled bank", function()
        assert.is_nil(bank("\27Lua garbage"))
    end)
end)

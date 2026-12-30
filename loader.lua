-- OpenHub loader | без ключей, открытый код
local URL = "https://raw.githubusercontent.com/n0way1717171717-collab/n0way1717171717.github.io/main/hub.lua"

local ok, err = pcall(function()
    loadstring(game:HttpGet(URL))()
end)

if not ok then
    warn("[OpenHub] Ошибка загрузки: " .. tostring(err))
end

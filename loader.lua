-- xSerndev Blox Fruits loader (cache-busted: always the newest push)
local url = "https://raw.githubusercontent.com/RealClavo/xserndev-bloxfruits/main/xsern_blox_v6_2.lua?t=" .. tostring(math.floor(tick()))
loadstring(game:HttpGet(url))()

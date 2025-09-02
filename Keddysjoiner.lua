-- FULL KEDDYS JOINER (fixed: will NOT join until Auto Join is toggled ON and a valid Min M/s is set)
-- Services
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

-- Config
local validKey = "Kkk"
local WS_URL = "ws://5.255.97.147:6767/script"

-- Debug helper
local function dbg(...)
    local ok, _ = pcall(print, "[KeddysJoiner]", ...)
    return ok
end

-- ========== KEY GUI ==========
local KeyGui = Instance.new("ScreenGui")
KeyGui.Name = "KeddysKeyUI"
KeyGui.ResetOnSpawn = false
KeyGui.Parent = CoreGui

local KeyFrame = Instance.new("Frame")
KeyFrame.Size = UDim2.new(0,320,0,130)
KeyFrame.Position = UDim2.new(0.5,-160,0.4,-65)
KeyFrame.BackgroundColor3 = Color3.fromRGB(0,0,0)
KeyFrame.BorderSizePixel = 0
KeyFrame.Parent = KeyGui

local KeyGlow = Instance.new("UIStroke")
KeyGlow.Thickness = 2
KeyGlow.Color = Color3.fromRGB(255,255,255)
KeyGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
KeyGlow.Parent = KeyFrame

local KeyCorner = Instance.new("UICorner")
KeyCorner.CornerRadius = UDim.new(0,12)
KeyCorner.Parent = KeyFrame

local KeyLabel = Instance.new("TextLabel")
KeyLabel.Size = UDim2.new(1,-20,0,36)
KeyLabel.Position = UDim2.new(0,10,0,8)
KeyLabel.BackgroundTransparency = 1
KeyLabel.Text = "Enter Your Secret Key"
KeyLabel.TextColor3 = Color3.fromRGB(255,255,255)
KeyLabel.Font = Enum.Font.GothamBlack
KeyLabel.TextSize = 18
KeyLabel.TextXAlignment = Enum.TextXAlignment.Center
KeyLabel.Parent = KeyFrame

local KeyBox = Instance.new("TextBox")
KeyBox.Size = UDim2.new(1,-20,0,34)
KeyBox.Position = UDim2.new(0,10,0,46)
KeyBox.BackgroundColor3 = Color3.fromRGB(0,0,0)
KeyBox.TextColor3 = Color3.fromRGB(255,255,255)
KeyBox.ClearTextOnFocus = false
KeyBox.PlaceholderText = "" -- empty default
KeyBox.Text = ""
KeyBox.Font = Enum.Font.Gotham
KeyBox.TextSize = 16
KeyBox.Parent = KeyFrame

local UnlockButton = Instance.new("TextButton")
UnlockButton.Size = UDim2.new(1,-20,0,30)
UnlockButton.Position = UDim2.new(0,10,0,88)
UnlockButton.BackgroundColor3 = Color3.fromRGB(0,0,0)
UnlockButton.Text = "Unlock"
UnlockButton.TextColor3 = Color3.fromRGB(255,255,255)
UnlockButton.Font = Enum.Font.GothamBold
UnlockButton.TextSize = 16
UnlockButton.Parent = KeyFrame

-- ========== MAIN GUI CREATOR ==========
local function createMainGUI()
    -- config storage (hwid-based)
    local hwid = "unknown_hwid"
    pcall(function() hwid = game:GetService("RbxAnalyticsService"):GetClientId() end)
    local cfgFile = "autojoin_"..hwid..".json"
    local function loadConfig()
        if isfile and isfile(cfgFile) then
            local ok, data = pcall(function() return HttpService:JSONDecode(readfile(cfgFile)) end)
            if ok and type(data) == "table" then return data end
        end
        return { MinMS = 1000000 }
    end
    local function saveConfig(cfg)
        if writefile then writefile(cfgFile, HttpService:JSONEncode(cfg)) end
    end

    local cfg = loadConfig()
    local MinMS = cfg.MinMS or 1000000
    local AutoJoinEnabled = false
    local Scanning = false -- IMPORTANT: only when true will the WS messages attempt to join

    -- new helper to avoid FocusLost/toggle race
    local wasAutoJoinOnFocus = false

    -- GUI
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "KeddysJoinerUI"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = CoreGui

    local MainFrame = Instance.new("Frame")
    MainFrame.Size = UDim2.new(0,300,0,170)
    MainFrame.Position = UDim2.new(0.5,-150,0.4,-85)
    MainFrame.BackgroundColor3 = Color3.fromRGB(0,0,0)
    MainFrame.BorderSizePixel = 0
    MainFrame.Active = true
    MainFrame.Draggable = true
    MainFrame.Parent = ScreenGui

    local MainGlow = Instance.new("UIStroke")
    MainGlow.Thickness = 2
    MainGlow.Color = Color3.fromRGB(255,255,255)
    MainGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    MainGlow.Parent = MainFrame

    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0,12)
    MainCorner.Parent = MainFrame

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1,0,0,36)
    Title.Position = UDim2.new(0,0,0,6)
    Title.BackgroundTransparency = 1
    Title.Text = "★ Keddys Joiner ★"
    Title.TextColor3 = Color3.fromRGB(255,255,255)
    Title.Font = Enum.Font.GothamBlack
    Title.TextSize = 20
    Title.TextXAlignment = Enum.TextXAlignment.Center
    Title.Parent = MainFrame

    local StatusLabel = Instance.new("TextLabel")
    StatusLabel.Size = UDim2.new(1,-20,0,18)
    StatusLabel.Position = UDim2.new(0,10,0,46)
    StatusLabel.BackgroundTransparency = 1
    StatusLabel.Text = "Status: Waiting..."
    StatusLabel.TextColor3 = Color3.fromRGB(255,255,255)
    StatusLabel.Font = Enum.Font.Gotham
    StatusLabel.TextSize = 13
    StatusLabel.TextXAlignment = Enum.TextXAlignment.Center
    StatusLabel.Parent = MainFrame

    local Toggle = Instance.new("TextButton")
    Toggle.Size = UDim2.new(1,-20,0,30)
    Toggle.Position = UDim2.new(0,10,0,70)
    Toggle.BackgroundColor3 = Color3.fromRGB(36,36,36)
    Toggle.Text = "Auto Join: OFF"
    Toggle.TextColor3 = Color3.fromRGB(255,255,255)
    Toggle.Font = Enum.Font.GothamBold
    Toggle.TextSize = 15
    Toggle.Parent = MainFrame

    local MinLabel = Instance.new("TextLabel")
    MinLabel.Size = UDim2.new(0.6,-10,0,18)
    MinLabel.Position = UDim2.new(0,10,0,106)
    MinLabel.BackgroundTransparency = 1
    MinLabel.Text = "Min M/s:"
    MinLabel.TextColor3 = Color3.fromRGB(255,255,255)
    MinLabel.Font = Enum.Font.Gotham
    MinLabel.TextSize = 13
    MinLabel.TextXAlignment = Enum.TextXAlignment.Left
    MinLabel.Parent = MainFrame

    local MinDisplay = Instance.new("TextLabel")
    MinDisplay.Size = UDim2.new(0.35,-10,0,18)
    MinDisplay.Position = UDim2.new(0.6,0,0,106)
    MinDisplay.BackgroundTransparency = 1
    MinDisplay.Text = string.format("%.1fM", MinMS/1000000)
    MinDisplay.TextColor3 = Color3.fromRGB(255,255,255)
    MinDisplay.Font = Enum.Font.Gotham
    MinDisplay.TextSize = 13
    MinDisplay.TextXAlignment = Enum.TextXAlignment.Right
    MinDisplay.Parent = MainFrame

    local MinBox = Instance.new("TextBox")
    MinBox.Size = UDim2.new(1,-20,0,24)
    MinBox.Position = UDim2.new(0,10,0,128)
    MinBox.BackgroundColor3 = Color3.fromRGB(30,30,30)
    MinBox.TextColor3 = Color3.fromRGB(255,255,255)
    MinBox.Font = Enum.Font.Gotham
    MinBox.TextSize = 14
    MinBox.ClearTextOnFocus = false
    MinBox.Text = tostring(MinMS/1000000)
    MinBox.Parent = MainFrame

    -- Toggle behavior
    Toggle.MouseButton1Click:Connect(function()
        AutoJoinEnabled = not AutoJoinEnabled
        Toggle.Text = "Auto Join: "..(AutoJoinEnabled and "ON" or "OFF")
        Toggle.TextColor3 = AutoJoinEnabled and Color3.fromRGB(255,100,100) or Color3.fromRGB(255,255,255)

        if AutoJoinEnabled then
            local v = tonumber(MinBox.Text)
            if not v then
                StatusLabel.Text = "Status: Enter valid Min M/s (1-10) to start"
                AutoJoinEnabled = false
                Toggle.Text = "Auto Join: OFF"
                Toggle.TextColor3 = Color3.fromRGB(255,255,255)
                return
            end
            Scanning = true
            StatusLabel.Text = "Status: Scanning..."
            dbg("AutoJoin enabled; scanning started. MinM/s:", v)
        else
            Scanning = false
            StatusLabel.Text = "Status: Stopped"
            dbg("AutoJoin disabled; scanning stopped.")
        end
    end)

    -- record whether AutoJoin was ON when the user focused the MinBox (avoids toggle race)
    MinBox.Focused:Connect(function()
        wasAutoJoinOnFocus = AutoJoinEnabled
    end)

    -- Improved FocusLost: only reset AutoJoin if the value changed AND the box was focused while AutoJoin was ON
    MinBox.FocusLost:Connect(function(enterPressed)
        local v = tonumber(MinBox.Text)
        if v then
            local newMinMS = math.clamp(v * 1000000, 1000000, 10000000)
            if newMinMS ~= MinMS then
                MinMS = newMinMS
                MinBox.Text = tostring(MinMS/1000000)
                MinDisplay.Text = string.format("%.1fM", MinMS/1000000)
                saveConfig({ MinMS = MinMS })

                -- Only reset Auto Join if the user started editing while AutoJoin was ON
                if wasAutoJoinOnFocus then
                    AutoJoinEnabled = false
                    Scanning = false
                    Toggle.Text = "Auto Join: OFF"
                    Toggle.TextColor3 = Color3.fromRGB(255,255,255)
                    StatusLabel.Text = "Status: Auto Join reset (number changed)"
                    dbg("Auto Join reset because Min M/s changed while scanning")
                end
            else
                MinBox.Text = tostring(MinMS/1000000)
            end
        else
            MinBox.Text = tostring(MinMS/1000000)
        end
    end)

    local function getMinMS()
        local v = tonumber(MinBox.Text)
        if v then return math.clamp(v * 1000000, 1000000, 10000000) end
        return 1000000
    end

    -- Robust extractor (unchanged)
    local function extractMoneyFromObj(obj)
        local candidates = {}
        if type(obj) == "table" then
            for _,k in ipairs({"money","money_per_sec","money_per_second","money_persec","money_perSec","moneyPerSec","money_per_s","money_per/s","money_per_second_str","money_persec_str"}) do
                if obj[k] then table.insert(candidates, tostring(obj[k])) end
            end
            if obj.info and type(obj.info) == "string" then table.insert(candidates, obj.info) end
            if obj.all_data and type(obj.all_data) == "string" then table.insert(candidates, obj.all_data) end
        end
        for _,s in ipairs(candidates) do
            local m = s:match("%$%s*(%d+%.?%d*)([MKmk])%s*/?s?")
            if m then
                local num = tonumber(s:match("%$%s*(%d+%.?%d*)")) or tonumber(s:match("(%d+%.?%d*)"))
                local suf = s:match("%$%s*%d+%.?%d*([MKmk])")
                if num then
                    if suf == "M" or suf == "m" then return num * 1000000 end
                    if suf == "K" or suf == "k" then return num * 1000 end
                    return num
                end
            end
            local num2, suf2 = s:match("(%d+%.?%d*)([MKmk])")
            if num2 then
                num2 = tonumber(num2)
                if suf2 == "M" or suf2 == "m" then return num2 * 1000000 end
                if suf2 == "K" or suf2 == "k" then return num2 * 1000 end
                return num2
            end
        end
        local ok, enc = pcall(function() return HttpService:JSONEncode(obj) end)
        local hay = (ok and enc) or tostring(obj)
        local findPatterns = {
            "%$%s*(%d+%.?%d*)([MKmk])%s*/?s?",
            "(%d+%.?%d*)([MKmk])%s*/?s?",
            "%$%s*(%d+%.?%d*)",
            "(%d+%.?%d*)%s*/?s?"
        }
        for _,pat in ipairs(findPatterns) do
            local n,suf = hay:match(pat)
            if n then
                local num = tonumber(n)
                if not num then return 0 end
                if suf == "M" or suf == "m" then return num * 1000000 end
                if suf == "K" or suf == "k" then return num * 1000 end
                return num
            end
        end
        return 0
    end

    local function processServerObject(obj)
        if type(obj) ~= "table" then return end
        -- only act if scanning is enabled
        if not Scanning then
            -- not scanning: ignore
            return
        end
        local moneyVal = extractMoneyFromObj(obj)
        if moneyVal == 0 then
            dbg("Could not extract money from server object")
            return
        end
        local joinScript = obj.join_script or obj.joinScript or obj.joinScriptCode or obj["join_script"]
        if not joinScript then
            dbg("No join_script in object; skipping. money:", moneyVal)
            return
        end
        local minNow = getMinMS()
        dbg("Server money:", moneyVal, "minNow:", minNow)
        if moneyVal >= minNow then
            StatusLabel.Text = "Status: Joining "..tostring(obj.name or obj.info or (obj.money or obj.money_per_sec or tostring(moneyVal)))
            dbg("Joining server with money:", moneyVal)
            local func, err = loadstring(joinScript)
            if func then
                pcall(func)
            else
                warn("Failed to load join_script:", err)
            end
        end
    end

    -- WebSocket (runs in coroutine so GUI loads regardless)
    coroutine.wrap(function()
        if not WebSocket then
            StatusLabel.Text = "Status: Executor does not support WebSocket"
            dbg("Executor lacks WebSocket")
            return
        end

        local ok, wsOrErr = pcall(function() return WebSocket.connect(WS_URL) end)
        if not ok or not wsOrErr then
            StatusLabel.Text = "Status: Failed to connect WebSocket"
            dbg("WS connect error:", wsOrErr)
            return
        end
        local ws = wsOrErr
        StatusLabel.Text = "Status: Connected"
        dbg("WebSocket connected")

        ws.OnMessage:Connect(function(msg)
            dbg("WS msg:", msg)
            local ok2, data = pcall(function() return HttpService:JSONDecode(msg) end)
            if not ok2 or type(data) ~= "table" then return end

            local typ = data.type
            if typ == "server_update" or typ == "snapshot" or typ == "update" then
                local payload = data.data or data.payload or data
                if type(payload) == "table" then
                    if #payload > 0 then
                        for i=1,#payload do processServerObject(payload[i]) end
                    else
                        processServerObject(payload)
                    end
                end
            else
                if data.data and type(data.data) == "table" then
                    if #data.data > 0 then
                        for i=1,#data.data do processServerObject(data.data[i]) end
                    else
                        processServerObject(data.data)
                    end
                end
            end
        end)
    end)()
end

-- Unlock action
UnlockButton.MouseButton1Click:Connect(function()
    if KeyBox.Text == validKey then
        KeyGui:Destroy()
        createMainGUI()
        dbg("Key accepted, main GUI created")
    else
        KeyBox.Text = ""
        KeyBox.PlaceholderText = "Wrong Key!"
        dbg("Wrong key entered")
    end
end)

dbg("Script loaded. Key GUI visible.")

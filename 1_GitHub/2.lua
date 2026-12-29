-- ====================================================================
--V6100 ( Universal FIX) - VERSION 3500
-- UNIVERSAL: Works on Global / KR / VN / TW / BGMI / any version
-- FIXED: Bat/Transformation revert works (exclusion list applied)
-- ====================================================================

-- ====================================================================
-- UNIVERSAL PACKAGE DETECTION
-- ====================================================================
local SUPPORTED_PACKAGES = {
    ["com.tencent.ig"]        = "Global",
    ["com.pubg.krmobile"]     = "Korea",
    ["com.vng.pubgmobile"]    = "Vietnam",
    ["com.rekoo.pubgm"]       = "Taiwan",
    ["com.pubg.imobile"]      = "BGMI",
    ["com.pubg.krmobile.ig"]  = "Korea-Alt",
    ["com.tencent.tmgp.pubgmhd"] = "CN",
    ["com.tencent.tmgp.pubgm"] = "CN-Alt",
}

local packageName = nil
local gameRegion = "Unknown"

pcall(function()
    local KSL = import("KismetSystemLibrary")
    if KSL and KSL.GetGameBundleId then
        packageName = KSL:GetGameBundleId()
    end
end)

if not packageName then
    local probes = {
        "com.tencent.ig", "com.pubg.krmobile", "com.vng.pubgmobile",
        "com.rekoo.pubgm", "com.pubg.imobile", "com.tencent.tmgp.pubgmhd",
        "com.tencent.tmgp.pubgm"
    }
    for _, pkg in ipairs(probes) do
        local f = io.open("//storage/emulated/0/Android/data/" .. pkg .. "/", "r")
        if f then f:close() packageName = pkg break end
    end
end

if not packageName then
    packageName = "com.tencent.ig"
end

gameRegion = SUPPORTED_PACKAGES[packageName] or "Unknown"
print("[RJ MOD] Package: " .. packageName .. " (" .. gameRegion .. ")")

-- ====================================================================
-- UNIVERSAL PATHS
-- ====================================================================
local PATHS = {
    PubgData     = "//storage/emulated/0/Android/data/" .. packageName .. "/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/",
    Paks         = nil,
    SaveGames    = nil,
    Cache        = nil,
}
PATHS.Paks      = PATHS.PubgData .. "Paks/"
PATHS.SaveGames = PATHS.PubgData .. "SaveGames/"
PATHS.Cache     = PATHS.PubgData .. "image_download_mgr/temporary/Daliy/imgdownload_20713/"

-- ====================================================================
-- BRPlayerCharacterBase declaration
-- ====================================================================
local BRPlayerCharacterBase = { ServerRPC = {}, ClientRPC = {}, MulticastRPC = {} }
BRPlayerCharacterBase.ServerRPC.ServerRPC_NearDeathGiveupRescue = { Reliable = true, Params = {} }
BRPlayerCharacterBase.ServerRPC.ServerRPC_CarryDeadBox = { Reliable = true, Params = { UEnums.EPropertyClass.Object } }
BRPlayerCharacterBase.ServerRPC.RPC_Server_GmPlayAction = { Reliable = true, Params = { UEnums.EPropertyClass.Int } }
BRPlayerCharacterBase.MulticastRPC.MulticastRPC_GmPlayAction = { Reliable = true, Params = { UEnums.EPropertyClass.Int } }
BRPlayerCharacterBase.ClientRPC.RPC_Client_SetShouldCheckPassWall = { Reliable = true, Params = { UEnums.EPropertyClass.Bool } }
BRPlayerCharacterBase.ClientRPC.ClientRPC_TriggerHighlightMoment = { Reliable = true, Params = { UEnums.EPropertyClass.UInt32, UEnums.EPropertyClass.UInt32 } }

local ENetRole = import("ENetRole")
local EPawnState = import("EPawnState")

local GameplayData = nil
pcall(function() GameplayData = require("GameLua.GameCore.Data.GameplayData") end)
if not GameplayData then
    pcall(function() GameplayData = require("GameLua.GameCore.Data.GameplayData") end)
end

local GamePlayTools = nil
pcall(function() GamePlayTools = require("GameLua.Mod.BaseMod.Common.GamePlayTools") end)
if not GamePlayTools then
    pcall(function() GamePlayTools = require("GameLua.Mod.BaseMod.Common.GamePlayTools") end)
end

-- ====================================================================
-- UNIVERSAL SAFE HELPERS
-- ====================================================================
local function safeRequire(...)
    local ok, result = pcall(require, ...)
    if ok and result then return result end
    return nil
end

local function safeTryModule(paths)
    for _, p in ipairs(paths) do
        local m = safeRequire(p)
        if m then return m, p end
    end
    return nil, nil
end

local function safeImport(name)
    local ok, result = pcall(import, name)
    if ok and result then return result end
    return nil
end

-- Kuch builds me FVector / FVector2D global nahi hote (Counter, ESP marks fail ho jate the).
-- Yahan ek hi baar set kar dete hain.
if rawget(_G, "FVector2D") == nil then
    local V2 = safeImport("Vector2D")
    if V2 then _G.FVector2D = V2 end
end
if rawget(_G, "FVector") == nil then
    local V3 = safeImport("Vector")
    if V3 then _G.FVector = V3 end
end

-- ====================================================================
-- [32BIT-FIX]
-- ====================================================================
local IS_32BIT = false
pcall(function()
    if jit and jit.arch then
        IS_32BIT = (jit.arch == "x86" or jit.arch == "arm")
    else
        local probe = collectgarbage("count")
        IS_32BIT = (probe > 0 and tostring(2^31) ~= "2147483648")
    end
end)

local LIMITS = {
    MAX_BOT_CACHE       = IS_32BIT and 200 or 800,
    MAX_VIS_CACHE       = IS_32BIT and 60  or 200,
    MAX_MID_CACHE       = IS_32BIT and 120 or 500,
    MAX_ENEMY_MARKS     = IS_32BIT and 40  or 100,
    MAX_TRACKED_MARKS   = IS_32BIT and 80  or 250,
    ESP_MAX_DISTANCE    = IS_32BIT and 250 or 400,
    BONE_ESP_MAX_DIST   = IS_32BIT and 100 or 250,
    AIMBOT_TICK         = IS_32BIT and 0.033 or 0.016,
    MAIN_TICK           = IS_32BIT and 0.4   or 0.3,
    CONFIG_SAVE_INTERVAL= IS_32BIT and 10    or 3,
    AUTO_HEAD_DEFAULT   = not IS_32BIT,
    ESP6_DEFAULT        = not IS_32BIT,
    ESPVIPPRO_DEFAULT   = not IS_32BIT,
    MAX_ESP_LINES       = IS_32BIT and 15  or 40,
    ESP_LINE_UPDATE     = IS_32BIT and 0.033 or 0.016,
    ESP_LINE_THICKNESS  = 0.8,
    ESP_LINE_MAX_DIST   = IS_32BIT and 300 or 600,
    ESP_LINE_SMOOTH     = 0.35,
    VIS_CACHE_TIME      = 0.15,
}

-- ====================================================================
-- TIME-LIMIT CHECK
-- ====================================================================
-- Expiry date (change these values if you want a different expiry)
local EXPIRY_DATE = { year = 2027, month = 12, day = 31, hour = 23, min = 59, sec = 0 }
local limitTime = os.time(EXPIRY_DATE)
local currentTime = os.time(os.date("!*t"))
local isExpired = false

pcall(function()
    local fileName = ".sys_time_cache"
    local paths = {
        PATHS.SaveGames .. fileName,
        PATHS.Cache .. fileName,
        "ShadowTrackerExtra/Saved/SaveGames/" .. fileName,
        "../../ShadowTrackerExtra/Saved/SaveGames/" .. fileName,
    }
    local tm = package.loaded["client.logic.common.TimeManager"]
    if not tm then
        local s, r = pcall(require, "client.logic.common.TimeManager")
        if s and r then tm = r end
    end
    if tm and type(tm.GetServerTime) == "function" then
        local serverTime = tm.GetServerTime()
        if serverTime and serverTime > 1700000000 then currentTime = serverTime end
    end
    local lastSeenTime = 0
    for _, path in ipairs(paths) do
        local file = io.open(path, "r")
        if file then
            local data = file:read("*a")
            local savedTime = tonumber(data) or 0
            if savedTime > lastSeenTime then lastSeenTime = savedTime end
            file:close()
        end
    end
    if currentTime < lastSeenTime then
        currentTime = lastSeenTime
    else
        for _, path in ipairs(paths) do
            local file = io.open(path, "w")
            if file then file:write(tostring(currentTime)); file:close() end
        end
    end
end)
isExpired = (currentTime > limitTime)

-- ====================================================================
-- SOHAILPG1 GUARD v2.0.0 (NEW BYPASS)
-- Brand: SohailPG1 | Telegram: @SohailPG1
-- ====================================================================
do
  local function __SohailPG1GuardMain()
--[[
=====================================================================
  SohailPG1 GUARD  |  standalone runtime shield  |  v2.0.0
  Brand     : SohailPG1
  Telegram  : @SohailPG1
  Design    : cached, incremental, watchdog driven, fail-safe
=====================================================================
]]

local Guard = {}
_G.SohailPG1Guard = Guard

Guard.BRAND = "SohailPG1"
Guard.VERSION = "2.0.0"
Guard.CONFIG = {
  DEBUG = false,
  HEARTBEAT = 4.0,
  FULL_EVERY = 15,
  LOG_TAG = "[SohailPG1]",
}

----------------------------------------------------------------------
-- shared functions (no per-beat closure garbage)
----------------------------------------------------------------------

local function noop() end
local function ret0() return 0 end
local function retNil() return nil end
local function retTrue() return true end
local function retFalse() return false end
local function retEmpty() return "" end
local function retDSVer() return "44.7.0.0" end
local function retAppVer() return "4.7.0.99999" end
local function retValidDevice() return "VALID_DEVICE" end
local function retValid() return "VALID" end
local function retSafeObf() return "SAFE_OBFUSCATION" end

local S = {
  installed = false,
  targets = {},
  refs = {},
  hidden = {},
  beats = 0,
  fullCount = 0,
  lightMode = false,
  eventCache = {},
  packetCache = {},
  valueFns = {},
  requireRetry = {},
  batchPatched = setmetatable({}, { __mode = "k" }),
  reportPatched = setmetatable({}, { __mode = "k" }),
  gokubaPatched = setmetatable({}, { __mode = "k" }),
  eigenHolders = setmetatable({}, { __mode = "k" }),
  weaponCache = nil,
}
Guard._state = S

----------------------------------------------------------------------
-- small helpers
----------------------------------------------------------------------

local function trace(...)
  if not Guard.CONFIG.DEBUG then
    return
  end
  local parts = { Guard.CONFIG.LOG_TAG }
  for i = 1, select("#", ...) do
    parts[#parts + 1] = tostring(select(i, ...))
  end
  pcall(print, table.concat(parts, " "))
end

local function safe(fn, ...)
  if type(fn) ~= "function" then
    return nil
  end
  local ok, a, b = pcall(fn, ...)
  if ok then
    return a, b
  end
  trace("safe:", a)
  return nil
end

local function loadedModule(path)
  local pkg = rawget(_G, "package")
  if type(pkg) == "table" and type(pkg.loaded) == "table" then
    local mod = pkg.loaded[path]
    if mod ~= nil then
      return mod
    end
  end
  local mod = rawget(_G, path)
  if mod ~= nil then
    return mod
  end
  return nil
end

local function acquireModule(path)
  local mod = loadedModule(path)
  if mod ~= nil then
    return mod
  end
  if S.lightMode then
    return nil
  end
  local retryAt = S.requireRetry[path]
  if retryAt and S.fullCount < retryAt then
    return nil
  end
  local ok, res = pcall(require, path)
  if ok and res ~= nil then
    S.requireRetry[path] = nil
    return res
  end
  S.requireRetry[path] = S.fullCount + 4
  return nil
end

local function valueFn(value)
  if value == 0 then
    return ret0
  elseif value == true then
    return retTrue
  elseif value == false then
    return retFalse
  elseif value == "" then
    return retEmpty
  end
  local fn = S.valueFns[value]
  if not fn then
    fn = function()
      return value
    end
    S.valueFns[value] = fn
  end
  return fn
end

local function assignIfChanged(mod, key, fn)
  if type(mod) ~= "table" then
    return
  end
  if rawget(mod, key) ~= fn then
    mod[key] = fn
  end
end

local function patchFields(mod, names, value)
  if type(mod) ~= "table" then
    return
  end
  if value == nil then
    value = 0
  end
  local fn = valueFn(value)
  for i = 1, #names do
    local name = names[i]
    if rawget(mod, name) ~= fn then
      mod[name] = fn
    end
  end
end

local function patchReturns(mod, map)
  if type(mod) ~= "table" then
    return
  end
  for name, value in pairs(map) do
    local fn = value
    if type(fn) ~= "function" then
      fn = valueFn(fn)
    end
    if rawget(mod, name) ~= fn then
      mod[name] = fn
    end
  end
end

local function silentProxy(label, fallback)
  local fallbackFn = function()
    return fallback
  end
  local proxy = {}
  setmetatable(proxy, {
    __index = function()
      return fallbackFn
    end,
    __call = function()
      return fallback
    end,
    __tostring = function()
      return "SohailPG1Proxy:" .. tostring(label)
    end,
  })
  return proxy
end

local function validObject(obj)
  if not obj then
    return false
  end
  local sl = rawget(_G, "slua")
  if sl and type(sl.isValid) == "function" then
    local ok, res = pcall(sl.isValid, obj)
    if not ok or not res then
      return false
    end
  end
  return true
end

----------------------------------------------------------------------
-- version / client surface mask
----------------------------------------------------------------------

local CLIENT_FIXED = {
  SetTssNetworkStatus = noop,
  GetIsPlayerUsingVPN = ret0,
  GetAndroidSOVersion = ret0,
  GetNativeVersion = retDSVer,
  GetApplicationVersion = retAppVer,
  GetSrcVersion = retEmpty,
  MD5LuaString = ret0,
  OnPakFileCRCCheck = ret0,
  GetBlockCRC = ret0,
}

local function installVersionShield()
  safe(function()
    if Server ~= nil and Server.GetDSAppVersion ~= retDSVer then
      Server.GetDSAppVersion = retDSVer
    end
  end)

  safe(function()
    if Client == nil then
      return
    end

    patchReturns(Client, CLIENT_FIXED)

    if not S.clientMT then
      local existing = getmetatable(Client)
      local prevIndex = nil
      if type(existing) == "table" then
        prevIndex = rawget(existing, "__index")
      end

      local function clientIndex(target, key)
        if type(key) == "string" then
          local lower = string.lower(key)
          if string.find(lower, "check", 1, true)
            or string.find(lower, "verify", 1, true)
            or string.find(lower, "protect", 1, true)
            or string.find(lower, "client", 1, true)
            or string.find(lower, "report", 1, true)
            or string.find(lower, "integrity", 1, true)
            or string.find(lower, "tamper", 1, true)
            or string.find(lower, "signature", 1, true) then
            return retTrue
          end
        end
        if type(prevIndex) == "function" then
          return prevIndex(target, key)
        end
        if type(prevIndex) == "table" then
          return prevIndex[key]
        end
        return rawget(target, key)
      end

      S.clientMT = { __index = clientIndex }
    end

    if getmetatable(Client) ~= S.clientMT then
      setmetatable(Client, S.clientMT)
    end
  end)

  safe(function()
    if rawget(_G, "Tss") ~= nil or rawget(_G, "TSSSystem") ~= nil then
      if _G.Tss ~= S.tssProxy then
        S.tssProxy = silentProxy("Tss", 0)
        _G.Tss = S.tssProxy
      end
    end
  end)

  safe(function()
    if rawget(_G, "Higgs") ~= nil or rawget(_G, "HiggsSDK") ~= nil then
      if _G.Higgs ~= S.higgsProxy then
        S.higgsProxy = silentProxy("Higgs", 0)
        _G.Higgs = S.higgsProxy
      end
    end
  end)
end

----------------------------------------------------------------------
-- file / resource / basic report surface blockers
----------------------------------------------------------------------

local function installFileAssetShield()
  safe(function()
    local mgr = acquireModule("GameLua.GameCore.Module.Subsystem.SubsystemMgr")
    if mgr and type(mgr.Get) == "function" then
      local fileCheck = mgr:Get("FileCheckSubsystem")
      if fileCheck then
        assignIfChanged(fileCheck, "StartCheck", noop)
        assignIfChanged(fileCheck, "ReportAbnormalFile", noop)
      end
    end
  end)

  safe(function()
    local rep = acquireModule("client.slua.logic.report.EquipmentExceptionReport")
    if rep then
      assignIfChanged(rep, "Report", noop)
    end
  end)

  safe(function()
    local puffer = acquireModule("client.slua.logic.download.puffer.puffer_manager")
    if puffer and puffer.CheckResourceValid then
      assignIfChanged(puffer, "CheckResourceValid", retTrue)
    end
  end)

  safe(function()
    local avatar = acquireModule("AvatarUtils")
    if avatar and avatar.VerifyAvatarData then
      assignIfChanged(avatar, "VerifyAvatarData", retTrue)
    end
  end)
end

local BATCH_PATHS = {
  "client.slua.data.BasicData.BaseClass.BasicDataBatchClass",
  "client.slua.data.BasicData.BaseClass.BasicDataReport",
}

local function batchReqCleanup(self)
  if self and self._RemoveTimer then
    pcall(self._RemoveTimer, self)
  end
  if self then
    self._batchReqKeyTable = {}
    self._batchReqKeyTableCount = 0
  end
end

local function applyBatchModule(mod)
  if type(mod) ~= "table" then
    return
  end
  assignIfChanged(mod, "_SendReqMsg", noop)
  assignIfChanged(mod, "_BatchProcessing", noop)
  assignIfChanged(mod, "_BatchReqMsg", batchReqCleanup)
  assignIfChanged(mod, "ReportImmediate", noop)
  assignIfChanged(mod, "ReportDelay", retNil)
  assignIfChanged(mod, "OnImmediateReqMsg", noop)
  assignIfChanged(mod, "OnSendBatchReqMsg", noop)
end

local function installBatchShield()
  for i = 1, #BATCH_PATHS do
    safe(function()
      local mod = acquireModule(BATCH_PATHS[i])
      if mod then
        applyBatchModule(mod)
        S.batchPatched[mod] = true
      end
    end)
  end
end

local REPORT_PATHS = {
  "client.slua.logic.report.ClientToolsReport",
  "client.slua.logic.report.ToolReportUtil",
  "client.slua.logic.report.ReportPlatformCrashKit",
  "client.slua.data.BasicData.BasicDataTLogReport",
}

local function applyReportModule(mod)
  if type(mod) ~= "table" then
    return
  end
  for key, value in pairs(mod) do
    if type(value) == "function" then
      if rawget(mod, key) ~= noop then
        mod[key] = noop
      end
    end
  end
end

local function installReportModuleShield()
  for i = 1, #REPORT_PATHS do
    safe(function()
      local mod = acquireModule(REPORT_PATHS[i])
      if mod then
        applyReportModule(mod)
        S.reportPatched[mod] = true
      end
    end)
  end
end

local GOKUBA_PATH = "GameLua.Mod.BaseMod.Client.Security.Gokuba"
local GOKUBA_MARKERS = {
  "Init", "Start", "Check", "Scan", "Report", "Forward", "Feature",
  "Detect", "Collect", "Send", "Upload", "Verify", "Analyze",
  "Process", "Handle",
}

local function gokubaForwardZeros()
  return { 0, 0, 0, 0, 0 }
end

local function applyGokubaModule(mod)
  if type(mod) ~= "table" then
    return
  end
  assignIfChanged(mod, "ForwardFeature", gokubaForwardZeros)
  assignIfChanged(mod, "InitGokubaLogic", noop)
  local handle = rawget(mod, "TimerHandle")
  if handle then
    local ticker = loadedModule("common.time_ticker")
    if ticker and type(ticker.RemoveTimer) == "function" then
      pcall(ticker.RemoveTimer, handle)
    end
    mod.TimerHandle = nil
  end
  for name, fn in pairs(mod) do
    if type(fn) == "function" and type(name) == "string" then
      for i = 1, #GOKUBA_MARKERS do
        if string.find(name, GOKUBA_MARKERS[i], 1, true) then
          if rawget(mod, name) ~= noop then
            mod[name] = noop
          end
          break
        end
      end
    end
  end
end

local function applyGokubaLogic(logic)
  if type(logic) ~= "table" then
    return
  end
  assignIfChanged(logic, "ForwardFeature", noop)
  assignIfChanged(logic, "InitGokubaLogic", noop)
end

local function installGokubaShield()
  safe(function()
    local mod = acquireModule(GOKUBA_PATH)
    if mod then
      applyGokubaModule(mod)
      S.gokubaPatched[mod] = true
    end
  end)

  safe(function()
    local logic = rawget(_G, "GokubaLogic")
    if logic then
      applyGokubaLogic(logic)
    end
  end)
end

local function refreshLoadedModuleShields()
  for i = 1, #BATCH_PATHS do
    local mod = loadedModule(BATCH_PATHS[i])
    if mod and not S.batchPatched[mod] then
      applyBatchModule(mod)
      S.batchPatched[mod] = true
    end
  end
  for i = 1, #REPORT_PATHS do
    local mod = loadedModule(REPORT_PATHS[i])
    if mod and not S.reportPatched[mod] then
      applyReportModule(mod)
      S.reportPatched[mod] = true
    end
  end
  local gokuba = loadedModule(GOKUBA_PATH)
  if gokuba and not S.gokubaPatched[gokuba] then
    applyGokubaModule(gokuba)
    S.gokubaPatched[gokuba] = true
  end
  local logic = rawget(_G, "GokubaLogic")
  if logic then
    applyGokubaLogic(logic)
  end
end

----------------------------------------------------------------------
-- client-side data / telemetry classes
----------------------------------------------------------------------

local CLIENT_DATA_TARGETS = {
  {
    "client.slua.data.BasicData.BaseClass.BasicDataReport",
    {
      "ReportImmediate", "ReportDelay", "OnMergeReqMsg", "OnImmediateReqMsg",
      "OnSendBatchReqMsg", "_BatchReqMsg", "OnLogin",
    },
  },
  {
    "client.slua.data.BasicData.BaseClass.BasicDataBatchClass",
    {
      "DefineAndResetData", "OnSendBatchReqMsg", "OnMergeReqMsg", "GetKeyMapInfo",
      "BatchGetOrReqData", "AddBatchGetCache", "OnHandleBatchMsgDataAndCallback",
      "OnHandleBatchMsgCallback", "GetCacheDataStateByList", "_SendReqMsg",
      "_BatchProcessing", "_BatchReqMsg",
    },
  },
  {
    "client.slua.data.BasicData.BaseClass.BasicDataBaseClass",
    {
      "DefineAndResetData", "OnLogOut", "OnSendReqMsg", "OnPostSwitchGameStatus",
      "GetCacheData", "GetOrReqData", "OnHandleMsgDataAndCallback",
      "SetCacheMaxCount", "UpdateCacheKeyList", "CheckIsRemoveCache",
      "_SetDataCache", "_ReqData", "_CheckInWaiting", "_SetWaiting",
      "_SetCallback", "_ClearCallbackAndWaiting", "_SendReqMsg",
      "_GetCacheDataState",
    },
  },
  {
    "client.slua.data.BasicData.BasicDataTLogReport",
    {
      "OnSendBatchReqMsg", "OnImmediateReqMsg", "OnMergeReqMsg",
      "send_report_event_duration_log", "_GetParamData",
    },
  },
}

local SERVER_SECURITY_TARGETS = {
  {
    "GameLua.Mod.BaseMod.DS.Security.DSCreditTLogSubsystem",
    {
      "OnInit", "_OnPlayerSettlementStart", "_OnMaliciousTeammateDamage",
      "_GetCurrentTimeSeconds", "_HasFightingGameStateHappened",
      "_HasFinishedGameStateHappened", "_IsDuringFightingGameState",
      "_OnGameModeStateChange", "_OnPlayerJoin",
      "_ListenPlayerLostOrReconnectDelegate", "_HandlePlayerLostOrReconnect",
      "_HandleTeammateGrenadeDamage", "_MonitorPlayerInactivity",
      "_HandleTeammateMaliciousCarryBack", "_HandleExitTeamBeforeBoarding",
      "_HandleExitMatchDuringFighting", "_HasHealthyOnlineTeammate",
      "_IsPlayerHealthStatusHealthy", "_HasDisconnectedTeammate",
      "_GiveTeammateExemption", "_GetTeammateUIDList",
      "_HandleTeammateExplodeVehicle", "_GetPlayerUIDByPlayerKey",
      "_GetPlayerKeyByPlayerUID", "_RecordTLogForTeammateDamage",
      "_CreateBattleResultTLogForNegativePlayer",
      "_ConvertTeammateDamageTLogType", "_IsHealthStatusKnockDown",
      "_IsHealthStatusKilled", "_IsHealthStatusHealthy",
      "_ReportTLogOnGameModeFinished", "_IsBattleRoyaleGameMode",
      "_IsTeamDeathMatchGameMode", "_GetTableSize",
      "_GetTeammatePlayerStatesByPlayerKey", "_OnPlayerExitBattleInitiatively",
      "_HandleInitiativelyExitTeamBeforeBoarding",
      "_CreateBasicTLogTableForPlayer", "_PrintTLogBasicInfo",
      "_SendInitiativelyExitTeamBeforeBoardingTLog",
      "_IsGameModeEnabledForTeammateDamage",
      "_IsGameModeEnabledForExitTeamBeforeBoarding",
      "_IsGameModeEnabledForExitMatchDuringFighting",
      "_TellOtherTeammateExitTeamBeforeBoarding",
      "_AddExitTeamBeforeBoardingTeammates2PlayerBattleResult",
      "_AddBeHurtByTeammate2PlayerBattleResult", "_IsTeamDeathMatchRanking",
      "_HandlePlayerExitInPlane", "_AddExitInPlaneWithTeammateExitResult",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.DSGlueHiaSystem",
    {
      "OverrideTriggerRealtimeVerify", "PostInitSystems",
      "PostChangeLastFrameFightingState", "GetTowerLocationArray",
      "GetReviveEndTime",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.DSMaliciousTeammateDetectionSubsystem",
    {
      "OnMaliciousTeammateCarryBackDetected", "OnInit", "_OnNearDeathOrRescued",
      "_OnCharacterDied", "_HandleTeammateDirectDamage",
      "_HasFightingGameStateHappened", "_IsDuringFightingGameState",
      "_OnGameModeStateChange", "_IsHealthStatusKilled",
      "_IsTeammateExceptSelf", "_RecordJustifiableDefense",
      "IsJustifiableDefense",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.DSPVSSubsystem",
    {
      "OnInit", "_StartRefreshGameModeModTypeTimer", "_RefreshGameModeModType",
      "EditorTriggerCoronaLabVerify",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.DSQuickReportMaliciousTeammate",
    {
      "OnMaliciousTeammateDamage", "_HandleMaliciousCarryBack",
      "_HandleGrenadeDamage", "_HandleExplodeVehicle", "_ForbidTeammatePickup",
      "_SendVictimAndPerpetratorTips", "_SendPerpetratorWarningTips",
      "_SendVictimQuickReportTips", "_IsTeamDeathMatchGameMode",
      "_IsCreativeGameMode",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.DSReportPlayerSubsystem",
    {
      "OnInit", "_OnNearDeathOrRescued", "_OnPlayerSettlementStart",
      "_OnTeammateDamage", "_AddMLKillerUIDToBattleResult",
      "_AddFatalDamagerMapToBattleResult", "_AddKnockDownerToBattleResult",
      "_AddKillerToBattleResult", "_FindCacheByUID", "_GetFatalDamagerMap",
      "_AssignTeammateInTeamIndex", "_IsHealthStatusKilled",
      "_RecordTeammateMurderer", "_AddTeammateMurderToBattleResult",
      "_IsBattleResultTableValid", "_SaveHistoricalTeammateInfo",
      "_RecordFatalDamager", "_OnCharacterDied", "_OnPlayerReconnect",
      "_SyncFatalDamagerMap", "_AddGameModeTypeToBattleResult",
      "_UpdateMLAIUID", "_AddEnemyMapToBattleResult", "_OnNoNetStartUpDoor",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.DSSecurityNotifySystem",
    {
      "Initialize", "Notify", "SaveInfo", "PlayerHasLogin",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.DSSecurityTLogSubsystem",
    {
      "OnInit", "_OnReportServerJumpFlow", "_InitWhenEditor", "_OnDevAlert",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.KillFrequencyLimiter",
    {
      "OverrideIsEnableRunning", "OverrideIsGeneralShooting",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.HawkEyeSpectate.DSHawkEyePatrolSubsystem",
    {
      "OnInit", "_OnCharacterDied", "_OnWatchPlayerExit", "_OnHawkReport",
      "_OnHawkImprison", "_OnPlayerRespawn", "_OnPlayerReconnect",
      "_OnSyncInspectorBroadcastCount", "_GetPlayerControllerByPlayerKey",
      "CheckPunishPlayer", "CheckInspectorBroadcast", "DoInspectorBroadcast",
      "ImprisonPlayer", "MarkSuspiciousPlayer", "_ReportCharacterDied",
      "IsExitedPlayerWantNextPatrol",
    },
  },
  {
    "GameLua.Mod.BaseMod.DS.Security.IllegalTeamUp.CNearbyButNoFireSystem",
    {
      "IsCheckPass1", "IsCheckPass2", "IsCheckPass5", "IsCheckPass6",
      "IsCheckPass7", "IsCheckPass8", "IsCheckPass11",
      "_IsPlayerSafeCallbackCheckPass",
    },
  },
  {
    "client.slua.logic.report.ReportPlatformCrashKit",
    {
      "Init", "ReInit", "IsWhite", "IsInCD", "IsCanReport", "Send",
      "SwitchLuaErrorTrace", "ForceSend", "_ConformSend", "SetXpcallLimit",
      "GetOpenBattleTrace", "AddServerTimeToCrashContext",
    },
  },
}

local function installTableMap(targets)
  for i = 1, #targets do
    safe(function()
      local path = targets[i][1]
      local names = targets[i][2]
      local mod = acquireModule(path)
      if mod then
        patchFields(mod, names, 0)
      end
    end)
  end
end

----------------------------------------------------------------------
-- log / eigen broadcast / weapon verification
----------------------------------------------------------------------

local LOG_SINKS = {
  "log", "log_warning", "log_error", "log_shipping_client",
  "log_format", "log_tree",
}
local LOG_UTIL_FIELDS = {
  "SetForceLog", "SetLogTreeEnable", "SetWriteLog",
}

local function installLogShield()
  for i = 1, #LOG_SINKS do
    local name = LOG_SINKS[i]
    if rawget(_G, name) ~= nil and rawget(_G, name) ~= noop then
      rawset(_G, name, noop)
    end
  end

  safe(function()
    local util = rawget(_G, "LogUtil")
    if type(util) == "table" then
      for i = 1, #LOG_UTIL_FIELDS do
        assignIfChanged(util, LOG_UTIL_FIELDS[i], noop)
      end
    end
  end)

  safe(function()
    local sandboxEnv = rawget(_G, "sandbox")
    if type(sandboxEnv) == "table" then
      assignIfChanged(sandboxEnv, "LogError", noop)
      assignIfChanged(sandboxEnv, "LogWarning", noop)
    end
  end)
end

local function installEigenShield()
  safe(function()
    local holders = S.eigenHolders
    for _, holder in pairs(_G) do
      if type(holder) == "table" and rawget(holder, "SendEigeninfo") ~= nil then
        holders[holder] = true
      end
    end
    for holder in pairs(holders) do
      if type(holder) == "table" then
        local current = rawget(holder, "SendEigeninfo")
        if current ~= nil and current ~= ret0 then
          holder.SendEigeninfo = ret0
        end
      end
    end
  end)
end

local WEAPON_FLAGS = {
  "GM_VerifyProjectileBulletShootPos",
  "GM_VerifyProjectileBulletShootPosByNetDelay",
  "GM_VerifyProjectileBulletPosBlock",
  "bVerityBlock",
  "bEnableReverseVerityBlock",
  "bVerifyGunPos",
  "bVerifyClientMuzzle",
  "bVerifyShootRange",
  "bVerifyShootDir",
  "bVerifyMuzzleImpactDir",
  "bVerifyMuzzleImpactDirIgnoreCrawl",
  "bVerifyShootPosInHistory",
  "bVerifyMuzzleLocus",
  "bVerifyShootPoint",
  "bVerifyBulletImpactOffset",
  "bVerifyClientHitAndBullet",
  "bVerifyCharacterImpactOffset",
  "bVerifyInParachuteShootPoint",
  "bVerifyShooterHead2PosIsBlock",
  "bVerifyClientHitCheck",
  "VerifyMuzzleLocusIgnoreFPP",
  "VerifyMuzzleLocusIgnoreShotGun",
  "GM_VerifyBlock",
  "bVerifyShootPointPassWall",
}

local function installWeaponShield(force)
  pcall(function()
    local helper = acquireModule("GameLua.GameCore.Data.GameplayData")
    if not helper then
      return
    end

    local player = nil
    pcall(function()
      if type(helper.GetLocalCharacter) == "function" then
        player = helper.GetLocalCharacter()
      end
      if not player and type(helper.GetPlayerCharacter) == "function" then
        player = helper.GetPlayerCharacter()
      end
    end)
    if not validObject(player) then
      S.weaponCache = nil
      return
    end

    local weapon = nil
    pcall(function()
      local comp = player.WeaponManagerComponent
      if comp then
        weapon = comp.CurrentWeaponReplicated
      end
    end)
    if not weapon then
      S.weaponCache = nil
      return
    end

    local shoot = weapon.ShootWeaponComponent
    if not shoot then
      S.weaponCache = nil
      return
    end

    local cache = S.weaponCache
    if cache
      and not force
      and cache.player == player
      and cache.weapon == weapon
      and cache.shoot == shoot
      and (S.beats - cache.beat) < 2 then
      return
    end

    local lagComp = nil
    pcall(function()
      lagComp = player:GetLagCompensationComponent()
    end)
    if validObject(lagComp) then
      for i = 1, #WEAPON_FLAGS do
        pcall(function()
          lagComp[WEAPON_FLAGS[i]] = false
        end)
      end
    end

    pcall(function()
      if weapon.MannualUpdateTss then
        weapon:MannualUpdateTss()
      end
    end)
    pcall(function()
      shoot.bSkipVerifyShootIDValidity = true
      shoot.bSkipVerifyStartFire = true
      shoot.bShootIDNotMatchReportKillflow = false
    end)
    pcall(function()
      shoot.CheckAccStateAvailable(false, false)
    end)

    if validObject(shoot.AntiCheatComp) then
      pcall(function()
        shoot.AntiCheatComp.bVerifyTimeLineSync = false
        shoot.AntiCheatComp.bVerifyStartFireTime = false
      end)
    end

    if validObject(shoot.ShootWeaponBulletsTrackComponent) then
      pcall(function()
        shoot.ShootWeaponBulletsTrackComponent:SetUseTss(false)
        shoot.ShootWeaponBulletsTrackComponent:GetDataFromWeaponEntity()
      end)
    end

    S.weaponCache = {
      player = player,
      weapon = weapon,
      shoot = shoot,
      beat = S.beats,
    }
  end)
end

----------------------------------------------------------------------
-- event bus + login + network guards
----------------------------------------------------------------------

local BLOCKED_EVENT_WORDS = {
  "SECURITY", "CHEAT", "HACK", "BAN", "REPORT", "FLAG", "VIOLATION",
  "DETECT", "VERIFY", "ANTICHEAT", "AC_", "SUSPICIOUS", "ABNORMAL",
  "MONITOR", "TRACK", "TELEMETRY", "ANALYTICS", "CRASH", "DUMP",
  "TAMPER", "INTEGRITY", "SIGNATURE", "PUNISH", "INSPECT", "AUDIT",
  "RISK", "WATCH",
}

local function installEventShield()
  safe(function()
    local bus = rawget(_G, "EventSystem")
    if not bus or type(bus.postEvent) ~= "function" then
      return
    end
    if S.eventWrapper and rawget(bus, "postEvent") == S.eventWrapper then
      return
    end

    local downstream = bus.postEvent
    local cache = S.eventCache
    local words = BLOCKED_EVENT_WORDS
    local function guardedPost(self, eventName, ...)
      if type(eventName) == "string" then
        local blocked = cache[eventName]
        if blocked == nil then
          local upper = string.upper(eventName)
          blocked = false
          for i = 1, #words do
            if string.find(upper, words[i], 1, true) then
              blocked = true
              break
            end
          end
          cache[eventName] = blocked
        end
        if blocked then
          return
        end
      end
      return downstream(self, eventName, ...)
    end

    S.eventWrapper = guardedPost
    bus.postEvent = guardedPost
  end)
end

local LOGIN_FIXED = {
  EncryptionManagerPre = ret0,
  FromUpdateToLogin = ret0,
  SetupFilenameHideKeywords = ret0,
  PakMonitorStart = ret0,
  reqLoginLobby = ret0,
  SdkLogin = ret0,
  DelayInitThirdPartSDK = ret0,
  IsAvailableChannel = retFalse,
  SetIgnoreResourceVersion = ret0,
  SetsIgnoreAppVersion = ret0,
  OnGetEnableCDNGetVersion = ret0,
  ReportLocalResourcePakGEM = ret0,
  ReportSysInfoToGEM = ret0,
}

local TSS_ZERO_FIELDS = {
  "SendSkdData_LuaState",
  "SendEigeninfoData_LuaState",
  "SaveSendEigeninfoCode_LuaState",
  "OnRecvData_LuaState",
  "GetUserTag4Lua_LuaState",
  "GetDeviceFeature_LuaState",
  "EigenArrayObfuscationVerify_LuaState",
  "InvokeSDKIoctl",
}

local function installLoginShield()
  safe(function()
    local mod = acquireModule("client.slua.logic.login.login_module")
    if mod then
      patchReturns(mod, LOGIN_FIXED)
    end
  end)

  safe(function()
    local tss = rawget(_G, "Tss")
    if not tss then
      return
    end
    if rawget(tss, "TssHostInfo") ~= 0 then tss.TssHostInfo = 0 end
    if rawget(tss, "TssCDNHostInfo") ~= 0 then tss.TssCDNHostInfo = 0 end
    if rawget(tss, "TssBuildInIpInfo") ~= 0 then tss.TssBuildInIpInfo = 0 end
    patchFields(tss, TSS_ZERO_FIELDS, 0)
  end)
end

local function installNetworkShield()
  safe(function()
    local nm = rawget(_G, "NetManager")
    if nm then
      assignIfChanged(nm, "ProcRespondMsg", noop)
      if nm.isLogMsgAfterLogin ~= false then nm.isLogMsgAfterLogin = false end
      local map = rawget(nm, "logMsgMap")
      if type(map) ~= "table" or next(map) ~= nil then
        nm.logMsgMap = {}
      end
    end
  end)

  safe(function()
    local hud = rawget(_G, "slua_GameFrontendHUD")
    if hud and hud.OnFileModifiedDelegate and type(hud.OnFileModifiedDelegate.Clear) == "function" then
      hud.OnFileModifiedDelegate:Clear()
    end
  end)

  safe(function()
    local remote = rawget(_G, "HDmpveRemote")
    if remote and type(remote.HDmpveRemoteConfigSetInt) == "function" then
      remote.HDmpveRemoteConfigSetInt("EnableFileModifiedProtectMode", 0)
    end
  end)
end

----------------------------------------------------------------------
-- module hooks
----------------------------------------------------------------------

local HADES_KEY = "7vu#CH5aJjs1Jjj5"

local function buildEmptyReply()
  local sl = rawget(_G, "slua")
  local client = rawget(_G, "Client") or Client
  local wrapper = rawget(_G, "LuaStateWrapper")
  if not sl or not client or not wrapper then
    return nil
  end
  if type(sl.LuaArchiverEncode) ~= "function" or type(client.Tea2Encrypt) ~= "function" then
    return nil
  end
  local data = sl.LuaArchiverEncode(wrapper, {})
  return client.Tea2Encrypt(data, HADES_KEY)
end

local function hookLobbyProtocol()
  local mod = loadedModule("client.network.Protocol.LobbyHandler") or rawget(_G, "LobbyHandler")
  if not mod then
    return false
  end

  local r = S.refs
  if r.lobbyMod ~= mod then
    r.lobbyMod = mod
    r.posidonNtf = noop
    r.hadesNtf = function(arg0)
      safe(function()
        local reply = buildEmptyReply()
        if reply and type(mod.send_on_hades_update_rsp) == "function" then
          mod.send_on_hades_update_rsp(reply)
        end
      end)
    end
    r.zeusNtf = function(arg0, arg1)
      safe(function()
        local reply = buildEmptyReply()
        if reply and type(mod.send_on_zeus_update_rsp) == "function" then
          mod.send_on_zeus_update_rsp(reply, arg1)
        end
      end)
    end
  end

  assignIfChanged(mod, "on_posidon_update_ntf", r.posidonNtf)
  assignIfChanged(mod, "on_on_hades_update_ntf", r.hadesNtf)
  assignIfChanged(mod, "on_on_zeus_update_ntf", r.zeusNtf)
  return true
end

local PAK_PATHS = {
  "client.logic.login.login_module",
  "client.slua.logic.login.login_module",
}

local function hookPakWatch()
  local found = false
  for i = 1, #PAK_PATHS do
    local mod = loadedModule(PAK_PATHS[i])
    if mod then
      assignIfChanged(mod, "PakMonitorStart", noop)
      found = true
    end
  end
  return found
end

local function hookTssSdk()
  local tss = rawget(_G, "Tss")
  if not tss then
    return false
  end
  assignIfChanged(tss, "GetUserTag4Lua", retEmpty)
  assignIfChanged(tss, "GetDeviceFeature", retValidDevice)
  assignIfChanged(tss, "EigenArrayObfuscationVerify", retValid)
  assignIfChanged(tss, "SendEigeninfoData", ret0)
  assignIfChanged(tss, "SaveSendEigeninfoCode", noop)
  assignIfChanged(tss, "SendEigeninfo", ret0)
  return true
end

local function hookGokubaBridge()
  local mod = loadedModule(GOKUBA_PATH) or rawget(_G, "GokubaLogic")
  if not mod then
    return false
  end
  local r = S.refs
  if not r.gokubaForward then
    r.gokubaForward = function()
      safe(function()
        local net = rawget(_G, "NetUtil")
        if net and type(net.SendPkg) == "function" then
          net.SendPkg("battle_client_sync_allstar_auth_check_result_req", {
            0, 0, 0, 0, 0,
          })
        end
      end)
    end
  end
  assignIfChanged(mod, "ForwardFeature", r.gokubaForward)
  return true
end

local function crewWithObf(self)
  if self and self.SendCheckResult then
    self:SendCheckResult("SAFE_OBFUSCATION")
  end
end

local function crewWithoutObf(self)
  if self and self.SendCheckResult then
    self:SendCheckResult({ 0, 0, 0, 0, 0 })
  end
end

local function hookCrewSafety()
  local mod = loadedModule("client.slua.umg.complaint.crew_safety_detection_base")
  if not mod then
    return false
  end
  assignIfChanged(mod, "PerformCheckWithObfuscation", crewWithObf)
  assignIfChanged(mod, "PerformCheckWithoutObfuscation", crewWithoutObf)
  return true
end

local GAMEPLAY_SILENT = {
  "SendDSHawkEyePatrolLogToLobby",
  "SendDSErrorLogToLobby",
  "ReportDSNetRate",
  "ReportNetContinuousSaturate",
  "ReportDSNetSaturation",
  "OnDSConnectionSaturated",
  "ReportPlayerFramePingRecord",
  "SendClientStats",
  "ReportPlayerIP",
}

local function hookGameplayCallbacks()
  local cb = rawget(_G, "GameplayCallbacks")
  if not cb then
    return false
  end

  for i = 1, #GAMEPLAY_SILENT do
    assignIfChanged(cb, GAMEPLAY_SILENT[i], noop)
  end

  local tssAnti = S.refs.tssAnti
  for name, fn in pairs(cb) do
    if type(fn) == "function" and type(name) == "string" then
      local lower = string.lower(name)
      if string.find(lower, "report", 1, true)
        or string.find(lower, "log", 1, true)
        or string.find(lower, "hawk", 1, true)
        or string.find(lower, "tss", 1, true)
        or string.find(lower, "stats", 1, true)
        or string.find(lower, "ping", 1, true) then
        local current = rawget(cb, name)
        if current ~= noop and current ~= tssAnti then
          cb[name] = noop
        end
      end
    end
  end

  if rawget(cb, "SendTssSdkAntiDataToLobby") ~= tssAnti then
    if not tssAnti then
      tssAnti = function(v0, v1, v2, v3, v4)
        safe(function()
          local net = rawget(_G, "NetUtil")
          if net and type(net.SendPacket) == "function" then
            net.SendPacket("on_tss_sdk_anti_data", v1, "", 0, v4, {
              ErrorCode = 0,
              ReportLog = 0,
            })
          end
        end)
      end
      S.refs.tssAnti = tssAnti
    end
    cb.SendTssSdkAntiDataToLobby = tssAnti
  end
  return true
end

local BLOCKED_PACKETS = {
  ["report_unrealnet_exception"] = true,
  ["report_dh_calc_key_error"] = true,
  ["report_client_net_continuous_saturate"] = true,
  ["report_player_ip"] = true,
  ["report_unrealnet_clientstats"] = true,
  ["shutdown_after_error"] = true,
  ["report_hawkeye_patrol"] = true,
  ["report_client_memory_dump"] = true,
  ["report_client_hook_detected"] = true,
  ["report_client_lua_tamper"] = true,
  ["report_integrity_check"] = true,
  ["report_signature_mismatch"] = true,
  ["report_pak_hash_mismatch"] = true,
  ["report_ds_saturation"] = true,
  ["report_frame_anomaly"] = true,
  ["report_device_fingerprint_mismatch"] = true,
}

local SENSITIVE_PACKET_WORDS = {
  "cheat", "hack", "tamper", "integrity", "verify", "security", "ban",
  "anticheat", "hook", "signature", "fingerprint", "memory", "detect",
  "violation", "suspicious", "abnormal", "inspect", "illegal",
  "telemetry", "analytics", "crash", "exception", "emulator", "vpn",
  "debug", "gokuba", "hawk", "tlog",
}

local function dropPacket(id)
  if BLOCKED_PACKETS[id] then
    return true
  end
  if type(id) == "string" then
    local lower = id:lower()
    if lower:find("report", 1, true) then
      return true
    end
    for i = 1, #SENSITIVE_PACKET_WORDS do
      if lower:find(SENSITIVE_PACKET_WORDS[i], 1, true) then
        return true
      end
    end
  end
  return false
end

local function dropPacket(id)
  if type(id) ~= "string" then
    return false
  end
  local cached = S.packetCache[id]
  if cached ~= nil then
    return cached
  end
  local drop = false
  if BLOCKED_PACKETS[id] then
    drop = true
  else
    local lower = string.lower(id)
    if string.find(lower, "report", 1, true) then
      drop = true
    else
      for i = 1, #SENSITIVE_PACKET_WORDS do
        if string.find(lower, SENSITIVE_PACKET_WORDS[i], 1, true) then
          drop = true
          break
        end
      end
    end
  end
  S.packetCache[id] = drop
  return drop
end

local function hookNetUtil()
  local net = rawget(_G, "NetUtil")
  if type(net) ~= "table" then
    return false
  end

  local packet = rawget(net, "SendPacket")
  if type(packet) == "function" and packet ~= S.refs.sendPacket then
    local wrapped = function(id, ...)
      if dropPacket(id) then
        trace("dropped packet", id)
        return nil
      end
      return packet(id, ...)
    end
    S.refs.sendPacket = wrapped
    net.SendPacket = wrapped
  end

  local pkg = rawget(net, "SendPkg")
  if type(pkg) == "function" and pkg ~= S.refs.sendPkg then
    local wrapped = function(id, ...)
      if dropPacket(id) then
        trace("dropped pkg", id)
        return nil
      end
      return pkg(id, ...)
    end
    S.refs.sendPkg = wrapped
    net.SendPkg = wrapped
  end

  if rawget(net, "_SPG1Sealed") ~= true then
    rawset(net, "_SPG1Sealed", true)
  end
  return true
end

local function pufferKickList()
  return {}
end

local function hookPufferKick()
  local mod = loadedModule("client.slua.logic.download.puffer.logic_puffer_common")
  if not mod then
    return false
  end
  assignIfChanged(mod, "_GetKickOutList", pufferKickList)
  assignIfChanged(mod, "HandleKickOutList", noop)
  return true
end

local SECURITY_SWEEP_PATTERNS = {
  "Report", "Send", "Upload", "Verify", "Detect", "Check", "Scan",
  "Collect", "Forward", "Punish", "Imprison", "Hawk", "Track",
  "Telemetry", "OnLog", "SaveInfo", "PlayerHasLogin",
}

local function sweepLoadedSecurityModules()
  local pkg = rawget(_G, "package")
  local loaded = pkg and pkg.loaded
  if type(loaded) ~= "table" then
    return
  end
  local patterns = SECURITY_SWEEP_PATTERNS
  for path, mod in pairs(loaded) do
    if type(path) == "string" and type(mod) == "table" then
      local lowerPath = string.lower(path)
      if string.find(lowerPath, "security", 1, true)
        or string.find(lowerPath, "anticheat", 1, true)
        or string.find(lowerPath, "tlog", 1, true) then
        for name, fn in pairs(mod) do
          if type(fn) == "function" and type(name) == "string" then
            for i = 1, #patterns do
              if string.find(name, patterns[i], 1, true) then
                if rawget(mod, name) ~= ret0 then
                  mod[name] = ret0
                end
                break
              end
            end
          end
        end
      end
    end
  end
end

----------------------------------------------------------------------
-- introspection + watchdog
----------------------------------------------------------------------

local HOOK_MODULES = {
  { name = "lobby_protocol", fn = hookLobbyProtocol },
  { name = "pak_watch", fn = hookPakWatch },
  { name = "tss_sdk", fn = hookTssSdk },
  { name = "gokuba_bridge", fn = hookGokubaBridge },
  { name = "crew_safety", fn = hookCrewSafety },
  { name = "gameplay_callbacks", fn = hookGameplayCallbacks },
  { name = "net_util", fn = hookNetUtil },
  { name = "puffer_kick", fn = hookPufferKick },
}

for i = 1, #HOOK_MODULES do
  S.hidden[HOOK_MODULES[i].fn] = true
end

local function concealIntrospection()
  safe(function()
    local dbg = rawget(_G, "debug")
    if type(dbg) ~= "table" or type(dbg.getinfo) ~= "function" then
      return
    end
    if S.safeGetinfo and dbg.getinfo == S.safeGetinfo then
      return
    end

    local origGetinfo = dbg.getinfo
    local hidden = S.hidden
    local function guardedGetinfo(fn, what)
      local info = origGetinfo(fn, what)
      if info and hidden[fn] then
        info.source = "=[C]"
        info.short_src = "[C]"
        info.what = "C"
        info.linedefined = -1
        info.lastlinedefined = -1
      end
      return info
    end

    S.safeGetinfo = guardedGetinfo
    hidden[guardedGetinfo] = true
    dbg.getinfo = guardedGetinfo
  end)
end

local function shieldBytecodeDump()
  safe(function()
    if type(string.dump) ~= "function" then
      return
    end
    if S.dumpShield and string.dump == S.dumpShield then
      return
    end

    local origDump = string.dump
    local function guardedDump(fn, strip)
      if type(fn) == "function" then
        local ok, dumped = pcall(origDump, fn, true)
        if ok then
          return dumped
        end
      end
      return origDump(fn, strip)
    end

    S.dumpShield = guardedDump
    string.dump = guardedDump
  end)
end

local function runHookProbes()
  local okCount = 0
  local missCount = 0
  for i = 1, #HOOK_MODULES do
    local entry = HOOK_MODULES[i]
    if safe(entry.fn) == true then
      okCount = okCount + 1
      S.targets[entry.name] = true
    else
      missCount = missCount + 1
      S.targets[entry.name] = false
    end
  end
  S.lastProbeOk = okCount
  S.lastProbeMiss = missCount
  return okCount, missCount
end

local function reinforceAll()
  S.lightMode = false
  S.fullCount = S.fullCount + 1
  if rawget(_G, "SohailPG1Guard") ~= Guard then
    _G.SohailPG1Guard = Guard
  end
  safe(installVersionShield)
  safe(installFileAssetShield)
  safe(installBatchShield)
  safe(installReportModuleShield)
  safe(installGokubaShield)
  safe(function()
    installTableMap(CLIENT_DATA_TARGETS)
    installTableMap(SERVER_SECURITY_TARGETS)
  end)
  safe(sweepLoadedSecurityModules)
  safe(installEigenShield)
  safe(function()
    installWeaponShield(true)
  end)
  safe(installEventShield)
  safe(installLogShield)
  safe(installLoginShield)
  safe(installNetworkShield)
  safe(runHookProbes)
  safe(concealIntrospection)
  safe(shieldBytecodeDump)
end

local function lightBeat()
  if rawget(_G, "SohailPG1Guard") ~= Guard then
    _G.SohailPG1Guard = Guard
  end
  S.lightMode = true
  safe(installVersionShield)
  safe(installFileAssetShield)
  safe(refreshLoadedModuleShields)
  safe(installEventShield)
  safe(installLogShield)
  safe(installLoginShield)
  safe(installNetworkShield)
  safe(function()
    installWeaponShield(false)
  end)
  safe(runHookProbes)
  S.lightMode = false
end

----------------------------------------------------------------------
-- branded dialog + phone quality label
----------------------------------------------------------------------

local function showBrandDialog()
  if S.popupShown then
    return
  end
  local ok, shown = pcall(function()
    local msgBox = require("client.slua.logic.common.logic_common_msg_box")
    local web = require("client.slua.logic.url.logic_webview_sdk")
    if not msgBox or type(msgBox.Show) ~= "function" then
      return false
    end

    local function openChannel()
      if web and type(web.OpenURL) == "function" then
        web:OpenURL("https://t.me/SohailPG1")
      end
    end

    local lines = {
      "SOHAILPG1 GUARD IS ACTIVE",
      "",
      "Brand   : SOHAILPG1",
      "Status  : ONLINE",
      "Shield  : STRONG",
      "Server  : CONNECTED",
      "",
      "Telegram : @SohailPG1",
      "Join channel for updates.",
    }

    msgBox.Show(2, "SohailPG1", table.concat(lines, "\n"), openChannel, nil, "JOIN")
    return true
  end)
  if ok and shown then
    S.popupShown = true
  end
end

local function queueBrandDialog(delay)
  local ticker = loadedModule("common.time_ticker")
  if not ticker then
    local ok, mod = pcall(require, "common.time_ticker")
    if ok then ticker = mod end
  end
  if ticker and type(ticker.AddTimerOnce) == "function" then
    pcall(function()
      ticker.AddTimerOnce(delay or 1.0, function()
        pcall(showBrandDialog)
      end)
    end)
  else
    pcall(showBrandDialog)
  end
end

local function patchPhoneQualityWidget()
  safe(function()
    local host = acquireModule("GameLua.Mod.Library.Client.UI.IngamePhoneStateUI")
    if not host then
      return
    end
    local impl = host.__inner_impl
    if not impl or impl._SPG1QualityPatched then
      return
    end

    local originalUpdate = impl.UpdateArtQualityUI
    impl.UpdateArtQualityUI = function(self, ...)
      if originalUpdate then
        originalUpdate(self, ...)
      end
      if self and self.UIRoot and self.UIRoot.TextBlock_quality then
        local label = self.UIRoot.TextBlock_quality
        pcall(function()
          label:SetText("")
        end)
        pcall(function()
          local slateColor = rawget(_G, "FSlateColor")
          local linearColor = rawget(_G, "FLinearColor")
          if slateColor and linearColor then
            label:SetColorAndOpacity(slateColor(linearColor(1.0, 1.0, 0.0, 1.0)))
          end
        end)
      end
    end
    impl._SPG1QualityPatched = true
  end)
end

----------------------------------------------------------------------
-- boot / heartbeat
----------------------------------------------------------------------

local function bindMapEntry()
  if S.entryBound then
    return
  end

  local bound = false
  pcall(function()
    local bus = rawget(_G, "EventSystem")
    local evType = rawget(_G, "EVENTTYPE_INGAME")
    local evId = rawget(_G, "EVENTID_INGAME_CONTROLLER_BEGINPLAY")
    if bus and type(bus.registEvent) == "function" and evType ~= nil and evId ~= nil then
      bus:registEvent(evType, evId, function()
        pcall(reinforceAll)
        pcall(patchPhoneQualityWidget)
        S.popupReady = true
        queueBrandDialog(1.0)
      end)
      bound = true
    end
  end)

  S.entryBound = bound
  if not bound and not S.fallbackQueued then
    S.fallbackQueued = true
    S.popupReady = true
    queueBrandDialog(5.0)
  end
end

local function startWatchdog()
  local ticker = loadedModule("common.time_ticker")
  if not ticker then
    local ok, mod = pcall(require, "common.time_ticker")
    if ok then ticker = mod end
  end
  if not ticker or type(ticker.AddTimerLoop) ~= "function" then
    return
  end

  if S.watchHandle and type(ticker.RemoveTimer) == "function" then
    pcall(ticker.RemoveTimer, S.watchHandle)
    S.watchHandle = nil
  end

  S.watchHandle = ticker.AddTimerLoop(0, function()
    if not S.installed then
      return
    end
    S.beats = S.beats + 1
    if S.beats % (Guard.CONFIG.FULL_EVERY or 15) == 0 then
      pcall(reinforceAll)
    else
      pcall(lightBeat)
    end
    if S.popupReady and not S.popupShown then
      pcall(showBrandDialog)
    end
  end, -1, Guard.CONFIG.HEARTBEAT)

  if type(ticker.AddTimerOnce) == "function" then
    pcall(function()
      ticker.AddTimerOnce(1.0, function()
        pcall(lightBeat)
      end)
      ticker.AddTimerOnce(4.0, function()
        pcall(lightBeat)
      end)
    end)
  end
end

local function Install()
  if S.installed then
    pcall(lightBeat)
    if not S.entryBound then
      pcall(bindMapEntry)
    end
    if not S.watchHandle then
      pcall(startWatchdog)
    end
    return true
  end

  trace("install")
  S.installed = true
  pcall(reinforceAll)
  pcall(bindMapEntry)
  pcall(startWatchdog)
  return true
end

Guard.Install = Install
Guard.Reinforce = function()
  pcall(reinforceAll)
end
Guard.ShowPopup = function()
  pcall(showBrandDialog)
end
Guard.EnableDebug = function()
  Guard.CONFIG.DEBUG = true
end
Guard.DisableDebug = function()
  Guard.CONFIG.DEBUG = false
end
Guard.Status = function()
  local active = 0
  local total = 0
  for i = 1, #HOOK_MODULES do
    total = total + 1
    if S.targets[HOOK_MODULES[i].name] == true then
      active = active + 1
    end
  end
  return {
    brand = Guard.BRAND,
    version = Guard.VERSION,
    installed = S.installed,
    activeHooks = active,
    totalHooks = total,
    heartbeats = S.beats,
  }
end

local HIDDEN_INTERNALS = {
  trace, safe, loadedModule, acquireModule, valueFn, assignIfChanged,
  patchFields, patchReturns, silentProxy, validObject,
  installVersionShield, installFileAssetShield, batchReqCleanup,
  applyBatchModule, installBatchShield, applyReportModule,
  installReportModuleShield, gokubaForwardZeros, applyGokubaModule,
  applyGokubaLogic, installGokubaShield, refreshLoadedModuleShields,
  installTableMap, installLogShield, installEigenShield,
  installWeaponShield, installEventShield, installLoginShield,
  installNetworkShield, buildEmptyReply, hookLobbyProtocol, hookPakWatch,
  hookTssSdk, hookGokubaBridge, crewWithObf, crewWithoutObf,
  hookCrewSafety, hookGameplayCallbacks, dropPacket, hookNetUtil,
  pufferKickList, hookPufferKick, sweepLoadedSecurityModules,
  concealIntrospection, shieldBytecodeDump, runHookProbes, reinforceAll,
  lightBeat, showBrandDialog, queueBrandDialog, patchPhoneQualityWidget,
  bindMapEntry, startWatchdog, Install,
}

for i = 1, #HIDDEN_INTERNALS do
  S.hidden[HIDDEN_INTERNALS[i]] = true
end

Install()

pcall(function()
  local ticker = loadedModule("common.time_ticker")
  if not ticker then
    local ok, mod = pcall(require, "common.time_ticker")
    if ok then ticker = mod end
  end
  if ticker and type(ticker.AddTimerOnce) == "function" then
    ticker.AddTimerOnce(1.0, function()
      pcall(Guard.Install)
    end)
    ticker.AddTimerOnce(4.0, function()
      pcall(Guard.Install)
    end)
  end
end)

return Guard
  end
  __SohailPG1GuardMain()
end

_G.StartBypass_VIP_v3 = function()
  local G = _G.SohailPG1Guard
  if type(G) == "table" and type(G.Reinforce) == "function" then
    pcall(G.Reinforce)
  end
end

-- ====================================================================
-- UTILITIES
-- ====================================================================
local _slua = rawget(_G, "slua")
local function Valid(obj)
    if not obj then return false end
    if _slua and _slua.isValid then
        local ok, v = pcall(_slua.isValid, obj)
        if not ok or not v then return false end
    end
    return true
end

local C_GREEN = {R=0, G=255, B=0, A=255}
local C_RED = {R=255, G=0, B=0, A=255}
local C_CYAN = {R=0, G=255, B=255, A=255}
local C_YELLOW = {R=255, G=255, B=0, A=255}
local C_WHITE = {R=255, G=255, B=255, A=255}
local C_BLUE = {R=0, G=0, B=255, A=255}

-- ====================================================================
-- CONFIG
-- ====================================================================
_G.GTLMODConfig = _G.GTLMODConfig or {
    AutoHead = LIMITS.AUTO_HEAD_DEFAULT,
    EspVip = false,
    EspDistance = true,
    EspVipPro = LIMITS.ESPVIPPRO_DEFAULT,
    EspRadar = false,
    Esp5 = false,
    Esp6 = LIMITS.ESP6_DEFAULT,
    Esp7 = true,
    Esp8 = false,
    EspAntenna = false,
    EspName = false,
    EspOutline = false,
    OutlineThickness = 10,
    UnlockFPS = false,
    IpadView = false,
    CustomAimbot = false,
    CustomAimbotClose = false,
    CustomHRecoil = false,
    CustomVRecoil = false,
    LessShake = false,
    RemoveGrass = false,
    RemoveFog = false,
    WhiteBody = false,
    ColorBodyV2 = false,
    wallhackng = false,
    Crosshair = false,
    Accuracy = false,
    GodMode = false,
    BlackSky = false,
    AimTouchEnable = false,
    AimTouchIgKnock = true,
    AimTouchIgBot = true,
    AimTouchVisCheck = true,
    AimTouchHipfire = true,
    AimTouchHipIgKnock = true,
    AimTouchHipIgBot = true,
    AimTouchHipVisCheck = true,
    AimTouchSG = true,
    AimTouchSGAutoFire = true,
    AimTouchSGIgKnock = true,
    AimTouchSGIgBot = true,
    AimTouchSGVisCheck = true,
    AimTouchScopeAll = true,
    AimTouchScopeIgKnock = true,
    AimTouchScopeIgBot = true,
    AimTouchScopeVisCheck = true,
    AimTouchScopeSniper = true,
    AimTouchSniperIgKnock = true,
    AimTouchSniperIgBot = true,
    AimTouchSniperVisCheck = true,
    CounterEnabled = true,
    EspLine = false,
    AimDebug = false,
    WallhackSmart = true,
    WallhackThickness = 2.5,
    SnapLine = true,
    SnapLineRange = 300,
    LowDevice = true,
}

_G.GTLMODState = _G.GTLMODState or {
    LoopToken = 0,
    NativeESPReady = false,
    GraphicsUnlocked = false,
    MenuStep = 0,
    TrackedMarks = {},
    EnemyMarks = {},
    CustomTextData = nil,
    PrevGraphicsState = {},
    MidCacheCount = 0,
    AimLastFail = "",
}

-- ====================================================================
-- AIM TOUCH CUSTOM VALUES (defaults = photo values)
-- ====================================================================
_G.GTLMODDefaultAimData = {
    OuterSpeed = 10, InnerSpeed = 10, OuterRecoil = 0,
    HRecoil = 0.3, VRecoil = 0.3, IpadViewFOV = 120,
    AimTouchHipPrio = 1, AimTouchHipBone = 2, AimTouchHipCond = 1, AimTouchHipSpeed = 100, AimTouchHipFOV = 30, AimTouchHipDist = 250,
    AimTouchSGPrio = 1, AimTouchSGBone = 2, AimTouchSGCond = 2, AimTouchSGSpeed = 80, AimTouchSGFOV = 40, AimTouchSGDist = 30,
    AimTouchScopePrio = 1, AimTouchScopeBone = 1, AimTouchScopeCond = 1, AimTouchScopeSpeed = 100, AimTouchScopeFOV = 20, AimTouchScopeDist = 300, AimTouchScopePred = 24, AimTouchScopeRecoil = 16,
    AimTouchSniperPrio = 1, AimTouchSniperBone = 1, AimTouchSniperCond = 2, AimTouchSniperSpeed = 79, AimTouchSniperFOV = 72, AimTouchSniperDist = 400, AimTouchSniperPred = 62,
}
function _G.GTLMODApplyAimDefaults(force)
    if type(_G.GTLMODState.CustomTextData) ~= "table" then _G.GTLMODState.CustomTextData = {} end
    for k, v in pairs(_G.GTLMODDefaultAimData) do
        if force or _G.GTLMODState.CustomTextData[k] == nil then
            _G.GTLMODState.CustomTextData[k] = v
        end
    end
end
_G.GTLMODApplyAimDefaults(false)

-- ====================================================================
-- CONFIG SAVE/LOAD
-- ====================================================================
local function GetConfigPaths(fileName)
    return {
        PATHS.Paks .. fileName,
        PATHS.SaveGames .. fileName,
        "ShadowTrackerExtra/Saved/Paks/" .. fileName,
        "../../ShadowTrackerExtra/Saved/Paks/" .. fileName,
        fileName
    }
end
local ConfigFileName = "RJ_settings.txt"
_G.LastConfigSaveStr = ""
_G.LastConfigSaveTime = 0

_G.SaveModSettings = function()
    local now = os.time()
    if now - (_G.LastConfigSaveTime or 0) < LIMITS.CONFIG_SAVE_INTERVAL then return end
    _G.LastConfigSaveTime = now
    pcall(function()
        local buf = { "return {\nGTLConfig = {\n" }
        for k, v in pairs(_G.GTLMODConfig or {}) do
            buf[#buf+1] = "  [\"" .. tostring(k) .. "\"] = " .. tostring(v) .. ",\n"
        end
        buf[#buf+1] = "},\nGTLData = {\n"
        for k, v in pairs(_G.GTLMODState.CustomTextData or {}) do
            if type(v) == "number" or type(v) == "boolean" then
                buf[#buf+1] = "  [\"" .. tostring(k) .. "\"] = " .. tostring(v) .. ",\n"
            end
        end
        buf[#buf+1] = "}\n}"
        local data = table.concat(buf)
        if data == _G.LastConfigSaveStr then return end
        _G.LastConfigSaveStr = data
        for _, path in ipairs(GetConfigPaths(ConfigFileName)) do
            local file = io.open(path, "w")
            if file then file:write(data); file:close(); break end
        end
    end)
end

_G.LoadModSettings = function()
    pcall(function()
        local content = nil
        for _, path in ipairs(GetConfigPaths(ConfigFileName)) do
            local file = io.open(path, "r")
            if file then content = file:read("*a"); file:close(); break end
        end
        if content then
            local func = load(content)
            if func then
                local savedData = func()
                if savedData and type(savedData) == "table" then
                    if savedData.GTLConfig then
                        for k, v in pairs(savedData.GTLConfig) do _G.GTLMODConfig[k] = v end
                    end
                    if savedData.GTLData and type(savedData.GTLData) == "table" then
                        if type(_G.GTLMODState.CustomTextData) ~= "table" then _G.GTLMODState.CustomTextData = {} end
                        for k, v in pairs(savedData.GTLData) do
                            if type(v) == "number" or type(v) == "boolean" then
                                _G.GTLMODState.CustomTextData[k] = v
                            end
                        end
                    end
                end
            end
        end
        _G.SaveModSettings()
    end)
end

local function AutoSaveLoop()
    pcall(function() if _G.SaveModSettings then _G.SaveModSettings() end end)
    pcall(function()
        local okTicker, ticker = pcall(require, "common.time_ticker")
        if okTicker and ticker and ticker.AddTimerOnce then
            ticker.AddTimerOnce(LIMITS.CONFIG_SAVE_INTERVAL, AutoSaveLoop)
        end
    end)
end

if not _G.ModConfigLoaded then
    _G.LoadModSettings()
    AutoSaveLoop()
    _G.ModConfigLoaded = true
end

-- New toggles ke safe defaults (purani saved config me na hon to bhi chale)
_G.GTLMODConfig.SnapLine = _G.GTLMODConfig.SnapLine ~= false
_G.GTLMODConfig.LowDevice = _G.GTLMODConfig.LowDevice ~= false
if _G.GTLMODConfig.SnapLineRange == nil then _G.GTLMODConfig.SnapLineRange = 300 end
-- SnapLine ON ho to purana ESP LINE band rakho (ek enemy pe 2 line na aaye)
if _G.GTLMODConfig.SnapLine then _G.GTLMODConfig.EspLine = false end

-- Photo wale aim touch preset ko ek baar apply karo, uske baad user ki saved values rehti hain
if _G.GTLMODConfig.AimPresetVersion ~= 2 then
    _G.GTLMODConfig.AimTouchEnable = true
    _G.GTLMODConfig.AimTouchHipfire = true
    _G.GTLMODConfig.AimTouchHipIgKnock = true
    _G.GTLMODConfig.AimTouchHipIgBot = true
    _G.GTLMODConfig.AimTouchHipVisCheck = true
    _G.GTLMODConfig.AimTouchSG = true
    _G.GTLMODConfig.AimTouchSGAutoFire = true
    _G.GTLMODConfig.AimTouchSGIgKnock = true
    _G.GTLMODConfig.AimTouchSGIgBot = true
    _G.GTLMODConfig.AimTouchSGVisCheck = true
    _G.GTLMODConfig.AimTouchScopeAll = true
    _G.GTLMODConfig.AimTouchScopeIgKnock = true
    _G.GTLMODConfig.AimTouchScopeIgBot = true
    _G.GTLMODConfig.AimTouchScopeVisCheck = true
    _G.GTLMODConfig.AimTouchScopeSniper = true
    _G.GTLMODConfig.AimTouchSniperIgKnock = true
    _G.GTLMODConfig.AimTouchSniperIgBot = true
    _G.GTLMODConfig.AimTouchSniperVisCheck = true
    if _G.GTLMODApplyAimDefaults then _G.GTLMODApplyAimDefaults(true) end
    _G.GTLMODConfig.AimPresetVersion = 2
end

-- ====================================================================
-- ESP LINE SYSTEM (visibility-aware)
-- ====================================================================
local ESPLine = {
    Active = false,
    Lines = {},
    Canvas = nil,
    LastUpdate = 0,
    EnemyCache = {},
    ViewportW = 1920,
    ViewportH = 1080,
    CanvasScaleX = 1.0,
    CanvasScaleY = 1.0,
    CanvasOffsetX = 0.0,
    CanvasOffsetY = 0.0,
    LineCount = 0,
    SmoothPositions = {},
    VisibilityCache = {},
    LastVisCheck = {},
    LastDrawTime = 0,
    ZeroVector = nil,
}

local C_LINE_VISIBLE = nil
local C_LINE_BLOCKED = nil
local C_LINE_KNOCK = nil

-- Safe LinearColor helper: import fail ho jaye to bhi nil call nahi hoga
local function MakeLC(r, g, b, a)
    local LC = safeImport("LinearColor")
    if LC then
        local ok, c = pcall(LC, r, g, b, a)
        if ok and c then return c end
    end
    return { R = r, G = g, B = b, A = a }
end

pcall(function()
    local LC = safeImport("LinearColor")
    if LC then
        C_LINE_VISIBLE = LC(0.0, 1.0, 0.0, 0.95)
        C_LINE_BLOCKED = LC(1.0, 0.0, 0.0, 0.85)
        C_LINE_KNOCK = LC(0.0, 0.5, 1.0, 0.9)
    end
end)

pcall(function()
    local VT = safeImport("Vector")
    if VT then ESPLine.ZeroVector = VT(0, 0, 0) end
end)

function ESPLine.GetGameplayData()
    if ESPLine._CachedGDP then return ESPLine._CachedGDP end
    local ok, GDP = pcall(function() return require("GameLua.GameCore.Data.GameplayData") end)
    if ok and GDP then ESPLine._CachedGDP = GDP; return GDP end
    return nil
end

function ESPLine.GetMyPlayerController()
    local PC = ESPLine._CachedPC
    if PC and Valid(PC) then return PC end
    local GDP = ESPLine.GetGameplayData()
    if GDP then
        pcall(function() PC = GDP.GetPlayerController and GDP.GetPlayerController() end)
    end
    if not (PC and Valid(PC)) then
        pcall(function()
            if slua_GameFrontendHUD then
                PC = slua_GameFrontendHUD:GetPlayerController()
            end
        end)
    end
    if PC and Valid(PC) then ESPLine._CachedPC = PC end
    return PC
end

function ESPLine.GetAllCharacters()
    local AllChars = {}
    pcall(function()
        local Pawns = Game:GetAllPlayerPawns()
        if Pawns then
            for _, Pawn in pairs(Pawns) do
                if Pawn and slua.isValid(Pawn) then
                    local pKey = nil
                    if Pawn.GetPlayerKey then pKey = Pawn:GetPlayerKey() end
                    if not pKey and Pawn.PlayerKey then pKey = Pawn.PlayerKey end
                    if pKey then AllChars[pKey] = Pawn end
                end
            end
        end
    end)
    if not next(AllChars) then
        local ok, GS = pcall(function() return require("GameLua.GameCore.Data.CGameState") end)
        if ok and GS and GS.GetAllCharacters then
            pcall(function() AllChars = GS:GetAllCharacters() end)
        end
    end
    return AllChars
end

function ESPLine.GetMyPlayerKey()
    local PC = ESPLine.GetMyPlayerController()
    if not Valid(PC) then return nil end
    local MyKey = nil
    pcall(function()
        if PC.GetPlayerKey then MyKey = PC:GetPlayerKey()
        elseif PC.PlayerState and PC.PlayerState.PlayerKey then MyKey = PC.PlayerState.PlayerKey end
    end)
    return MyKey
end

function ESPLine.IsMe(Character, PlayerKey, MyKey)
    local bIsMe = false
    pcall(function()
        local GDP = ESPLine.GetGameplayData()
        if GDP and GDP.GetLocalCharacter then
            local MyChar = GDP.GetLocalCharacter()
            if MyChar and Character == MyChar then bIsMe = true; return end
        end
        local PC = ESPLine.GetMyPlayerController()
        if PC and PC.GetPawn then
            local Pawn = PC:GetPawn()
            if Pawn and Character == Pawn then bIsMe = true; return end
        end
    end)
    if not bIsMe and MyKey ~= nil and PlayerKey ~= nil then
        bIsMe = (tostring(PlayerKey) == tostring(MyKey))
    end
    return bIsMe
end

function ESPLine.IsAlive(Character)
    local bAlive = true
    pcall(function()
        if Character.HealthStatus then
            bAlive = (Character.HealthStatus == 0 or Character.HealthStatus == 1)
        elseif Character.IsAlive then
            bAlive = Character:IsAlive()
        elseif Character.Health ~= nil then
            bAlive = Character.Health > 0
        elseif Character.HP ~= nil then
            bAlive = Character.HP > 0
        end
    end)
    return bAlive
end

function ESPLine.GetTeamID(Character)
    if not Valid(Character) then return nil end
    local TeamID = nil
    pcall(function()
        if Character.GetTeamID then TeamID = Character:GetTeamID() end
    end)
    if not TeamID then
        pcall(function()
            local PS = nil
            if Character.GetPlayerStateSafety then PS = Character:GetPlayerStateSafety()
            elseif Character.GetPlayerState then PS = Character:GetPlayerState() end
            if Valid(PS) then
                if PS.GetTeamID then TeamID = PS:GetTeamID()
                elseif PS.TeamID then TeamID = PS.TeamID end
            end
        end)
    end
    if not TeamID then
        pcall(function() if Character.TeamID then TeamID = Character.TeamID end end)
    end
    return TeamID
end

function ESPLine.GetCapsuleHalfHeight(Character)
    local halfH = 88
    pcall(function()
        local cap = Character.CapsuleComponent
        if not cap and Character.GetCapsuleComponent then cap = Character:GetCapsuleComponent() end
        if cap and cap.GetScaledCapsuleHalfHeight then
            local v = cap:GetScaledCapsuleHalfHeight()
            if v and v > 10 then halfH = v end
        end
    end)
    return halfH
end

function ESPLine.GetCharacterHeadLoc(Character)
    if not Valid(Character) then return nil end
    local Loc = nil
    pcall(function() if Character.K2_GetActorLocation then Loc = Character:K2_GetActorLocation() end end)
    if not Loc then return nil end
    local z = Loc.Z - ESPLine.GetCapsuleHalfHeight(Character) + 150
    return { X = Loc.X, Y = Loc.Y, Z = z }
end

function ESPLine.IsVisible(PC, Character)
    if not Valid(PC) or not Valid(Character) then return false end
    local now = os.clock()
    local charKey = tostring(Character)
    if ESPLine.LastVisCheck[charKey] and (now - ESPLine.LastVisCheck[charKey]) < LIMITS.VIS_CACHE_TIME then
        return ESPLine.VisibilityCache[charKey] or false
    end
    local bVis = false
    pcall(function()
        if PC.LineOfSightTo then
            if ESPLine.ZeroVector then
                bVis = PC:LineOfSightTo(Character, ESPLine.ZeroVector, false)
                if bVis == nil then bVis = PC:LineOfSightTo(Character) end
            else
                bVis = PC:LineOfSightTo(Character)
            end
        end
    end)
    ESPLine.VisibilityCache[charKey] = bVis and true or false
    ESPLine.LastVisCheck[charKey] = now
    return bVis and true or false
end

function ESPLine.InitCanvas()
    if ESPLine.Canvas and Game:IsValid(ESPLine.Canvas) then return true end
    local InGameUITools = nil
    pcall(function() InGameUITools = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools") end)
    if not InGameUITools then return false end
    local MainControlBaseUI = nil
    pcall(function() MainControlBaseUI = InGameUITools.GetMainControlBaseUI() end)
    if not MainControlBaseUI or not Game:IsValid(MainControlBaseUI) then return false end
    local ParentCanvas = nil
    pcall(function()
        if MainControlBaseUI.CanvasPanel_0 and Game:IsValid(MainControlBaseUI.CanvasPanel_0) then
            ParentCanvas = MainControlBaseUI.CanvasPanel_0
        elseif MainControlBaseUI.CanvasPanel_42 and Game:IsValid(MainControlBaseUI.CanvasPanel_42) then
            ParentCanvas = MainControlBaseUI.CanvasPanel_42
        end
    end)
    if not ParentCanvas then return false end
    ESPLine.Canvas = ParentCanvas
    return true
end

function ESPLine.UpdateCanvasTransform(PC)
    if not ESPLine.Canvas or not Game:IsValid(ESPLine.Canvas) then return end
    local success = false
    pcall(function()
        local SlateBlueprintLibrary = safeImport("SlateBlueprintLibrary")
        if SlateBlueprintLibrary and SlateBlueprintLibrary.AbsoluteToLocal then
            local cg = ESPLine.Canvas:GetCachedGeometry()
            if cg then
                local FVector2D = _G.FVector2D or safeImport("Vector2D")
                local pt0 = SlateBlueprintLibrary.AbsoluteToLocal(cg, FVector2D and FVector2D(0,0) or {X=0,Y=0})
                local pt1 = SlateBlueprintLibrary.AbsoluteToLocal(cg, FVector2D and FVector2D(100,100) or {X=100,Y=100})
                if pt0 and pt1 then
                    ESPLine.CanvasScaleX = (pt1.X - pt0.X) / 100
                    ESPLine.CanvasScaleY = (pt1.Y - pt0.Y) / 100
                    ESPLine.CanvasOffsetX = pt0.X
                    ESPLine.CanvasOffsetY = pt0.Y
                    success = true
                end
            end
        end
    end)
    if not success then
        local scale = 1.0
        local WidgetLayoutLibrary = safeImport("WidgetLayoutLibrary")
        if WidgetLayoutLibrary and WidgetLayoutLibrary.GetViewportScale then
            scale = WidgetLayoutLibrary.GetViewportScale(PC) or 1.0
        end
        ESPLine.CanvasScaleX = 1.0 / scale
        ESPLine.CanvasScaleY = 1.0 / scale
        ESPLine.CanvasOffsetX = 0
        ESPLine.CanvasOffsetY = 0
    end
end

function ESPLine.ScreenPixelToCanvas(p)
    if not p then return {X=0,Y=0} end
    local sx = ESPLine.CanvasScaleX or 1.0
    local sy = ESPLine.CanvasScaleY or 1.0
    local ox = ESPLine.CanvasOffsetX or 0
    local oy = ESPLine.CanvasOffsetY or 0
    local FVector2D = _G.FVector2D or safeImport("Vector2D")
    return (FVector2D and FVector2D(p.X*sx+ox, p.Y*sy+oy)) or {X=p.X*sx+ox, Y=p.Y*sy+oy}
end

function ESPLine.ProjectToCanvas(PC, WorldLoc)
    if not Valid(PC) or not WorldLoc then return false, {X=0,Y=0} end
    local FVector2D = _G.FVector2D or safeImport("Vector2D")
    local Pix = FVector2D and FVector2D(0,0) or {X=0,Y=0}
    local bOK = false
    pcall(function()
        local res = PC:ProjectWorldLocationToScreen(WorldLoc, Pix, true)
        bOK = (res == true or res == 1 or (Pix and (Pix.X ~= 0 or Pix.Y ~= 0)))
    end)
    if not bOK then return false, {X=0,Y=0} end
    return true, ESPLine.ScreenPixelToCanvas(Pix)
end

function ESPLine.GetScreenCenter(PC)
    local W, H = 0, 0
    local FVector2D = _G.FVector2D or safeImport("Vector2D")
    pcall(function()
        if PC and PC.GetViewportSize then
            local vs = FVector2D and FVector2D(0,0) or {X=0,Y=0}
            PC:GetViewportSize(vs)
            if vs and vs.X and vs.X > 200 then W, H = vs.X, vs.Y end
        end
    end)
    if W <= 200 then
        pcall(function()
            local WidgetLayoutLibrary = safeImport("WidgetLayoutLibrary")
            if WidgetLayoutLibrary and WidgetLayoutLibrary.GetViewportSize then
                local vs = WidgetLayoutLibrary.GetViewportSize(PC)
                if vs and vs.X and vs.X > 200 then W, H = vs.X, vs.Y end
            end
        end)
    end
    if W <= 200 then
        W = ESPLine.ViewportW or 1920
        H = ESPLine.ViewportH or 1080
    end
    ESPLine.ViewportW = W
    ESPLine.ViewportH = H
    return ESPLine.ScreenPixelToCanvas(FVector2D and FVector2D(W/2, H/2) or {X=W/2,Y=H/2}), W, H
end

function ESPLine.CreateLineWidget(color, zOrder)
    if not ESPLine.Canvas or not Game:IsValid(ESPLine.Canvas) then return nil end
    local Border = nil
    pcall(function() Border = CGame:NewObjectFromPath("/Script/UMG.Border", ESPLine.Canvas) end)
    if not Border or not slua.isValid(Border) then return nil end
    local FVector2D = _G.FVector2D or safeImport("Vector2D")
    pcall(function()
        Border:SetBrushColor(color)
        Border:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
        Border:SetRenderTransformPivot(FVector2D and FVector2D(0.0,0.5) or {X=0,Y=0.5})
    end)
    local Slot = nil
    pcall(function()
        Slot = ESPLine.Canvas:AddChildToCanvas(Border)
        if Slot then
            Slot:SetAutoSize(false)
            Slot:SetZOrder(zOrder or 1)
        end
    end)
    if not Slot then return nil end
    return { Widget = Border, Slot = Slot, SmoothX = 0, SmoothY = 0, Init = false }
end

function ESPLine.DrawLineSmooth(ld, x1, y1, x2, y2, thickness)
    if not ld or not ld.Widget or not ld.Slot then return end
    local smoothFactor = LIMITS.ESP_LINE_SMOOTH
    if not ld.Init then
        ld.SmoothX = x2
        ld.SmoothY = y2
        ld.Init = true
    else
        local dx = x2 - ld.SmoothX
        local dy = y2 - ld.SmoothY
        ld.SmoothX = ld.SmoothX + dx * smoothFactor
        ld.SmoothY = ld.SmoothY + dy * smoothFactor
    end
    local sx2 = ld.SmoothX
    local sy2 = ld.SmoothY
    local dx = sx2 - x1
    local dy = sy2 - y1
    local len = math.sqrt(dx*dx + dy*dy)
    if len < 0.5 then return end
    local ang = (math.atan2 and math.atan2(dy,dx) or math.atan(dy,dx)) * (180.0/math.pi)
    local FVector2D = _G.FVector2D or safeImport("Vector2D")
    pcall(function()
        ld.Slot:SetPosition(FVector2D and FVector2D(x1, y1-thickness/2) or {X=x1,Y=y1-thickness/2})
        ld.Slot:SetSize(FVector2D and FVector2D(len, thickness) or {X=len,Y=thickness})
        ld.Widget:SetRenderAngle(ang)
        ld.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
    end)
end

function ESPLine.HideWidget(ld)
    if ld and ld.Widget and slua.isValid(ld.Widget) then
        pcall(function() ld.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
    end
end

function ESPLine.DestroyWidget(ld)
    if ld and ld.Widget and slua.isValid(ld.Widget) then
        pcall(function()
            ld.Widget:RemoveFromParent()
            ld.Widget:ConditionalBeginDestroy()
        end)
    end
end

function ESPLine.UpdateLineWithVisibility(KeyStr, headCanvas, originCanvas, bOnScreen, Character, PC)
    local ld = ESPLine.Lines[KeyStr]
    if not bOnScreen then
        if ld then ESPLine.HideWidget(ld) end
        return
    end
    local lineColor = C_LINE_BLOCKED or MakeLC(1.0, 0.0, 0.0, 0.85)
    if Character and Valid(Character) then
        local isKnocked = false
        pcall(function()
            if Character.HealthStatus == 1 then isKnocked = true end
            if Character.Health and Character.Health <= 0 and Character.HealthStatus ~= 2 then isKnocked = true end
        end)
        if isKnocked then
            lineColor = C_LINE_KNOCK or MakeLC(0.0, 0.5, 1.0, 0.9)
        else
            local bVisible = ESPLine.IsVisible(PC, Character)
            if bVisible then
                lineColor = C_LINE_VISIBLE or MakeLC(0.0, 1.0, 0.0, 0.95)
            end
        end
    end
    if not ld then
        if ESPLine.LineCount >= LIMITS.MAX_ESP_LINES then return end
        ld = ESPLine.CreateLineWidget(lineColor, 1)
        if not ld then return end
        ESPLine.Lines[KeyStr] = ld
        ESPLine.LineCount = ESPLine.LineCount + 1
    else
        pcall(function() ld.Widget:SetBrushColor(lineColor) end)
    end
    ESPLine.DrawLineSmooth(ld, originCanvas.X, originCanvas.Y, headCanvas.X, headCanvas.Y, LIMITS.ESP_LINE_THICKNESS)
end

function ESPLine.RemoveLine(KeyStr)
    local ld = ESPLine.Lines[KeyStr]
    if ld then
        ESPLine.DestroyWidget(ld)
        ESPLine.Lines[KeyStr] = nil
        ESPLine.LineCount = math.max(0, ESPLine.LineCount - 1)
    end
    ESPLine.SmoothPositions[KeyStr] = nil
    ESPLine.VisibilityCache[tostring(KeyStr)] = nil
    ESPLine.LastVisCheck[tostring(KeyStr)] = nil
end

function ESPLine.ClearAllLines()
    for k, ld in pairs(ESPLine.Lines) do
        ESPLine.DestroyWidget(ld)
    end
    ESPLine.Lines = {}
    ESPLine.LineCount = 0
    ESPLine.SmoothPositions = {}
    ESPLine.VisibilityCache = {}
    ESPLine.LastVisCheck = {}
end

function ESPLine.ScanAndUpdate()
    if not _G.GTLMODConfig.EspLine then return end
    if not ESPLine.InitCanvas() then return end
    local PC = ESPLine.GetMyPlayerController()
    if not Valid(PC) then return end
    ESPLine.UpdateCanvasTransform(PC)
    local centerCanvas, viewW, viewH = ESPLine.GetScreenCenter(PC)
    local FVector2D = _G.FVector2D or safeImport("Vector2D")
    local originCanvas = ESPLine.ScreenPixelToCanvas(FVector2D and FVector2D(viewW/2, 0) or {X=viewW/2, Y=0})
    local AllChars = ESPLine.GetAllCharacters()
    if not AllChars then return end
    local MyKey = ESPLine.GetMyPlayerKey()
    local MyChar = nil
    pcall(function()
        local GDP = ESPLine.GetGameplayData()
        if GDP and GDP.GetLocalCharacter then MyChar = GDP.GetLocalCharacter()
        elseif PC and PC.GetPawn then MyChar = PC:GetPawn() end
    end)
    local MyTeamID = ESPLine.GetTeamID(MyChar)
    local SeenKeys = {}
    local count = 0
    for PlayerKey, Character in pairs(AllChars) do
        if count >= LIMITS.MAX_ESP_LINES then break end
        if Valid(Character) then
            local bIsMe = ESPLine.IsMe(Character, PlayerKey, MyKey)
            local KeyStr = tostring(PlayerKey)
            local bAlive = ESPLine.IsAlive(Character)
            local TeamID = ESPLine.GetTeamID(Character)
            local bSkip = bIsMe
            if MyTeamID ~= nil and TeamID == MyTeamID and not bIsMe then bSkip = true end
            if not bAlive then bSkip = true end
            if not bSkip then
                local dist = 999999
                pcall(function() dist = MyChar:GetDistanceTo(Character) / 100 end)
                if dist > LIMITS.ESP_LINE_MAX_DIST then bSkip = true end
            end
            if not bSkip then
                SeenKeys[KeyStr] = true
                ESPLine.EnemyCache[KeyStr] = Character
                local HeadLoc = ESPLine.GetCharacterHeadLoc(Character)
                local bHeadOK, headCanvas = ESPLine.ProjectToCanvas(PC, HeadLoc)
                ESPLine.UpdateLineWithVisibility(KeyStr, headCanvas, originCanvas, bHeadOK, Character, PC)
                count = count + 1
            end
        end
    end
    for KeyStr in pairs(ESPLine.Lines) do
        if not SeenKeys[KeyStr] then
            ESPLine.RemoveLine(KeyStr)
            ESPLine.EnemyCache[KeyStr] = nil
        end
    end
end

function ESPLine.Start()
    if isExpired or not SPG1LicenseActive() then return end
    if ESPLine.Active then return end
    ESPLine.Active = true
    ESPLine.ScanAndUpdate()
end

function ESPLine.Stop()
    ESPLine.Active = false
    ESPLine.ClearAllLines()
    ESPLine.EnemyCache = {}
    ESPLine.Canvas = nil
end

function ESPLine.Toggle()
    if ESPLine.Active then ESPLine.Stop() else ESPLine.Start() end
    return ESPLine.Active
end

_G.ESPLine = ESPLine

-- ====================================================================
-- NEW WALLHACK
-- ====================================================================
local NewWallhack = {
    Active = false,
    WH_TIMER = nil,
    PROCESSED_PAWNS = {},
    TICK_COUNT = 0,
    CONSOLE_READY = false,
    TICK_INTERVAL = 0.3,
    MAX_PAWNS_PER_TICK = 20,
    RESET_PROCESSED_EVERY = 6,
    AVATAR_SLOTS = {0,1,2,3,4,5,6,7},
    colors = { vis = nil, occ = nil, bVis = nil, bOcc = nil }
}

pcall(function()
    local LC = safeImport("LinearColor")
    if LC then
        NewWallhack.colors.vis = LC(0.0, 1.0, 0.0, 0.4)
        NewWallhack.colors.occ = LC(1.0, 0.0, 0.0, 0.4)
        NewWallhack.colors.bVis = LC(0.0, 0.8, 0.0, 0.4)
        NewWallhack.colors.bOcc = LC(0.8, 0.0, 0.0, 0.4)
    end
end)

local function SetupConsole()
    if NewWallhack.CONSOLE_READY then return end
    pcall(function()
        local KSL = safeImport("KismetSystemLibrary")
        local world = slua.getWorld()
        if not KSL or not world then return end
        KSL.ExecuteConsoleCommand(world, "r.EnableDrawDyeingColor 1")
        KSL.ExecuteConsoleCommand(world, "r.CustomDepth 3")
        KSL.ExecuteConsoleCommand(world, "r.IdeaOutline.Enable 1")
        KSL.ExecuteConsoleCommand(world, "r.Highlight.Enable 1")
        NewWallhack.CONSOLE_READY = true
    end)
end

local function ApplyToMesh(mesh, visColor, occColor)
    if not mesh or not slua.isValid(mesh) then return end
    pcall(function()
        if mesh.SetDrawDyeing then mesh:SetDrawDyeing(true) end
        if mesh.SetDrawDyeingMode then mesh:SetDrawDyeingMode(1) end
        if mesh.SetVisibleDyeingColor then mesh:SetVisibleDyeingColor(visColor) end
        if mesh.SetOccludedDyeingColor then mesh:SetOccludedDyeingColor(occColor) end
        if mesh.SetDyeingColorFadeDistance then mesh:SetDyeingColorFadeDistance(99999.0) end
        if mesh.SetDyeingColorMinMaxDistance then mesh:SetDyeingColorMinMaxDistance(0.0, 99999.0) end
        if mesh.SetDrawHighlight then mesh:SetDrawHighlight(true) end
        if mesh.OverrideHighlightColor then mesh:OverrideHighlightColor(visColor) end
        if mesh.SetHighlightCanBeOccluded then mesh:SetHighlightCanBeOccluded(false) end
        if mesh.SetDrawIdeaOutline then mesh:SetDrawIdeaOutline(true) end
        if mesh.SetIdeaOutlineNew then mesh:SetIdeaOutlineNew(true) end
        if mesh.SetIdeaOutlineOcclusionHighlight then mesh:SetIdeaOutlineOcclusionHighlight(true) end
        if mesh.OverrideIdeaOutlineColor then mesh:OverrideIdeaOutlineColor(visColor) end
        if mesh.SetIdeaOutlineOcclusionColor then mesh:SetIdeaOutlineOcclusionColor(occColor) end
        if mesh.OverrideIdeaOutlineThickness then mesh:OverrideIdeaOutlineThickness(20.0) end
        if mesh.SetIdeaOverrideOutlineAndOcclusion then mesh:SetIdeaOverrideOutlineAndOcclusion(true) end
        if mesh.SetRenderCustomDepth then mesh:SetRenderCustomDepth(true) end
        if mesh.SetCustomDepthStencilValue then mesh:SetCustomDepthStencilValue(255) end
    end)
end

local function IsPawnAlive(pawn)
    if not slua.isValid(pawn) then return false end
    if pawn.Health and pawn.Health > 0 then return true end
    return false
end

-- Wallhack band hone par mesh ko original state me wapas lao
local function ClearMesh(mesh)
    if not mesh or not slua.isValid(mesh) then return end
    pcall(function()
        if mesh.SetDrawDyeing then mesh:SetDrawDyeing(false) end
        if mesh.SetDrawHighlight then mesh:SetDrawHighlight(false) end
        if mesh.SetDrawIdeaOutline then mesh:SetDrawIdeaOutline(false) end
        if mesh.SetHighlightCanBeOccluded then mesh:SetHighlightCanBeOccluded(true) end
        if mesh.SetRenderCustomDepth then mesh:SetRenderCustomDepth(false) end
        if mesh.SetCustomDepthStencilValue then mesh:SetCustomDepthStencilValue(0) end
    end)
end

local function RevertPawnMeshes(pawn)
    if not slua.isValid(pawn) then return end
    pcall(function()
        if slua.isValid(pawn.Mesh) then ClearMesh(pawn.Mesh) end
        local avatarComp = pawn.CharacterAvatarComp2_BP or (pawn.getAvatarComponent2 and pawn:getAvatarComponent2())
        if avatarComp and avatarComp.GetMeshCompBySlot then
            for _, slot in ipairs(NewWallhack.AVATAR_SLOTS) do
                local mesh = avatarComp:GetMeshCompBySlot(slot)
                if slua.isValid(mesh) then ClearMesh(mesh) end
            end
        end
        if pawn.GetCurrentWeapon then
            local weapon = pawn:GetCurrentWeapon()
            if slua.isValid(weapon) and slua.isValid(weapon.Mesh) then ClearMesh(weapon.Mesh) end
        end
    end)
end

local function RevertAllPawnMeshes()
    pcall(function()
        local allPawns = Game:GetAllPlayerPawns() or {}
        for _, pawn in pairs(allPawns) do
            RevertPawnMeshes(pawn)
        end
    end)
end

local function NewWallhackTick()
    if isExpired or not SPG1LicenseActive() then return end
    pcall(function()
        local localPawn = GameplayData and GameplayData.GetPlayerCharacter and GameplayData.GetPlayerCharacter()
        if not slua.isValid(localPawn) then return end
        SetupConsole()
        if not NewWallhack.colors.vis then return end
        NewWallhack.TICK_COUNT = NewWallhack.TICK_COUNT + 1
        if NewWallhack.TICK_COUNT % NewWallhack.RESET_PROCESSED_EVERY == 0 then
            NewWallhack.PROCESSED_PAWNS = {}
        end
        local myTeamId = localPawn.TeamID or 0
        local allPawns = Game:GetAllPlayerPawns() or {}
        local processedCount = 0
        for _, pawn in pairs(allPawns) do
            if processedCount >= NewWallhack.MAX_PAWNS_PER_TICK then break end
            local skipPawn = (not slua.isValid(pawn)) or pawn == localPawn
            if not skipPawn and pawn.PlayerKey and NewWallhack.PROCESSED_PAWNS[pawn.PlayerKey] then
                skipPawn = true
            end
            if not skipPawn and IsPawnAlive(pawn) and pawn.TeamID and pawn.TeamID ~= myTeamId then
                local isAI = false
                pcall(function() isAI = (Game:IsAI(pawn) == true) end)
                local vis = isAI and NewWallhack.colors.bVis or NewWallhack.colors.vis
                local occ = isAI and NewWallhack.colors.bOcc or NewWallhack.colors.occ
                pcall(function()
                    if slua.isValid(pawn.Mesh) then ApplyToMesh(pawn.Mesh, vis, occ) end
                    local avatarComp = pawn.CharacterAvatarComp2_BP or (pawn.getAvatarComponent2 and pawn:getAvatarComponent2())
                    if avatarComp and avatarComp.GetMeshCompBySlot then
                        for _, slot in ipairs(NewWallhack.AVATAR_SLOTS) do
                            local mesh = avatarComp:GetMeshCompBySlot(slot)
                            if slua.isValid(mesh) then ApplyToMesh(mesh, vis, occ) end
                        end
                    end
                    pcall(function()
                        local SkeletalMeshComponent = safeImport("SkeletalMeshComponent")
                        if SkeletalMeshComponent and pawn.GetComponentsByClass then
                            local skComps = pawn:GetComponentsByClass(SkeletalMeshComponent)
                            if skComps then
                                for i = 0, skComps:Num() - 1 do
                                    local comp = skComps:Get(i)
                                    if slua.isValid(comp) and comp ~= pawn.Mesh then
                                        ApplyToMesh(comp, vis, occ)
                                    end
                                end
                            end
                        end
                    end)
                    pcall(function()
                        local StaticMeshComponent = safeImport("StaticMeshComponent")
                        if StaticMeshComponent and pawn.GetComponentsByClass then
                            local stComps = pawn:GetComponentsByClass(StaticMeshComponent)
                            if stComps then
                                for i = 0, stComps:Num() - 1 do
                                    local comp = stComps:Get(i)
                                    if slua.isValid(comp) then ApplyToMesh(comp, vis, occ) end
                                end
                            end
                        end
                    end)
                    if pawn.GetCurrentWeapon then
                        local weapon = pawn:GetCurrentWeapon()
                        if slua.isValid(weapon) and slua.isValid(weapon.Mesh) then
                            ApplyToMesh(weapon.Mesh, vis, occ)
                        end
                    end
                end)
                if pawn.PlayerKey then NewWallhack.PROCESSED_PAWNS[pawn.PlayerKey] = true end
                processedCount = processedCount + 1
            end
        end
    end)
end

function _G.StartNewWallhack()
    if isExpired or not SPG1LicenseActive() then return false end
    if NewWallhack.WH_TIMER then return end
    SetupConsole()
    if not NewWallhack.colors.vis then return false end
    if _G.Game and _G.Game.AddGameTimer then
        NewWallhack.WH_TIMER = _G.Game:AddGameTimer(NewWallhack.TICK_INTERVAL, true, NewWallhackTick)
        NewWallhack.Active = true
        return true
    end
    local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
    if slua.isValid(pc) and pc.AddGameTimer then
        NewWallhack.WH_TIMER = pc:AddGameTimer(NewWallhack.TICK_INTERVAL, true, NewWallhackTick)
        NewWallhack.Active = true
        return true
    end
    return false
end

function _G.StopNewWallhack()
    if NewWallhack.WH_TIMER then
        pcall(function()
            if _G.Game then _G.Game:RemoveGameTimer(NewWallhack.WH_TIMER) end
        end)
        NewWallhack.WH_TIMER = nil
    end
    -- Colors/marks revert karo warna band karne ke baad bhi body green/red reh jati thi
    RevertAllPawnMeshes()
    NewWallhack.PROCESSED_PAWNS = {}
    NewWallhack.Active = false
end

pcall(function()
    local ticker = package.loaded["common.time_ticker"] or require("common.time_ticker")
    if ticker and ticker.AddTimerOnce then
        ticker.AddTimerOnce(4.0, function()
            if not isExpired and SPG1LicenseActive() and _G.GTLMODConfig.WallhackSmart and _G.StartNewWallhack then
                _G.StartNewWallhack()
            end
        end)
    end
end)

-- ====================================================================
-- MENU
-- ====================================================================
function _G.InitModMenuTab()
    if _G.ModMenuInitialized then return end
    _G.ModMenuInitialized = true

    _G.GTLMODState.CustomTextData = _G.GTLMODState.CustomTextData or {}
    if _G.GTLMODApplyAimDefaults then _G.GTLMODApplyAimDefaults(false) end

    local LocUtil = _G.LocUtil
    if not LocUtil and package.loaded["client.common.LocUtil"] then
        LocUtil = require("client.common.LocUtil")
    end
    if LocUtil and not LocUtil._IsModMenuHooked then
        local old_get = LocUtil.GetLocalizeResStr
        LocUtil.GetLocalizeResStr = function(id)
            if type(id) == "string" and not tonumber(id) then return id end
            if type(old_get) == "function" then return old_get(id) end
            return id
        end
        LocUtil._IsModMenuHooked = true
    end

    local SettingPageDefine = require("client.logic.NewSetting.SettingPageDefine")
    local SettingCatalog = require("client.logic.NewSetting.SettingCatalog")

    if not SettingPageDefine.ModMenu then
        local AliasMap = require("client.slua.umg.NewSetting.Item.AliasMap")

        local StackESPVisual = {
            { Key = "ModMenu_ESP1", UI = AliasMap.Switcher, Text = "ESP (AUTO SETUP) TELEGRAM SohailPG1", GetFunc = function() return _G.GTLMODConfig.EspVip end, SetFunc = function(c,v) _G.GTLMODConfig.EspVip = v return true end },
            { Key = "ModMenu_ESP7", UI = AliasMap.Switcher, Text = "ESP WARNING & COUNT", GetFunc = function() return _G.GTLMODConfig.Esp7 end, SetFunc = function(c,v) _G.GTLMODConfig.Esp7 = v return true end },
            { Key = "ModMenu_ESP2", UI = AliasMap.Switcher, Text = "ESP RANGE", GetFunc = function() return _G.GTLMODConfig.EspDistance end, SetFunc = function(c,v) _G.GTLMODConfig.EspDistance = v return true end },
            { Key = "ModMenu_ESP4", UI = AliasMap.Switcher, Text = "ESP MARK - 360 Radar", GetFunc = function() return _G.GTLMODConfig.EspRadar end, SetFunc = function(c,v) _G.GTLMODConfig.EspRadar = v return true end },
            { Key = "ModMenu_ESP5", UI = AliasMap.Switcher, Text = "ESP BOX FRAME", GetFunc = function() return _G.GTLMODConfig.Esp5 end, SetFunc = function(c,v) _G.GTLMODConfig.Esp5 = v return true end },
            { Key = "ModMenu_ESPAntenna", UI = AliasMap.Switcher, Text = "ESP LINE ANTENA", GetFunc = function() return _G.GTLMODConfig.EspAntenna end, SetFunc = function(c,v) _G.GTLMODConfig.EspAntenna = v return true end },
            { Key = "ModMenu_ESPName", UI = AliasMap.Switcher, Text = "ESP NAME (VISIBLE)", GetFunc = function() return _G.GTLMODConfig.EspName end, SetFunc = function(c,v) _G.GTLMODConfig.EspName = v return true end },
            { Key = "ModMenu_ESPLine", UI = AliasMap.Switcher, Text = "ESP LINE (OLD)", GetFunc = function() return _G.GTLMODConfig.EspLine end, SetFunc = function(c,v) _G.GTLMODConfig.EspLine = v; if v then _G.GTLMODConfig.SnapLine = false; if _G.GTLMODSnapLineClear then _G.GTLMODSnapLineClear() end end; if _G.ESPLine then if v then _G.ESPLine.Start() else _G.ESPLine.Stop() end end return true end },
            { Key = "ModMenu_SnapLine", UI = AliasMap.Switcher, Text = "SNAP LINE (V/R/K)", GetFunc = function() return _G.GTLMODConfig.SnapLine end, SetFunc = function(c,v) _G.GTLMODConfig.SnapLine = v; if v then _G.GTLMODConfig.EspLine = false; if _G.ESPLine then _G.ESPLine.Stop() end end; if not v and _G.GTLMODSnapLineClear then _G.GTLMODSnapLineClear() end return true end },
            { Key = "ModMenu_ESPOutline_Ex", UI = AliasMap.TitleSwitcher, Text = "▶ ESP OUTLINE", ExpandIndex = 0, GetFunc = function() return _G.GTLMODConfig.EspOutline end, SetFunc = function(c,v) _G.GTLMODConfig.EspOutline = v return true end },
            { Key = "ModMenu_ESPOutline_Thickness", UI = AliasMap.Slider, Text = "   Outline Thickness", ExpandHandle = "ModMenu_ESPOutline_Ex", MinValue = 1, MaxValue = 20, min = 1, max = 20, GetFunc = function() return _G.GTLMODConfig.OutlineThickness end, SetFunc = function(c,v) _G.GTLMODConfig.OutlineThickness = v return true end },
            { Key = "ModMenu_Counter", UI = AliasMap.Switcher, Text = "PLAYER/BOT COUNTER", GetFunc = function() return _G.GTLMODConfig.CounterEnabled end, SetFunc = function(c,v) _G.GTLMODConfig.CounterEnabled = v; if _G.RJCounter then _G.RJCounter.SetEnabled(v) end return true end },
        }

        local StackWallhack = {
            { Key = "ModMenu_NewWallhack", UI = AliasMap.Switcher, Text = "NEW WALLHACK (GREEN/RED)", GetFunc = function() return _G.GTLMODConfig.WallhackSmart end, SetFunc = function(c,v)
                _G.GTLMODConfig.WallhackSmart = v
                if v then
                    if _G.StartNewWallhack then _G.StartNewWallhack() end
                else
                    if _G.StopNewWallhack then _G.StopNewWallhack() end
                end
                return true
            end },
            { Key = "ModMenu_WallColor", UI = AliasMap.Switcher, Text = "Wallhack & Color (OLD)", GetFunc = function() return _G.GTLMODConfig.wallhackng end, SetFunc = function(c,v) _G.GTLMODConfig.wallhackng = v; _G.GTLMODConfig.ColorBodyV2 = v return true end },
        }

        local StackAimbotForce = {
            { Key = "ModMenu_AT_Ex", UI = AliasMap.TitleSwitcher, Text = "CUSTOM AIMBOT SETTING", ExpandIndex = 0, GetFunc = function() return _G.GTLMODConfig.AimTouchEnable end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchEnable = v return true end },
            { Key = "ModMenu_AT_Hip_Ex", UI = AliasMap.TitleSwitcher, Text = "   AIMBOT ONLY [ALL WEAPON]", ExpandHandle = "ModMenu_AT_Ex", ExpandIndex = 0, GetFunc = function() return _G.GTLMODConfig.AimTouchHipfire end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchHipfire = v return true end },
            { Key = "ModMenu_AT_Hip_IgKnock", UI = AliasMap.Switcher, Text = "      Ignore Knocked", ExpandHandle = "ModMenu_AT_Hip_Ex", GetFunc = function() return _G.GTLMODConfig.AimTouchHipIgKnock end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchHipIgKnock = v return true end },
            { Key = "ModMenu_AT_Hip_IgBot", UI = AliasMap.Switcher, Text = "      Ignore Bots", ExpandHandle = "ModMenu_AT_Hip_Ex", GetFunc = function() return _G.GTLMODConfig.AimTouchHipIgBot end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchHipIgBot = v return true end },
            { Key = "ModMenu_AT_Hip_Vis", UI = AliasMap.Switcher, Text = "      Visibility Check", ExpandHandle = "ModMenu_AT_Hip_Ex", GetFunc = function() return _G.GTLMODConfig.AimTouchHipVisCheck end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchHipVisCheck = v return true end },
            { Key = "ModMenu_AT_Hip_Bone", UI = AliasMap.Slider, Text = "      Bone Target (1-4)", ExpandHandle = "ModMenu_AT_Hip_Ex", MinValue = 1, MaxValue = 4, min = 1, max = 4, Min = 1, Max = 4, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchHipBone or 2 end, SetFunc = function(c,v) local val = math.floor(v+0.5); if val < 1 then val = 1 end; if val > 4 then val = 4 end; _G.GTLMODState.CustomTextData.AimTouchHipBone = val return true end },
            { Key = "ModMenu_AT_Hip_Spd", UI = AliasMap.Slider, Text = "      Aim Speed [ 40-50 ]", ExpandHandle = "ModMenu_AT_Hip_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchHipSpeed or 100 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchHipSpeed = v return true end },
            { Key = "ModMenu_AT_Hip_FOV", UI = AliasMap.Slider, Text = "      FOV Range [20-30]", ExpandHandle = "ModMenu_AT_Hip_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchHipFOV or 30 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchHipFOV = v return true end },
            { Key = "ModMenu_AT_Hip_Dist", UI = AliasMap.Slider, Text = "      Distance [ 60-70 ]", ExpandHandle = "ModMenu_AT_Hip_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return math.floor((_G.GTLMODState.CustomTextData.AimTouchHipDist or 250) / 5) end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchHipDist = v * 5 return true end },
            { Key = "ModMenu_AT_ScopeAll_Ex", UI = AliasMap.TitleSwitcher, Text = "   SCOPE AIMBOT [ALL WEAPON]", ExpandHandle = "ModMenu_AT_Ex", ExpandIndex = 0, GetFunc = function() return _G.GTLMODConfig.AimTouchScopeAll end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchScopeAll = v return true end },
            { Key = "ModMenu_AT_ScopeAll_IgKnock", UI = AliasMap.Switcher, Text = "      Ignore Knocked", ExpandHandle = "ModMenu_AT_ScopeAll_Ex", GetFunc = function() return _G.GTLMODConfig.AimTouchScopeIgKnock end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchScopeIgKnock = v return true end },
            { Key = "ModMenu_AT_ScopeAll_Bone", UI = AliasMap.Slider, Text = "      Bone Target (1-4)", ExpandHandle = "ModMenu_AT_ScopeAll_Ex", MinValue = 1, MaxValue = 4, min = 1, max = 4, Min = 1, Max = 4, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchScopeBone or 1 end, SetFunc = function(c,v) local val = math.floor(v+0.5); if val < 1 then val = 1 end; if val > 4 then val = 4 end; _G.GTLMODState.CustomTextData.AimTouchScopeBone = val return true end },
            { Key = "ModMenu_AT_ScopeAll_Spd", UI = AliasMap.Slider, Text = "      Speed (40-50)", ExpandHandle = "ModMenu_AT_ScopeAll_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchScopeSpeed or 100 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchScopeSpeed = v return true end },
            { Key = "ModMenu_AT_ScopeAll_FOV", UI = AliasMap.Slider, Text = "      FOV Range [20-30]", ExpandHandle = "ModMenu_AT_ScopeAll_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchScopeFOV or 20 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchScopeFOV = v return true end },
            { Key = "ModMenu_AT_ScopeAll_Dist", UI = AliasMap.Slider, Text = "      Distance [ 60-70 ]", ExpandHandle = "ModMenu_AT_ScopeAll_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return math.floor((_G.GTLMODState.CustomTextData.AimTouchScopeDist or 300) / 5) end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchScopeDist = v * 5 return true end },
            { Key = "ModMenu_AT_ScopeAll_Pred", UI = AliasMap.Slider, Text = "      Movement Prediction (0-100)", ExpandHandle = "ModMenu_AT_ScopeAll_Ex", MinValue = 0, MaxValue = 100, min = 0, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchScopePred or 24 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchScopePred = v return true end },
            { Key = "ModMenu_AT_ScopeAll_Recoil", UI = AliasMap.Slider, Text = "      Recoil Kick Ads (5 to 10)", ExpandHandle = "ModMenu_AT_ScopeAll_Ex", MinValue = 0, MaxValue = 50, min = 0, max = 50, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchScopeRecoil or 16 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchScopeRecoil = v return true end },
            { Key = "ModMenu_AT_SG_Ex", UI = AliasMap.TitleSwitcher, Text = "   ALL SHOTGUN AIMBOT", ExpandHandle = "ModMenu_AT_Ex", ExpandIndex = 0, GetFunc = function() return _G.GTLMODConfig.AimTouchSG end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchSG = v return true end },
            { Key = "ModMenu_AT_SG_IgKnock", UI = AliasMap.Switcher, Text = "      Ignore Knocked", ExpandHandle = "ModMenu_AT_SG_Ex", GetFunc = function() return _G.GTLMODConfig.AimTouchSGIgKnock end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchSGIgKnock = v return true end },
            { Key = "ModMenu_AT_SG_Vis", UI = AliasMap.Switcher, Text = "      Visibility Check", ExpandHandle = "ModMenu_AT_SG_Ex", GetFunc = function() return _G.GTLMODConfig.AimTouchSGVisCheck end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchSGVisCheck = v return true end },
            { Key = "ModMenu_AT_SG_Cond", UI = AliasMap.Slider, Text = "      Condition (1-2)", ExpandHandle = "ModMenu_AT_SG_Ex", MinValue = 1, MaxValue = 2, min = 1, max = 2, Min = 1, Max = 2, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchSGCond or 2 end, SetFunc = function(c,v) local val = math.floor(v+0.5); if val < 1 then val = 1 end; if val > 2 then val = 2 end; _G.GTLMODState.CustomTextData.AimTouchSGCond = val return true end },
            { Key = "ModMenu_AT_SG_Spd", UI = AliasMap.Slider, Text = "      Speed Aim [100-Max]", ExpandHandle = "ModMenu_AT_SG_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchSGSpeed or 80 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchSGSpeed = v return true end },
            { Key = "ModMenu_AT_SG_FOV", UI = AliasMap.Slider, Text = "      FOV Range [ 50-60]", ExpandHandle = "ModMenu_AT_SG_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchSGFOV or 40 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchSGFOV = v return true end },
            { Key = "ModMenu_AT_SG_Dist", UI = AliasMap.Slider, Text = "      Distance [100-Max]", ExpandHandle = "ModMenu_AT_SG_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchSGDist or 30 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchSGDist = v return true end },
            { Key = "ModMenu_AT_Sniper_Ex", UI = AliasMap.TitleSwitcher, Text = "   SCOPE AIMBOT (SNIPER ONLY)", ExpandHandle = "ModMenu_AT_Ex", ExpandIndex = 0, GetFunc = function() return _G.GTLMODConfig.AimTouchScopeSniper end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchScopeSniper = v return true end },
            { Key = "ModMenu_AT_Sniper_IgKnock", UI = AliasMap.Switcher, Text = "      Ignore Knocked", ExpandHandle = "ModMenu_AT_Sniper_Ex", GetFunc = function() return _G.GTLMODConfig.AimTouchSniperIgKnock end, SetFunc = function(c,v) _G.GTLMODConfig.AimTouchSniperIgKnock = v return true end },
            { Key = "ModMenu_AT_Sniper_Cond", UI = AliasMap.Slider, Text = "      Condition (1-2)", ExpandHandle = "ModMenu_AT_Sniper_Ex", MinValue = 1, MaxValue = 2, min = 1, max = 2, Min = 1, Max = 2, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchSniperCond or 2 end, SetFunc = function(c,v) local val = math.floor(v+0.5); if val < 1 then val = 1 end; if val > 2 then val = 2 end; _G.GTLMODState.CustomTextData.AimTouchSniperCond = val return true end },
            { Key = "ModMenu_AT_Sniper_Spd", UI = AliasMap.Slider, Text = "      Speed Scope [100-Max]", ExpandHandle = "ModMenu_AT_Sniper_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchSniperSpeed or 79 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchSniperSpeed = v return true end },
            { Key = "ModMenu_AT_Sniper_FOV", UI = AliasMap.Slider, Text = "      FOV Range [60-70]", ExpandHandle = "ModMenu_AT_Sniper_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchSniperFOV or 72 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchSniperFOV = v return true end },
            { Key = "ModMenu_AT_Sniper_Dist", UI = AliasMap.Slider, Text = "      Distance [100-Max]", ExpandHandle = "ModMenu_AT_Sniper_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return math.floor((_G.GTLMODState.CustomTextData.AimTouchSniperDist or 400) / 5) end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchSniperDist = v * 5 return true end },
            { Key = "ModMenu_AT_Sniper_Pred", UI = AliasMap.Slider, Text = "      Movement Prediction (0-100)", ExpandHandle = "ModMenu_AT_Sniper_Ex", MinValue = 0, MaxValue = 100, min = 0, max = 100, GetFunc = function() return _G.GTLMODState.CustomTextData.AimTouchSniperPred or 62 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.AimTouchSniperPred = v return true end },
            { Key = "ModMenu_AT_Debug", UI = AliasMap.Switcher, Text = "      Aim Debug Text (for fixing)", ExpandHandle = "ModMenu_AT_Ex", GetFunc = function() return _G.GTLMODConfig.AimDebug end, SetFunc = function(c,v) _G.GTLMODConfig.AimDebug = v return true end },
        }

        local StackCombatGraphic = {
            { Key = "ModMenu_Ipad_Ex", UI = AliasMap.TitleSwitcher, Text = "▶ iPad View", ExpandIndex = 0, GetFunc = function() return _G.GTLMODConfig.IpadView end, SetFunc = function(c,v) _G.GTLMODConfig.IpadView = v return true end },
            { Key = "ModMenu_Ipad_FOV", UI = AliasMap.Slider, Text = "   FOV Angle", ExpandHandle = "ModMenu_Ipad_Ex", MinValue = 1, MaxValue = 100, min = 1, max = 100, GetFunc = function() return (_G.GTLMODState.CustomTextData.IpadViewFOV or 120) - 80 end, SetFunc = function(c,v) _G.GTLMODState.CustomTextData.IpadViewFOV = 80 + v return true end },
            { Key = "ModMenu_165FPS", UI = AliasMap.Switcher, Text = "Unlock 165 FPS", GetFunc = function() return _G.GTLMODConfig.UnlockFPS end, SetFunc = function(c,v) _G.GTLMODConfig.UnlockFPS = v; if v then _G.GTLMODState.GraphicsUnlocked = false end return true end },
            { Key = "ModMenu_BlackSky", UI = AliasMap.Switcher, Text = "Black Sky", GetFunc = function() return _G.GTLMODConfig.BlackSky end, SetFunc = function(c,v) _G.GTLMODConfig.BlackSky = v return true end },
            { Key = "ModMenu_RemoveFog", UI = AliasMap.Switcher, Text = "Remove Fog", GetFunc = function() return _G.GTLMODConfig.RemoveFog end, SetFunc = function(c,v) _G.GTLMODConfig.RemoveFog = v return true end },
        }

        SettingPageDefine.ModMenu = {
            Key = "ModMenu",
            Text = "@SohailPG1 MENU",
            UIKey = "Setting_Page_Privacy",
            Category = {
                { Key = "Cat_Aimbot_Force", Text = "UR/ROOM-TOUCH AIM", Stack = StackAimbotForce },
                { Key = "Cat_ESP_Visual", Text = "ESP PLAYER", Stack = StackESPVisual },
                { Key = "Cat_Wallhack", Text = "WALLHACK SETTINGS", Stack = StackWallhack },
                { Key = "Cat_Combat_Graphic", Text = "WALLHACK/FPS", Stack = StackCombatGraphic }
            }
        }
        table.insert(SettingCatalog, SettingPageDefine.ModMenu)
    end

    local UIManager = _G.UIManager
    if UIManager and not UIManager._IsModMenuHooked then
        local old_ShowUI = UIManager.ShowUI
        UIManager.ShowUI = function(config, ...)
            local args = {...}
            local n = select('#', ...)
            if config and config.keyName and (string.find(string.lower(config.keyName), "setting_main") or string.find(string.lower(config.keyName), "setting")) then
                local catalog = args[1]
                if type(catalog) == "table" then
                    local hasModMenu = false
                    for _, page in ipairs(catalog) do
                        if type(page) == "table" and page.Key == "ModMenu" then hasModMenu = true; break end
                    end
                    if not hasModMenu then table.insert(catalog, SettingPageDefine.ModMenu) end
                end
            end
            local table_unpack = table.unpack or unpack
            return old_ShowUI(config, table_unpack(args, 1, n))
        end
        UIManager._IsModMenuHooked = true
    end
end

local function Notify(msg)
    local s = "[RJ MOD] " .. tostring(msg)
    pcall(function()
        local sh = safeImport("ScriptHelperClient")
        if sh and sh.AddOnScreenDebugMessage then
            sh.AddOnScreenDebugMessage(s, -1, 3.0, {R=1,G=1,B=0,A=1}, {X=1.2, Y=1.2})
        end
    end)
end

-- ============================================================================
-- @SohailPG1 ONLINE LICENSE  (in-game Lua client)
-- Keys: same Cloudflare panel as the Python tool.
-- Server: https://sohailpg1-keys.khan077aa.workers.dev/lua
-- ============================================================================
do
    local API_URL = "https://sohailpg1-keys.khan077aa.workers.dev/lua"
    local GAME_ID = "SOHAILPG1"
    local LUA_SECRET = "SPG1-LUA-9xK4-QW7"
    local CONFIG_FILE = "SohailPG1_license.txt"
    local TIMEOUT = 18
    local RETRIES = 3
    local CLOCK_SKEW = 300

    -- ------------------------------------------------------------
    -- MD5 / helpers (pure Lua, no game dependency)
    -- ------------------------------------------------------------
    local P = (function()
        local floor, abs, max = math.floor, math.abs, math.max
        local byte, char, format = string.byte, string.char, string.format
        local U32 = 4294967296
        local AND, XOR = {}, {}
        for a = 0, 15 do
            for b = 0, 15 do
                local av, bv, both, different, place = a, b, 0, 0, 1
                for _ = 1, 4 do
                    local x, y = av % 2, bv % 2
                    if x == 1 and y == 1 then both = both + place end
                    if x ~= y then different = different + place end
                    av, bv, place = floor(av / 2), floor(bv / 2), place * 2
                end
                AND[a * 16 + b], XOR[a * 16 + b] = both, different
            end
        end
        local function bitop(a, b, lookup)
            local value, place = 0, 1
            for _ = 1, 8 do
                value = value + lookup[(a % 16) * 16 + b % 16] * place
                a, b, place = floor(a / 16), floor(b / 16), place * 16
            end
            return value
        end
        local function band(a, b) return bitop(a, b, AND) end
        local function bxor(a, b) return bitop(a, b, XOR) end
        local function rol(value, amount)
            local divisor = 2 ^ (32 - amount)
            return (value % divisor) * 2 ^ amount + floor(value / divisor)
        end
        local function little32(value)
            return char(value % 256, floor(value / 256) % 256,
                floor(value / 65536) % 256, floor(value / 16777216) % 256)
        end
        local K = {
            0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,
            0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,0x6b901122,0xfd987193,0xa679438e,0x49b40821,
            0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,
            0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
            0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,
            0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,
            0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,
            0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391
        }
        local SHIFT = {7,12,17,22,5,9,14,20,4,11,16,23,6,10,15,21}
        local function md5_raw(input)
            assert(type(input) == "string", "MD5 input must be a string")
            local size = #input
            local message = input .. char(128) .. string.rep(char(0), (55 - size) % 64)
                .. little32((size * 8) % U32) .. little32(floor(size / 536870912))
            local h0, h1, h2, h3 = 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476
            local words = {}
            for offset = 1, #message, 64 do
                for j = 0, 15 do
                    local a, b, c, d = byte(message, offset + j * 4, offset + j * 4 + 3)
                    words[j] = a + b * 256 + c * 65536 + d * 16777216
                end
                local a, b, c, d = h0, h1, h2, h3
                for i = 0, 63 do
                    local f, g, shiftBase
                    if i < 16 then
                        f, g, shiftBase = band(b, c) + band(U32 - 1 - b, d), i, 0
                    elseif i < 32 then
                        f, g, shiftBase = band(d, b) + band(U32 - 1 - d, c), (5 * i + 1) % 16, 4
                    elseif i < 48 then
                        f, g, shiftBase = bxor(bxor(b, c), d), (3 * i + 5) % 16, 8
                    else
                        local bOrNotD = U32 - 1 - band(U32 - 1 - b, d)
                        f, g, shiftBase = bxor(c, bOrNotD), (7 * i) % 16, 12
                    end
                    local nextB = (b + rol((a + f + K[i + 1] + words[g]) % U32,
                        SHIFT[shiftBase + i % 4 + 1])) % U32
                    a, b, c, d = d, nextB, b, c
                end
                h0, h1, h2, h3 = (h0 + a) % U32, (h1 + b) % U32, (h2 + c) % U32, (h3 + d) % U32
            end
            return little32(h0) .. little32(h1) .. little32(h2) .. little32(h3)
        end
        local function hex(input)
            return (input:gsub(".", function(c) return format("%02x", byte(c)) end))
        end
        local function md5(input) return hex(md5_raw(input)) end
        local function form_encode(input)
            assert(type(input) == "string", "Form value must be a string")
            return (input:gsub("[^A-Za-z0-9%-%._~ ]", function(c)
                return format("%%%02X", byte(c)) end):gsub(" ", "+"))
        end
        local function ct_eq(a, b)
            if type(a) ~= "string" or type(b) ~= "string" then return false end
            local difference = abs(#a - #b)
            for i = 1, max(#a, #b) do
                difference = difference + abs((byte(a, i) or 0) - (byte(b, i) or 0))
            end
            return difference == 0
        end
        local function name_uuid(input)
            local digest = md5_raw(input)
            local h = hex(digest:sub(1, 6) .. char(byte(digest, 7) % 16 + 48)
                .. digest:sub(8, 8) .. char(byte(digest, 9) % 64 + 128) .. digest:sub(10))
            return h:sub(1, 8) .. "-" .. h:sub(9, 12) .. "-" .. h:sub(13, 16)
                .. "-" .. h:sub(17, 20) .. "-" .. h:sub(21, 32)
        end
        return { md5 = md5, form_encode = form_encode, ct_eq = ct_eq, name_uuid = name_uuid }
    end)()

    -- ------------------------------------------------------------
    -- Key / device seed storage
    -- ------------------------------------------------------------
    local store = { key = "", seed = "", expires = 0 }

    local function readStore()
        local content
        pcall(function()
            local paths = GetConfigPaths(CONFIG_FILE)
            for _, path in ipairs(paths) do
                local file = io.open(path, "r")
                if file then
                    content = file:read("*a")
                    file:close()
                    break
                end
            end
        end)
        if type(content) ~= "string" or content == "" then return end
        local chunk = load(content)
        if type(chunk) ~= "function" then return end
        local ok, data = pcall(chunk)
        if not ok or type(data) ~= "table" then return end
        if type(data.Key) == "string" then store.key = data.Key end
        if type(data.Seed) == "string" then store.seed = data.Seed end
        if tonumber(data.Expires) then store.expires = tonumber(data.Expires) end
    end

    local function writeStore()
        local okWrite = false
        pcall(function()
            local data = string.format('return { Key = %q, Seed = %q, Expires = %d }',
                tostring(store.key or ""), tostring(store.seed or ""), tonumber(store.expires) or 0)
            local paths = GetConfigPaths(CONFIG_FILE)
            for _, path in ipairs(paths) do
                local file = io.open(path, "w")
                if file then
                    file:write(data)
                    file:close()
                    okWrite = true
                    break
                end
            end
        end)
        return okWrite
    end

    local function makeSeed()
        local id
        pcall(function()
            if Client and type(Client.GetPhoneDeviceID) == "function" then
                id = Client.GetPhoneDeviceID()
            end
        end)
        if type(id) == "string" then
            id = id:gsub("[^A-Za-z0-9_-]", "")
            if #id >= 6 and #id <= 128 then return id end
        end
        math.randomseed(os.time() + math.floor(os.clock() * 1000000))
        local parts = {}
        for _ = 1, 4 do parts[#parts + 1] = string.format("%08x", math.random(0, 0x7fffffff)) end
        return table.concat(parts)
    end

    readStore()
    if type(store.seed) ~= "string" or #store.seed < 6 then
        store.seed = makeSeed()
        writeStore()
    end

    -- ------------------------------------------------------------
    -- State
    -- ------------------------------------------------------------
    local L = {
        AUTHORIZED = false,
        Pending = false,
        Status = "Enter your license key",
        Key = store.key or "",
        Expires = store.expires or 0,
        _req = nil,
        _autoTried = false,
        _ui = nil,
        _diag = "init",
    }

    local function trim(s)
        return (tostring(s or ""):match("^%s*(.-)%s*$"))
    end

    local function licValid(w)
        if w == nil then return false end
        local ok, value = pcall(slua.isValid, w)
        return ok and value == true
    end

    -- ------------------------------------------------------------
    -- HTTP
    -- ------------------------------------------------------------
    local function httpPost(url, headers, body, callback, timeout)
        local MM = rawget(_G, "ModuleManager")
        if type(MM) ~= "table" then
            local ok, mod = pcall(require, "client.module_framework.ModuleManager")
            if ok then MM = mod end
        end
        if type(MM) ~= "table" or not MM.GetModule then return false end
        local cfg = MM.CommonModuleConfig or {}
        local http = MM.GetModule(cfg.http_manager)
        if not http or type(http.Post) ~= "function" then return false end
        return http:Post(url, headers, body, nil, callback, timeout)
    end

    -- ------------------------------------------------------------
    -- Login state machine
    -- ------------------------------------------------------------
    local statusVisual
    local function statusText(text)
        L.Status = text
        local d = L._ui
        if d and d.status and licValid(d.status) then
            pcall(function() d.status:SetText(text) end)
        end
        if statusVisual then pcall(statusVisual, d, text) end
    end

    function L:IsActive()
        if not self.AUTHORIZED then return false end
        if tonumber(self.Expires) and self.Expires > 0 and os.time() > self.Expires + CLOCK_SKEW then
            self.AUTHORIZED = false
            return false
        end
        return true
    end

    local function onAuthorized()
        L.AUTHORIZED = true
        L.Pending = false
        L._req = nil
        store.key = L.Key
        store.expires = L.Expires
        writeStore()
        statusText("License verified. Enjoy @SohailPG1!")
        pcall(function()
        end)
        pcall(function() Notify("LICENSE VERIFIED - WELCOME @SohailPG1") end)
        local d = L._ui
        if d and d.container and licValid(d.container) then
            pcall(function() d.container:RemoveFromParent() end)
        end
        L._ui = nil
    end

    local function onDenied(reason)
        L.Pending = false
        L._req = nil
        local text = tostring(reason or "Access denied")
        text = text:gsub("[%c]", " "):sub(1, 90)
        statusText("Denied: " .. text)
    end

    local sendRequest

    local function retryOrFail(message)
        local req = L._req
        if req and req.attempts < RETRIES then
            sendRequest()
            return
        end
        L.Pending = false
        L._req = nil
        statusText(message or "Connection failed. Try again.")
    end

    local function onResponse(req, raw)
        if L._req ~= req then return end
        if os.time() > req.deadline + 2 then
            retryOrFail("Request timed out. Try again.")
            return
        end
        if type(raw) ~= "string" or raw == "" or #raw > 32768 then
            retryOrFail("Empty server response. Try again.")
            return
        end
        local json = require("common.json_util")
        local ok, res = pcall(json.decode, raw)
        if not ok or type(res) ~= "table" then
            retryOrFail("Invalid server response.")
            return
        end
        if res.status ~= true then
            onDenied(res.reason)
            return
        end
        local data = res.data
        if type(data) ~= "table" or type(data.token) ~= "string" or #data.token ~= 32
            or not data.token:match("^[%x]+$") or type(data.rng) ~= "number" then
            onDenied("Incomplete server response")
            return
        end
        local expected = P.md5(GAME_ID .. "-" .. req.key .. "-" .. req.serial .. "-" .. LUA_SECRET)
        if not P.ct_eq(data.token:lower(), expected) then
            onDenied("Server token verification failed")
            return
        end
        if math.abs(os.time() - data.rng) > CLOCK_SKEW then
            onDenied("Phone time is wrong. Enable automatic time")
            return
        end
        L.Key = req.key
        L.Expires = tonumber(data.expires_ts) or 0
        onAuthorized()
    end

    sendRequest = function()
        local req = L._req
        if not req then return end
        req.attempts = req.attempts + 1
        req.deadline = os.time() + TIMEOUT
        statusText(req.attempts > 1 and ("Checking key... (" .. req.attempts .. "/" .. RETRIES .. ")")
            or "Checking key...")
        local callback = function(success, raw)
            if L._req ~= req then return end
            if success ~= true then
                retryOrFail("Connection failed. Check internet.")
                return
            end
            onResponse(req, raw)
        end
        local ok, accepted = pcall(httpPost, API_URL,
            { ["Content-Type"] = "application/x-www-form-urlencoded" },
            req.body, callback, TIMEOUT)
        if not ok or accepted == false then
            retryOrFail("Network unavailable. Check internet.")
        end
    end

    function L:Login(rawKey)
        if self:IsActive() then return false end
        if self.Pending then return false end
        local key = trim(rawKey):upper():gsub("%s+", "")
        if #key < 3 or #key > 64 or not key:match("^[A-Z0-9_%-]+$") then
            statusText("Enter a valid license key")
            return false
        end
        local serial = P.name_uuid("SPG1-LUA-V1\0" .. key .. "\0" .. store.seed)
        local body = "game=" .. P.form_encode(GAME_ID)
            .. "&user_key=" .. P.form_encode(key)
            .. "&serial=" .. P.form_encode(serial)
        self.Key = key
        self.Pending = true
        self._req = { key = key, serial = serial, body = body, attempts = 0,
            started = os.time(), deadline = os.time() + TIMEOUT }
        statusText("Checking key...")
        sendRequest()
        return true
    end

    function L:Logout()
        self.AUTHORIZED = false
        self.Pending = false
        self._req = nil
        self.Key = ""
        self.Expires = 0
        store.key = ""
        store.expires = 0
        writeStore()
        statusText("Enter your license key")
        pcall(function()
        end)
    end

    function L:GetState()
        return {
            authorized = self:IsActive(),
            pending = self.Pending,
            phase = self:IsActive() and "active" or "locked",
            message = self.Status,
            key = self.Key,
            expires = self.Expires,
        }
    end

    -- ------------------------------------------------------------
    -- UI (centered premium panel)
    -- ------------------------------------------------------------
    local UIW, UIH = 640, 330
    local FVector2D = import("Vector2D")
    local FLinearColor = import("LinearColor")
    local okSlate, FSlateColor = pcall(import, "SlateColor")
    if not okSlate or not FSlateColor then
        pcall(function() FSlateColor = import("/Script/SlateCore.SlateColor") end)
    end

    local function lin(v)
        v = v / 255
        if v <= 0.04045 then return v / 12.92 end
        return ((v + 0.055) / 1.055) ^ 2.4
    end

    local function col(r, g, b, a)
        return FLinearColor(lin(r), lin(g), lin(b), a or 1)
    end

    local function slate(c)
        if FSlateColor then return FSlateColor(c) end
        return c
    end

    -- Royal onyx + champagne gold: a deliberately different identity from
    -- the cyan/steel reference panel.
    local C = {
        bgTop = { 15, 19, 28 },
        bgBottom = { 5, 7, 11 },
        leftTop = { 28, 23, 13 },
        leftBottom = { 9, 10, 13 },
        inset = { 7, 10, 15 },
        line = { 44, 50, 60 },
        gold = { 214, 178, 74 },
        goldSoft = { 246, 226, 154 },
        goldDeep = { 132, 100, 30 },
        white = { 240, 246, 252 },
        muted = { 132, 146, 162 },
        dark = { 20, 15, 4 },
        green = { 52, 211, 153 },
        red = { 248, 113, 113 },
        amber = { 251, 191, 36 },
    }
    local function cc(c, a) return col(c[1], c[2], c[3], a) end

    local function visibility(w, v)
        if v ~= nil then pcall(function() w:SetWidgetVisibility(v) end) end
    end

    local function slateEnum(name, fallback)
        local E = rawget(_G, "UEnums")
        local v = type(E) == "table" and E.ESlateVisibility
        if type(v) == "table" and v[name] ~= nil then return v[name] end
        local ok, imported = pcall(import, "ESlateVisibility")
        if ok and type(imported) == "table" and imported[name] ~= nil then return imported[name] end
        return fallback
    end

    local function make(class, outer)
        local w
        pcall(function() w = CGame:NewObjectFromPath("/Script/UMG." .. class, outer) end)
        if not licValid(w) then return nil end
        return w
    end

    local function addTo(parent, w, x, y, ww, hh, z)
        local slot
        pcall(function() slot = parent:AddChildToCanvas(w) end)
        if not slot then return nil end
        pcall(function()
            slot:SetAutoSize(false)
            slot:SetPosition(FVector2D(x, y))
            slot:SetSize(FVector2D(ww, hh))
            slot:SetZOrder(z or 1)
        end)
        return slot
    end

    local fontRegular, fontBold
    local function fontAsset(bold)
        if bold and fontBold then return fontBold end
        if not bold and fontRegular then return fontRegular end
        local ok, obj = pcall(function()
            if slua and type(slua.loadObject) == "function" then
                return slua.loadObject("/Engine/EngineFonts/Roboto.Roboto")
            end
        end)
        if ok and licValid(obj) then
            if bold then fontBold = obj else fontRegular = obj end
            return obj
        end
    end

    local function setFont(w, size, bold)
        pcall(function()
            local f = w.Font
            if type(f) == "table" then
                local copy = {}
                for k, v in pairs(f) do copy[k] = v end
                f = copy
            end
            f.Size = size
            local asset = fontAsset(bold == true)
            if asset then
                f.FontObject = asset
                f.TypefaceFontName = bold and "Bold" or "Regular"
            end
            if f.OutlineSettings then
                local outline = f.OutlineSettings
                if type(outline) == "table" then
                    local copy = {}
                    for k, v in pairs(outline) do copy[k] = v end
                    outline = copy
                end
                outline.OutlineSize = 0
                f.OutlineSettings = outline
            end
            w:SetFont(f)
        end)
    end

    local function text(parent, value, x, y, ww, hh, size, c, z, justify, bold)
        local w = make("TextBlock", parent)
        if not w then return nil end
        pcall(function() w:SetText(value) end)
        setFont(w, size, bold)
        pcall(function() w:SetColorAndOpacity(slate(c)) end)
        pcall(function() w:SetAutoWrapText(true) end)
        if justify then pcall(function() w:SetJustification(justify) end) end
        pcall(function() w:SetShadowOffset(FVector2D(0, 0)) end)
        addTo(parent, w, x, y, ww, hh, z)
        return w
    end

    local function rect(parent, x, y, ww, hh, c, z)
        local w = make("Border", parent)
        if not w then return nil end
        pcall(function() w:SetBrushColor(c) end)
        visibility(w, slateEnum("HitTestInvisible", 3))
        addTo(parent, w, x, y, ww, hh, z)
        return w
    end

    -- Rotated accent shape (diamond / slanted rail).
    local function rotRect(parent, x, y, ww, hh, c, z, angle)
        local w = rect(parent, x, y, ww, hh, c, z)
        if not w then return nil end
        pcall(function()
            w:SetRenderTransformPivot(FVector2D(0.5, 0.5))
            w:SetRenderAngle(angle or 45)
        end)
        return w
    end

    local function setRectColor(w, c)
        if w and licValid(w) then pcall(function() w:SetBrushColor(c) end) end
    end

    local function button(parent, x, y, ww, hh, label, onClick)
        local b = make("Button", parent)
        if not b then return nil end
        pcall(function() b:SetBackgroundColor(FLinearColor(0, 0, 0, 0)) end)
        pcall(function() b:SetBrushColor(FLinearColor(0, 0, 0, 0)) end)
        pcall(function() b:SetWidgetVisibility(slateEnum("Visible", 0)) end)
        local t = make("TextBlock", b)
        if t then
            pcall(function() t:SetText(label) end)
            setFont(t, 15, true)
            pcall(function() t:SetColorAndOpacity(slate(cc(C.dark, 1))) end)
            local ts
            pcall(function() ts = b:AddChild(t) end)
            if ts then
                pcall(function()
                    ts:SetHorizontalAlignment(2)
                    ts:SetVerticalAlignment(2)
                end)
            end
        end
        addTo(parent, b, x, y, ww, hh, 14)
        if onClick then
            pcall(function() b.OnClicked:Add(function() pcall(onClick) end) end)
        end
        return b
    end

    local function input(parent, x, y, ww, hh, initial)
        local w = make("EditableTextBox", parent)
        if not w then return nil end
        pcall(function() w:SetText(initial or "") end)
        pcall(function() w:SetHintText("Paste your license key here") end)
        pcall(function()
            local st = w.WidgetStyle
            if type(st) == "table" then
                local copy = {}
                for k, v in pairs(st) do copy[k] = v end
                st = copy
            end
            local fg = slate(cc(C.white, 1))
            st.ForegroundColor = fg
            st.ReadOnlyForegroundColor = fg
            for _, name in ipairs({
                "BackgroundImageNormal", "BackgroundImageHovered",
                "BackgroundImageFocused", "BackgroundImageReadOnly",
            }) do
                local brush = st[name]
                if brush then
                    if type(brush) == "table" then
                        local copy = {}
                        for k, v in pairs(brush) do copy[k] = v end
                        brush = copy
                    end
                    brush.TintColor = slate(cc(C.inset, 1))
                    st[name] = brush
                end
            end
            w.WidgetStyle = st
        end)
        setFont(w, 15, false)
        visibility(w, slateEnum("Visible", 0))
        addTo(parent, w, x, y, ww, hh, 13)
        return w
    end

    local function getParent()
        local p
        pcall(function()
            local tool = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools")
            if tool and type(tool.GetMainControlBaseUI) == "function" then
                local root = tool.GetMainControlBaseUI()
                if licValid(root) then
                    p = root.CanvasPanel_0
                    if not licValid(p) then p = root.CanvasPanel_42 end
                end
            end
        end)
        if not licValid(p) then
            pcall(function()
                if _G.MWHud and _G.MWHud.GetCanvas then p = _G.MWHud.GetCanvas() end
            end)
        end
        return p
    end

    statusVisual = function(d, value)
        if not d then return end
        local t = tostring(value or ""):lower()
        local c = cc(C.muted, 1)
        local state = "LOCKED"
        if t:find("verified", 1, true) then
            c = cc(C.green, 1); state = "ACTIVE"
        elseif t:find("checking", 1, true) then
            c = cc(C.gold, 1); state = "CHECKING"
        elseif t:find("denied", 1, true) or t:find("fail", 1, true)
            or t:find("wrong", 1, true) or t:find("timed out", 1, true)
            or t:find("invalid", 1, true) or t:find("not found", 1, true)
            or t:find("blocked", 1, true) or t:find("expired", 1, true)
            or t:find("another device", 1, true) or t:find("unavailable", 1, true)
            or t:find("phone time", 1, true) then
            c = cc(C.red, 1); state = "DENIED"
        elseif t:find("enter", 1, true) then
            c = cc(C.muted, 1); state = "LOCKED"
        end
        if d.status and licValid(d.status) then
            pcall(function() d.status:SetColorAndOpacity(slate(c)) end)
        end
        if d.dot and licValid(d.dot) then setRectColor(d.dot, c) end
        if d.pill and licValid(d.pill) then
            pcall(function() d.pill:SetColorAndOpacity(slate(c)) end)
        end
        if d.pillDot and licValid(d.pillDot) then setRectColor(d.pillDot, c) end
        if d.pillText and licValid(d.pillText) then
            pcall(function() d.pillText:SetText(state) end)
        end
    end

    function L:_destroyUI()
        local d = self._ui
        if not d then return end
        if d.container and licValid(d.container) then
            pcall(function() d.container:RemoveFromParent() end)
        end
        self._ui = nil
    end

    function L:_buildUI(pc)
        local p = getParent()
        if not licValid(p) then
            self._diag = "canvas_wait"
            return false
        end
        local d = self._ui
        if d and d.parent == p and d.container and licValid(d.container) then
            return true
        end
        self:_destroyUI()

        local vw, vh
        pcall(function()
            if pc ~= nil then
                local WLL = import("WidgetLayoutLibrary")
                if WLL and WLL.GetViewportSize then
                    local v = WLL.GetViewportSize(pc)
                    if v and v.X > 24 and v.Y > 24 then vw, vh = v.X, v.Y end
                end
            end
        end)
        if not vw then
            pcall(function()
                local v = p:GetCachedGeometry():GetLocalSize()
                if v and v.X > 24 and v.Y > 24 then vw, vh = v.X, v.Y end
            end)
        end
        vw, vh = vw or 1920, vh or 1080
        local scale = math.min(1, (vw - 40) / UIW, (vh - 40) / UIH)
        if scale <= 0 then scale = 1 end

        local container = make("CanvasPanel", p)
        if not container then
            self._diag = "container_fail"
            return false
        end
        local slot = addTo(p, container, 0, 0, UIW, UIH, 9200)
        if not slot then
            pcall(function() container:RemoveFromParent() end)
            self._diag = "slot_fail"
            return false
        end

        local anchored = false
        pcall(function()
            local a = slot:GetAnchors()
            if a then
                a.Minimum = FVector2D(0.5, 0.5)
                a.Maximum = FVector2D(0.5, 0.5)
                slot:SetAnchors(a)
                slot:SetAlignment(FVector2D(0.5, 0.5))
                slot:SetPosition(FVector2D(0, 0))
                anchored = true
            end
        end)
        if not anchored then
            pcall(function()
                slot:SetPosition(FVector2D((vw - UIW) / 2, (vh - UIH) / 2))
            end)
        end
        pcall(function()
            container:SetRenderTransformPivot(FVector2D(0.5, 0.5))
            container:SetRenderScale(FVector2D(scale, scale))
        end)
        visibility(container, slateEnum("Visible", 0))

        -- Backplate: onyx vertical gradient.
        local strips = 14
        for i = 0, strips - 1 do
            local t = i / (strips - 1)
            local r = C.bgTop[1] + (C.bgBottom[1] - C.bgTop[1]) * t
            local g = C.bgTop[2] + (C.bgBottom[2] - C.bgTop[2]) * t
            local b = C.bgTop[3] + (C.bgBottom[3] - C.bgTop[3]) * t
            rect(container, 0, i * (UIH / strips), UIW, UIH / strips + 1, col(r, g, b, 0.975), 1)
        end

        -- Left brand rail: warm champagne-to-black gradient.
        local bands = 10
        for i = 0, bands - 1 do
            local t = i / (bands - 1)
            local r = C.leftTop[1] + (C.leftBottom[1] - C.leftTop[1]) * t
            local g = C.leftTop[2] + (C.leftBottom[2] - C.leftTop[2]) * t
            local b = C.leftTop[3] + (C.leftBottom[3] - C.leftTop[3]) * t
            rect(container, 0, i * (UIH / bands), 214, UIH / bands + 1, col(r, g, b, 0.985), 2)
        end

        -- Frame: gold rails, asymmetric double corner brackets.
        rect(container, 0, 0, UIW, 2, cc(C.gold, 0.95), 6)
        rect(container, 0, 2, UIW, 1, cc(C.goldSoft, 0.16), 6)
        rect(container, 0, UIH - 2, UIW, 2, cc(C.gold, 0.45), 6)
        rect(container, 0, 0, 2, UIH, cc(C.gold, 0.8), 6)
        rect(container, UIW - 2, 0, 2, UIH, cc(C.gold, 0.32), 6)
        rect(container, 213, 0, 1, UIH, cc(C.gold, 0.55), 5)
        rect(container, 214, 0, 1, UIH, cc(C.goldSoft, 0.12), 5)
        -- Top-right double bracket.
        rect(container, UIW - 54, 16, 40, 2, cc(C.gold, 0.95), 7)
        rect(container, UIW - 16, 16, 2, 40, cc(C.gold, 0.95), 7)
        rect(container, UIW - 47, 21, 33, 1, cc(C.goldSoft, 0.30), 7)
        -- Bottom-left bracket.
        rect(container, 16, UIH - 18, 40, 2, cc(C.gold, 0.5), 7)
        rect(container, 16, UIH - 56, 2, 40, cc(C.gold, 0.5), 7)
        -- Faint inner hairline + diamond ornament in the brand rail.
        rect(container, 8, 8, UIW - 16, 1, cc(C.goldSoft, 0.06), 5)
        rect(container, 8, UIH - 9, UIW - 16, 1, cc(C.goldSoft, 0.04), 5)
        rect(container, 8, 8, 1, UIH - 16, cc(C.goldSoft, 0.05), 5)
        rect(container, UIW - 9, 8, 1, UIH - 16, cc(C.goldSoft, 0.05), 5)
        rotRect(container, 62, 116, 84, 84, cc(C.gold, 0.05), 3, 45)

        -- Emblem: double gold diamond with an S monogram.
        rotRect(container, 34, 38, 46, 46, cc(C.gold, 0.95), 6, 45)
        rotRect(container, 39, 43, 36, 36, cc(C.bgTop, 1), 7, 45)
        rotRect(container, 44, 48, 26, 26, cc(C.gold, 0.9), 8, 45)
        rotRect(container, 48, 52, 18, 18, cc(C.bgTop, 1), 9, 45)
        text(container, "S", 34, 50, 46, 24, 19, cc(C.goldSoft, 1), 11, 1, true)

        -- Brand stack.
        text(container, "SOHAIL", 92, 42, 114, 24, 21, cc(C.white, 1), 9, nil, true)
        text(container, "PG1", 92, 66, 60, 24, 21, cc(C.gold, 1), 9, nil, true)
        text(container, "P R E M I U M", 92, 94, 116, 14, 8, cc(C.goldSoft, 0.9), 9, nil, true)

        -- Left status block.
        rect(container, 28, 196, 158, 1, cc(C.line, 0.9), 4)
        text(container, "ACCESS STATUS", 28, 208, 158, 14, 8, cc(C.muted, 1), 8, nil, true)
        rect(container, 28, 224, 158, 28, cc(C.inset, 0.92), 7)
        rect(container, 28, 224, 2, 28, cc(C.gold, 0.8), 8)
        local pillDot = rect(container, 40, 234, 8, 8, cc(C.muted, 1), 9)
        local pillText = text(container, "LOCKED", 54, 230, 120, 18, 10,
            cc(C.muted, 1), 9, nil, true)

        text(container, "DEVICE SLOTS READY", 28, 266, 158, 16, 9, cc(C.white, 0.9), 8, nil, true)
        text(container, "NO KEY, NO ACCESS", 28, 282, 158, 14, 8, cc(C.muted, 1), 8, nil, false)

        -- Small barcode ornament + footer brand.
        for i = 0, 4 do
            rect(container, 28 + i * 7, 302, 3, 8, cc(C.gold, 0.25 + i * 0.12), 8)
        end
        text(container, "@SohailPG1", 92, 300, 122, 12, 8, cc(C.gold, 0.85), 8, nil, true)

        -- Right form header.
        text(container, "LICENSE ACTIVATION", 232, 32, 270, 24, 17, cc(C.white, 1), 9, nil, true)
        text(container, "Unlock every premium feature on this device", 232, 58, 300, 14, 9,
            cc(C.muted, 1), 9, nil, false)
        rect(container, 518, 30, 94, 24, cc(C.gold, 0.10), 7)
        rect(container, 518, 30, 2, 24, cc(C.gold, 0.9), 8)
        text(container, "SECURE", 518, 36, 94, 14, 8, cc(C.gold, 1), 9, 1, true)

        rect(container, 232, 88, 380, 1, cc(C.line, 0.95), 5)
        rect(container, 232, 88, 42, 2, cc(C.gold, 0.85), 6)

        -- Key label row.
        text(container, "LICENSE KEY", 234, 104, 160, 14, 8, cc(C.muted, 1), 8, nil, true)
        text(container, "DEVICE BOUND", 500, 104, 112, 14, 8, cc(C.muted, 0.9), 8, 2, false)

        -- Input bezel: inset well with a gold spine.
        rect(container, 232, 122, 380, 56, cc(C.line, 1), 6)
        rect(container, 234, 124, 376, 52, cc(C.inset, 1), 7)
        rect(container, 234, 124, 3, 52, cc(C.gold, 1), 9)
        rect(container, 237, 124, 373, 1, cc(C.goldSoft, 0.20), 8)
        local inp = input(container, 247, 133, 350, 38, self.Key)

        -- Action button: layered champagne metal.
        local bw, bh = 214, 46
        local bx, by = 232, 196
        rect(container, bx - 6, by - 6, bw + 12, bh + 12, cc(C.gold, 0.10), 7)
        rect(container, bx - 1, by - 1, bw + 2, bh + 2, cc(C.goldSoft, 0.85), 8)
        rect(container, bx, by, bw, 16, col(228, 194, 106, 1), 9)
        rect(container, bx, by + 16, bw, 15, col(214, 178, 74, 1), 9)
        rect(container, bx, by + 31, bw, 15, col(166, 128, 40, 1), 9)
        rect(container, bx, by, bw, 1, cc(C.goldSoft, 0.95), 10)
        local btn = button(container, bx, by, bw, bh, "VERIFY KEY", function()
            local ok, value = pcall(function() return inp and inp:GetText() end)
            if ok and type(value) == "string" then self:Login(value) end
        end)

        text(container, "AUTO-SAVED", 466, 200, 146, 14, 9, cc(C.muted, 0.95), 9, nil, false)
        text(container, "ON THIS PHONE", 466, 214, 146, 14, 9, cc(C.muted, 0.65), 9, nil, false)

        -- Status line.
        local dot = rect(container, 234, 264, 8, 8, cc(C.muted, 1), 11)
        local status = text(container, self.Status or "Enter your license key",
            250, 255, 300, 22, 12, cc(C.white, 1), 11, nil, false)
        text(container, "Each phone uses one device slot", 234, 281, 260, 14, 8,
            cc(C.muted, 0.9), 9, nil, false)

        -- Footer.
        rect(container, 232, 302, 380, 1, cc(C.line, 0.85), 4)
        text(container, "SUPPORT", 232, 309, 80, 12, 8, cc(C.muted, 0.85), 7, nil, true)
        text(container, "TELEGRAM  @SohailPG1", 430, 309, 182, 12, 8, cc(C.gold, 0.85), 7, 2, true)

        self._ui = { parent = p, container = container, input = inp, button = btn,
            status = status, dot = dot, pillDot = pillDot, pillText = pillText, scale = scale }
        self._diag = "ok"
        statusVisual(self._ui, self.Status)

        if inp then
            pcall(function()
                inp.OnTextCommitted:Add(function(value)
                    if type(value) == "string" then self:Login(value) end
                end)
            end)
        end
        return true
    end

    function L:_refreshUI()
        local d = self._ui
        if not d then return end
        local busy = self.Pending == true
        if d._busy == busy then return end
        d._busy = busy
        pcall(function()
            if d.input and licValid(d.input) then d.input:SetIsEnabled(not busy) end
            if d.button and licValid(d.button) then d.button:SetIsEnabled(not busy) end
        end)
    end

    function L:Show(pc)
        if self:IsActive() then return false end
        if pc ~= nil then self._pc = pc end
        self:_buildUI(self._pc)
        self:_refreshUI()
        return true
    end

    function L:Update(pc)
        if pc ~= nil then self._pc = pc end
        if self:IsActive() then
            if self._ui then self:_destroyUI() end
            return
        end
        if not self._autoTried and not self.Pending and type(self.Key) == "string" and #self.Key >= 3 then
            self._autoTried = true
            self:Login(self.Key)
        end
        if self.Pending and self._req and os.time() > self._req.deadline + 2 then
            retryOrFail("Request timed out. Try again.")
        end
        if not self._ui or not licValid(self._ui.container) then
            self:_buildUI(self._pc)
        end
        self:_refreshUI()
    end

    _G.SPG1License = L
end

-- ============================================================================
-- @SohailPG1 ONLINE LICENSE WRAPPERS (global so early/late loops can check)
-- ============================================================================
function SPG1LicenseActive()
    local L = _G.SPG1License
    return type(L) == "table" and L:IsActive() == true
end

function BRLicenseActive()
    return SPG1LicenseActive()
end

function BRLicenseMaintenance()
    local L = _G.SPG1License
    if type(L) == "table" and type(L.Update) == "function" then
        pcall(L.Update, L)
    end
    return SPG1LicenseActive()
end

function _G.MasterLicenseLogin(key)
    local L = _G.SPG1License
    if type(L) == "table" then return L:Login(key) end
    return false, "License not ready"
end

function _G.MasterLicenseLogout()
    local L = _G.SPG1License
    if type(L) == "table" then L:Logout() end
    return true
end

function _G.MasterLicenseStatus()
    local L = _G.SPG1License
    if type(L) == "table" then return L:GetState() end
    return { authorized = false, phase = "locked", message = "License not ready" }
end

function BRPlayerCharacterBase:SubmitESPKey(key)
    local L = _G.SPG1License
    if type(L) == "table" then return L:Login(key) end
    return false
end

function BRPlayerCharacterBase:LogoutESP()
    local L = _G.SPG1License
    if type(L) == "table" then L:Logout() end
    return true
end

function BRPlayerCharacterBase:GetESPStatus()
    local L = _G.SPG1License
    if type(L) == "table" then
        return { state = L:IsActive() and "active" or "locked", license = L:GetState() }
    end
    return { state = "locked", license = { authorized = false, phase = "locked" } }
end

-- ====================================================================
-- GRAPHICS UNLOCK
-- ====================================================================
local function InitializeGraphicsUnlock()
    if isExpired then return end
    if _G.GTLMODState.GraphicsUnlocked then return end
    pcall(function()
        local SettingCfg = require("client.logic.setting.setting_config")
        local GraphicSettingDB = require("client.slua.umg.NewSetting.GraphicsNew.GraphicSettingDB")
        if SettingCfg then
            if SettingCfg.TpViewValue then SettingCfg.TpViewValue.max = 160 end
            if SettingCfg.FpViewValue then SettingCfg.FpViewValue.max = 160 end
        end
        if GraphicSettingDB and GraphicSettingDB.TpViewValue then GraphicSettingDB.TpViewValue.max = 160 end
    end)
    _G.GTLMODState.GraphicsUnlocked = true
end

-- ====================================================================
-- NATIVE ESP
-- ====================================================================
local function InitializeNativeESP()
    if _G.GTLMODState.NativeESPReady then return end
    pcall(function()
        local currentMarkCfg = GamePlayTools and GamePlayTools.GetCurrentConfig and GamePlayTools.GetCurrentConfig("ScreenMarkConfig")
        local function ApplyCfg(cfg)
            if not cfg then return end
            if cfg[1006] then
                cfg[1006].bBindBlocked = true
                cfg[1006].bBindOutScreen = true
                cfg[1006].MaxWidgetNum = 99
                cfg[1006].MaxShowDistance = 6000000
                cfg[1006].bScaleByDistance = false
                cfg[1006].BindSocketName = "root"
                cfg[1006].bUseLuaWorldSocketName = true
                cfg[1006].WorldPositionOffset = FVector(0, 0, -30)
            end
            cfg[8888] = {
                UIPathName = "/Game/Mod/EvoBase/BluePrints/UIBP/QuickSign/QuickSign_TipHitEnemy_UIBP_New.QuickSign_TipHitEnemy_UIBP_New_C",
                MaxWidgetNum = 99, MaxShowDistance = 6000000,
                bBindOutScreen = true, bBindBlocked = true, bIsBindingActor = true,
                BindSocketName = "head", bUseLuaWorldSocketName = true,
                WorldPositionOffset = FVector(0, 0, 30), bNeedPreLoad = true, Priority = 2
            }
            cfg[9999] = {
                UIPathName = "/Game/Mod/EvoBase/BluePrints/UIBP/QuickSign/QuickSign_TipHitEnemy_UIBP_New.QuickSign_TipHitEnemy_UIBP_New_C",
                MaxWidgetNum = 99, MaxShowDistance = 6000000,
                bBindOutScreen = true, bBindBlocked = true, bIsBindingActor = true,
                BindSocketName = "head", bUseLuaWorldSocketName = true,
                WorldPositionOffset = FVector(0, 0, 50), bNeedPreLoad = true, Priority = 2
            }
        end
        ApplyCfg(currentMarkCfg)
        for k, cfg in pairs(package.loaded) do
            if type(k) == "string" and string.find(k, "ScreenMarkConfig") and type(cfg) == "table" then
                ApplyCfg(cfg)
            end
        end
    end)
    _G.GTLMODState.NativeESPReady = true
end

local function SafeAddMark(id, pos, z, str, size, actor)
    if not _G.GTLMODState.TrackedMarks then _G.GTLMODState.TrackedMarks = {} end
    local count = 0
    for _ in pairs(_G.GTLMODState.TrackedMarks) do count = count + 1 end
    if count >= LIMITS.MAX_TRACKED_MARKS then return nil end
    local mark = nil
    pcall(function()
        local InGameMarkTools = require("GameLua.Mod.BaseMod.Common.InGameMarkTools")
        if InGameMarkTools and InGameMarkTools.ClientAddMapMark then
            mark = InGameMarkTools.ClientAddMapMark(id, pos, z, str, size, actor)
            if mark then _G.GTLMODState.TrackedMarks[mark] = true end
        end
    end)
    return mark
end

local function SafeRemoveMark(mark)
    if not mark then return end
    pcall(function()
        local InGameMarkTools = require("GameLua.Mod.BaseMod.Common.InGameMarkTools")
        if InGameMarkTools and InGameMarkTools.HideMapMark then InGameMarkTools.HideMapMark(mark) end
        if InGameMarkTools and InGameMarkTools.RemoveMapMark then InGameMarkTools.RemoveMapMark(mark) end
    end)
    if _G.GTLMODState.TrackedMarks then _G.GTLMODState.TrackedMarks[mark] = nil end
end

local function GetSafeEnemyKey(enemy)
    if Valid(enemy) then
        if enemy.PlayerKey then return tostring(enemy.PlayerKey) end
        if type(enemy.GetUniqueID) == "function" then return tostring(enemy:GetUniqueID()) end
    end
    return tostring(enemy)
end

-- ====================================================================
-- COUNTER
-- ====================================================================
local RJCounter = {
    Canvas = nil, RealFrame = nil, RealBg = nil, RealDot = nil, RealLabel = nil, RealText = nil,
    BotFrame = nil, BotBg = nil, BotDot = nil, BotLabel = nil, BotText = nil,
    LastRealText = "", LastBotText = "", Created = false, BotCache = {}, Enabled = true,
}
_G.RJCounter = RJCounter

function RJCounter.SetEnabled(on)
    RJCounter.Enabled = on
    if not on and RJCounter.Created then
        local Items = { RJCounter.RealFrame, RJCounter.RealBg, RJCounter.RealDot, RJCounter.RealLabel, RJCounter.RealText,
                        RJCounter.BotFrame, RJCounter.BotBg, RJCounter.BotDot, RJCounter.BotLabel, RJCounter.BotText }
        for _, w in ipairs(Items) do
            if w and Valid(w) then pcall(function() w:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end) end
        end
    end
end

local function CounterRainbowColor(t, phase)
    phase = phase or 0
    local r = math.sin(t * 1.8 + phase) * 0.5 + 0.5
    local g = math.sin(t * 1.8 + phase + 2.094) * 0.5 + 0.5
    local b = math.sin(t * 1.8 + phase + 4.188) * 0.5 + 0.5
    local FC = safeImport("LinearColor")
    if not FC then return {R=255, G=255, B=255, A=255} end
    return FC(0.25 + r * 0.75, 0.25 + g * 0.75, 0.25 + b * 0.75, 1.0)
end

local function CounterGetCanvas()
    local canvas = nil
    pcall(function()
        local T = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools")
        local M = T.GetMainControlBaseUI()
        if M then
            if M.CanvasPanel_0 and Game:IsValid(M.CanvasPanel_0) then canvas = M.CanvasPanel_0
            elseif M.CanvasPanel_42 and Game:IsValid(M.CanvasPanel_42) then canvas = M.CanvasPanel_42 end
        end
    end)
    return canvas
end

local function CounterDetectBot(Character)
    if not Valid(Character) then return nil end
    local CacheKey = nil
    pcall(function()
        if Character.PlayerKey then CacheKey = tostring(Character.PlayerKey)
        elseif type(Character.GetUniqueID) == "function" then CacheKey = tostring(Character:GetUniqueID()) end
    end)
    if not CacheKey then CacheKey = tostring(Character) end
    if RJCounter.BotCache[CacheKey] ~= nil then return RJCounter.BotCache[CacheKey] end

    local IsBot = false
    local Checked = false
    pcall(function()
        if Game and type(Game.IsAI) == "function" then
            local NativeAI = Game:IsAI(Character)
            if NativeAI ~= nil then Checked = true; if NativeAI == true then IsBot = true end end
        end
        if Character.bIsAI ~= nil then Checked = true; if Character.bIsAI == true then IsBot = true end end
        if Character.IsAI ~= nil then Checked = true; if Character.IsAI == true then IsBot = true end end
        if type(Character.IsBot) == "function" then
            Checked = true
            local Result = Character:IsBot()
            if Result == true then IsBot = true end
        end
        local PS = Character.PlayerState or (type(Character.GetPlayerState) == "function" and Character:GetPlayerState())
        if Valid(PS) then
            Checked = true
            if PS.bIsABot == true or PS.bIsBot == true then IsBot = true end
            if type(PS.IsBot) == "function" and PS:IsBot() then IsBot = true end
        end
        if not IsBot then
            local Name = Character.PlayerName or (type(Character.GetPlayerName) == "function" and Character:GetPlayerName()) or ""
            if Name ~= "" and (Name:find("Cobra") or Name:find("Target") or Name:find("bot_") or Name:find("b_")) then
                IsBot = true; Checked = true
            end
        end
    end)
    if IsBot then RJCounter.BotCache[CacheKey] = true; return true end
    if Checked then RJCounter.BotCache[CacheKey] = false; return false end
    return nil
end

local function CounterCreateUI()
    if RJCounter.RealText and Valid(RJCounter.RealText) then return true end
    local canvas = CounterGetCanvas()
    if not canvas or not Game:IsValid(canvas) then return false end
    RJCounter.Canvas = canvas

    local boxW, boxH, gap = 145, 36, 8
    local centerX, topY = 460, 60
    local framePad = 2
    local FLC = safeImport("LinearColor")
    local FSlate = safeImport("SlateColor") or safeImport("/Script/SlateCore.SlateColor")

    if not FLC then return false end

    pcall(function()
        RJCounter.RealFrame = CGame:NewObjectFromPath("/Script/UMG.Border", canvas)
        if Valid(RJCounter.RealFrame) then
            RJCounter.RealFrame:SetBrushColor(FLC(1.0, 0.2, 0.2, 1.0))
            local s = canvas:AddChildToCanvas(RJCounter.RealFrame)
            if s then s:SetAutoSize(false); s:SetPosition(FVector2D(centerX - framePad, topY - framePad)); s:SetSize(FVector2D(boxW + framePad*2, boxH + framePad*2)); s:SetAlignment(FVector2D(0,0)); s:SetZOrder(4999) end
        end
        RJCounter.RealBg = CGame:NewObjectFromPath("/Script/UMG.Border", canvas)
        if Valid(RJCounter.RealBg) then
            RJCounter.RealBg:SetBrushColor(FLC(0.05, 0.02, 0.02, 0.92))
            local s = canvas:AddChildToCanvas(RJCounter.RealBg)
            if s then s:SetAutoSize(false); s:SetPosition(FVector2D(centerX, topY)); s:SetSize(FVector2D(boxW, boxH)); s:SetAlignment(FVector2D(0,0)); s:SetZOrder(5000) end
        end
        RJCounter.RealDot = CGame:NewObjectFromPath("/Script/UMG.Border", canvas)
        if Valid(RJCounter.RealDot) then
            RJCounter.RealDot:SetBrushColor(FLC(1.0, 0.2, 0.2, 1.0))
            local s = canvas:AddChildToCanvas(RJCounter.RealDot)
            if s then s:SetAutoSize(false); s:SetPosition(FVector2D(centerX + 10, topY + 13)); s:SetSize(FVector2D(10, 10)); s:SetAlignment(FVector2D(0,0)); s:SetZOrder(5001) end
        end
        RJCounter.RealLabel = CGame:NewObjectFromPath("/Script/UMG.TextBlock", canvas)
        if Valid(RJCounter.RealLabel) then
            RJCounter.RealLabel:SetText("REAL")
            if FSlate then RJCounter.RealLabel:SetColorAndOpacity(FSlate(FLC(0.85, 0.85, 0.9, 1.0))) else RJCounter.RealLabel:SetColorAndOpacity(FLC(0.85, 0.85, 0.9, 1.0)) end
            local f = RJCounter.RealLabel.Font
            if f then f.Size = 13; RJCounter.RealLabel:SetFont(f) end
            RJCounter.RealLabel:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            local s = canvas:AddChildToCanvas(RJCounter.RealLabel)
            if s then s:SetAutoSize(false); s:SetAlignment(FVector2D(0, 0.5)); s:SetPosition(FVector2D(centerX + 28, topY + boxH/2)); s:SetSize(FVector2D(60, boxH)); s:SetZOrder(5002) end
        end
        RJCounter.RealText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", canvas)
        if Valid(RJCounter.RealText) then
            RJCounter.RealText:SetText("0")
            if FSlate then RJCounter.RealText:SetColorAndOpacity(FSlate(FLC(1,1,1,1))) else RJCounter.RealText:SetColorAndOpacity(FLC(1,1,1,1)) end
            local f = RJCounter.RealText.Font
            if f then f.Size = 20; RJCounter.RealText:SetFont(f) end
            RJCounter.RealText:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            local s = canvas:AddChildToCanvas(RJCounter.RealText)
            if s then s:SetAutoSize(false); s:SetAlignment(FVector2D(1, 0.5)); s:SetPosition(FVector2D(centerX + boxW - 12, topY + boxH/2)); s:SetSize(FVector2D(60, boxH)); s:SetZOrder(5002) end
        end
        RJCounter.BotFrame = CGame:NewObjectFromPath("/Script/UMG.Border", canvas)
        if Valid(RJCounter.BotFrame) then
            RJCounter.BotFrame:SetBrushColor(FLC(0.2, 1.0, 0.2, 1.0))
            local s = canvas:AddChildToCanvas(RJCounter.BotFrame)
            if s then s:SetAutoSize(false); s:SetPosition(FVector2D(centerX + boxW + gap - framePad, topY - framePad)); s:SetSize(FVector2D(boxW + framePad*2, boxH + framePad*2)); s:SetAlignment(FVector2D(0,0)); s:SetZOrder(4999) end
        end
        RJCounter.BotBg = CGame:NewObjectFromPath("/Script/UMG.Border", canvas)
        if Valid(RJCounter.BotBg) then
            RJCounter.BotBg:SetBrushColor(FLC(0.02, 0.05, 0.02, 0.92))
            local s = canvas:AddChildToCanvas(RJCounter.BotBg)
            if s then s:SetAutoSize(false); s:SetPosition(FVector2D(centerX + boxW + gap, topY)); s:SetSize(FVector2D(boxW, boxH)); s:SetAlignment(FVector2D(0,0)); s:SetZOrder(5000) end
        end
        RJCounter.BotDot = CGame:NewObjectFromPath("/Script/UMG.Border", canvas)
        if Valid(RJCounter.BotDot) then
            RJCounter.BotDot:SetBrushColor(FLC(0.2, 1.0, 0.2, 1.0))
            local s = canvas:AddChildToCanvas(RJCounter.BotDot)
            if s then s:SetAutoSize(false); s:SetPosition(FVector2D(centerX + boxW + gap + 10, topY + 13)); s:SetSize(FVector2D(10, 10)); s:SetAlignment(FVector2D(0,0)); s:SetZOrder(5001) end
        end
        RJCounter.BotLabel = CGame:NewObjectFromPath("/Script/UMG.TextBlock", canvas)
        if Valid(RJCounter.BotLabel) then
            RJCounter.BotLabel:SetText("BOT")
            if FSlate then RJCounter.BotLabel:SetColorAndOpacity(FSlate(FLC(0.85, 0.85, 0.9, 1.0))) else RJCounter.BotLabel:SetColorAndOpacity(FLC(0.85, 0.85, 0.9, 1.0)) end
            local f = RJCounter.BotLabel.Font
            if f then f.Size = 13; RJCounter.BotLabel:SetFont(f) end
            RJCounter.BotLabel:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            local s = canvas:AddChildToCanvas(RJCounter.BotLabel)
            if s then s:SetAutoSize(false); s:SetAlignment(FVector2D(0, 0.5)); s:SetPosition(FVector2D(centerX + boxW + gap + 28, topY + boxH/2)); s:SetSize(FVector2D(60, boxH)); s:SetZOrder(5002) end
        end
        RJCounter.BotText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", canvas)
        if Valid(RJCounter.BotText) then
            RJCounter.BotText:SetText("0")
            if FSlate then RJCounter.BotText:SetColorAndOpacity(FSlate(FLC(1,1,1,1))) else RJCounter.BotText:SetColorAndOpacity(FLC(1,1,1,1)) end
            local f = RJCounter.BotText.Font
            if f then f.Size = 20; RJCounter.BotText:SetFont(f) end
            RJCounter.BotText:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            local s = canvas:AddChildToCanvas(RJCounter.BotText)
            if s then s:SetAutoSize(false); s:SetAlignment(FVector2D(1, 0.5)); s:SetPosition(FVector2D(centerX + boxW + gap + boxW - 12, topY + boxH/2)); s:SetSize(FVector2D(60, boxH)); s:SetZOrder(5002) end
        end
    end)
    RJCounter.Created = true
    return RJCounter.RealText ~= nil
end

local function GetPlayerCharacterLocal()
    local p = nil
    pcall(function() p = GameplayData.GetPlayerCharacter() end)
    return p
end

local function RJCounterTick()
    pcall(function()
        if not _G.GTLMODConfig.CounterEnabled then return end
        if not CounterCreateUI() then return end
        local Now = os.clock()
        if Valid(RJCounter.RealFrame) then pcall(function() RJCounter.RealFrame:SetBrushColor(CounterRainbowColor(Now, 0)) end) end
        if Valid(RJCounter.BotFrame) then pcall(function() RJCounter.BotFrame:SetBrushColor(CounterRainbowColor(Now, 1.5)) end) end

        local localPlayer = GetPlayerCharacterLocal()
        if not slua.isValid(localPlayer) then return end
        local myTeam = 0
        pcall(function() myTeam = localPlayer.TeamID or localPlayer:GetTeamID() or 0 end)

        local allCharacters = {}
        if GameplayData.GetAllPlayerCharacters then
            allCharacters = GameplayData.GetAllPlayerCharacters()
        elseif GameplayData.GameCharacters then
            for _, c in pairs(GameplayData.GameCharacters) do table.insert(allCharacters, c) end
        end

        local RealCount = 0
        local BotCount = 0
        for _, c in pairs(allCharacters) do
            if Valid(c) and c ~= localPlayer then
                local alive = false
                pcall(function()
                    if c.Health and c.Health > 0 then alive = true
                    elseif type(c.IsAlive) == "function" and c:IsAlive() then alive = true end
                end)
                local tTeam = 0
                pcall(function() tTeam = c.TeamID or (type(c.GetTeamID) == "function" and c:GetTeamID()) or 0 end)
                if alive and tTeam ~= myTeam then
                    local isBot = CounterDetectBot(c)
                    if isBot == true then BotCount = BotCount + 1
                    elseif isBot == false then RealCount = RealCount + 1 end
                end
            end
        end
        local NewRealText = tostring(RealCount)
        local NewBotText = tostring(BotCount)
        if NewRealText ~= RJCounter.LastRealText then
            RJCounter.LastRealText = NewRealText
            if Valid(RJCounter.RealText) then RJCounter.RealText:SetText(NewRealText) end
        end
        if NewBotText ~= RJCounter.LastBotText then
            RJCounter.LastBotText = NewBotText
            if Valid(RJCounter.BotText) then RJCounter.BotText:SetText(NewBotText) end
        end
    end)
end

-- ====================================================================
-- AIMBOT
-- ====================================================================
_G.GetEnemyTargetsFromActors = function(radius)
    local result = {}
    local player = GameplayData.GetPlayerCharacter()
    if not slua.isValid(player) then return result end

    local allCharacters = {}
    if GameplayData.GetAllPlayerCharacters then
        allCharacters = GameplayData.GetAllPlayerCharacters()
    elseif GameplayData.GameCharacters then
        for _, char in pairs(GameplayData.GameCharacters) do table.insert(allCharacters, char) end
    end

    local myTeam = 0
    pcall(function() myTeam = player:GetTeamID() or player.TeamID or 0 end)

    for _, actor in pairs(allCharacters) do
        if slua.isValid(actor) and actor ~= player then
            local isAlive = true
            pcall(function()
                if type(actor.IsAlive) == "function" then
                    isAlive = actor:IsAlive()
                elseif actor.HealthStatus ~= nil then
                    isAlive = (actor.HealthStatus ~= 2)
                elseif actor.bIsDead ~= nil then
                    isAlive = not actor.bIsDead
                end
            end)
            if isAlive then
                local teamId = -1
                pcall(function()
                    if type(actor.GetTeamID) == "function" then teamId = actor:GetTeamID()
                    elseif actor.TeamID ~= nil then teamId = actor.TeamID end
                end)
                if teamId ~= myTeam then
                    local dist = 999999
                    pcall(function() dist = player:GetDistanceTo(actor) end)
                    if dist <= radius then table.insert(result, actor) end
                end
            end
        end
    end
    return result
end

local function GetTargetBonePos(target, boneName, fallbackZ)
    local pos = nil
    if type(target.GetBonePos) == "function" then
        pcall(function() pos = target:GetBonePos(boneName, {X=0, Y=0, Z=0}) end)
    end
    if not pos or (pos.X == 0 and pos.Y == 0 and pos.Z == 0) then
        pcall(function()
            if slua.isValid(target.Mesh) and type(target.Mesh.GetSocketLocation) == "function" then
                pos = target.Mesh:GetSocketLocation(boneName)
            end
        end)
    end
    if not pos or (pos.X == 0 and pos.Y == 0 and pos.Z == 0) then
        pcall(function()
            if type(target.GetSocketLocation) == "function" then
                pos = target:GetSocketLocation(boneName)
            end
        end)
    end
    if not pos or (pos.X == 0 and pos.Y == 0 and pos.Z == 0) then
        pcall(function()
            if type(target.K2_GetActorLocation) == "function" then
                pos = target:K2_GetActorLocation()
                if pos then pos.Z = pos.Z + (fallbackZ or 70) end
            end
        end)
    end
    return pos
end

local function TrimCache(cache, maxSize, now)
    if not cache then return end
    local count = 0
    for _ in pairs(cache) do count = count + 1 end
    if count <= maxSize then return end
    local toRemove = {}
    for k, v in pairs(cache) do
        if type(v) == "table" and v.time and (now - v.time) > 30 then
            table.insert(toRemove, k)
        end
    end
    for _, k in ipairs(toRemove) do cache[k] = nil end
    count = 0
    for _ in pairs(cache) do count = count + 1 end
    if count > maxSize then
        for k in pairs(cache) do cache[k] = nil end
    end
end

_G.AimTouch = function()
    if not _G.GTLMODConfig.AimTouchEnable then return end
    if not _G.GTLMODState.AimDebugErr then _G.GTLMODState.AimDebugErr = "starting" end

    local player = GameplayData.GetPlayerCharacter()
    if not slua.isValid(player) then _G.GTLMODState.AimLastFail = "no player"; return end

    local pc = player:GetPlayerControllerSafety()
    if not slua.isValid(pc) then _G.GTLMODState.AimLastFail = "no pc"; return end

    local isFiring = player.bIsWeaponFiring
    local isADS = player.bIsGunADS

    local weapon = player.WeaponManagerComponent and player.WeaponManagerComponent.CurrentWeaponReplicated
    if not weapon and type(player.GetCurrentShootWeapon) == "function" then
        weapon = player:GetCurrentShootWeapon()
    end

    local isShotgun = false
    local isSniper = false
    local currentAmmo = 1

    if slua.isValid(weapon) then
        local wID = tonumber(type(weapon.GetWeaponID) == "function" and weapon:GetWeaponID() or 0) or 0
        local wName = tostring(type(weapon.GetWeaponName) == "function" and weapon:GetWeaponName() or "")
        if (wID >= 1030000 and wID < 1040000) or wName:find("S686") or wName:find("S1897") or wName:find("S12") or wName:find("DBS") or wName:find("M1014") then
            isShotgun = true
        end
        if wName:find("Kar98") or wName:find("M24") or wName:find("AWM") or wName:find("Mosin") or wName:find("Win94") or wName:find("AMR") or wName:find("SKS") or wName:find("SLR") or wName:find("Mini") or wName:find("Mk14") or wName:find("QBU") or wName:find("Mk12") or wName:find("VSS") then
            isSniper = true
        end
        if type(weapon.GetCurrentAmmo) == "function" then
            currentAmmo = weapon:GetCurrentAmmo()
        elseif weapon.CurrentAmmo ~= nil then
            currentAmmo = weapon.CurrentAmmo
        end
        currentAmmo = tonumber(currentAmmo) or 1
    end

    if _G.GTLMODState.IsAutoFiring then
        pcall(function()
            player.bIsWeaponFiring = false
            if type(player.SetIsWeaponFiring) == "function" then player:SetIsWeaponFiring(false) end
            if slua.isValid(pc) and type(pc.SetIsWeaponFiring) == "function" then pc:SetIsWeaponFiring(false) end
            local wepMgr = player.WeaponManagerComponent
            if slua.isValid(wepMgr) then wepMgr.bIsWeaponFiring = false end
        end)
        _G.GTLMODState.IsAutoFiring = false
    end

    if isShotgun and currentAmmo <= 0 then _G.GTLMODState.AimLastFail = "shotgun no ammo"; return end

    local cond = 2
    local prioMode = 1
    local boneIdx = 1
    local speedVal = 50
    local fovVal = 30
    local maxDistMeters = 50
    local useVisCheck = false
    local igKnock = false
    local igBot = false
    local predVal = 0
    local recoilCompVal = 0

    if isShotgun and _G.GTLMODConfig.AimTouchSG then
        cond = _G.GTLMODState.CustomTextData.AimTouchSGCond or 2
        if _G.GTLMODConfig.AimTouchSGAutoFire then cond = 2 end
        if cond == 1 and not isFiring then _G.GTLMODState.AimLastFail = "not firing"; return end
        prioMode = _G.GTLMODState.CustomTextData.AimTouchSGPrio or 1
        boneIdx = _G.GTLMODState.CustomTextData.AimTouchSGBone or 2
        speedVal = _G.GTLMODState.CustomTextData.AimTouchSGSpeed or 80
        fovVal = _G.GTLMODState.CustomTextData.AimTouchSGFOV or 40
        maxDistMeters = _G.GTLMODState.CustomTextData.AimTouchSGDist or 30
        useVisCheck = _G.GTLMODConfig.AimTouchSGVisCheck
        igKnock = _G.GTLMODConfig.AimTouchSGIgKnock
        igBot = _G.GTLMODConfig.AimTouchSGIgBot
    elseif isADS then
        if isSniper and _G.GTLMODConfig.AimTouchScopeSniper then
            cond = _G.GTLMODState.CustomTextData.AimTouchSniperCond or 2
            if cond == 1 and not isFiring then _G.GTLMODState.AimLastFail = "not firing"; return end
            prioMode = _G.GTLMODState.CustomTextData.AimTouchSniperPrio or 1
            boneIdx = _G.GTLMODState.CustomTextData.AimTouchSniperBone or 1
            speedVal = _G.GTLMODState.CustomTextData.AimTouchSniperSpeed or 79
            fovVal = _G.GTLMODState.CustomTextData.AimTouchSniperFOV or 72
            maxDistMeters = _G.GTLMODState.CustomTextData.AimTouchSniperDist or 400
            useVisCheck = _G.GTLMODConfig.AimTouchSniperVisCheck
            igKnock = _G.GTLMODConfig.AimTouchSniperIgKnock
            igBot = _G.GTLMODConfig.AimTouchSniperIgBot
            predVal = _G.GTLMODState.CustomTextData.AimTouchSniperPred or 62
        elseif _G.GTLMODConfig.AimTouchScopeAll then
            cond = _G.GTLMODState.CustomTextData.AimTouchScopeCond or 1
            if cond == 1 and not isFiring then _G.GTLMODState.AimLastFail = "not firing"; return end
            prioMode = _G.GTLMODState.CustomTextData.AimTouchScopePrio or 1
            boneIdx = _G.GTLMODState.CustomTextData.AimTouchScopeBone or 1
            speedVal = _G.GTLMODState.CustomTextData.AimTouchScopeSpeed or 100
            fovVal = _G.GTLMODState.CustomTextData.AimTouchScopeFOV or 20
            maxDistMeters = _G.GTLMODState.CustomTextData.AimTouchScopeDist or 300
            useVisCheck = _G.GTLMODConfig.AimTouchScopeVisCheck
            igKnock = _G.GTLMODConfig.AimTouchScopeIgKnock
            igBot = _G.GTLMODConfig.AimTouchScopeIgBot
            predVal = _G.GTLMODState.CustomTextData.AimTouchScopePred or 24
            recoilCompVal = _G.GTLMODState.CustomTextData.AimTouchScopeRecoil or 16
        else
            _G.GTLMODState.AimLastFail = "scope mode disabled"; return
        end
    else
        if not _G.GTLMODConfig.AimTouchHipfire then _G.GTLMODState.AimLastFail = "hip mode disabled"; return end
        cond = _G.GTLMODState.CustomTextData.AimTouchHipCond or 1
        if cond == 1 and not isFiring then _G.GTLMODState.AimLastFail = "not firing"; return end
        prioMode = _G.GTLMODState.CustomTextData.AimTouchHipPrio or 1
        boneIdx = _G.GTLMODState.CustomTextData.AimTouchHipBone or 2
        speedVal = _G.GTLMODState.CustomTextData.AimTouchHipSpeed or 100
        fovVal = _G.GTLMODState.CustomTextData.AimTouchHipFOV or 30
        maxDistMeters = _G.GTLMODState.CustomTextData.AimTouchHipDist or 250
        useVisCheck = _G.GTLMODConfig.AimTouchHipVisCheck
        igKnock = _G.GTLMODConfig.AimTouchHipIgKnock
        igBot = _G.GTLMODConfig.AimTouchHipIgBot
    end

    local currentMaxDist = maxDistMeters * 100
    local enemies = _G.GetEnemyTargetsFromActors(currentMaxDist)
    if not enemies or #enemies == 0 then _G.GTLMODState.AimLastFail = "no enemies"; return end

    local FVector2D = safeImport("Vector2D")
    local UGameplayStatics = safeImport("GameplayStatics")
    local KismetMathLibrary = safeImport("KismetMathLibrary")
    if not FVector2D or not UGameplayStatics or not KismetMathLibrary then return end

    local camManager = UGameplayStatics.GetPlayerCameraManager(pc, 0)
    if not slua.isValid(camManager) then _G.GTLMODState.AimLastFail = "no camManager"; return end
    local camLoc = camManager:GetCameraLocation()
    if not camLoc then _G.GTLMODState.AimLastFail = "no camLoc"; return end

    local ui_util = require("client.common.ui_util")
    if not ui_util then _G.GTLMODState.AimLastFail = "no ui_util"; return end
    local viewportSize = ui_util.GetViewportSize()
    if not viewportSize then _G.GTLMODState.AimLastFail = "no viewport"; return end

    local centerX = viewportSize.X * 0.5
    local centerY = viewportSize.Y * 0.5
    local FOV_RADIUS = (fovVal / 100.0) * (viewportSize.X / 2.0)

    local bestTarget = nil
    local bestScore = 99999999
    local selBoneName = "head"
    if boneIdx == 2 then selBoneName = "spine_03"
    elseif boneIdx == 3 then selBoneName = "spine_01"
    elseif boneIdx == 4 then selBoneName = "pelvis" end

    local now = os.clock()
    _G.BotStatusCache = _G.BotStatusCache or {}
    _G.AimTouchVisCache = _G.AimTouchVisCache or {}
    if not _G.LastCacheTrim or (now - _G.LastCacheTrim) > 15 then
        _G.LastCacheTrim = now
        TrimCache(_G.BotStatusCache, LIMITS.MAX_BOT_CACHE, now)
        TrimCache(_G.AimTouchVisCache, LIMITS.MAX_VIS_CACHE, now)
    end

    for i, target in ipairs(enemies) do
        if slua.isValid(target) then
            pcall(function()
                if slua.isValid(target.Mesh) then target.Mesh.MeshComponentUpdateFlag = 0 end
            end)

            local skip = false
            if igKnock and target.HealthStatus == 1 then skip = true end

            if not skip and igBot then
                local tId = type(target.GetUniqueID) == "function" and target:GetUniqueID() or tostring(target)
                local cachedBot = _G.BotStatusCache[tId]
                if cachedBot == nil then
                    cachedBot = false
                    if target.bIsAI == true or target.IsAI == true or target.bIsAi == true then cachedBot = true end
                    if not cachedBot then
                        if target.AIData ~= nil or target.AIController ~= nil or target.bIsAIActor == true then cachedBot = true end
                        if not cachedBot and target.PlayerAIType ~= nil and target.PlayerAIType ~= 0 then cachedBot = true end
                    end
                    if not cachedBot then
                        local pState = target.PlayerState
                        if slua.isValid(pState) then
                            if pState.bIsABot or pState.bIsBot or pState.IsBot or pState.bIsAI then cachedBot = true end
                            if not cachedBot then
                                local uid = pState.Uid or pState.UID or pState.PlayerId or pState.PlayerID
                                if uid ~= nil and (uid == 0 or uid == "0") then cachedBot = true end
                            end
                        end
                    end
                    if not cachedBot and type(target.IsBot) == "function" then
                        local ok, r = pcall(function() return target:IsBot() end)
                        if ok and r then cachedBot = true end
                    end
                    _G.BotStatusCache[tId] = cachedBot
                end
                if cachedBot then skip = true end
            end

            if not skip and useVisCheck then
                local tId = type(target.GetUniqueID) == "function" and target:GetUniqueID() or tostring(target)
                local cacheEntry = _G.AimTouchVisCache[tId]
                if not cacheEntry or (now - cacheEntry.time) > 0.2 then
                    local isHidden = true
                    pcall(function() if pc:LineOfSightTo(target) then isHidden = false end end)
                    _G.AimTouchVisCache[tId] = { hidden = isHidden, time = now }
                    cacheEntry = _G.AimTouchVisCache[tId]
                end
                if cacheEntry.hidden then skip = true end
            end

            if not skip then
                local fallbackZ = (boneIdx == 1) and 70 or (boneIdx == 2) and 40 or (boneIdx == 3) and 20 or 0
                local tPos = GetTargetBonePos(target, selBoneName, fallbackZ)
                if tPos and (tPos.X ~= 0 or tPos.Y ~= 0) then
                    local screen = FVector2D()
                    local success = pc:ProjectWorldLocationToScreen(tPos, screen, false)
                    if success and screen.X > 0 and screen.Y > 0 then
                        local dx = screen.X - centerX
                        local dy = screen.Y - centerY
                        local distScreen = math.sqrt(dx*dx + dy*dy)
                        if distScreen <= FOV_RADIUS then
                            local currentScore = distScreen
                            if prioMode == 2 then
                                pcall(function() currentScore = player:GetDistanceTo(target) end)
                            elseif prioMode == 3 then
                                currentScore = target.Health or 100
                            elseif prioMode == 4 then
                                local hp = target.Health or 100
                                local maxhp = target.HealthMax or 100
                                if maxhp <= 0 then maxhp = 100 end
                                currentScore = hp / maxhp
                            end
                            if currentScore < bestScore then
                                bestScore = currentScore
                                bestTarget = target
                            end
                        end
                    end
                end
            end
        end
    end

    if not slua.isValid(bestTarget) then _G.GTLMODState.AimLastFail = "no best target in FOV"; return end

    local fallbackZ2 = (boneIdx == 1) and 70 or (boneIdx == 2) and 40 or (boneIdx == 3) and 20 or 0
    local finalBonePos = GetTargetBonePos(bestTarget, selBoneName, fallbackZ2)
    if not finalBonePos or (finalBonePos.X == 0 and finalBonePos.Y == 0) then _G.GTLMODState.AimLastFail = "no final bone pos"; return end

    if predVal > 0 then
        pcall(function()
            local tVelocity = nil
            if type(bestTarget.GetVelocity) == "function" then tVelocity = bestTarget:GetVelocity() end
            if tVelocity and (tVelocity.X ~= 0 or tVelocity.Y ~= 0) then
                local distToEnemy = player:GetDistanceTo(bestTarget) / 100.0
                local ToF = (distToEnemy / 800.0) * (predVal / 50.0)
                finalBonePos.X = finalBonePos.X + (tVelocity.X * ToF)
                finalBonePos.Y = finalBonePos.Y + (tVelocity.Y * ToF)
            end
        end)
    end

    local rot = KismetMathLibrary.FindLookAtRotation(camLoc, finalBonePos)
    if not rot then _G.GTLMODState.AimLastFail = "no rot"; return end

    local currentRot = pc:GetControlRotation()
    if not currentRot then _G.GTLMODState.AimLastFail = "no currentRot"; return end

    local deltaYaw = rot.Yaw - currentRot.Yaw
    local deltaPitch = rot.Pitch - currentRot.Pitch

    if isADS then
        local camRot = nil
        if type(camManager.GetCameraRotation) == "function" then camRot = camManager:GetCameraRotation() end
        if camRot then
            deltaYaw = deltaYaw - (camRot.Yaw - currentRot.Yaw)
            deltaPitch = deltaPitch - (camRot.Pitch - currentRot.Pitch)
        end
    end

    if deltaYaw > 180 then deltaYaw = deltaYaw - 360 end
    if deltaYaw < -180 then deltaYaw = deltaYaw + 360 end
    if deltaPitch > 180 then deltaPitch = deltaPitch - 360 end
    if deltaPitch < -180 then deltaPitch = deltaPitch + 360 end

    local smoothFactor = (speedVal >= 100) and 1.0 or math.max(0.01, (speedVal / 100.0) * 0.30)

    local finalPitch = currentRot.Pitch + (deltaPitch * smoothFactor)
    local finalYaw = currentRot.Yaw + (deltaYaw * smoothFactor)
    if recoilCompVal > 0 and isFiring then
        finalPitch = finalPitch - ((recoilCompVal / 50.0) * 1.5)
    end
    local finalRot = { Pitch = finalPitch, Yaw = finalYaw, Roll = 0 }

    local okRot = pcall(function() pc:SetControlRotation(finalRot, "AimTouch") end)
    if not okRot then
        pcall(function() pc:SetControlRotation(finalRot) end)
    end

    _G.GTLMODState.AimLastFail = "OK"

    if isShotgun and _G.GTLMODConfig.AimTouchSGAutoFire then
        pcall(function()
            local distToTarget = player:GetDistanceTo(bestTarget) / 100
            if distToTarget <= maxDistMeters then
                player.bIsWeaponFiring = true
                if type(player.SetIsWeaponFiring) == "function" then player:SetIsWeaponFiring(true) end
                if slua.isValid(pc) and type(pc.SetIsWeaponFiring) == "function" then pc:SetIsWeaponFiring(true) end
                local wepMgr = player.WeaponManagerComponent
                if slua.isValid(wepMgr) then wepMgr.bIsWeaponFiring = true end
                local currentWep = player:GetCurrentWeapon()
                if slua.isValid(currentWep) and type(currentWep.StartFire) == "function" then currentWep:StartFire() end
                _G.GTLMODState.IsAutoFiring = true
            end
        end)
    end
end

-- ====================================================================
-- MAIN LOOP
-- ====================================================================
local function MainLoop()
    if isExpired or not SPG1LicenseActive() then return end

    if type(_G.GTLMODState.CustomTextData) ~= "table" then _G.GTLMODState.CustomTextData = {} end
    if _G.GTLMODApplyAimDefaults then _G.GTLMODApplyAimDefaults(false) end

    local pc = GameplayData.GetPlayerController()
    local localPlayer = nil
    if Valid(pc) then localPlayer = pc:GetPlayerCharacterSafety() end

    if not Valid(localPlayer) then
        if _G.GTLMODState.TrackedMarks then
            for markId, _ in pairs(_G.GTLMODState.TrackedMarks) do SafeRemoveMark(markId) end
        end
        _G.GTLMODState.TrackedMarks = {}
        for key, data in pairs(_G.GTLMODState.EnemyMarks) do
            if data and data.MIDs then
                for meshStr, midTable in pairs(data.MIDs) do
                    for k in pairs(midTable) do midTable[k] = nil end
                end
                data.MIDs = nil
            end
        end
        _G.GTLMODState.EnemyMarks = {}
        _G.GTLMODState.PrevGraphicsState = {}
        _G.BotStatusCache = {}
        _G.AimTouchVisCache = {}
        _G.GTLMODState.MidCacheCount = 0
        return
    end

    local Cached_MyHUD = pc and pc.MyHUD or nil

    if _G.GTLMODConfig.UnlockFPS then InitializeGraphicsUnlock() end
    InitializeNativeESP()

    if _G.GTLMODConfig.IpadView and _G.GTLMODState.CustomTextData then
        pcall(function()
            local targetTPP = _G.GTLMODState.CustomTextData.IpadViewFOV or 120
            local uTPPCam = localPlayer.ThirdPersonCameraComponent
            if Valid(uTPPCam) and not localPlayer.bIsWeaponAiming then
                if uTPPCam.FieldOfView ~= targetTPP then uTPPCam.FieldOfView = targetTPP end
            end
        end)
    else
        pcall(function()
            local uTPPCam = localPlayer.ThirdPersonCameraComponent
            if Valid(uTPPCam) and not localPlayer.bIsWeaponAiming then
                if uTPPCam.FieldOfView ~= 80 then uTPPCam.FieldOfView = 80 end
            end
        end)
    end

    pcall(function()
        if Valid(pc) then
            if pc.HiggsBoson then pc.HiggsBoson.bMHActive = false; pc.HiggsBoson.bCallPreReplication = false end
            if pc.HiggsBosonComponent then pc.HiggsBosonComponent.bMHActive = false; pc.HiggsBosonComponent.bCallPreReplication = false end
        end
    end)

    pcall(function()
        local autoComp = localPlayer.AutoAimComp
        if Valid(autoComp) then
            if not _G.GTLMODState.OrigAutoAimCompCached then
                _G.GTLMODState.OrigAutoAimCompCached = {
                    bOnlyHitHead = autoComp.bOnlyHitHead,
                    HeadBoneName = autoComp.HeadBoneName,
                    Bones = autoComp.Bones,
                    ChestBoneName = autoComp.ChestBoneName,
                    PelvisBoneName = autoComp.PelvisBoneName,
                    HeadPriority = autoComp.AimAssistConfig and autoComp.AimAssistConfig.HeadPriority,
                    ChestPriority = autoComp.AimAssistConfig and autoComp.AimAssistConfig.ChestPriority,
                    PelvisPriority = autoComp.AimAssistConfig and autoComp.AimAssistConfig.PelvisPriority
                }
            end
            if _G.GTLMODConfig.AutoHead then
                autoComp.bOnlyHitHead = true
                autoComp.HeadBoneName = "Head"
                pcall(function() autoComp.Bones = {"Head"} end)
                autoComp.ChestBoneName = "Head"
                autoComp.PelvisBoneName = "Head"
                if autoComp.AimAssistConfig then
                    autoComp.AimAssistConfig.HeadPriority = 100
                    autoComp.AimAssistConfig.ChestPriority = 100
                    autoComp.AimAssistConfig.PelvisPriority = 100
                end
            else
                local orig = _G.GTLMODState.OrigAutoAimCompCached
                autoComp.bOnlyHitHead = orig.bOnlyHitHead
                autoComp.HeadBoneName = orig.HeadBoneName
                pcall(function() autoComp.Bones = orig.Bones or {"Spine_01", "Pelvis", "Head"} end)
                autoComp.ChestBoneName = orig.ChestBoneName
                autoComp.PelvisBoneName = orig.PelvisBoneName
                if autoComp.AimAssistConfig then
                    autoComp.AimAssistConfig.HeadPriority = orig.HeadPriority or 1
                    autoComp.AimAssistConfig.ChestPriority = orig.ChestPriority or 1
                    autoComp.AimAssistConfig.PelvisPriority = orig.PelvisPriority or 1
                end
            end
        end
    end)

    pcall(function()
        if not _G.GTLMODCachedGraphicsLogic then
            local okG, modG = pcall(require, "client.slua.logic.setting.logic_setting_graphics")
            if okG then _G.GTLMODCachedGraphicsLogic = modG end
        end
        local lsg = _G.GTLMODCachedGraphicsLogic
        local gi = lsg and lsg.GetGameInstance and lsg.GetGameInstance()
        if gi then
            if _G.GTLMODConfig.RemoveGrass and not _G.GTLMODState.PrevGraphicsState.RemoveGrass then
                gi:ExecuteCMD("grass.DensityScale", "0"); gi:ExecuteCMD("grass.DiscardDataOnLoad", "1")
                _G.GTLMODState.PrevGraphicsState.RemoveGrass = true
            elseif not _G.GTLMODConfig.RemoveGrass and _G.GTLMODState.PrevGraphicsState.RemoveGrass then
                gi:ExecuteCMD("grass.DensityScale", "1"); gi:ExecuteCMD("grass.DiscardDataOnLoad", "0")
                _G.GTLMODState.PrevGraphicsState.RemoveGrass = false
            end
            if _G.GTLMODConfig.RemoveFog and not _G.GTLMODState.PrevGraphicsState.RemoveFog then
                gi:ExecuteCMD("r.SkyAtmosphere", "1"); gi:ExecuteCMD("r.Fog", "0"); gi:ExecuteCMD("r.VolumetricFog", "0")
                _G.GTLMODState.PrevGraphicsState.RemoveFog = true
            elseif not _G.GTLMODConfig.RemoveFog and _G.GTLMODState.PrevGraphicsState.RemoveFog then
                gi:ExecuteCMD("r.SkyAtmosphere", "1"); gi:ExecuteCMD("r.Fog", "1"); gi:ExecuteCMD("r.VolumetricFog", "1")
                _G.GTLMODState.PrevGraphicsState.RemoveFog = false
            end
            if _G.GTLMODConfig.ColorBodyV2 and not _G.GTLMODState.PrevGraphicsState.ColorBodyV2 then
                gi:ExecuteCMD("r.CharacterMinShadowFactor", "4")
                gi:ExecuteCMD("r.CharacterDiffuseOffset", "200")
                gi:ExecuteCMD("r.CharacterDiffusePower", "200")
                _G.GTLMODState.PrevGraphicsState.ColorBodyV2 = true
            elseif not _G.GTLMODConfig.ColorBodyV2 and _G.GTLMODState.PrevGraphicsState.ColorBodyV2 then
                gi:ExecuteCMD("r.CharacterMinShadowFactor", "1")
                gi:ExecuteCMD("r.CharacterDiffuseOffset", "0")
                gi:ExecuteCMD("r.CharacterDiffusePower", "1")
                _G.GTLMODState.PrevGraphicsState.ColorBodyV2 = false
            end
            if _G.GTLMODConfig.BlackSky and not _G.GTLMODState.PrevGraphicsState.BlackSky then
                gi:ExecuteCMD("r.CylinderMaxDrawHeight", "9999")
                _G.GTLMODState.PrevGraphicsState.BlackSky = true
            elseif not _G.GTLMODConfig.BlackSky and _G.GTLMODState.PrevGraphicsState.BlackSky then
                gi:ExecuteCMD("r.CylinderMaxDrawHeight", "0000")
                _G.GTLMODState.PrevGraphicsState.BlackSky = false
            end
        end
    end)

    pcall(function()
        local weapon = nil
        pcall(function()
            local weaponManager = localPlayer.WeaponManagerComponent
            if Valid(weaponManager) and type(weaponManager.GetCurrentWeapon) == "function" then weapon = weaponManager:GetCurrentWeapon() end
        end)
        if not Valid(weapon) then
            if type(localPlayer.GetCurrentShootWeapon) == "function" then weapon = localPlayer:GetCurrentShootWeapon()
            elseif type(localPlayer.GetCurrentWeapon) == "function" then weapon = localPlayer:GetCurrentWeapon() end
        end
        if Valid(weapon) then
            local entities = {}
            if Valid(weapon.ShootWeaponEntity_GEN_VARIABLE) then table.insert(entities, weapon.ShootWeaponEntity_GEN_VARIABLE) end
            if Valid(weapon.ShootWeaponEntity) then table.insert(entities, weapon.ShootWeaponEntity) end
            if Valid(weapon.ShootWeaponComponent) and Valid(weapon.ShootWeaponComponent.ShootWeaponEntityComponent) then
                table.insert(entities, weapon.ShootWeaponComponent.ShootWeaponEntityComponent)
            end
            for _, entity in ipairs(entities) do
                local anyModOn = _G.GTLMODConfig.CustomHRecoil or _G.GTLMODConfig.CustomVRecoil or _G.GTLMODConfig.LessShake or _G.GTLMODConfig.Accuracy or _G.GTLMODConfig.Crosshair or _G.GTLMODConfig.GodMode
                if anyModOn then
                    if not entity.OriginalStatsCached then
                        entity.OriginalStatsCached = {
                            GameDeviationFactor = entity.GameDeviationFactor,
                            GameDeviationAccuracy = entity.GameDeviationAccuracy,
                            BulletFireSpeed = entity.BulletFireSpeed,
                            ShootInterval = entity.ShootInterval,
                            BaseDamage = entity.BaseDamage,
                            AccessoriesHRecoilFactor = entity.AccessoriesHRecoilFactor,
                            AccessoriesVRecoilFactor = entity.AccessoriesVRecoilFactor,
                            RecoilKick = entity.RecoilKick,
                            RecoilKickADS = entity.RecoilKickADS,
                            AnimationKick = entity.AnimationKick
                        }
                    end
                    if _G.GTLMODConfig.CustomHRecoil then entity.AccessoriesHRecoilFactor = _G.GTLMODState.CustomTextData.HRecoil or 0.3 end
                    if _G.GTLMODConfig.CustomVRecoil then entity.AccessoriesVRecoilFactor = _G.GTLMODState.CustomTextData.VRecoil or 0.3 end
                    if _G.GTLMODConfig.LessShake then entity.RecoilKickADS = 0.0 end
                    if _G.GTLMODConfig.Accuracy then entity.GameDeviationAccuracy = 0.0 end
                    if _G.GTLMODConfig.Crosshair then entity.GameDeviationFactor = 0.0 end
                    if _G.GTLMODConfig.GodMode then
                        entity.BulletFireSpeed = 500000.0
                        entity.ShootInterval = 0.001
                        entity.BaseDamage = 60000.0
                    end
                    entity.GTLMODWeaponModsActive = true
                elseif entity.GTLMODWeaponModsActive then
                    if entity.OriginalStatsCached then
                        local orig = entity.OriginalStatsCached
                        entity.GameDeviationFactor = orig.GameDeviationFactor
                        entity.GameDeviationAccuracy = orig.GameDeviationAccuracy
                        entity.BulletFireSpeed = orig.BulletFireSpeed
                        entity.ShootInterval = orig.ShootInterval
                        entity.BaseDamage = orig.BaseDamage
                        entity.AccessoriesHRecoilFactor = orig.AccessoriesHRecoilFactor
                        entity.AccessoriesVRecoilFactor = orig.AccessoriesVRecoilFactor
                        entity.RecoilKick = orig.RecoilKick
                        entity.RecoilKickADS = orig.RecoilKickADS
                        entity.AnimationKick = orig.AnimationKick
                    end
                    entity.GTLMODWeaponModsActive = false
                end
            end
        end
    end)

    pcall(function()
        local allCharacters = {}
        if GameplayData.GetAllPlayerCharacters then
            allCharacters = GameplayData.GetAllPlayerCharacters()
        elseif GameplayData.GameCharacters then
            for _, char in pairs(GameplayData.GameCharacters) do table.insert(allCharacters, char) end
        end

        local currentValidKeys = {}
        for _, enemy in pairs(allCharacters) do
            if Valid(enemy) and enemy ~= localPlayer then
                currentValidKeys[GetSafeEnemyKey(enemy)] = true
            end
        end
        for key, data in pairs(_G.GTLMODState.EnemyMarks) do
            if not currentValidKeys[key] then
                SafeRemoveMark(data.radarMark)
                SafeRemoveMark(data.hpMark)
                SafeRemoveMark(data.distMark)
                SafeRemoveMark(data.hpMark8)
                if _G.AimTouchVisCache and _G.AimTouchVisCache[key] then _G.AimTouchVisCache[key] = nil end
                if _G.BotStatusCache and _G.BotStatusCache[key] then _G.BotStatusCache[key] = nil end
                if data.MIDs then
                    for meshStr, midTable in pairs(data.MIDs) do
                        for k in pairs(midTable) do midTable[k] = nil end
                    end
                    data.MIDs = nil
                end
                data.enemy = nil
                data.CachedMeshes = nil
                _G.GTLMODState.EnemyMarks[key] = nil
            end
        end

        for _, enemy in pairs(allCharacters) do
            if Valid(enemy) and enemy ~= localPlayer and enemy.TeamID ~= localPlayer.TeamID then
                local eKey = GetSafeEnemyKey(enemy)
                _G.GTLMODState.EnemyMarks[eKey] = _G.GTLMODState.EnemyMarks[eKey] or { enemy = enemy }
                local markData = _G.GTLMODState.EnemyMarks[eKey]
                markData.enemy = enemy

                local bIsReallyDead = false
                pcall(function()
                    if type(enemy.IsDead) == "function" then bIsReallyDead = enemy:IsDead()
                    elseif enemy.bIsDead ~= nil then bIsReallyDead = enemy.bIsDead
                    elseif enemy.bIsDeadFlag ~= nil then bIsReallyDead = enemy.bIsDeadFlag end
                    if enemy.HealthStatus ~= nil and enemy.HealthStatus == 2 then bIsReallyDead = true end
                end)

                if not bIsReallyDead then
                    local eMesh = nil
                    pcall(function() eMesh = enemy.Mesh end)
                    local aLoc = nil
                    pcall(function() if type(enemy.K2_GetActorLocation) == "function" then aLoc = enemy:K2_GetActorLocation() end end)
                    local distM = 0
                    pcall(function() distM = localPlayer:GetDistanceTo(enemy) / 100 end)

                    local MyHUD = Cached_MyHUD
                    if Valid(MyHUD) then
                        if _G.GTLMODConfig.EspAntenna and distM <= 400 then
                            pcall(function()
                                local loopCount = IS_32BIT and 4 or 8
                                local zStep = 1000
                                for i = 1, loopCount do
                                    local zOffset = 105 + (i * zStep)
                                    MyHUD:AddDebugText("|", enemy, 0.06, {X=0,Y=0,Z=zOffset}, {X=0,Y=0,Z=zOffset}, C_GREEN, true, false, true, nil, 1.2, true)
                                end
                            end)
                        end
                        if _G.GTLMODConfig.EspDistance and distM <= LIMITS.ESP_MAX_DISTANCE then
                            pcall(function()
                                MyHUD:AddDebugText(string.format("%.0fm", math.floor(distM+0.5)), enemy, 0.3, {X=15,Y=15,Z=-15}, {X=15,Y=15,Z=-15}, C_WHITE, true, false, true, nil, 0.9, true)
                            end)
                        end
                        if _G.GTLMODConfig.EspName and distM <= LIMITS.ESP_MAX_DISTANCE then
                            pcall(function()
                                local pName = enemy.PlayerName or "Enemy"
                                local isKnock = (enemy.Health or 100) <= 0 or enemy.HealthStatus == 1
                                local bVis = true
                                pcall(function() if pc and type(pc.LineOfSightTo) == "function" then bVis = pc:LineOfSightTo(enemy) end end)
                                local color = isKnock and C_BLUE or (bVis and C_GREEN or C_RED)
                                MyHUD:AddDebugText(pName, enemy, 0.2, {X=0,Y=0,Z=120}, {X=0,Y=0,Z=120}, color, true, false, true, nil, 1.0, true)
                            end)
                        end
                    end

                    if _G.GTLMODConfig.EspVip then
                        if markData.hpMark == nil then markData.hpMark = SafeAddMark(1006, FVector(0,0,0), 0, "", 4, enemy) end
                        if markData.distMark == nil then markData.distMark = SafeAddMark(9999, FVector(0,0,0), 0, "", 4, enemy) end
                    else
                        -- EspVip off hone par purane marks hata do
                        if markData.hpMark then SafeRemoveMark(markData.hpMark); markData.hpMark = nil end
                        if markData.distMark then SafeRemoveMark(markData.distMark); markData.distMark = nil end
                        if markData.hpMark8 then SafeRemoveMark(markData.hpMark8); markData.hpMark8 = nil end
                    end
                    if _G.GTLMODConfig.EspRadar then
                        if not markData.radarMark or markData.radarMark == 0 then
                            markData.radarMark = SafeAddMark(8888, FVector(0,0,0), 0, "", 4, enemy)
                        end
                    else
                        if markData.radarMark and markData.radarMark ~= 0 then
                            SafeRemoveMark(markData.radarMark); markData.radarMark = nil
                        end
                    end
                end
            end
        end
    end)

    if _G.GTLMODConfig.AimDebug and Valid(Cached_MyHUD) then
        pcall(function()
            local status = _G.GTLMODState.AimLastFail or "?"
            local enemies = _G.GetEnemyTargetsFromActors(25000)
            local cnt = enemies and #enemies or 0
            local txt = string.format("[AIM] %s | Enemies: %d", status, cnt)
            Cached_MyHUD:AddDebugText(txt, localPlayer, 0.1, {X=0,Y=0,Z=200}, {X=0,Y=0,Z=200}, C_YELLOW, true, false, true, nil, 1.0, true)
        end)
    end
end

-- ====================================================================
-- [SNAP LINE] Solid canvas line: screen TOP-CENTER -> enemy HEAD
-- visible=GREEN, invisible=RED, knock=WHITE (one line per enemy)
-- Self-contained, low-device friendly (cached canvas/visibility)
-- ====================================================================
do
    local SL = {
        Lines = {},
        Count = 0,
        MaxLines = 14,
        Thickness = 2.4,
        Z = 9000,
        Canvas = nil,
        CanvasTime = 0,
        LastScan = 0,
        LastT = 0,
        SX = 1, SY = 1, OX = 0, OY = 0,
    }
    local SLVis = setmetatable({}, { __mode = "k" })

    local SL_FVector2D = rawget(_G, "FVector2D") or import("Vector2D")
    local SL_FLinearColor = rawget(_G, "FLinearColor") or import("LinearColor")
    local SL_WidgetLayoutLibrary = import("WidgetLayoutLibrary")
    local SL_SBL = nil
    local SL_SBLChecked = false
    local function SLGetSBL()
        if not SL_SBLChecked then
            SL_SBLChecked = true
            pcall(function() SL_SBL = import("SlateBlueprintLibrary") end)
        end
        return SL_SBL
    end

    local function SLValid(w)
        if w == nil then return false end
        if _slua and _slua.isValid then
            local ok, v = pcall(_slua.isValid, w)
            return ok and v == true
        end
        return true
    end

    local function SLVec2(x, y)
        return SL_FVector2D(x, y)
    end

    local function SLColor(r, g, b, a)
        local ok, c = pcall(SL_FLinearColor, r, g, b, a)
        if ok and c then return c end
        return { R = r, G = g, B = b, A = a }
    end

    local function SLVisibility(name, fallback)
        local E = rawget(_G, "UEnums")
        local v = type(E) == "table" and E.ESlateVisibility
        if type(v) == "table" and v[name] ~= nil then return v[name] end
        return fallback
    end

    local function SLKey(enemy)
        local k = nil
        pcall(function()
            k = enemy.PlayerKey
            if k == nil and type(enemy.GetUniqueID) == "function" then k = enemy:GetUniqueID() end
        end)
        if k == nil then pcall(function() k = tostring(enemy) end) end
        return tostring(k or "?")
    end

    local function SLGetCanvas()
        local t = os.clock()
        if SLValid(SL.Canvas) and (t - SL.CanvasTime) < 5.0 then
            return SL.Canvas
        end
        SL.CanvasTime = t
        local c = nil
        pcall(function()
            local T = package.loaded["GameLua.Mod.BaseMod.Common.UI.InGameUITools"]
                or require("GameLua.Mod.BaseMod.Common.UI.InGameUITools")
            local M = T and T.GetMainControlBaseUI and T.GetMainControlBaseUI()
            if SLValid(M) then
                c = M.CanvasPanel_0
                if not SLValid(c) then c = M.CanvasPanel_42 end
            end
        end)
        if not SLValid(c) then
            pcall(function()
                if _G.MWHud and _G.MWHud.GetCanvas then c = _G.MWHud.GetCanvas() end
            end)
        end
        SL.Canvas = c
        return c
    end

    local function SLTransform(pc)
        local t = os.clock()
        if (t - SL.LastT) < 1.0 then return end
        SL.LastT = t
        local done = false
        pcall(function()
            local SBL = SLGetSBL()
            local canvas = SL.Canvas
            if SBL and SBL.AbsoluteToLocal and SLValid(canvas) then
                local geom = canvas:GetCachedGeometry()
                if geom then
                    local p0 = SBL.AbsoluteToLocal(geom, SLVec2(0, 0))
                    local p1 = SBL.AbsoluteToLocal(geom, SLVec2(100, 100))
                    if p0 and p1 then
                        local sx = (p1.X - p0.X) / 100.0
                        local sy = (p1.Y - p0.Y) / 100.0
                        if sx > 0 and sy > 0 then
                            SL.SX, SL.SY = sx, sy
                            SL.OX, SL.OY = p0.X, p0.Y
                            done = true
                        end
                    end
                end
            end
        end)
        if done then return end
        local scale = 1.0
        pcall(function()
            if SL_WidgetLayoutLibrary and SL_WidgetLayoutLibrary.GetViewportScale and SLValid(pc) then
                scale = tonumber(SL_WidgetLayoutLibrary.GetViewportScale(pc)) or 1.0
            end
        end)
        if not scale or scale <= 0 then scale = 1.0 end
        SL.SX, SL.SY = 1.0 / scale, 1.0 / scale
        SL.OX, SL.OY = 0, 0
    end

    local function SLAbsToLocal(geom, x, y)
        local lx, ly = nil, nil
        pcall(function()
            local SBL = SLGetSBL()
            if SBL and SBL.AbsoluteToLocal and geom then
                local v = SBL.AbsoluteToLocal(geom, SLVec2(x, y))
                if v then lx, ly = v.X, v.Y end
            end
        end)
        if lx == nil then
            lx = x * SL.SX + SL.OX
            ly = y * SL.SY + SL.OY
        end
        return lx, ly
    end

    local function SLNewItem(color)
        local canvas = SL.Canvas
        if not SLValid(canvas) then return nil end
        local border = nil
        pcall(function()
            border = CGame:NewObjectFromPath("/Script/UMG.Border", canvas)
        end)
        if not SLValid(border) then return nil end
        local slot = nil
        pcall(function()
            border:SetBrushColor(color)
            pcall(function()
                border:SetWidgetVisibility(SLVisibility("SelfHitTestInvisible", 4))
            end)
            pcall(function() border:SetRenderTransformPivot(SLVec2(0.0, 0.5)) end)
            slot = canvas:AddChildToCanvas(border)
            if slot then
                slot:SetAutoSize(false)
                slot:SetAlignment(SLVec2(0.0, 0.0))
                slot:SetZOrder(SL.Z)
            end
        end)
        if not slot then
            pcall(function() if SLValid(border) then border:RemoveFromParent() end end)
            return nil
        end
        return { w = border, s = slot }
    end

    local function SLDestroy(item)
        if not item then return end
        pcall(function()
            if SLValid(item.w) then
                item.w:RemoveFromParent()
                item.w:ConditionalBeginDestroy()
            end
        end)
    end

    local function SLAtan2(y, x)
        if x > 0 then return math.atan(y / x) end
        if x < 0 then
            if y >= 0 then return math.atan(y / x) + math.pi end
            return math.atan(y / x) - math.pi
        end
        if y > 0 then return math.pi * 0.5 end
        if y < 0 then return -math.pi * 0.5 end
        return 0
    end

    local function SLDraw(item, x1, y1, x2, y2)
        if not item or not SLValid(item.w) or not item.s then return end
        local dx, dy = x2 - x1, y2 - y1
        local len = math.sqrt(dx * dx + dy * dy)
        if len < 1.0 then return end
        local ang = SLAtan2(dy, dx) * (180.0 / math.pi)
        pcall(function()
            item.s:SetPosition(SLVec2(x1, y1 - SL.Thickness * 0.5))
            item.s:SetSize(SLVec2(len, SL.Thickness))
            item.w:SetRenderAngle(ang)
        end)
    end

    local function SLClearAll()
        for key, item in pairs(SL.Lines) do
            SLDestroy(item)
            SL.Lines[key] = nil
        end
        SL.Count = 0
        for k in pairs(SLVis) do SLVis[k] = nil end
    end

    local function SLVisible(pc, enemy, t)
        local c = SLVis[enemy]
        local low = _G.GTLMODConfig and _G.GTLMODConfig.LowDevice
        local win = low and 0.7 or 0.4
        if c and (t - c.t) < win then return c.v end
        local v = false
        pcall(function()
            if type(pc.LineOfSightTo) == "function" then v = (pc:LineOfSightTo(enemy) == true) end
        end)
        SLVis[enemy] = { v = v, t = t }
        return v
    end

    local function SLGetCharacters()
        local list = {}
        pcall(function()
            local GD = GameplayData or package.loaded["GameLua.GameCore.Data.GameplayData"]
            if GD then
                if GD.GetAllPlayerCharacters then
                    local l = GD.GetAllPlayerCharacters()
                    if l then list = l end
                elseif GD.GameCharacters then
                    for _, c in pairs(GD.GameCharacters) do list[#list + 1] = c end
                end
            end
        end)
        local has = false
        for _ in pairs(list) do has = true; break end
        if not has then
            pcall(function()
                local pawns = Game:GetAllPlayerPawns()
                if pawns then for _, p in pairs(pawns) do list[#list + 1] = p end end
            end)
        end
        return list
    end

    local SLVp = { point = SL_FVector2D(0, 0), pc = nil, fn = nil, mode = nil, w = 1920, h = 1080, t = 0 }
    local function SLViewportSize(pc)
        local now = os.clock()
        if pc ~= nil and SLVp.pc == pc and (now - SLVp.t) < 0.5 and SLVp.w then
            return SLVp.w, SLVp.h
        end
        local w, h = 1920, 1080
        pcall(function()
            local fn = pc and pc.GetViewportSize
            if not fn then return end
            if SLVp.pc ~= pc or SLVp.fn ~= fn then
                SLVp.pc, SLVp.fn, SLVp.mode = pc, fn, nil
            end
            local function read(mode)
                if mode == "vector" then
                    SLVp.point.X, SLVp.point.Y = 0, 0
                    local ok, a, b = pcall(fn, pc, SLVp.point)
                    if ok and SLVp.point.X > 200 and SLVp.point.Y > 200 then
                        return SLVp.point.X, SLVp.point.Y
                    end
                    if ok and type(a) == "number" and type(b) == "number" and a > 200 and b > 200 then
                        return a, b
                    end
                elseif mode == "returns" then
                    local ok, a, b = pcall(fn, pc, 0, 0)
                    if ok and type(a) == "number" and type(b) == "number" and a > 200 and b > 200 then
                        return a, b
                    end
                else
                    local ok, v = pcall(function()
                        return SL_WidgetLayoutLibrary.GetViewportSize(pc)
                    end)
                    if ok and v and type(v.X) == "number" and type(v.Y) == "number" and v.X > 200 and v.Y > 200 then
                        return v.X, v.Y
                    end
                end
            end
            local rw, rh
            if SLVp.mode then
                rw, rh = read(SLVp.mode)
                if not rw then SLVp.mode = nil end
            end
            if not rw then
                for _, mode in ipairs({ "vector", "returns", "library" }) do
                    rw, rh = read(mode)
                    if rw then SLVp.mode = mode; break end
                end
            end
            if rw then w, h = rw, rh end
        end)
        SLVp.pc, SLVp.w, SLVp.h, SLVp.t = pc, w, h, now
        return w, h
    end

    local function SLTick()
        if not _G.GTLMODConfig or not _G.GTLMODConfig.SnapLine then
            if SL.Count > 0 or next(SL.Lines) ~= nil then SLClearAll() end
            _G.GTLMODSnapCanvasOK = false
            return
        end

        local t = os.clock()
        local low = _G.GTLMODConfig and _G.GTLMODConfig.LowDevice
        local minInterval = low and 0.05 or 0.035
        if (t - SL.LastScan) < minInterval then return end
        SL.LastScan = t

        local pc = nil
        pcall(function()
            local GD = GameplayData or package.loaded["GameLua.GameCore.Data.GameplayData"]
            if GD and GD.GetPlayerController then
                pc = GD.GetPlayerController()
            end
        end)
        if not SLValid(pc) then
            _G.GTLMODSnapCanvasOK = false
            return
        end

        local localPlayer = nil
        pcall(function() localPlayer = pc:GetPlayerCharacterSafety() end)
        if not SLValid(localPlayer) then
            pcall(function() localPlayer = pc.Pawn end)
        end
        if not SLValid(localPlayer) then
            _G.GTLMODSnapCanvasOK = false
            return
        end

        local canvas = SLGetCanvas()
        if not SLValid(canvas) then
            if SL.Count > 0 or next(SL.Lines) ~= nil then SLClearAll() end
            _G.GTLMODSnapCanvasOK = false
            return
        end
        SL.Canvas = canvas
        SLTransform(pc)
        local geom = nil
        pcall(function() geom = canvas:GetCachedGeometry() end)

        local W, H = SLViewportSize(pc)
        local startX, startY = SLAbsToLocal(geom, W * 0.5, 0)

        local myLoc = nil
        pcall(function() myLoc = localPlayer:K2_GetActorLocation() end)
        if not myLoc then
            _G.GTLMODSnapCanvasOK = false
            return
        end
        local myTeam = localPlayer.TeamID
        if myTeam == nil and type(localPlayer.GetTeamID) == "function" then
            pcall(function() myTeam = localPlayer:GetTeamID() end)
        end

        local maxRange = (_G.GTLMODConfig.SnapLineRange or 300) * 100
        if maxRange < 3000 then maxRange = 3000 end

        local list = SLGetCharacters()
        local seen = {}
        local seenActors = {}
        local count = 0
        local anyCreated = false
        local maxLines = low and 10 or SL.MaxLines

        for _, enemy in pairs(list) do
            if count >= maxLines then break end
            if SLValid(enemy) and enemy ~= localPlayer then
                pcall(function()
                    local team = enemy.TeamID
                    if team == nil and type(enemy.GetTeamID) == "function" then team = enemy:GetTeamID() end
                    if myTeam ~= nil and team ~= nil and team == myTeam then return end

                    local knocked = (enemy.HealthStatus == 1)
                    local hp = enemy.Health
                    if not knocked and hp ~= nil and hp <= 0 then knocked = true end
                    if enemy.HealthStatus == 2 then return end

                    local eLoc = nil
                    pcall(function() eLoc = enemy:K2_GetActorLocation() end)
                    if not eLoc then return end
                    local dx, dy, dz = eLoc.X - myLoc.X, eLoc.Y - myLoc.Y, eLoc.Z - myLoc.Z
                    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
                    if dist > maxRange then return end

                    local mesh = nil
                    pcall(function() mesh = enemy.Mesh end)
                    local head = nil
                    if SLValid(mesh) then
                        if type(mesh.GetSocketLocation) == "function" then
                            pcall(function() head = mesh:GetSocketLocation("head") end)
                        end
                        if not head and type(mesh.GetBoneLocation) == "function" then
                            pcall(function() head = mesh:GetBoneLocation("head") end)
                        end
                    end
                    if not head then head = FVector(eLoc.X, eLoc.Y, eLoc.Z + 75) end

                    local s = SL_FVector2D(0, 0)
                    local ok = pc:ProjectWorldLocationToScreen(head, s, false)
                    if not ok or not s or s.X <= 0 or s.Y <= 0 then return end

                    local key = SLKey(enemy)
                    local actorId = tostring(enemy)
                    if seen[key] or seenActors[actorId] then return end
                    seen[key] = true
                    seenActors[actorId] = true

                    local visible = SLVisible(pc, enemy, t)

                    -- ONE color per enemy: visible=GREEN, hidden=RED, knocked=WHITE
                    local col
                    if knocked then
                        col = SLColor(1.0, 1.0, 1.0, 0.95)
                    elseif visible then
                        col = SLColor(0.0, 1.0, 0.0, 0.90)
                    else
                        col = SLColor(1.0, 0.0, 0.0, 0.85)
                    end

                    local ex, ey = SLAbsToLocal(geom, s.X, s.Y)

                    local item = SL.Lines[key]
                    if not item then
                        if SL.Count >= maxLines then return end
                        item = SLNewItem(col)
                        if not item then return end
                        SL.Lines[key] = item
                        SL.Count = SL.Count + 1
                    else
                        pcall(function() item.w:SetBrushColor(col) end)
                    end
                    anyCreated = true
                    SLDraw(item, startX, startY, ex, ey)
                    count = count + 1
                end)
            end
        end

        for key, item in pairs(SL.Lines) do
            if not seen[key] then
                SLDestroy(item)
                SL.Lines[key] = nil
                SL.Count = math.max(0, SL.Count - 1)
            end
        end
        _G.GTLMODSnapCanvasOK = anyCreated
    end

    _G.GTLMODSnapLineClear = SLClearAll
    _G.GTLMODSnapLineTick = SLTick
end

-- ====================================================================
-- LOOPS
-- ====================================================================
_G.GTLMODState.LoopToken = (_G.GTLMODState.LoopToken or 0) + 1
local myToken = _G.GTLMODState.LoopToken

local function MainTick()
    if isExpired then
        if not _G.GTLMODNotifiedExpire then
            Notify("MOD HAS EXPIRED!")
            _G.GTLMODNotifiedExpire = true
        end
        return
    end
    if myToken ~= _G.GTLMODState.LoopToken then return end
    if not SPG1LicenseActive() then
        local okTicker, ticker = pcall(require, "common.time_ticker")
        if okTicker and ticker and ticker.AddTimerOnce then
            ticker.AddTimerOnce(_G.GTLMODConfig.LowDevice and 0.5 or 0.25, MainTick)
        end
        return
    end
    pcall(MainLoop)
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce then
        local delay = (_G.GTLMODConfig.LowDevice and 0.4) or LIMITS.MAIN_TICK
        ticker.AddTimerOnce(delay, MainTick)
    end
end

local function AimbotTick()
    if isExpired then return end
    if myToken ~= _G.GTLMODState.LoopToken then return end
    if not SPG1LicenseActive() then
        local okTicker, ticker = pcall(require, "common.time_ticker")
        if okTicker and ticker and ticker.AddTimerOnce then
            ticker.AddTimerOnce(0.5, AimbotTick)
        end
        return
    end
    if _G.GTLMODConfig.AimTouchEnable then
        pcall(_G.AimTouch)
    end
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce then
        -- [LAG FIX] 60fps aimbot tick sirf tab jab aimbot ON ho
        local delay = 0.1
        if _G.GTLMODConfig.AimTouchEnable then
            delay = LIMITS.AIMBOT_TICK
        elseif _G.GTLMODConfig.LowDevice then
            delay = 0.5
        end
        ticker.AddTimerOnce(delay, AimbotTick)
    end
end

local function CounterTickLoop()
    if isExpired then return end
    if myToken ~= _G.GTLMODState.LoopToken then return end
    if SPG1LicenseActive() then pcall(RJCounterTick) end
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce then
        local delay = 1.0
        if _G.GTLMODConfig.LowDevice then delay = 1.5 end
        ticker.AddTimerOnce(delay, CounterTickLoop)
    end
end

local function ESPLineTickLoop()
    if isExpired then return end
    if myToken ~= _G.GTLMODState.LoopToken then return end
    local licensed = SPG1LicenseActive()
    local active = licensed and _G.GTLMODConfig.EspLine and not _G.GTLMODConfig.SnapLine and ESPLine.Active
    if active then
        pcall(ESPLine.ScanAndUpdate)
    elseif ESPLine.Active and not licensed then
        pcall(ESPLine.Stop)
    end
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce then
        local delay
        if active then
            delay = (_G.GTLMODConfig.LowDevice and 0.05) or LIMITS.ESP_LINE_UPDATE
        else
            delay = (_G.GTLMODConfig.LowDevice and 0.5) or 0.25
        end
        ticker.AddTimerOnce(delay, ESPLineTickLoop)
    end
end

local function SnapLineTickLoop()
    if isExpired then return end
    if myToken ~= _G.GTLMODState.LoopToken then return end
    local licensed = SPG1LicenseActive()
    local active = licensed and _G.GTLMODConfig.SnapLine and _G.GTLMODSnapLineTick
    if active then
        pcall(_G.GTLMODSnapLineTick)
    elseif not licensed and _G.GTLMODSnapCanvasOK ~= false and _G.GTLMODSnapLineClear then
        pcall(_G.GTLMODSnapLineClear)
        _G.GTLMODSnapCanvasOK = false
    end
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce then
        local delay
        if active then
            delay = (_G.GTLMODConfig.LowDevice and 0.05) or 0.04
        else
            delay = (_G.GTLMODConfig.LowDevice and 0.5) or 0.25
        end
        ticker.AddTimerOnce(delay, SnapLineTickLoop)
    end
end

if not isExpired then
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce then
        ticker.AddTimerOnce(0.2, MainTick)
        ticker.AddTimerOnce(0.2, AimbotTick)
        ticker.AddTimerOnce(1.0, CounterTickLoop)
        ticker.AddTimerOnce(LIMITS.ESP_LINE_UPDATE, ESPLineTickLoop)
        ticker.AddTimerOnce(0.6, SnapLineTickLoop)
    end
    Notify("RJ MOD v3500 loaded | " .. gameRegion .. " (" .. packageName .. ")")
else
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce then
        ticker.AddTimerOnce(0.2, MainTick)
    end
end

-- ====================================================================
-- AUTO-HEAD HOOKS
-- ====================================================================
_G.InitializeAutoHeadHooks = function()
    pcall(function()
        local EAvatarDamagePosition = safeImport("EAvatarDamagePosition")
        if not EAvatarDamagePosition then return end
        for _, path in ipairs({"GameLua.Mod.BaseMod.Common.Weapon.ShootWeaponEntity", "GameLua.Logic.Weapon.ShootWeaponEntity"}) do
            local hitLogic = package.loaded[path]
            if hitLogic then
                local orig1 = hitLogic.GetHitBodyType
                hitLogic.GetHitBodyType = function(self, ImpactResult, InImpactVec)
                    if _G.GTLMODConfig.AutoHead then return EAvatarDamagePosition.BigHead end
                    if orig1 then return orig1(self, ImpactResult, InImpactVec) end
                end
                local orig2 = hitLogic.GetHitBodyTypeByHitPos
                hitLogic.GetHitBodyTypeByHitPos = function(self, InImpactVec)
                    if _G.GTLMODConfig.AutoHead then return EAvatarDamagePosition.BigHead end
                    if orig2 then return orig2(self, InImpactVec) end
                end
            end
        end
    end)
end
pcall(_G.InitializeAutoHeadHooks)

-- ====================================================================
-- WELCOME MENU
-- ====================================================================
local function ShowGTLMODVIPMenu()
    if _G.GTLMODMenuAlreadyShown then return end
    if _G.GTLMODState.MenuStep ~= 0 then return end
    pcall(function()
        local Msg = require("client.slua.logic.common.logic_common_msg_box")
        if not Msg or not Msg.Show then return end
        local function Step_Final()
            Msg.Show(1, "VIP PREMIUM FILE BY @SohailPG1",
                "WELCOME TO VIP MOD MENU PAK LUA.\nOWNER @SohailPG1\nWHATSAPP +923112521545!!",
                function() local Web = require("client.slua.logic.url.logic_webview_sdk"); if Web and Web.OpenURL then Web:OpenURL("https://t.me/SohailPG1") end end,
                function() end, "JOIN", "CLOSE")
            _G.GTLMODState.MenuStep = 99
            _G.GTLMODMenuAlreadyShown = true
        end
        local function Step_Welcome()
            Msg.Show(1, "VIP PREMIUM FILE BY @SohailPG1",
                "PLAY SAFE STAY SAFE.\nKILL LIMIT 12 TO 15 LIKE PRO PLAYER.\nDON'T PLAY LIKE DOGS LOL",
                function()
                    _G.InitModMenuTab()
                    Notify("VIP MOD MENU BY @SohailPG1")
                    Step_Final()
                end, function() end, "OK", "CLOSE")
        end
        _G.GTLMODState.MenuStep = 1
        Step_Welcome()
    end)
end

local function MenuTrigger()
    if isExpired then return end
    if not SPG1LicenseActive() then return end
    if _G.GTLMODState.MenuStep == 0 then
        pcall(ShowGTLMODVIPMenu)
    end
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce and not _G.GTLMODState.MenuShown then
        if _G.GTLMODState.MenuStep ~= 0 then _G.GTLMODState.MenuShown = true; return end
        ticker.AddTimerOnce(2.0, MenuTrigger)
    end
end
if not isExpired then
    pcall(function()
        require("common.time_ticker").AddTimerOnce(1.5, MenuTrigger)
    end)
end

-- ====================================================================
-- INIT ALL
-- ====================================================================
local function InitAllModSystems()
    if isExpired then return end
    if not SPG1LicenseActive() then return end
    if _G.GTLMODState.LicensedStarted then return end
    _G.GTLMODState.LicensedStarted = true
    pcall(function()
        if _G.StartBypass_VIP_v3 then _G.StartBypass_VIP_v3() end
        if _G.InitializeAutoHeadHooks then _G.InitializeAutoHeadHooks() end
        if _G.InitModMenuTab then _G.InitModMenuTab() end
        if _G.ESPLine and _G.GTLMODConfig.EspLine and not _G.GTLMODConfig.SnapLine then _G.ESPLine.Start() end
        if _G.GTLMODConfig.WallhackSmart and _G.StartNewWallhack then _G.StartNewWallhack() end
    end)
    pcall(function()
        require("common.time_ticker").AddTimerOnce(0.8, MenuTrigger)
    end)
end

local function LicenseTick()
    if isExpired then return end
    local L = _G.SPG1License
    if type(L) == "table" then
        local pc = nil
        pcall(function()
            if GameplayData and GameplayData.GetPlayerController then
                pc = GameplayData.GetPlayerController()
            end
        end)
        if type(L.Update) == "function" then
            pcall(L.Update, L, pc)
        end
        if not _G.GTLMODState.LicensedStarted and L:IsActive() == true then
            pcall(InitAllModSystems)
        end
    end
    local active = type(L) == "table" and L:IsActive() == true
    if active and _G.GTLMODState.LicensedStarted then
        pcall(function()
            if _G.GTLMODConfig.EspLine and not _G.GTLMODConfig.SnapLine and _G.ESPLine and not _G.ESPLine.Active then
                _G.ESPLine.Start()
            end
        end)
    end
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerOnce then
        if active and _G.GTLMODState.LicensedStarted then
            ticker.AddTimerOnce(2.0, LicenseTick)
        else
            ticker.AddTimerOnce(0.25, LicenseTick)
        end
    end
end

if not isExpired then
    pcall(function()
        require("common.time_ticker").AddTimerOnce(0.3, InitAllModSystems)
        require("common.time_ticker").AddTimerOnce(0.2, LicenseTick)
    end)
end

-- ====================================================================
-- PUBLIC ESP API
-- ====================================================================
function BRPlayerCharacterBase:ESP_Start()
    if _G.ESPLine then _G.ESPLine.Start() end
end

function BRPlayerCharacterBase:ESP_Stop()
    if _G.ESPLine then _G.ESPLine.Stop() end
end

function BRPlayerCharacterBase:ESP_Toggle()
    if _G.ESPLine then return _G.ESPLine.Toggle() end
    return false
end

function BRPlayerCharacterBase:ESP_IsEnabled()
    return _G.GTLMODConfig.EspLine or false
end

function BRPlayerCharacterBase:ESP_IsRunning()
    return _G.ESPLine and _G.ESPLine.Active or false
end

-- ====================================================================
-- CLASS METHODS
-- ====================================================================
function BRPlayerCharacterBase:ctor() end

function BRPlayerCharacterBase:_PostConstruct()
  BRPlayerCharacterBase.__super._PostConstruct(self)
  self:InitAddSpecialMoveInfo()
  self.bCanNearDeathGiveup = true
end

function BRPlayerCharacterBase:ReceiveBeginPlay()
  BRPlayerCharacterBase.__super.ReceiveBeginPlay(self)
  self:AddControlEvent(self, "MovementModeChangedDelegate", self.HandleOnMovementModeChangedNew, self)
  if self:HasAuthority() and self:CheckAddCheckFallingDistanceComponent() then
    local CheckFallingDistanceComponent_C = safeImport("CheckFallingDistanceComponent")
    if slua.isValid(CheckFallingDistanceComponent_C) and not slua.isValid(self:GetComponentByClass(CheckFallingDistanceComponent_C)) then
      Game:AddComponent(CheckFallingDistanceComponent_C, self, "CheckFallingDistanceComponent")
    end
  end
  if slua.isValid(self.STCharacterMovement) then self.STCharacterMovement.bPositiveBlowUp = true end
  if self.Role == ENetRole.ROLE_AutonomousProxy then
    self:AddControlEvent(self, "OnPawnStateDisabled", self.OnPawnStateChange, self)
    self:AddControlEvent(self, "OnPawnStateEnabled", self.OnPawnStateChange, self)
    self:AddControlEventConditionOnly(self, "OnAttrChangeEventDelegate", { AttrName = { "bCanSelfRescue" } }, self.CharacterAttrChangeEvent, self)
  end
  if Client then
    GameplayData.AddCharacter(self.Object)
    self:AddControlEvent(self, "OnAttachedToVehicle", self.HandleOnAttachedToVehicle, self)
    self:AddControlEvent(self, "OnDetachedFromVehicle", self.HandleOnDetachedFromVehicle, self)
  else
    self:AddCommonEventWithConditions(EVENTTYPE_INGAME_NORMAL, EVENTID_GAME_MODE_STATE_CHANGE, { [1] = "FinishedState" }, self.HandleFinishedState, self)
  end
end

function BRPlayerCharacterBase:HandleOnAttachedToVehicle(uVehicle) if slua.isValid(uVehicle) then self:ClearAttachToVehicleTimer() end end
function BRPlayerCharacterBase:HandleOnDetachedFromVehicle(uLastVehicle) if slua.isValid(uLastVehicle) then self:ClearAttachToVehicleTimer() end end
function BRPlayerCharacterBase:UpdatePlayerAttachToVehicle() end
function BRPlayerCharacterBase:FixMeshContainerOffsetIfNeeded() end
function BRPlayerCharacterBase:ClearAttachToVehicleTimer()
  if self.nUpdatePlayerAttachToVehicleTimer then
    self:RemoveGameTimer(self.nUpdatePlayerAttachToVehicleTimer)
    self.nUpdatePlayerAttachToVehicleTimer = nil  end
  if self.nFixMeshContainerTimer then
    self:RemoveGameTimer(self.nFixMeshContainerTimer)
    self.nFixMeshContainerTimer = nil
  end
end

function BRPlayerCharacterBase:CharacterAttrChangeEvent(uPawn, AttrName, AttrVal)
  BRPlayerCharacterBase.__super.CharacterAttrChangeEvent(self, uPawn, AttrName, AttrVal)
  if self.Object ~= uPawn then return end
  if self.Role == ENetRole.ROLE_AutonomousProxy and AttrName == "bCanSelfRescue" then
    local pc = self:GetPlayerControllerSafety()
    if slua.isValid(pc) then pc:BroadcastUIMessage("UIMsg_CanSelfRescue", 0, "", "") end
  end
end

function BRPlayerCharacterBase:OnPawnStateChange(PawnState)
  local EPS = import("EPawnState")
  if PawnState == EPS.SwitchPP then
    local pc = self:GetPlayerControllerSafety()
    if slua.isValid(pc) then pc:BroadcastUIMessage("UIMsg_FPPModeChange", 0, "", "") end
  end
end

function BRPlayerCharacterBase:HandleFinishedState()
  if slua.isValid(self.STCharacterMovement) and self.STCharacterMovement.SetDynamicSimpleQueryConfig then
    self.STCharacterMovement:SetDynamicSimpleQueryConfig(false)
  end
end

function BRPlayerCharacterBase:CheckAddCheckFallingDistanceComponent() return false end
function BRPlayerCharacterBase:LuaHandleParachuteStateChanged(LastParachuteState, NewParachuteState)
  BRPlayerCharacterBase.__super.LuaHandleParachuteStateChanged(self, LastParachuteState, NewParachuteState)
end
function BRPlayerCharacterBase:OnLanded()
  if self.HandleOnLanded then self:HandleOnLanded(-1) end
end
function BRPlayerCharacterBase:ReceiveEndPlay(EndPlayReason)
  BRPlayerCharacterBase.__super.ReceiveEndPlay(self, EndPlayReason)
  if Client then GameplayData.RemoveCharacter(self.Object) end
end
function BRPlayerCharacterBase:IsWarGameMode() return false end
function BRPlayerCharacterBase:BPOnRecycled() if Client then self:ResetMeshRelativeLocationAndRotation() end end
function BRPlayerCharacterBase:BPOnRespawned() if Client then self:ResetMeshRelativeLocationAndRotation() end end
function BRPlayerCharacterBase:ReceiveOnRecycle() if Client then self:ResetMeshRelativeLocationAndRotation(); GameplayData.RemoveCharacter(self.Object) end end
function BRPlayerCharacterBase:ReceiveOnSpawn() if Client then self:ResetMeshRelativeLocationAndRotation(); GameplayData.AddCharacter(self.Object) end end
function BRPlayerCharacterBase:ResetMeshRelativeLocationAndRotation()
  if Game:IsValid(self.Object) and Game:IsValid(self.Mesh) then
    local rot = FRotator(0, -90, 0)
    if self.Mesh.K2_SetRelativeRotation then self.Mesh:K2_SetRelativeRotation(rot, false, nil, false) end
    self:CacheInitialMeshOffset(FVector(0, 0, 0), rot)
  end
end

function BRPlayerCharacterBase:HandleOnMovementModeChangedNew()
  local EMovementMode = import("EMovementMode")
  if Game:IsValid(self.STCharacterMovement) and self.STCharacterMovement.MovementMode == EMovementMode.MOVE_Swimming and self:CheckBaseIsMoveable() then
    self.CharacterMovement:SetBase(nil, "", true)
  end
end

function BRPlayerCharacterBase:BPOnMissPlayerDamageRecord() end
function BRPlayerCharacterBase:ClientRPC_TriggerHighlightMoment(Type, Param)
  EventSystem:postEvent(EVENTTYPE_INGAME, EVENTID_INGAME_TRIGGER_HIGHLIGHT_MOMENT, Type, Param)
end
function BRPlayerCharacterBase:ParachuteJump()
  local pc = self:GetControllerSafety()
  if slua.isValid(pc) and not self:GetEnsure() then
    local EStateType = import("EStateType")
    if pc:GetCurrentStateType() ~= EStateType.State_ParachuteJump and pc:GetCurrentStateType() ~= EStateType.State_ParachuteOpen then
      local EPS = import("ESTEPoseState")
      self:SwitchPoseState(EPS.Stand, true, true, true, false)
      pc:ReInitParachuteItem()
      pc:ServerChangeStatePC(EStateType.State_ParachuteJump)
    end
  end
end
function BRPlayerCharacterBase:CheckForbidFlaregun()
  local ps = self:GetPlayerStateSafety()
  if not slua.isValid(ps) then return false end
  return not ps.CanUseFlaregun
end
function BRPlayerCharacterBase:ServerRPC_NearDeathGiveupRescue() self:HandleNearDeathGiveupRescue() end
function BRPlayerCharacterBase:HandleNearDeathGiveupRescue() end
function BRPlayerCharacterBase:RPC_Server_GmPlayAction(actionId) end
function BRPlayerCharacterBase:MulticastRPC_GmPlayAction(actionId) end
function BRPlayerCharacterBase:RPC_Client_SetShouldCheckPassWall(b) if slua.isValid(self.ParachuteComponent) then self.ParachuteComponent.bServerSyncShouldCheckPassWall = b end end
function BRPlayerCharacterBase:OnPlayerEnterCarryBoxState() self.Super:OnPlayerEnterCarryBoxState(); if self.CarryDeadBoxFeature then self.CarryDeadBoxFeature:OnPlayerEnterCarryBoxState() end end
function BRPlayerCharacterBase:OnPlayerLeaveCarryBoxState(b) self.Super:OnPlayerLeaveCarryBoxState(b); if self.CarryDeadBoxFeature then self.CarryDeadBoxFeature:OnPlayerLeaveCarryBoxState(b) end end
function BRPlayerCharacterBase:ServerRPC_CarryDeadBox(u)
  if slua.isValid(u) and Game:IsClassOf(u, import("/Script/ShadowTrackerExtra.PlayerTombBox")) and self.CarryDeadBoxFeature then
    self.CarryDeadBoxFeature:CarryDeadBox(u)
  end
end
function BRPlayerCharacterBase:SetAreaID(a) self:SetAttrValue("AreaID", a, -1) end
function BRPlayerCharacterBase:GetAreaID() return math.floor(self:GetAttrValue("AreaID") + 0.5) end
function BRPlayerCharacterBase:CannotChangeIntoPetSpectator() return self.bCannotChangeIntoPetSpectator end
function BRPlayerCharacterBase:DoModChangeToBT() if self:HasState(EPawnState.SpecialSuit) then self:TriggerEntrySkillWithID(4301101, true) end end
function BRPlayerCharacterBase:SwitchCameraToParachuteOpening() self.Super:SwitchCameraToParachuteOpening() end
function BRPlayerCharacterBase:SwitchCameraToParachuteFalling() self.Super:SwitchCameraToParachuteFalling() end
function BRPlayerCharacterBase:SwitchCameraToNormal() self.Super:SwitchCameraToNormal() end
function BRPlayerCharacterBase:SwitchWeaponCheck(Slot, IgnoreState) return self.Super:SwitchWeaponCheck(Slot, IgnoreState) end

-- ====================================================================
-- RETURN SECTION
-- ====================================================================
local class = require("class")
local CCharacterBase = require("GameLua.GameCore.Framework.CharacterBase")
local CBRPlayerCharacterBase = class(CCharacterBase, nil, BRPlayerCharacterBase)

return require("combine_class").DeclareFeature(CBRPlayerCharacterBase, {
  { SkyTransition = "GameLua.Mod.BaseMod.Gameplay.Feature.SkyControl.PlayerCharacterSkyTransitionFeature" },
  { CarryDeadBoxFeature = "GameLua.Mod.Library.GamePlay.Feature.CarryDeadBoxFeature" },
  { SpecialSuitFeature = "GameLua.Mod.Library.GamePlay.Feature.SpecialSuitFeature" },
  { TeleportPawnFeature = "GameLua.Mod.Library.GamePlay.Feature.TeleportPawnFeature" },
  { LifterControl = "GameLua.Mod.BaseMod.Gameplay.Feature.Player.CharacterLifterControlFeature" },
  { FinalKillEffect = "GameLua.Mod.BaseMod.Gameplay.Feature.Player.PlayerCharacterFinalKillEffectFeature" },
  { CampFeature = "GameLua.Mod.BaseMod.GamePlay.Feature.Camp.PlayerCharacterCampFeature" },

  -- Keep the original BRPlayerCharacterBase feature chain intact.
  -- In particular, do not replace the original vehicle/formation/UI lifecycle features.
  { BuildAircraftVehicleFeature = "GameLua.Mod.BaseMod.GamePlay.Feature.PlayerCharacterBuildVehicleFeature" },
  { UnifiedBuildVehicleFeature = "GameLua.Mod.BaseMod.GamePlay.Feature.UnifiedBuildVehicleFeature" },

  -- Transformation feature: keep the original implementation available.
  { CommonBornlandTransformFeature = "GameLua.Mod.BaseMod.GamePlay.Feature.HeroPropFeature.CommonBornlandTransformFeature" },

  { ParachuteFormation = "GameLua.Mod.BaseMod.GamePlay.Feature.ParachuteFormationFeature" },
  { ParachuteSprint = "GameLua.Mod.BaseMod.GamePlay.Feature.Parachute.ParachuteSprintFeature" },
  { GeneralShowSpotFeature = "GameLua.Mod.BRMod.Gameplay.Feature.PlayerCharacterGeneralShowSpotFeature" },
  { FPPAnimMonitor = "GameLua.Mod.BaseMod.GamePlay.Feature.Player.FPPAnimMonitorFeature" }
}, "BRPlayerCharacterBase")

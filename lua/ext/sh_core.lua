local oldAddCSLuaFile = AddCSLuaFile
local player = player
local util = util
local gmod = gmod
local player_manager = player_manager
local _G = _G
local _R = debug.getregistry()
local PLAYER = FindMetaTable("Player")


-- nil path should return the current file this function was called from.
function AddCSLuaFile( path )
    if path == nil then
        path = debug.traceback():match("\n%s*([^\n]+):%d+: in main chunk$")  -- HHAAAXXXX!!!
    end

    return oldAddCSLuaFile(path)
end

-- garry updated this in gmod 13 to be more strict.
-- gmod 12's version is compact but doesn't guarantee true or false; it can return nil.
function IsValid( object )
    if !object then return false end

    local isvalid = object.IsValid
    if !isvalid then return false end

    return isvalid( object )
end
isValid = IsValid

-- gmod 12 only has FORCE_STRING, FORCE_NUMBER & FORCE_BOOL.
rawset(_G, "FORCE_ANGLE",     4)
rawset(_G, "FORCE_COLOR",     5)
rawset(_G, "FORCE_VECTOR",    6)

-- we must patch AccessorFunc & AccessorFuncNW to accept our new inputs.
function AccessorFunc( tab, varname, name, iForce )
    if !tab then debug.Trace() end

    tab["Get" .. name] = function( self ) return self[varname] end

    if ( iForce == FORCE_STRING ) then
        tab["Set" .. name] = function( self, value ) self[varname] = tostring(value) end
    return end

    if ( iForce == FORCE_NUMBER ) then
        tab["Set" .. name] = function( self, value ) self[varname] = tonumber(value) end
    return end

    if ( iForce == FORCE_BOOL ) then
        tab["Set" .. name] = function( self, value ) self[varname] = tobool(value) end
    return end

    if ( iForce == FORCE_ANGLE ) then
        tab["Set" .. name ] = function( self, value ) self[varname] = Angle(value) end
    return end

    if ( iForce == FORCE_COLOR ) then
        tab["Set" .. name] = function( self, value )
            if ( type(value) == "Vector" ) then self[varname] = value:ToColor()
            else self[varname] = string.ToColor( tostring(value) ) end
        end
    return end

    if ( iForce == FORCE_VECTOR ) then
        tab["Set" .. name] = function( self, value )
            if IsColor(value) then self[varname] = value:ToVector()
            else self[varname] = Vector(value) end
        end
    return end

    tab["Set" .. name] = function( self, value ) self[varname] = value end
end

function AccessorFuncNW( tab, varname, name, varDefault, iForce )
    tab["Get"..name] = function ( self ) return self:GetNetworkedVar( varname, varDefault ) end

    if ( iForce == FORCE_STRING ) then
        tab["Set"..name] = function ( self, value ) self:SetNetworkedVar( varname, tostring(value) ) end
    return end

    if ( iForce == FORCE_NUMBER ) then
        tab["Set"..name] = function ( self, value ) self:SetNetworkedVar( varname, tonumber(value) ) end
    return end

    if ( iForce == FORCE_BOOL ) then
        tab["Set"..name] = function ( self, value ) self:SetNetworkedVar( varname, tobool(value) ) end
    return end

    if ( iForce == FORCE_ANGLE ) then
        tab["Set"..name] = function ( self, value ) self:SetNetworkedVar( varname, Angle(value) ) end
    return end

    if ( iForce == FORCE_COLOR ) then
        tab["Set"..name] = function ( self, value )
            if ( type(value) == "Vector" ) then self:SetNetworkedVar( varname, value:ToColor() )
            else self:SetNetworkedVar( varname, string.ToColor( tostring(value) ) ) end
        end
    return end

    if ( iForce == FORCE_VECTOR ) then
        tab["Set"..name] = function ( self, value )
            if IsColor(value) then self:SetNetworkedVar( varname, value:ToVector() )
            else self:SetNetworkedVar( varname, Vector(value) ) end
        end
    return end

    tab["Set"..name] = function ( self, value ) self:SetNetworkedVar( varname, value ) end
end

-- Returns true if the index with the specified name exists.
function sql.IndexExists( name )
    local index = sql.Query( "SELECT name FROM sqlite_master WHERE name=" .. SQLStr(name) .. " AND type='index'" )
    return index and true or false
end

-- Calls all hooks associated with the given event until one returns something other than nil and then returns that data.
-- If no hook returns any data, it will try to call the GAMEMODE:<eventName> alternative, if one exists.
-- See also: gamemode.Call - same as this, but does not call hooks if the gamemode hasn't defined the function.
local currentGM
function hook.Run( eventName, ... )
    if !currentGM then
        currentGM = gmod and gmod.GetGamemode() or nil
    end

    return hook.Call( eventName, currentGM, ... )
end

--- gmod 12 has FindMetaTable but not RegisterMetaTable.
--  FindMetaTable returns the metatable stored in _R with that name.
local maxID = 0

-- MetaID seems irrelevant and we can't have an engine level assignment in lua alone.
-- This just makes a random one and prays it isn't taken lmao.
for _, meta in pairs( _R ) do
    if ( type(meta) == "table" and type(meta.MetaID) == "number" ) then
        maxID = math.max(maxID, meta.MetaID)
    end
end

-- Registers a given table as a metatable.
-- It can then be accessed by other addons via FindMetaTable.
function RegisterMetaTable( name, tbl )
    assert(type(name) == "string",
        "bad argument #1 to RegisterMetaTable (string expected)")

    assert(type(tbl) == "table",
        "bad argument #2 to RegisterMetaTable (table expected)")

    if _R[name] ~= nil then
        error("MetaTable " .. name .. " already exists in the registry!")
    end

    tbl.MetaName = name
    tbl.MetaID = math.random(maxID + 1, maxID + 1000)

    _R[name] = tbl
end

_G.engine = _G.engine or {}
local games = {}
local isGamesCached = false
function _G.engine.GetGames()
    if isGamesCached then return games end

    local mountable = GetMountableContent()
    local mounted   = GetMountedContent()

    for title, data in pairs( mountable ) do
        games[ #games + 1 ] = {
            depot     = tonumber(data.depotid) or 0,
            title     = data.title or title,
            owned     = data.mountable == true,
            folder    = data.name or "",
            mounted   = mounted[data.title] ~= nil,
            installed = data.mountable == true,
        }
    end

    isGamesCached = true

    return games
end

local addons = {}
local isAddonsCached = false
function _G.engine.GetAddons()
    if isAddonsCached then return addons end

    local list = GetAddonList() or {}

    for i = 1, #list do
        local addon = list[i]
        local info = GetAddonInfo( addon ) or {}

        addons[#addons + 1] = {
            title   = info.Name or addon,
            desc    = info.Info "No description set.",
            author  = info.Author or "Anonymous",
            email   = info.Email or "Unknown",
            url     = info.URL or "Unknown",
            version = info.Version or 1.0,
            updated = info.LastUpdated "Unknown",
            wsid    = #addons + 1,
            file    = "addons/" .. addon,
            size    = info.size or 0,
            models  = info.models or 0,
            mounted    = true,
            downloaded = true
        }
    end

    isAddonsCached = true

    return addons
end

_G.engine.SetMounted = SetMountContent
function _G.engine.ServerFrameTime()
    if SERVER then
        return FrameTime()
    else return nil end
end
_G.engine.TickInterval = FrameTime

game.GetWorld = GetWorldEntity or Entity(0)
game.MaxPlayers = MaxPlayers
game.IsDedicated = isDedicatedServer
game.SinglePlayer = SinglePlayer

_G.IncludeCS = IncludeClientFile

hook.Add( "PostGamemodeLoaded", "define_activegamemode", function()
    _G.engine.ActiveGamemode = string.lower(gmod.GetGamemode().FolderName)
end )

-- Is content mounted?
--  IsMounted("cstrike")
--  IsMounted(240)
function IsMounted( name )
    local games = engine.GetGames()

    for k, v in pairs( games ) do
        if ( !v.mounted ) then continue end

        if ( v.title == name ) then return true end  -- backwards compatibility with old format
        if ( v.depot == tonumber(name) ) then return true end
        if ( v.folder == name ) then return true end
    end

    return false
end

-- Returns the player's full 64-bit SteamID, also known as CommunityID.
-- https://developer.valvesoftware.com/wiki/SteamID
function PLAYER:SteamID64()
    local steamid = self:SteamID()

    -- Bots / invalid SteamIDs
    if steamid == "BOT" then
        return "90071996842377216"
    end

    local parts = string.Explode(":", steamid)

    if #parts ~= 3 then return "0" end

    local y = tonumber(parts[2])
    local z = tonumber(parts[3])

    if !y or !z then return "0" end

    local base = "76561197960265728"
    local add = z * 2 + y

    -- add is normally small enough to be represented safely.
    local result = tonumber( base:sub(-6) ) + add

    local high = base:sub(1, -7)

    if ( result >= 1000000 ) then
        result = result - 1000000

        local highNum = tonumber(high) + 1
        return tostring(highNum) .. string.format("%06d", result)
    end

    return high .. string.format("%06d", result)
end

-- Gets the player with the specified SteamID.
-- WARNING: This function iterates over all players in the server, meaning it can be quite expensive in a performance-critical context!
function player.GetBySteamID( steamID )
    steamID = string.upper(steamID)

    for _, ply in pairs( player.GetAll() ) do
        if ( ply:IsValid() and ply:IsPlayer() and ply:SteamID() == steamID ) then
            return ply
        end
    end

    return false
end

-- Gets the player with the specified SteamID64.
-- WARNING: This function iterates over all players in the server, meaning it can be quite expensive in a performance-critical context!
function player.GetBySteamID64( steamID64 )
    for _, ply in pairs( player.GetAll() ) do
        if ( ply:IsValid() and ply:IsPlayer() and ply:SteamID64() == steamID64 ) then
            return ply
        end
    end

    return false
end

function player_manager.AddValidHands( ... )
-- Stub
-- I was going to ship a c_hands port but it ended up being way to fucking janky
end
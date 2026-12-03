local cvars = cvars
local CVAR = FindMetaTable("ConVar")


-- Retrieves console variable as a string.
function cvars.String( name, default )
    if ( !ConVarExists(name) ) then return default end

    return GetConVarString(name)
end

-- Retrieves console variable as a number.
function cvars.Number( name, default )
    if ( !ConVarExists(name) ) then return default end

    return GetConVarNumber(name)
end

-- Retrieves console variable as a boolean.
function cvars.Bool( name, default )
    if ( !ConVarExists(name) ) then return default end

    local n = GetConVarNumber(name)

    return n >= 1 or n <= -1
end


-- Setter functions for the console variables
--  NOTE: these appear to lag behind and cause a situation where getting the value is unsynced from the set value
--  nothing I can really do about that since these aren't coded on an engine level. I suggest wrapping them inside a timer
--  whenever you need to use any of these.
-- NOTE: These can only be ran on ConVars created from within Lua.

-- Sets a ConVar's value to 1 or 0 based on the input boolean.
function CVAR:SetBool( value )
    RunConsoleCommand( self:GetName(), value and "1" or "0" )
end

-- Sets a ConVar's value to the input number.
function CVAR:SetFloat( value )
    RunConsoleCommand( self:GetName(), tostring(value) )
end

-- Sets a ConVar's value to the input number after converting it to an integer.
function CVAR:SetInt( value )
    value = tonumber(value)

    if value < 0 then
        value = math.ceil(value)
    else
        value = math.floor(value)
    end

    RunConsoleCommand( self:GetName(), tostring(value) )
end

--- Sets a ConVar's value to the input string.
function CVAR:SetString( value )
    RunConsoleCommand( self:GetName(), tostring(value) )
end

--- Reverts ConVar to its default value
function CVAR:Revert()
    RunConsoleCommand( self:GetName(), self:GetDefault() )
end
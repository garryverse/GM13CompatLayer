-- this is quite the hack but hey it works i guess?
local oldInclude = include

local _isLoadingTools = false
local _HasBeenPatched = false


local function PatchCurrentTool()
    if ( type(TOOL) ~= "table" ) then return end

    local ToolObj = debug.getmetatable(TOOL)
    if ( type(ToolObj) ~= "table" ) then return end

    -- Only patch once per metatable.
    if _HasBeenPatched then return end

    function ToolObj:CreateConVars()
        local mode = self:GetMode()

        self.ClientConVars = {}
        self.ServerConVars = {}

        if CLIENT then
            for cvar, default in pairs( self.ClientConVar ) do
                self.ClientConVars[cvar] = CreateClientConVar(
                    mode .. "_" .. cvar,
                    default,
                    true,
                    true,
                    "Tool specific client setting (" .. mode .. ")"
                )
            end
        else
            self.AllowedCVar = CreateConVar(
                "toolmode_allow_" .. mode,
                "1",
                { FCVAR_NOTIFY, FCVAR_REPLICATED },
                "Set to 0 to disallow players being able to use the \"" .. mode .. "\" tool."
            )

            for cvar, default in pairs( self.ServerConVar ) do
                self.ServerConVars[cvar] = CreateConVar(
                    mode .. "_" .. cvar,
                    default,
                    FCVAR_ARCHIVE,
                    "Tool specific server setting (" .. mode .. ")"
                )
            end
        end
    end

    function ToolObj:GetClientBool( property, default )
        if self.ClientConVars[property] and CLIENT then
            return self.ClientConVars[property]:GetBool()
        end

        return math.floor(
            self:GetOwner():GetInfoNum(
                self:GetMode() .. "_" .. property,
                tonumber(default) or 0
            )
        ) ~= 0
    end

    function ToolObj:BuildConVarList()
        local mode = self:GetMode()
        local convars = {}

        for name, default in pairs( self.ClientConVar ) do
            convars[mode .. "_" .. name] = default
        end

        return convars
    end


    _HasBeenPatched = true
end

include = function( path, ... )
    -- This is the beginning of the gmod_tool stool loader.
    if path == "stool.lua" then _isLoadingTools = true end

    -- stool.lua has just created its TOOL and is now
    -- including one of the actual stool files.
    if ( _isLoadingTools and type(TOOL) == "table" and string.find( string.lower(tostring(path) ), "^stools/") ) then
        PatchCurrentTool()
    end

    local results = { oldInclude(path, ...) }

    -- The outer stool.lua include has completely returned.
    -- Time to terminate this shitty hack!
    if path == "stool.lua" then
        _isLoadingTools = false
        include = oldInclude

        print("Tool API patching completed.")
    end

    return unpack(results)
end
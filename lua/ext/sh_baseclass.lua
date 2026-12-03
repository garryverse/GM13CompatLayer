--[[
    The baseclass module uses upvalues to give the impression of inheritance.

    At the top of your class file add:

      local BaseClass = DEFINE_BASECLASS( "base_class_name" )

    ( In GMod 13, DEFINE_BASECLASS is a preprocessor keyword replaced with
    "local BaseClass = baseclass.Get" before the Lua parser sees the file.
    In GMod 12 there is no preprocessor, so store the return value yourself. )

    Baseclasses are added using baseclass.Set - this is done automatically for:

        > widgets
        > panels
        > drive modes
        > entities
        > weapons
    in gmod 13 but not yet properly implemented here.

    Classes don't have to be created in any particular order. The system is 
    designed to work with whatever order the classes are defined.

    The only caveat is that classnames must be unique. 
    eg Creating a panel and widget with the same name will cause problems.
]]


module( "baseclass", package.seeall )

-- TODO: fix gamemode support
-- TODO: implement vgui support
-- TODO: do more testing with this

local BaseClassTable = {}

function Get( name )
    if ENT  then ENT.Base  = name end
    if SWEP then SWEP.Base = name end

    BaseClassTable[name] = BaseClassTable[name] or {}

    return BaseClassTable[name]
end

function Set( name, tab )
    if !BaseClassTable[name] then
        BaseClassTable[name] = tab
    else
        table.Merge( BaseClassTable[name], tab )
        setmetatable( BaseClassTable[name], getmetatable(tab) )
    end
    BaseClassTable[name].ThisClass = name
end

_G.DEFINE_BASECLASS = baseclass.Get

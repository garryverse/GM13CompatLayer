-- borrowed from gmod tower
module( "DirLoader", package.seeall )

-- TODO: the Include function is kinda redundant. it can be replaced with _G.IncludeClientFile

-- please ensure the files actually exist before using these functions.
-- i didn't want to check for actual existance of files
-- because it would add significant bloat to the code with multiple for loops.
function Include( File )
    local filename = string.match(File, "[^/\\]+$")  -- extract file name from path
    assert( filename, "Include() expected a file path, got: " .. tostring(File) )

    local Suffix = string.sub(filename, 0, 3)  -- strips down to the file prefix (eg. cl_init becomes cl_)

    local Realm = "server"

    if ( Suffix == "cl_" ) then
        if SERVER then
            AddCSLuaFile(File)
        else
            include(File)
        end

        Realm = "client"
    elseif ( Suffix == "sh_" or File == "shared.lua" ) then

        if SERVER then
            AddCSLuaFile(File)
        end

        include(File)

        Realm = "shared"
    elseif ( SERVER ) then
        include(File)
    end

    Msg( "\t " .. File .. " \t realm: " .. Realm .. "\n" )
end

function LoadFolder( folder, order )
    local dir = folder .. "/"
    local files = file.FindInLua( dir .. "*" )

    if !files then return end

    Msg("Loading " .. dir .. " (" .. #files .. ")\n")

    local loaded = {}

    -- first load anything explicitly defined in the order table.
    if order then
        for _, name in ipairs( order ) do
            Include(dir .. name)
            loaded[name] = true
        end
    end

    -- after loading everything from the order table,
    -- load everything else and make sure to avoid what's been already loaded.
    for _, name in pairs( files ) do
        if ( name ~= "." and name ~= ".." and name ~= ".svn" ) and !loaded[name] then
            Include(dir .. name)
        end
    end
end


local function LoadModules()
    LoadFolder("libs")
    LoadFolder( "ext", {  -- these need priority because other things strictly depend on them! DO NOT REMOVE!!
        "sh_color.lua",
        "sh_core.lua",
        "sh_typecheck.lua",
        "sh_stool.lua",
        "sh_net.lua",
        "sh_table.lua",
        "sh_entity.lua",
        "sh_misc.lua"
    } )
end

LoadModules()
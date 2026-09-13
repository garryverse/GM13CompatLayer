local file = file
local type = type
local ipairs = ipairs
local sort   = table.sort
local string = string
local include = include
local AddCSLuaFile = AddCSLuaFile

-- TODO: add fileio by discord/@cookie_cakes
-- THIS IS UNFINISHED

-- hold on to the original functions
local oldAppend     = file.Append
local oldCreateDir  = file.CreateDir
local oldDelete     = file.Delete
local oldExists     = file.Exists
local oldExistsEx   = file.ExistsEx
local oldFind       = file.Find
local oldFindDir    = file.FindDir
local oldFindInLua  = file.FindInLua
local oldIsDir      = file.IsDir
local oldRead       = file.Read
local oldSize       = file.Size
local oldTFind      = file.TFind
local oldTime       = file.Time
local oldWrite      = file.Write

-- Search path translation
local SEARCH_PATHS = {
    DATA       = { "DATA",       false, "" },
    MOD        = { "MOD",        true,  "" },
    GARRYSMOD  = { "MOD",        true,  "" },
    GAME       = { "GAME",       true,  "" },

    THIRDPARTY = { "THIRDPARTY", true,  "addons/" },
    WORKSHOP   = { "WORKSHOP",   true,  "addons/" },
    GAMEBIN    = { "GAMEBIN",    true,  "bin/" },
    DOWNLOAD   = { "DOWNLOAD",   true,  "lua/_downloaded/" },

    LUA        = { "LUA",        nil,   nil },
    LCL        = { "LCL",        nil,   nil },
    LSV        = { "LSV",        nil,   nil },
    LUAMENU    = { "LUAMENU",    nil,   nil },

    BASE_PATH  = { "BASE_PATH",  true,  nil },
    EXECUTABLE_PATH = { "EXECUTABLE_PATH", true, "bin/" }
}


-------------------------
-- HELPERS
-------------------------

-- "Wait a minute... who are you?" - Kazoo Kid
local function isLuaPath( kind )
    return kind == "LUA"
        or kind == "LCL"
        or kind == "LSV"
        or kind == "LUAMENU"
end

local function _resolvePath( searchPath )
    if searchPath == nil then
        return "DATA", false, ""
    end

    if ( type(searchPath) == "boolean" ) then
        return nil, searchPath, ""
    end

    if ( type(searchPath) ~= "string" ) then
        return nil, nil, ""
    end

    local key = string.upper(searchPath)
    local resolved = SEARCH_PATHS[key]

    if resolved then
        return resolved[1], resolved[2], resolved[3]
    end

    return key, true, ""
end

local function _joinPrefix( prefix, path )
    if !prefix or prefix == "" then
        return path
    end

    if !path or path == "" then
        return prefix
    end

    return prefix .. path
end

local function translate( name, path )
    local kind, base, prefix = _resolvePath(path)

    if !kind then
        if ( type(path) == "boolean" ) then
            return nil, base, name
        end

        return nil, nil, nil
    end

    if base == nil then
        return kind, nil, nil
    end

    return kind, base, _joinPrefix(prefix, name)
end

-- Lua file and directory handling
-- this concept needs to be expanded beyond lua files and made generic
-- so that other file types can benefit from something like this
-- but its practically impossible to keep doing this inside lua.
local _luaRoots
local function getLuaRoots()
    if _luaRoots then return _luaRoots end

    _luaRoots = { "lua/" }

    for _, addon in ipairs( oldFindDir("addons/*", true) ) do
        local root = "addons/" .. addon .. "/lua/"

        if oldIsDir(root, true) then
            _luaRoots[#_luaRoots + 1] = root
        end
    end

    for _, gamemode in ipairs( oldFindDir("gamemodes/*", true) ) do
        local root = "gamemodes/" .. gamemode .. "/gamemode/"

        if oldIsDir(root, true) then
            _luaRoots[#_luaRoots + 1] = root
        end
    end

    return _luaRoots
end

local function _findLua( path, enum )
    if enum then
        local files = {}
        local dirs = {}

        for _, name in ipairs( oldFindInLua(path) ) do
            if ( name ~= "." and name ~= ".." ) then
                if ( string.GetExtensionFromFilename(name) == "lua" ) then
                    files[#files + 1] = name
                else dirs[#dirs + 1] = name end
            end
        end

        return files, dirs
    end

    local fileRoot
    local dirRoot

    for _, root in ipairs( getLuaRoots() ) do
        if ( !fileRoot and oldExists(root .. path, true) ) then
            fileRoot = root
        end

        if ( !dirRoot and oldIsDir(root .. path, true) ) then
            dirRoot = root
        end

        if fileRoot and dirRoot then
            break
        end
    end

    return fileRoot, dirRoot
end

-- Sorting
local function _sortNames( list, descending )
    sort(list, function( a, b )
        if descending then
            return a > b
        end

        return a < b
    end)
end

local function _sortByNumber( list, valueFunction, descending )
    sort(list, function( a, b )
        local av = valueFunction(a) or 0
        local bv = valueFunction(b) or 0

        if av == bv then
            return a < b
        end

        if descending then
            return av > bv
        end

        return av < bv
    end)
end

local function _applySorting( files, dirs, pattern, searchPath, sorting )
    sorting = sorting or "nameasc"

    if sorting == "nameasc" then
        _sortNames(files, false)
        _sortNames(dirs, false)
        return
    end

    if sorting == "namedesc" then
        _sortNames(files, true)
        _sortNames(dirs, true)
        return
    end

    local directory = string.GetPathFromFilename(pattern)

    if ( sorting == "sizeasc" or sorting == "sizedesc" ) then
        local descending = sorting == "sizedesc"

        _sortByNumber(files, function( name )
            return file.Size(
                directory .. name,
                searchPath
            )
        end, descending)

        _sortNames(dirs, descending)
        return
    end

    if ( sorting == "dateasc" or sorting == "datedesc" ) then
        local descending = sorting == "datedesc"

        _sortByNumber(files, function( name )
            return file.Time(
                directory .. name,
                searchPath
            )
        end, descending)

        _sortNames(dirs, descending)
        return
    end

    _sortNames(files, false)
    _sortNames(dirs, false)
end


-- File lib patches
function file.Exists( name, path )
    if ( type(path) == "boolean" ) then
        return oldExists(name, path)
    end

    if path == nil then
        return oldExists(name, false)
    end

    local kind, base, translated = translate(name, path)

    if isLuaPath(kind) then
        return _findLua(name) ~= nil
    end

    -- models inside vpks or mounted games do not show up when checking garrysmod/models/
    -- TODO: apply similar fixes across all file types
    if ( kind == "GAME" and string.GetExtensionFromFilename(name) == "mdl" ) then
        return util.IsValidModel(name)
    end

    return oldExists(translated, base)
end

function file.Read( name, path )
    if ( type(path) == "boolean" ) then
        return oldRead(name, path)
    end

    if path == nil then
        return oldRead(name, false)
    end

    local kind, base, translated = translate(name, path)

    if isLuaPath(kind) then
        local root = _findLua(name)

        if !root then
            return nil
        end

        return oldRead(root .. name, true)
    end

    return oldRead(translated, base)
end

function file.IsDir( name, path )
    if ( type(path) == "boolean" ) then
        return oldIsDir(name, path)
    end

    if path == nil then
        return oldIsDir(name, false)
    end

    local kind, base, translated = translate(name, path)

    if isLuaPath(kind) then
        local _, dir = _findLua(name)
        return dir ~= nil
    end

    return oldIsDir(translated, base)
end

function file.Size( name, path )
    if ( type(path) == "boolean" ) then
        return oldSize(name, path)
    end

    if path == nil then
        return oldSize(name, false)
    end

    local kind, base, translated = translate(name, path)

    if isLuaPath(kind) then
        local root = _findLua(name)

        if !root then
            return 0
        end

        return oldSize(root .. name, true)
    end

    return oldSize(translated, base)
end

function file.Time( name, path )
    if ( type(path) == "boolean" ) then
        return oldTime(name, path)
    end

    if path == nil then
        return oldTime(name, false)
    end

    local kind, base, translated = translate(name, path)

    if isLuaPath(kind) then
        local root = _findLua(name)

        if !root then
            return 0
        end

        return oldTime(root .. name, true)
    end

    return oldTime(translated, base)
end

function file.Find( pattern, path, sorting )
    if ( type(path) == "boolean" ) then
        return oldFind(pattern, path)
    end

    if path == nil then
        return oldFind(pattern, false)
    end

    local kind, base, translated = translate(pattern, path)

    if isLuaPath(kind) then
        local files, dirs = _findLua(pattern, true)

        _applySorting(
            files,
            dirs,
            pattern,
            path,
            sorting
        )

        return files, dirs
    end

    -- models inside vpks or mounted games do not show up when checking garrysmod/models/
    -- TODO: apply similar fixes across all file types
    if ( kind == "GAME" and string.GetExtensionFromFilename(pattern) == "mdl" ) then
        return util.IsValidModel(pattern)
    end

    local mixed = oldFind(translated, base)
    local directory = string.GetPathFromFilename(translated)

    local files = {}
    local dirs  = {}

    for _, name in ipairs( mixed ) do
        if oldIsDir(directory .. name, base) then
            dirs[#dirs + 1] = name
        else
            files[#files + 1] = name
        end
    end

    _applySorting(
        files,
        dirs,
        pattern,
        path,
        sorting
    )

    return files, dirs
end

-- gmod 12-only API, but extended to accept string search paths.
function file.FindDir( pattern, path )
    if ( type(path) == "boolean" ) then
        return oldFindDir(pattern, path)
    end

    if path == nil then
        return oldFindDir(pattern, false)
    end

    local kind, base, translated = translate(pattern, path)

    if isLuaPath(kind) then
        local _, dirs = _findLua(pattern, true)
        return dirs
    end

    local mixed = oldFind(translated, base)
    local directory = string.GetPathFromFilename(translated)

    local dirs = {}

    for _, name in ipairs( mixed ) do
        if oldIsDir(directory .. name, base) then
            dirs[#dirs + 1] = name
        end
    end

    _sortNames(dirs, false)

    return dirs
end
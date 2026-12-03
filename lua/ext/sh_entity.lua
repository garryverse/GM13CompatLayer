local oldSENTGet = scripted_ents.Get
local oldSWEPRegister = weapons.Register
local oldSENTRegister = scripted_ents.Register
local scripted_ents = scripted_ents
local duplicator = duplicator
local ENTITY = FindMetaTable("Entity")


if SERVER then
    -- Sets the creator of this entity
    function ENTITY:SetCreator( ply )
        if ply == nil then
            ply = NULL
        elseif !IsEntity(ply) then
            error( "bad argument #1 to 'SetCreator' (Entity expected, got " .. type(ply) .. ")", 2 )
        end

        self.m_PlayerCreator = ply
    end

    -- Gets the creator of the SENT
    function ENTITY:GetCreator()
        return self.m_PlayerCreator or NULL
    end
end


-- https://wiki.facepunch.com/gmod/Entity_Callbacks
-- clever trick to not need to use table.HasValue.
local CALLBACKS = table.Flip({
    "OnAngleChange",
    "BuildBonePositions",
    "PhysicsCollide",
    "BuildFlexWeights"
})

local CURR_CALLBACK_ID = 0

-- Add a callback function to a specific event.
function ENTITY:AddCallback( name, func )
    if !CALLBACKS[name] then
        return ErrorNoHalt( "Entity:AddCallback - invalid callback '" .. tostring(name) .. "'\n" )
    end

    -- Runs only the passed entity's callbacks.
    -- Re-adding under the same identifier just replaces the previous one.
    hook.Add( name, "EntityCallback__" .. name, function( ent, ... )
        if !IsValid(ent) then return end

        local data = ent:GetTable()._Callbacks
        local funcs = data and data[name]
        if !funcs then return end

        for _, func in pairs( funcs ) do
            local callback = func( ent, ... )
            if callback ~= nil then return callback end -- BuildFlexWeights returns edited data
        end
    end )

    CURR_CALLBACK_ID = CURR_CALLBACK_ID + 1

    self._Callbacks = self._Callbacks or {}
    local callbacks = self._Callbacks

    callbacks[name] = callbacks[name] or {}
    callbacks[name][CURR_CALLBACK_ID] = func

    return CURR_CALLBACK_ID  -- The callback ID that was just added, which can later be used in Entity:RemoveCallback.
end

-- Removes a callback previously added with Entity:AddCallback.
function ENTITY:RemoveCallback( name, id )
    local data = self:GetTable()._Callbacks
    if ( data and data[name] ) then data[name][id] = nil end
end

-- Returns the specified hook callbacks for this entity added with Entity:AddCallback.
-- TODO: test gmod 13 to figure out if the API for this returns the live table or a copy
function ENTITY:GetCallbacks( name )
    local data = self:GetTable()._Callbacks
    if ( data == nil or {} ) then
        return error( "bad argument #1 to 'GetCallbacks' (Table expected, got " .. type(name) .. ")", 2 )
    end

    return table.Copy( data and data[name] )
    -- return ( self:GetTable()._Callbacks )[name] or {}  -- live version rather than a copy. unknown if this is how the actual API handles it
end

-- Returns the center of the entity according to its collision model.
function ENTITY:WorldSpaceCenter()
    local mins = self:OBBMins()
    local maxs = self:OBBMaxs()

    local center = (mins + maxs) * 0.5

    return self:LocalToWorld(center)
end

-- An interface for accessing internal key values on entities.
function ENTITY:GetInternalVariable( var )
    return self:GetSaveTable()[var]
end

-- Sets the SpawnFlags to set of an Entity.
function ENTITY:SetSpawnFlags( flags )
    self:SetKeyValue( "spawnflags", flags )
end

-- Adds onto the current SpawnFlags of an Entity.
function ENTITY:AddSpawnFlags( flags )
    self:SetKeyValue( "spawnflags", bit.bor( self:GetSpawnFlags(), flags ) )
end

-- Removes a SpawnFlag from the current SpawnFlags of an Entity.
function ENTITY:RemoveSpawnFlags( flags )
    self:SetKeyValue( "spawnflags", bit.band( self:GetSpawnFlags(), bit.bnot(flags) ) )
end

-- Checks if the entity plays a sound when picked up by a player.
function ENTITY:GetShouldPlayPickupSound()
    return self.m_bPlayPickupSound or false
end

-- Sets whether or not the entity should make a physics contact sound when it's been picked up by a player.
function ENTITY:SetShouldPlayPickupSound( bPlaySound )
    self.m_bPlayPickupSound = tobool(bPlaySound) or false
end

-- Returns ids of child bones of given bone.
function ENTITY:GetChildBones( bone )
    local bonecount = self:GetBoneCount()
    if ( bonecount == 0 or bonecount < bone ) then return end

    local bones = {}

    for k = 0, bonecount - 1 do
        if ( self:GetBoneParent(k) ~= bone ) then continue end
        table.insert(bones, k)
    end

    return bones
end

local RenderModes = {}

local oldSetRenderMode = ENTITY.SetRenderMode
function ENTITY:SetRenderMode( mode )
    RenderModes[self] = mode
    return oldSetRenderMode(self, mode)
end

function ENTITY:GetRenderMode()
    return RenderModes[self] or RENDERMODE_NORMAL
end

function ENTITY:GetColorTable()
    local r, g, b, a = self:GetColor()
    return Color(r, g, b, a)
end

local oldSetColor = ENTITY.SetColor
function ENTITY:SetColor( col, g, b, a )
    if IsColor(col) then
        return oldSetColor(self, col.r, col.g, col.b, col.a)
    end

    return oldSetColor(self, col, g, b, a)
end

function ENTITY:GetFlexIDByName( name )
    local num = self:GetFlexNum()

    for i = 0, num - 1 do
        if self:GetFlexName(i) == name then
            return i
        end
    end

    return nil
end

function ENTITY:GetChildren()
    local children = {}

    for _, ent in pairs( ents.GetAll() ) do
        if IsValid(ent) and ent ~= self and ent:GetParent() == self then
            children[#children + 1] = ent
        end
    end

    return children
end

-- implementing these would be a decent sized milestone!
-- it would make PAC3 usable.
function ENTITY:ManipulateBoneScale( ... )
-- Stub
end

function ENTITY:ManipulateBoneAngles( ... )
-- Stub
end

function ENTITY:ManipulateBonePosition( ... )
-- Stub
end

function ENTITY:GetManipulateBoneScale( ... )
-- Stub
end
function ENTITY:GetManipulateBoneAngles( ... )
-- Stub
end

function ENTITY:IsNextBot()
    return false  -- Stub
end


-- gotta catch em all!
--  not all of https://wiki.facepunch.com/gmod/Enums/FL is implemented!
rawset(_G, "FL_ONGROUND",               1)
rawset(_G, "FL_DUCKING",                2)
rawset(_G, "FL_ANIMDUCKING",            4)
rawset(_G, "FL_WATERJUMP",              8)
rawset(_G, "FL_ONTRAIN",                16)
rawset(_G, "FL_INRAIN",                 32)
rawset(_G, "FL_FROZEN",                 64)
rawset(_G, "FL_ATCONTROLS",             128)
rawset(_G, "FL_CLIENT",                 256)
rawset(_G, "FL_FAKECLIENT",             512)
rawset(_G, "FL_INWATER",                1024)
rawset(_G, "FL_FLY",                    2048)
rawset(_G, "FL_SWIM",                   4096)
rawset(_G, "FL_CONVEYOR",               8192)
rawset(_G, "FL_NPC",                    16384)
rawset(_G, "FL_GODMODE",                32768)
rawset(_G, "FL_NOTARGET",               65536)
rawset(_G, "FL_AIMTARGET",              131072)
rawset(_G, "FL_PARTIALGROUND",          262144)
rawset(_G, "FL_STATICPROP",             524288)
rawset(_G, "FL_GRAPHED",                1048576)
rawset(_G, "FL_GRENADE",                2097152)
rawset(_G, "FL_STEPMOVEMENT",           4194304)
rawset(_G, "FL_DONTTOUCH",              8388608)
rawset(_G, "FL_BASEVELOCITY",           16777216)
rawset(_G, "FL_WORLDBRUSH",             33554432)
rawset(_G, "FL_OBJECT",                 67108864)
rawset(_G, "FL_KILLME",                 134217728)
rawset(_G, "FL_ONFIRE",                 268435456)
rawset(_G, "FL_DISSOLVING",             536870912)
rawset(_G, "FL_TRANSRAGDOLL",           1073741824)
rawset(_G, "FL_UNBLOCKABLE_BY_PLAYER", -2147483648)


local FL_Shadow = {}  -- "If the world chooses to become my enemy, I will fight like I always have!" - Shadow the Hedgehog
local FL_Hooks = {}  -- Hook registrations owned by each entity.

local CURR_HOOK_ID = 0

-- Basic flag helpers
local function GetShadowFlags( ent )
    return FL_Shadow[ent] or 0
end

local function SetShadowFlags( ent, flags )
    if flags == 0 then
        FL_Shadow[ent] = nil
    else FL_Shadow[ent] = flags end
end

local function SetShadowBit( ent, flag, enabled )
    local flags = GetShadowFlags(ent)

    if enabled then
        flags = bit.bor(flags, flag)
    else flags = bit.band(flags, bit.bnot(flag)) end

    SetShadowFlags(ent, flags)
end


-- Semantic mappings for entity flags.
-- This is arguably the best way to do this without direct engine access.
-- "You might look like me but I know you're just a fake." - Shadow the Hedgehog
local FL_SEMANTICS = {
    [FL_ONGROUND] = {
        get = function( ent )
            return ent:IsOnGround()
        end
    },

    [FL_CLIENT] = {
        get = function( ent )
            return ent:IsPlayer()
        end
    },

    [FL_FAKECLIENT] = {
        get = function( ent )
            return ent:IsPlayer() and ent:IsBot()
        end
    },

    [FL_NPC] = {
        get = function( ent )
            return ent:IsNPC()
        end
    },

    [FL_INWATER] = {
        get = function( ent )
            return ent:WaterLevel() > 0
        end
    },

    [FL_ONFIRE] = {
        get = function( ent )
            return ent:IsOnFire()
        end
    },

    [FL_GODMODE] = {
        get = function( ent )
            -- The compatibility bit is the authoritative state here.
            -- The actual primitive is synchronized through add/remove.
            return bit.band(
                GetShadowFlags(ent),
                FL_GODMODE
            ) ~= 0
        end,

        add = function( ent )
            if !ent:IsPlayer() then
                return false
            end

            ent:GodEnable()
            return true
        end,

        remove = function( ent )
            if !ent:IsPlayer() then
                return false
            end

            ent:GodDisable()
            return true
        end
    },

    [FL_NOTARGET] = {
        get = function( ent )
            return bit.band(
                GetShadowFlags(ent),
                FL_NOTARGET
            ) ~= 0
        end,

        add = function( ent )
            if !ent:IsPlayer() then
                return false
            end

            ent:SetNoTarget(true)
            return true
        end,

        remove = function( ent )
            if !ent:IsPlayer() then
                return false
            end

            ent:SetNoTarget(false)
            return true
        end
    },

    --[[ --------------------------------------------------------
    Example hook mapping:
      These mappings are intentionally generic. They demonstrate
      the API for adding future flag semantics without changing AddFlags/RemoveFlags.

    [SOME_FLAG] = {
        hooks = {
            {
                event = "SomeHook",
                callback = function( ent, ... )
                    SetShadowBit(ent, SOME_FLAG, true)
                end
            }
        }
    }

      Hooks are automatically installed by AddFlags,
      and removed by RemoveFlags/EntityRemoved.
    --------------------------------------------------------]]
}

local function GetEffectiveFlags( ent )
    local flags = GetShadowFlags(ent)

    for flag, semantic in pairs( FL_SEMANTICS ) do
        if semantic.get then
            local result = semantic.get(ent)

            if result then
                flags = bit.bor(flags, flag)
            else flags = bit.band(flags, bit.bnot(flag)) end
        end
    end

    return flags
end

local function AllocateHookID( ent, flag, index )
    CURR_HOOK_ID = CURR_HOOK_ID + 1

    return string.format(
        "GMOD_FL_%d_%d_%d",
        flag,
        index or 0,
        CURR_HOOK_ID
    )
end

local function RegisterMappingHooks( ent, flag, semantic )
    if !semantic.hooks then return end

    local entityHooks = FL_Hooks[ent]

    if !entityHooks then
        entityHooks = {}
        FL_Hooks[ent] = entityHooks
    end

    if entityHooks[flag] then return end

    entityHooks[flag] = {}

    for i, mapping in ipairs( semantic.hooks ) do
        if ( type(mapping) ~= "table" ) then
            continue
        end

        local event = mapping.event
        local callback = mapping.callback

        if ( type(event) ~= "string" or type(callback) ~= "function" ) then
            continue
        end

        local id = AllocateHookID(ent, flag, i)

        hook.Add(event, id, function( ... )
            -- Entity may have been removed while the hook still exists.
            if !IsValid(ent) then return end

            callback(ent, ...)
        end)

        table.insert(entityHooks[flag], {
            event = event,
            id = id
        })
    end
end

local function RemoveMappingHooks( ent, flag )
    local entityHooks = FL_Hooks[ent]

    if !entityHooks then return end

    local mappings = entityHooks[flag]

    if mappings then
        for _, mapping in ipairs( mappings ) do
            hook.Remove(mapping.event, mapping.id)
        end
    end

    entityHooks[flag] = nil

    if table.IsEmpty(entityHooks) then
        FL_Hooks[ent] = nil
    end
end

local function RemoveAllMappingHooks( ent )
    local entityHooks = FL_Hooks[ent]

    if !entityHooks then
        return
    end

    for flag, mappings in pairs( entityHooks ) do
        for _, mapping in ipairs( mappings ) do
            hook.Remove(mapping.event, mapping.id)
        end
    end

    FL_Hooks[ent] = nil
end

function ENTITY:GetFlags()
    return GetEffectiveFlags(self)
end

function ENTITY:AddFlags( flags )
    flags = tonumber(flags) or 0

    if flags == 0 then return end

    local shadow = GetShadowFlags(self)

    for flag, semantic in pairs( FL_SEMANTICS ) do
        if ( bit.band(flags, flag) == 0 ) then
            continue
        end

        local handled = false

        -- Perform a real operation if one exists.
        if semantic.add then
            handled = semantic.add(self) == true
        elseif semantic.hooks then
            -- Hook-only mapping: there is no primitive to call, so the flag counts as handled with hooks used.
            handled = true
        end

        if handled then
            -- Keep the semantic state as well.
            -- This is important because Entity:GetFlags() must report that the flag was actually added.
            shadow = bit.bor(shadow, flag)

            -- Install any event hooks belonging to this mapping.
            RegisterMappingHooks(self, flag, semantic)

            -- Remove this bit from the list of unhandled flags.
            flags = bit.band(flags, bit.bnot(flag))
        end
    end

    -- Anything left has no primitive implementation
    -- Store it as compatibility state
    if flags ~= 0 then
        shadow = bit.bor(shadow, flags)
    end

    SetShadowFlags(self, shadow)
end

function ENTITY:RemoveFlags( flags )
    flags = tonumber(flags) or 0

    if flags == 0 then
        return
    end

    local shadow = GetShadowFlags(self)

    for flag, semantic in pairs( FL_SEMANTICS ) do
        if bit.band(flags, flag) == 0 then
            continue
        end

        local handled = false

        if semantic.remove then
            handled = semantic.remove(self) == true
        end

        if handled then
            shadow = bit.band(shadow, bit.bnot(flag))

            -- The flag is no longer active, no reason to continue receiving events for it.
            RemoveMappingHooks(self, flag)

            flags = bit.band(flags, bit.bnot(flag))
        elseif semantic.hooks then
            -- A hook-only mapping still needs to be removed.
            RemoveMappingHooks(self, flag)

            shadow = bit.band(shadow, bit.bnot(flag))
            flags = bit.band(flags, bit.bnot(flag))
        end
    end

    -- Remove any remaining unhandled bits from our shadow state.
    if flags ~= 0 then
        shadow = bit.band(shadow, bit.bnot(flags))
    end

    SetShadowFlags(self, shadow)
end

function ENTITY:SetFlags( flags )
    flags = tonumber(flags) or 0

    local current = self:GetFlags()
    if current == flags then return end

    -- Bits that need to become set.
    local added = bit.band(flags, bit.bnot(current))

    -- Bits that need to become unset.
    local removed = bit.band(current, bit.bnot(flags))

    if added ~= 0 then
        self:AddFlags(added)
    end

    if removed ~= 0 then
        self:RemoveFlags(removed)
    end
end

function ENTITY:IsFlagSet( flags )
    flags = tonumber(flags) or 0

    if flags == 0 then
        return false
    end

    return bit.band(self:GetFlags(), flags) == flags
end

hook.Add( "EntityRemoved", "FLFlags_Cleanup", function( ent )
    RemoveAllMappingHooks(ent)
    FL_Shadow[ent] = nil
end )


local function CallProxies(ent, tbl, name, oldval, newval)
    for i = 1, #tbl do
        tbl[i](ent, name, oldval, newval)
    end
end

local function _SetupNWVars( ent, typename, index, name, other_data )
    if ( type(index) == "string" and (type(name) == "table" or !name) ) then
        other_data = name
        name = index
        index = FindUnusedIndex(ent, typename)
    elseif ( !index and type(name) == "string" ) then
        index = FindUnusedIndex(ent, typename)
    end

    local t = ent.DTVar(ent, typename, index, name)

    if !t then
        error(
            "NetworkVar failed: unsupported DT type '" ..
            tostring(typename) .. "' for '" .. tostring(name) .. "'",
            2
        )
        return
    end

    ent["Set" .. name] = function( selfent, value )
        CallProxies(ent, t.Notify, name, t.GetFunc(ent, index), value)
        t.SetFunc(ent, index, value)
    end

    ent["Get" .. name] = function( selfent )
        return t.GetFunc(ent, index)
    end

    if !other_data then return end

    -- This KeyName stuff is absolutely unnecessary, there's absolutely no reason for it to exist
    -- But we cannot remove it now because dupes will break. It should've used the "name" variable
    if other_data.KeyName then
        ent:SetupKeyValue(
            other_data.KeyName,
            typename,
            ent["Set" .. name],
            ent["Get" .. name],
            other_data
        )

        ent:SetupEditing(name, other_data.KeyName, other_data.Edit)
    end
end

ENTITY.NetworkVar = _SetupNWVars

function ENTITY:InstallDataTable()
    self.dt = {}
    local typetable = {}
    local datatable = {}
    local keytable = {}
    local dtmeta = {}
    local editing = {}

    dtmeta.__index = function ( ent, key )
        local dt = datatable[key]
        if dt == nil then return end

        return dt.GetFunc(self, dt.index, key)
    end

    dtmeta.__newindex = function( ent, key, value )
        local dt = datatable[key]
        if dt == nil then return end

        dt.SetFunc(self, dt.index, value)
    end

    local function FindUnusedIndex( typename )
        local tbl = typetable[typename]
        if !tbl then return 0 end

        for i = 0, 31 do
            if !tbl[i] then return i end
        end
    end

    self.IsDTVarSlotUsed = function( ent, typename, index )
        local tbl = typetable[typename]
        if !tbl or !tbl[index] then return false end

        return true
    end

    -- Sets up a self.dt.NAME alias for a Data Table variable.
    self.DTVar = function( ent, typename, index, name )
        if ( type(index) == "string" and !name ) then
            name = index
            index = FindUnusedIndex(typename)
        elseif ( !index and type(name) == "string" ) then
            index = FindUnusedIndex(typename)
        end

        local SetFunc = ent["SetDT" .. typename]
        local GetFunc = ent["GetDT" .. typename]

        if !SetFunc or !GetFunc then
            MsgN( "Couldn't addvar ", name, " - type ", typename, " is invalid!" )
            return
        end

        local data = {
            index       = index,
            name        = name,
            SetFunc     = SetFunc,
            GetFunc     = GetFunc,
            typename    = typename,
            Notify      = {}
        }

        typetable[typename] = typetable[typename] or {}
        typetable[typename][index] = data
        datatable[name] = data

        return data
    end

    -- Access to the editing table
    -- Returns internal data about editable Entity:NetworkVars.
    self.GetEditingData = function()
        return editing
    end

    -- Adds an editable variable.
    self.SetupEditing = function( ent, name, keyname, data )
        if !data then return end
        if !data.title then data.title = name end

        editing[keyname] = data
    end

    self.SetupKeyValue = function( ent, keyname, kvtype, setfunc, getfunc, other_data )
        keyname = keyname:lower()

        keytable[keyname] = {
            KeyName        = keyname,
            Set            = setfunc,
            Get            = getfunc,
            Type           = kvtype
        }

        if other_data then
            table.Merge(keytable[keyname], other_data)
        end
    end

    -- Calls all Entity:NetworkVarNotify functions with the given new value, but doesn't change the real value.
    self.CallDTVarProxies = function( ent, typename, index, newVal )
        local t = typetable[typename] and typetable[typename][index] or nil

        if t then
            CallProxies( ent, t.Notify, t.name, t.GetFunc(ent, index), newVal )
        end
    end

    -- Creates a network variable on the entity and adds Set/Get functions for it.
    -- This function should only be called in ENTITY:SetupDataTables.
    self.NetworkVar = _SetupNWVars

    -- Add a function that gets called when the variable changes
    -- Note: this doesn't work on the client yet - which drastically reduces its usefulness.
    -- Creates a callback that will execute when the given network variable changes - that is, when the Set<name>() function is run.
    -- The callback is executed before the value is changed, and is called even if the new and old values are the same.
    -- This function does not exist on entities in which Entity:InstallDataTable has not been called.
    self.NetworkVarNotify = function( ent, name, func )
        if !datatable[name] then error( "calling NetworkVarNotify on missing network var " .. name ) end

        table.insert( datatable[name].Notify, func )
    end

    -- Create an accessor of an element. This is mainly so you can use spare
    -- network vars (vectors, angles) to network single floats.
    self.NetworkVarElement = function( ent, typename, index, element, name, other_data )
        if ( type(index) == "string" and type(element) == "string" ) then
            other_data = name
            name = element
            element = index
            index = FindUnusedIndex(typename)
        elseif ( !index and type(name) == "string" ) then
            index = FindUnusedIndex(typename)
        end

        local t = ent.DTVar( ent, typename, index, name )

        if !t then
            error( "NetworkVarElement failed: unsupported DT type '" ..
                tostring(typename) .. "' for '" .. tostring(name) .. "'", 2 )

            return
        end

        t.element = element

        ent["Set" .. name] = function( selfent, value )
            local old = t.GetFunc(selfent, index)
            old[element] = value
            t.SetFunc(selfent, index, old)
        end

        ent["Get" .. name] = function( selfent )
            return t.GetFunc(selfent, index)[element]
        end

        if !other_data then return end

        -- This KeyName stuff is absolutely unnecessary, there's absolutely no reason for it to exist
        -- But we cannot remove it now because dupes will break. It should've used the "name" variable
        if ( other_data.KeyName ) then
            ent:SetupKeyValue( other_data.KeyName, "float", ent["Set" .. name], ent["Get" .. name], other_data )
            ent:SetupEditing( name, other_data.KeyName, other_data.Edit )
        end
    end

    self.SetNetworkKeyValue = function( ent, key, value )
        key = key:lower()

        local k = keytable[key]
        if !k then return end

        local v = util.StringToType(value, k.Type)
        if v == nil then return end

        k.Set(ent, v)
        return true
    end

    self.SetNetworkVarsFromMapInput = function( ent, name, data )
        name = name:lower()
        if ( !string.StartsWith(name, "set") ) then return end

        name = string.sub(name, 4)
        if name == "" then return end

        -- Only allow setting variables that were marked as editable!
        local k = keytable[name]
        if !k or !k.Edit then return end

        local v = util.StringToType(data, k.Type)
        if v == nil then return end

        -- Special case for colors. FGD (maps) use color255 format, while colors in this system use unit vectors.
        if ( k.Edit.type == "VectorColor" ) then
            v = v / 255
        end

        k.Set(ent, v)
        return true
    end

    self.GetNetworkKeyValue = function( ent, key )
        key = key:lower()

        local k = keytable[key]
        if !k then return end

        return k.Get(ent)
    end

    -- Called by the duplicator system to get the network vars
    self.GetNetworkVars = function( ent )
        local dt = {}

        for k, v in pairs( datatable ) do
            -- Don't try to save entities (yet?)
            if ( v.typename == "Entity" ) then continue end

            if ( v.element ) then
                dt[k] = v.GetFunc(ent, v.index)[v.element]
            else
                dt[k] = v.GetFunc(ent, v.index)
            end
        end

        -- If there's nothing in our table - then return nil.
        if table.IsEmpty(dt) then return nil end

        return dt
    end

    -- Called by the duplicator system to restore from network vars
    self.RestoreNetworkVars = function( ent, tab )
        if !tab then return end

        -- Loop this entities data table
        for k, v in pairs( datatable ) do
            -- If it contains this entry
            if tab[k] == nil then continue end

            -- Support old saves/dupes with incorrectly saved data
            if ( v.element and ( type(tab[k]) == "Angle" or type(tab[k]) == "Vector" ) ) then
                tab[k] = tab[k][v.element]
            end

            -- Set it.
            if ( ent["Set" .. k] ) then
                ent["Set" .. k]( ent, tab[k] )
            else
                v.SetFunc( ent, v.index, tab[k] )
            end
        end
    end

    setmetatable( self.dt, dtmeta )

    --
    -- In sandbox the client can edit certain values on certain entities
    -- we implement this here incase any other gamemodes want to use it
    -- although it is of course deactivated by default.
    --

    -- This function takes a keyname and a value - both strings.
    -- Called serverside it will set the value.
    self.EditValue = function( ent, variable, value )
        if ( type(variable) ~= "string" ) then return end
        if ( type(value) ~= "string" ) then return end

        -- It can be called clientside to send a message to the server
        -- to request a change of value.
        if CLIENT then
            net.Start("editvariable")
                net.WriteEntity(ent)
                net.WriteString(variable)
                net.WriteString(value)
            net.SendToServer()
        end

        -- Called serverside it simply changes the value
        if SERVER then
            ent:SetNetworkKeyValue(variable, value)
        end
    end
end

if ( SERVER ) then
    util.AddNetworkString("editvariable")

    net.Receive( "editvariable", function( len, client )
        local ent = net.ReadEntity()

        if !IsValid(ent) then return end
        if ( type(ent.GetEditingData) ~= "function" ) then return end
        if ( ent.AdminOnly and !( client:IsAdmin() or SinglePlayer() ) ) then return end

        local key = net.ReadString()

        -- Is this key in our edit table?
        local editor = ent:GetEditingData()[key]
        if ( type(editor) ~= "table" ) then return end

        local val = net.ReadString()
        hook.Run( "VariableEdited", ent, client, key, val, editor )
    end )

    function ENTITY:GetUnFreezable()
        return self.m_bUnFreezable or false
    end

    function ENTITY:SetUnFreezable( bFreeze )
        self.m_bUnFreezable = tobool(bFreeze) or false
    end
end

-- Networked var proxies
function ENTITY:SetNetworked2VarProxy( name, func )
    if !self.NWVarProxies then self.NWVarProxies = {} end

    self.NWVarProxies[name] = func
end

function ENTITY:GetNetworked2VarProxy( name )
    if self.NWVarProxies then
        local func = self.NWVarProxies[name]
        if ( type(func) == "function" ) then
            return func
        end
    end

    return nil
end

ENTITY.SetNW2VarProxy = ENTITY.SetNetworked2VarProxy
ENTITY.GetNW2VarProxy = ENTITY.GetNetworked2VarProxy

hook.Add( "EntityNetworkedVarChanged", "NetworkedVars", function( ent, name, oldValue, newValue )
    if ent.NWVarProxies then
        local func = ent.NWVarProxies[name]

        if ( type(func) == "function" ) then
            func( ent, name, oldValue, newValue )
        end
    end
end )

-- Calls all NetworkVarNotify functions of the given entity with the given new value, but doesn't change the real value.
-- https://wiki.facepunch.com/gmod/Global.DTVar_ReceiveProxyGL
function DTVar_ReceiveProxyGL( ent, name, id, val )
    if ent.CallDTVarProxies then
        ent:CallDTVarProxies(name, id, val)
    end
end

-- this should fix a bunch of nil errors
local DTStorage = setmetatable({}, { __mode = "k" })

local function GetDTStorage( ent )
    local storage = DTStorage[ent]

    if !storage then
        storage = {}
        DTStorage[ent] = storage
    end

    return storage
end

function ENTITY:SetDTString( index, value )
    local storage = GetDTStorage(self)

    storage.String = storage.String or {}
    storage.String[index] = tostring(value or "")
end

function ENTITY:GetDTString(index)
    local storage = GetDTStorage(self)

    storage.String = storage.String or {}

    return storage.String[index] or ""
end

-- Vehicle Extensions
local vehicle = FindMetaTable("Vehicle")

--
-- We steal some DT slots by default for vehicles
-- to control the third person view. You should use
-- these functions if you want to play with them because
-- they might eventually be moved into the engine - so manually
-- editing the DT values will stop working.
--
function vehicle:SetVehicleClass( str )
    self:SetDTString(3, str)
end

function vehicle:GetVehicleClass()
    return self:GetDTString(3)
end

function vehicle:SetThirdPersonMode( bool )
    self:SetDTBool(3, bool)
end

function vehicle:GetThirdPersonMode()
    return self:GetDTBool(3)
end

function vehicle:SetCameraDistance( dist )
    self:SetDTFloat(3, dist)
end

function vehicle:GetCameraDistance()
    return self:GetDTFloat(3)
end

-- Entity and player iterators
-- Returns a Stateless Iterator for all players on the server. Intended for use in Generic For-Loops.
local inext = ipairs( {} )

-- https://wiki.facepunch.com/gmod/ents.Iterator
local EntityCache = nil
function ents.Iterator()
    if ( EntityCache == nil ) then EntityCache = ents.GetAll() end

    return inext, EntityCache, 0
end

-- https://wiki.facepunch.com/gmod/player.Iterator
local PlayerCache = nil
function player.Iterator()
    if ( PlayerCache == nil ) then PlayerCache = player.GetAll() end

    return inext, PlayerCache, 0
end

-- Called by the engine just before OnEntityCreated & just after EntityRemoved hooks
function InvalidateInternalEntityCache( isPly )
    EntityCache = nil
    if isPly then PlayerCache = nil end
end

-- Duping stuff
local DuplicateAllowed = {}

-- Allow this entity to be duplicated
function duplicator.Allow( classname )
    DuplicateAllowed[classname] = true
end

-- Disallow this entity to be duplicated
function duplicator.Disallow( classname )
    DuplicateAllowed[classname] = false
end

-- Returns true if we can copy/paste this entity
function duplicator.IsAllowed( classname )
    return DuplicateAllowed[classname]
end

local Aliases = {}

function scripted_ents.Register( t, name, ... )
    -- Allow all SENTS to be duplicated, unless specified
    if ( !t.DisableDuplicator ) then
        duplicator.Allow(name)
    end

    return oldSENTRegister(t, name, ...)
end

function scripted_ents.Get( name, retval )
    -- Do we have an alias?
    if Aliases[name] then
        name = Aliases[name]
    end

    return oldSENTGet(name, retval)
end

function scripted_ents.Alias( from, to )
    Aliases[from] = to
end

function scripted_ents.GetMember( entity_name, membername )
    if !entity_name then return end

    local ent = scripted_ents.GetList()[entity_name]

    if !ent then return end

    local member = ent.t[membername]
    if member ~= nil then return member end

    -- If our base is the same as us - don't infinite loop!
    if ( entity_name == ent.Base ) then return end

    return scripted_ents.GetMember(ent.Base, membername)
end
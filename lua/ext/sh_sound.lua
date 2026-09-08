local ENTITY = FindMetaTable("Entity")

-- these are currently unused but exist for parody with gm13 scripts
rawset(_G, "CHAN_REPLACE",    -1)  -- Used when playing sounds through console commands.
rawset(_G, "CHAN_AUTO",        0)  -- Automatic channel
rawset(_G, "CHAN_WEAPON",      1)  -- Channel for weapon sounds
rawset(_G, "CHAN_VOICE",       2)  -- Channel for NPC voices
rawset(_G, "CHAN_ITEM",        3)  -- Channel for items (Health kits, etc.)
rawset(_G, "CHAN_BODY",        4)  -- Clothing, ragdoll impacts, footsteps, knocking/pounding/punching etc.
rawset(_G, "CHAN_STREAM",      5)  -- Stream channel from the static or dynamic area
rawset(_G, "CHAN_STATIC",      6)  -- A constant/background sound that doesn't require any reaction. ---> This channel allows same sounds files to play multiple times without cutting out.
rawset(_G, "CHAN_VOICE2",      7)  -- TF2s Announcer dialogue channel
rawset(_G, "CHAN_VOICE_BASE",  8)  -- Channels 8-135 (128 channels) are allocated for player voice chat. ---> This channel allows same sounds files to play multiple times without cutting out.
rawset(_G, "CHAN_USER_BASE", 136)  -- Channels from this and onwards are allocated to game code

local soundScripts = {}
local scriptNames = {}
local activeSounds = {}  -- CSoundPatch objects are garbage collected if no reference is held.

-- TODO: replace this jank with bass 2.4 https://www.un4seen.com/bass.html

_G.sound = _G.sound or {}

--- Ensure a sound-file value is always stored as a flat array of strings.
local function _normalizeSounds( v )
    if ( type(v) == "string" ) then
        return v ~= "" and {v} or {}
    elseif ( type(v) == "table" ) then
        local out = {}
        for i = 1, #v do
            local s = v[i]
            if ( type(s) == "string" and s ~= "" ) then
                out[#out + 1] = s
            end
        end
        return out
    end
    return {}
end

local function _deepcopy( v )
    if ( type(v) ~= "table" ) then return v end

    local out = {}
    for k, w in pairs( v ) do
        out[k] = (type(w) == "table") and _deepcopy(w) or w
    end

    return out
end

-- Sample a concrete number from a pitch / volume field.
local function _sample( field, default )
    if ( type(field) == "number" ) then
        return field
    elseif ( type(field) == "table" ) then
        local lo = tonumber(field[1]) or (default or 0)
        local hi = tonumber(field[2]) or lo

        if lo == hi then return lo end
        -- Use integer math.random for pitch (integer range);
        -- fall back to float lerp for volume (float range).
        if math.floor(lo) == lo and math.floor(hi) == hi then
            return math.random(math.floor(lo), math.floor(hi))
        else
            return lo + math.random() * (hi - lo)
        end
    end

    return default or 0
end

local function _pruneAudio()
    for i = #activeSounds, 1, -1 do
        if !activeSounds[i]:IsPlaying() then
            table.remove(activeSounds, i)
        end
    end
end


function sound.Add( soundData )
    if ( type(soundData) ~= "table" ) then
        error("bad argument #1 to 'sound.Add' (table expected, got " .. type(soundData) .. ")", 2)
    end

    local name = soundData.name
    if ( type(name) ~= "string" or name == "" ) then
        error("sound.Add: field 'name' must be a non-empty string", 2)
    end

    local entry = {
        name    = name,
        channel = soundData.channel ~= nil and soundData.channel or CHAN_AUTO,
        volume  = soundData.volume  ~= nil and soundData.volume  or 1.0,
        level   = tonumber(soundData.level) or 75,
        pitch   = soundData.pitch   ~= nil and soundData.pitch   or 100,
        sound   = _normalizeSounds(soundData.sound),
        _rawSound = soundData.sound,
    }

    local key = string.lower(name)

    -- track name for GetTable (avoid duplicates on re-registration)
    if !soundScripts[key] then
        scriptNames[#scriptNames + 1] = name
    end

    soundScripts[key] = entry
end

function sound.GetTable()
    local out = {}
    for i = 1, #scriptNames do
        out[i] = scriptNames[i]
    end

    return out
end

function sound.GetProperties( name )
    if ( type(name) ~= "string" ) then return nil end

    local entry = soundScripts[string.lower(name)]
    if !entry then return nil end

    local out = {
        name    = entry.name,
        channel = entry.channel,
        level   = entry.level,
        volume  = _deepcopy(entry.volume),
        pitch   = _deepcopy(entry.pitch),
        -- Return sound in the same form the caller originally supplied.
        -- If _rawSound was a string, return a string; if a table, a copy.
        sound   = _deepcopy(entry._rawSound ~= nil and entry._rawSound
                           or (#entry.sound == 1 and entry.sound[1]
                              or entry.sound)),
    }
    return out
end

-- Plays a sound from the specified position in the world.
-- If you want to play a sound without a position, such as a UI sound, use surface.PlaySound instead.
function sound.Play( snd, pos, lvl, pitch, volume, dsp )  -- dsp & volume are accepted but silently ignored
    if !pos then return end
    return WorldSound(snd, pos, lvl, pitch)
end

-- These will remain stubs until a transition to C++ code instead of lua has been made
function sound.PlayFile( ... )
-- Stub
end

function sound.PlayURL( ... )
-- Stub
end

-- Wraps EmitSound so that sound scripts registered in lua are resolved.
local entSnd = ENTITY.EmitSound
function ENTITY.EmitSound( self, snd, lvl, pitch, volume, channel, flags, dsp, filter )  -- channel, flags, dsp & filter are accepted but silently ignored
    local s = soundScripts[string.lower(snd)]

    if ( s and type(s) == "table" and #s.sound > 0 ) then
        _pruneAudio()

        local sounds = s.sound
        local audio  = CreateSound(self, sounds[#sounds > 1 and math.random(#sounds) or 1])

        audio:SetSoundLevel(lvl or s.level)
        audio:PlayEx(
            _sample(s.volume, 1.0),
            pitch or _sample(s.pitch, 100)
        )

        activeSounds[#activeSounds + 1] = audio
        return
    end

    return entSnd(self, snd, lvl, pitch)  -- fallback to regular EmitSound when not inside a soundscript
end

local emitters = {
    [0] = function( snd, pos, ent, lvl, pitch )  -- World
        return WorldSound(snd, pos or Entity(0):GetPos(), lvl, pitch)
    end,
    [-1] = function( snd, _, _, lvl, pitch )  -- LocalPlayer()
        return LocalPlayer():EmitSound(sound, lvl, pitch)
    end,
    [-2] = function( snd )  -- UI
        return surface.PlaySound(snd)
    end
}
function _G.EmitSound( snd, pos, entity, channel, volume, lvl, flags, pitch, dsp, filter )  -- channel, flags, dsp & filter are accepted but silently ignored
    local s = soundScripts[string.lower(snd)]

    local etypes = {0, -1, -2}
    local entType = etypes[entity]
    local emitter = emitters[entType]

    if ( type(entity) ~= "number" ) then entity = nil end
    if SERVER and entType < 0 then entType = 0 end

    if ( s and type(s) == "string" and #s.sound > 0 ) then
        local sounds = s.sound
        local snd = sounds[#sounds > 1 and math.random(#sounds) or 1]
        local lvl = lvl or s.level
        local pitch = pitch or _sample(s.pitch, 100)
    end

    if emitter then
        return emitter(snd, pos, entity, lvl, pitch)
    end

    return entity:EmitSound(snd, lvl, pitch)
end
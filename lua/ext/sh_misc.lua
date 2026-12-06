local PLAYER = FindMetaTable("Player")
local SWEP = FindMetaTable("Weapon")
local ANGLE = FindMetaTable("Angle")
local VECTOR = FindMetaTable("Vector")


-- Returns whether the player at given index is speaking or not.
-- NOTE: Unlike gmod 13, this does not return the player voice volume as that isn't exposed in the lua API.
_G.IsPlayerSpeaking = function( ply )
    if !ply then return false end
    return ply:IsSpeaking()
end
PLAYER.SetAllowWeaponsInVehicle = function( bool )
    return false  -- Stub
end
PLAYER.GetViewPunchAngles = PLAYER.GetPunchAngle
PLAYER.SetViewPunchAngles = player.ViewPunch
PLAYER.GetAimVector = PLAYER.GetCursorAimVector
SWEP.SetHoldType = SWEP.SetWeaponHoldType
_G.Mesh = NewMesh

function _G.MsgC( color, text )
    if CLIENT and chat.AddText then
        chat.AddText(color, tostring(text))
    end

    if SERVER then Msg(text) end
end

-- Convenience function to format a language string
if CLIENT then
    function language.FormatPhrase( phrase, ... )
        return language.GetPhrase(phrase):format( ... )
    end
end

-- Returns true if the index with the specified name exists.
function sql.IndexExists( name )
    local index = sql.Query( "SELECT name FROM sqlite_master WHERE name=" .. SQLStr(name) .. " AND type='index'" )
    return index and true or false
end

function ANGLE:Normalize()
    self.p = math.NormalizeAngle(self.p)
    self.y = math.NormalizeAngle(self.y)
    self.r = math.NormalizeAngle(self.r)
end

function VECTOR:DistToSqr( other )
    local dx = self.x - other.x
    local dy = self.y - other.y
    local dz = self.z - other.z

    return dx * dx + dy * dy + dz * dz
end

hook.Add( "PostGamemodeLoaded", "define_gmfuncs", function( ply )
    local GAMEMODE = gmod.GetGamemode()

    GAMEMODE.MouthMoveAnimation = function( ply )
        local flexes = {
            ply:GetFlexIDByName( "jaw_drop" ),
            ply:GetFlexIDByName( "left_part" ),
            ply:GetFlexIDByName( "right_part" ),
            ply:GetFlexIDByName( "left_mouth_drop" ),
            ply:GetFlexIDByName( "right_mouth_drop" )
        }

        local weight = ply:IsSpeaking() and math.Clamp( ply:VoiceVolume() * 2, 0, 2 ) or 0

        for k, v in ipairs( flexes ) do
            ply:SetFlexWeight(v, weight)
        end
    end
end )

function game.AddParticles( path )
-- Stub
end

http.Fetch = http.Get

function http.Post( ... )
-- Stub
end

function resource.AddWorkshop( ... )
-- Stub
end

-- Creates a new font to be used in surface.SetFont.
-- GMOD 13 FORMAT: https://wiki.facepunch.com/gmod/surface.CreateFont
-- GMOD 12 FORMAT: https://maurits.tv/data/garrysmod/wiki/wiki.garrysmod.com/index3f71.html
if CLIENT then
    -- Unsupported:
    --  scanlines
    --  italic
    --  strikeout
    --  symbol
    --  rotary
    local makeFont = surface.CreateFont
    function surface.CreateFont( fontName, dataORsize, ... )
        if ( type(dataORsize) == "table" ) then
            local data = dataORsize

            local baseFont   = data.font or "Arial"
            local size       = data.size or 13
            local weight     = data.weight or 500
            local antialias  = (data.antialias ~= false)  -- default true
            local additive   = data.additive or false
            local shadow     = data.shadow or false
            local outline    = data.outline or false
            local blur       = data.blursize or 0

            if data.outline then antialias = false end

            return makeFont(
                baseFont, size, weight, antialias, additive,
                fontName,  -- custom font name
                shadow, outline, blur
            )
        else return makeFont(fontName, dataORsize, ...) end
    end
end

local EnemyNames = {
    -- Half-Life 1.
    monster_alien_grunt = true, monster_nihilanth = true, monster_tentacle = true, monster_alien_slave = true,
    monster_bigmomma = true, monster_bullchicken = true, monster_gargantua = true, monster_human_assassin = true,
    monster_babycrab = true, monster_human_grunt = true, monster_cockroach = true, monster_houndeye = true,
    monster_zombie = true, monster_headcrab = true, monster_alien_controller = true, monster_turret = true,
    monster_miniturret = true, monster_sentry = true,

    -- Half-Life 2.
    npc_antlion = true, npc_antlionguard = true, npc_antlionguardian = true, npc_barnacle = true,
    npc_breen = true, npc_clawscanner = true, npc_combine_s = true, npc_cscanner = true, npc_fastzombie = true,
    npc_fastzombie_torso = true, npc_headcrab = true, npc_headcrab_fast = true, npc_headcrab_poison = true,
    npc_hunter = true, npc_metropolice = true, npc_manhack = true, npc_poisonzombie = true, npc_strider = true,
    npc_stalker = true, npc_zombie = true, npc_zombie_torso = true, npc_zombine = true, npc_combine_camera = true,
    npc_turret_ceiling = true, npc_combinedropship = true, npc_combinegunship = true, npc_helicopter = true,
    npc_turret_floor = true, npc_antlion_worker = true, npc_headcrab_black = true
}

-- Returns if the given NPC class name is an enemy.
function _G.IsEnemyEntityName( victimtype )
    return EnemyNames[victimtype] or false
end


local FriendlyNames = {
    -- Half-Life 1.
    monster_scientist = true, monster_barney = true,

    -- Half-Life 2.
    npc_alyx = true, npc_barney = true, npc_citizen = true, npc_dog = true, npc_eli = true,
    npc_fisherman = true, npc_gman = true, npc_kleiner = true, npc_magnusson = true,
    npc_monk = true, npc_mossman = true, npc_odessa = true, npc_vortigaunt = true
}

-- Returns if the given NPC class name is a friend.
function _G.IsFriendEntityName( victimtype )
    return FriendlyNames[victimtype] or false
end
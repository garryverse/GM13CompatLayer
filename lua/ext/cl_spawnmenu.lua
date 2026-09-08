-- unfinished.
-- TODO: finish this later
local ContentTypes = {}


function spawnmenu.AddContentType( name, func )
    ContentTypes[name] = func
end

function spawnmenu.GetContentType( name )
    if !name then
        ErrorNoHalt("spawnmenu.GetContentType got an invalid value\n")
        return
    end

    if !ContentTypes[name] then
        ContentTypes[name] = function() end
        return ContentTypes[name]
    end

    return ContentTypes[name]
end

function spawnmenu.CreateContentIcon( name, parent, data )
    local constructor = spawnmenu.GetContentType(name)

    if constructor then
        return constructor(parent, data)
    end
end


-------------------------------------------------------------------------------

local PANEL = {}

function PANEL:Init()
    self.ContentType = nil
    self.SpawnName = nil
    self.NiceName = ""
    self.MaterialName = nil
    self.AdminOnly = false
    self.IconColor = Color(255, 255, 255, 255)

    self:SetText("")
end

function PANEL:SetContentType(value)
    self.ContentType = value
end

function PANEL:GetContentType()
    return self.ContentType
end

function PANEL:SetSpawnName(value)
    self.SpawnName = value
end

function PANEL:GetSpawnName()
    return self.SpawnName
end

function PANEL:SetName(value)
    self.NiceName = value or ""
end

function PANEL:GetName()
    return self.NiceName
end

function PANEL:SetMaterial(value)
    self.MaterialName = value
end

function PANEL:GetMaterial()
    return self.MaterialName
end

function PANEL:SetAdminOnly(value)
    self.AdminOnly = value == true
end

function PANEL:GetAdminOnly()
    return self.AdminOnly
end

function PANEL:SetColor(value)
    self.IconColor = value
end

function PANEL:GetColor()
    return self.IconColor
end

function PANEL:SetTooltip(value)
    self.Tooltip = value
end

function PANEL:GetTooltip()
    return self.Tooltip
end

function PANEL:DoClick()
end

function PANEL:Paint(w, h)
    local col = self.IconColor or Color(255, 255, 255, 255)

    draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 40, 255))

    if self.MaterialName then
        local mat = Material(self.MaterialName)

        if mat then
            surface.SetMaterial(mat)
            surface.SetDrawColor(255, 255, 255, 255)

            local padding = 4
            surface.DrawTexturedRect(
                padding,
                padding,
                w - padding * 2,
                h - padding * 2
            )
        end
    end

    if self.NiceName and self.NiceName ~= "" then
        draw.SimpleText(
            self.NiceName,
            "Default",
            w / 2,
            h - 4,
            col,
            TEXT_ALIGN_CENTER,
            TEXT_ALIGN_BOTTOM
        )
    end

    return true
end

vgui.Register("ContentIcon", PANEL, "DButton")
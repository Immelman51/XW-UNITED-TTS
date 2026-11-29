-- Assumes the following are set
--color_by_id = false
--default_arc_direction = "front"
--double_arc = false
local Dim = require("Dim")

-- Vaisseau sans tourelle mais avec l'action Rotate Arc (ex. G9 Rigger United,
-- dont la tourelle vient d'une amélioration) : emplacement où l'on peut
-- poser un indicateur, ou nil.
local function freeRotateArcMount(data)
    if data.arcs and data.arcs.turret and next(data.arcs.turret) ~= nil then
        return nil
    end
    for _, action in pairs(data.actSet or {}) do
        if action == 'Rot' then
            local mounts = data.mountingPoints or {}
            if mounts.main or next(mounts) == nil then
                return 'main'
            end
            return (next(mounts))
        end
    end
    return nil
end

function onDropped()
    local spos = self.getPosition()
    local nearest = nil
    local nearest_mount = nil
    local nearest_mount_position = nil
    local nearest_is_new = false
    local minDist = Dim.Convert_mm_igu(100)

    local turretName = "singleturret"
    if double_arc then
        turretName = "double turret"
    end
    for _, ship in pairs(getObjects()) do
        if Global.call("API_IsShipType", { ship = ship }) then
            local data = ship.getTable('Data') or {}
            local free_mount = freeRotateArcMount(data)
            if free_mount then
                local pos = ship.call('GetMountingPosition', { mount = free_mount })
                local dist = math.sqrt(math.pow((spos[1] - pos[1]), 2) + math.pow((spos[3] - pos[3]), 2))
                if dist < minDist then
                    nearest = ship
                    nearest_mount = free_mount
                    minDist = dist
                    nearest_mount_position = pos
                    nearest_is_new = true
                end
            end
            local turret = (data.arcs and data.arcs.turret) or {}
            for mount, turret in pairs(turret) do
                if turret and mount then
                    if (double_arc and (turret.type[1] == 'doubleturret')) or
                        (not double_arc) and (turret.type[1] ~= 'doubleturret') then
                        local pos = ship.call('GetMountingPosition', { mount = mount })
                        --print("GetMountingPosition " .. mount .. " " .. turret.name .. " " .. tostring(pos))
                        local dist = math.sqrt(math.pow((spos[1] - pos[1]), 2) + math.pow((spos[3] - pos[3]), 2))
                        if dist < minDist then
                            nearest = ship
                            nearest_mount = mount
                            minDist = dist
                            nearest_mount_position = pos
                            nearest_is_new = false
                        end
                    end
                end
            end
        end
    end
    if nearest ~= nil then
        if nearest_is_new then
            -- La tourelle est ajoutée aux données du vaisseau, puis son cadran
            -- est rafraîchi pour afficher les boutons Rotate Arc du menu A
            local data = nearest.getTable('Data')
            data.arcs = data.arcs or {}
            data.arcs.turret = {
                [nearest_mount] = { name = 'turret', type = { double_arc and 'doubleturret' or 'singleturret' } }
            }
            nearest.setTable('Data', data)
            Global.call("API_RefreshShipDial", { ship = nearest })
        end
        local colorId = nearest.getTable('Data').ColorId
        if color_by_id and (colorId ~= nil) and (colorId.a > 0) then
            self.setColorTint(nearest.getTable('Data').ColorId)
        end
        self.setDescription(nearest_mount)
        self.setPosition(nearest_mount_position + vector(0, 0.15, 0))
        nearest.call("AttachArcIndicator", { indicator = self, mount = nearest_mount })
        --local mount_name = ""
        --if mount ~= "main" then
        --  mount_name = " " .. nearest_mount
        --end
        --if double_arc then
        --  nearest.AddContextMenuItem("Rotate arc" .. mount_name, function(player_color) Global.call("proxyPerformAction", {nearest, 'rotateright', player_color, {mount = nearest_mount} }) end, false)
        --else
        --  nearest.AddContextMenuItem("Rotate arc left" .. mount_name, function(player_color) Global.call("proxyPerformAction", {nearest, 'rotateleft', player_color, {mount = nearest_mount}}) end, false)
        --  nearest.AddContextMenuItem("Rotate arc right" .. mount_name, function(player_color) Global.call("proxyPerformAction", {nearest, 'rotateright', player_color, {mount = nearest_mount}}) end, false)
        --end
        --self.setRotation(nearest.getRotation())
        nearest.addAttachment(self)
    end
end

local ZOOM_END = 0.15
local FLIGHT_TIME = 2.00
local LAND_TIME = ZOOM_END + FLIGHT_TIME
local SHAKE_END = 0.30
local CAMERA_END = 0.45
local PARTICLE_LIFE = 0.35
local HIGHLIGHT_TIME = 0.45
local ROLL_END = LAND_TIME + HIGHLIGHT_TIME
local PEAK_ZOOM = 1.35
local PARTICLE_COUNT = 24
local VIEW_TILT = math.rad(50)
local VIEW_YAW = math.rad(22)
local TAU = 2 * math.pi

local pipLayouts = {
    {{0, 0}},
    {{-1, -1}, {1, 1}},
    {{-1, -1}, {0, 0}, {1, 1}},
    {{-1, -1}, {1, -1}, {-1, 1}, {1, 1}},
    {{-1, -1}, {1, -1}, {0, 0}, {-1, 1}, {1, 1}},
    {{-1, -1}, {1, -1}, {-1, 0}, {1, 0}, {-1, 1}, {1, 1}},
}

-- Each face stores its outward normal and two axes for drawing its pips.
-- Opposite faces sum to seven.
local faces = {
    {n = {0, 0, 1},  u = {1, 0, 0},  v = {0, 1, 0}},
    {n = {1, 0, 0},  u = {0, 0, -1}, v = {0, 1, 0}},
    {n = {0, 1, 0},  u = {1, 0, 0},  v = {0, 0, -1}},
    {n = {0, -1, 0}, u = {1, 0, 0},  v = {0, 0, 1}},
    {n = {-1, 0, 0}, u = {0, 0, 1},  v = {0, 1, 0}},
    {n = {0, 0, -1}, u = {-1, 0, 0}, v = {0, 1, 0}},
}

-- Pitch and yaw that bring each numbered face to the front of the cube.
local restingAngles = {
    {0, 0}, {0, -math.pi / 2}, {math.pi / 2, 0},
    {-math.pi / 2, 0}, {0, math.pi / 2}, {0, math.pi},
}
local corners = {{-0.5, -0.5}, {0.5, -0.5}, {0.5, 0.5}, {-0.5, 0.5}}

local face = 1
local roll

local function layout()
    local width, height = love.graphics.getDimensions()
    return width / 2, height / 2, math.min(260, math.min(width, height) * 0.33) * 0.5
end

local function easeOutCubic(progress)
    return 1 - (1 - progress)^3
end

local function cameraPose()
    if not roll then
        return 1, 0, 0
    end

    local elapsed = roll.elapsed
    if elapsed < ZOOM_END then
        return 1 + (PEAK_ZOOM - 1) * easeOutCubic(elapsed / ZOOM_END), 0, 0
    end
    if elapsed >= CAMERA_END then
        return 1, 0, 0
    end

    local progress = (elapsed - ZOOM_END) / (CAMERA_END - ZOOM_END)
    local scale = 1 + (PEAK_ZOOM - 1) * (1 - easeOutCubic(progress))
    local shakeProgress = math.min(1, (elapsed - ZOOM_END) / (SHAKE_END - ZOOM_END))
    local amplitude = 5 * (1 - shakeProgress)
    local phase = shakeProgress * math.pi * 8
    return scale, amplitude * math.cos(phase), amplitude * math.sin(phase)
end

local function diePose(size)
    local start = restingAngles[face]
    if not roll or roll.elapsed < ZOOM_END or roll.landed then
        return 0, start[1], start[2]
    end

    local progress = (roll.elapsed - ZOOM_END) / FLIGHT_TIME
    local finish = restingAngles[roll.result]
    -- A parabolic flight with eased multi-axis rotation into the final face.
    local offset = -4 * size * progress * (1 - progress)
    local spin = 1 - (1 - progress)^2
    local pitch = start[1] + (finish[1] - start[1] + 3 * TAU) * spin
    local yaw = start[2] + (finish[2] - start[2] + 2 * TAU) * spin
    return offset, pitch, yaw
end

local function projection(pitch, yaw)
    local cp, sp = math.cos(pitch), math.sin(pitch)
    local cy, sy = math.cos(yaw), math.sin(yaw)
    local cv, sv = math.cos(VIEW_YAW), math.sin(VIEW_YAW)
    local ct, st = math.cos(VIEW_TILT), math.sin(VIEW_TILT)
    return function(a)
        local x, y, z = a[1], a[2], a[3]
        y, z = y * cp - z * sp, y * sp + z * cp
        x, z = x * cy + z * sy, -x * sy + z * cy
        x, z = x * cv + z * sv, -x * sv + z * cv
        return x, y * ct - z * st, y * st + z * ct
    end
end

local function visibleFaces(size, pitch, yaw)
    local project = projection(pitch, yaw)
    local visible = {}
    for number, side in ipairs(faces) do
        local nx, ny, depth = project(side.n)
        if depth > 1e-7 then
            local ux, uy = project(side.u)
            local vx, vy = project(side.v)
            local projected = {
                number = number, shade = 0.62 + 0.38 * depth,
                x = nx * size / 2, y = ny * size / 2,
                ux = ux * size, uy = uy * size,
                vx = vx * size, vy = vy * size,
                polygon = {},
            }
            for _, corner in ipairs(corners) do
                local polygon = projected.polygon
                polygon[#polygon + 1] = projected.x + projected.ux * corner[1] + projected.vx * corner[2]
                polygon[#polygon + 1] = projected.y + projected.uy * corner[1] + projected.vy * corner[2]
            end
            visible[#visible + 1] = projected
        end
    end
    return visible
end

local function containsPoint(polygon, x, y)
    -- Visible faces project to consistently ordered convex quadrilaterals.
    for index = 1, #polygon, 2 do
        local nextIndex = (index + 1) % #polygon + 1
        local ax, ay = polygon[index], polygon[index + 1]
        local bx, by = polygon[nextIndex], polygon[nextIndex + 1]
        if (bx - ax) * (y - ay) - (by - ay) * (x - ax) < -1e-7 then
            return false
        end
    end
    return true
end

local function dieContains(screenX, screenY)
    local centerX, centerY, size = layout()
    local scale, shakeX, shakeY = cameraPose()
    local offset, pitch, yaw = diePose(size)
    local x = (screenX - centerX - shakeX) / scale
    local y = (screenY - centerY - shakeY) / scale - offset
    for _, side in ipairs(visibleFaces(size, pitch, yaw)) do
        if containsPoint(side.polygon, x, y) then
            return true
        end
    end
    return false
end

local function tryRoll(x, y)
    -- Keep one roll active, including its landing highlight.
    if roll or not dieContains(x, y) then
        return
    end

    roll = {
        elapsed = 0,
        result = love.math.random(1, 6),
        landed = false,
    }
end

local function makeBurst()
    local particles = {}
    for index = 1, PARTICLE_COUNT do
        local angle = (index - 1) * 2 * math.pi / PARTICLE_COUNT
        particles[index] = {
            x = math.cos(angle),
            y = math.sin(angle),
            speed = 1.9 + love.math.random() * 1.7,
            radius = 0.012 + love.math.random() * 0.017,
        }
    end
    return particles
end

local function drawBurst(size)
    if not roll or not roll.particles then
        return
    end

    local time = roll.elapsed - ZOOM_END
    local progress = time / PARTICLE_LIFE
    if progress >= 1 then
        return
    end

    -- Velocity decreases linearly to zero over the particle lifetime.
    local distanceFactor = time * (1 - progress / 2)
    for index, particle in ipairs(roll.particles) do
        if index % 2 == 0 then
            love.graphics.setColor(0.14, 0.65, 0.60, 1 - progress)
        else
            love.graphics.setColor(1, 1, 1, 1 - progress)
        end
        local distance = size * (0.22 + particle.speed * distanceFactor)
        local radius = size * particle.radius * (1 - progress * 0.65)
        love.graphics.circle("fill", particle.x * distance, particle.y * distance, radius)
    end
end

local function pipPolygon(side, x, y, radius)
    local points = {}
    for index = 0, 15 do
        local angle = index * TAU / 16
        local u, v = x + radius * math.cos(angle), y + radius * math.sin(angle)
        points[#points + 1] = side.x + side.ux * u + side.vx * v
        points[#points + 1] = side.y + side.uy * u + side.vy * v
    end
    return points
end

local function drawShadow(size, offset)
    local height = math.min(1, -offset / size)
    local spread = 1 + 0.4 * height
    for ring = 4, 1, -1 do
        local softness = 1 + ring * 0.12
        love.graphics.setColor(0.18, 0.12, 0.09, (0.085 - ring * 0.008) * (1 - 0.60 * height))
        love.graphics.ellipse("fill", 0, size * 0.72,
            size * 0.54 * softness * spread, size * 0.12 * softness * spread)
    end
end

local function drawDie(size, offset, pitch, yaw)
    love.graphics.push("all")
    love.graphics.translate(0, offset)

    local highlight, pulse = 0, 1
    if roll and roll.landed then
        local progress = (roll.elapsed - LAND_TIME) / HIGHLIGHT_TIME
        highlight = (1 - progress)^2
        pulse = 1 + 0.30 * highlight * math.sin(3 * math.pi * progress)^2
    end

    local visible = visibleFaces(size, pitch, yaw)
    for _, side in ipairs(visible) do
        local shade = side.shade
        love.graphics.setColor(164 / 255 * shade, shade, 244 / 255 * shade)
        love.graphics.polygon("fill", side.polygon)

        for _, pip in ipairs(pipLayouts[side.number]) do
            local x, y = pip[1] * 0.24, pip[2] * 0.24
            local radius = 0.073
            if side.number == face and highlight > 0 then
                radius = radius * pulse
                love.graphics.setColor(1, 1, 1, highlight * 0.30)
                love.graphics.polygon("fill", pipPolygon(side, x, y, radius + 0.035))
                love.graphics.setColor(1, 1, 1, highlight)
                love.graphics.setLineWidth(math.max(1, size * 0.016))
                love.graphics.polygon("line", pipPolygon(side, x, y, radius + 0.013))
            end
            love.graphics.setColor(0, 0, 0)
            love.graphics.polygon("fill", pipPolygon(side, x, y, radius))
        end
    end

    love.graphics.setColor(0, 0, 0)
    love.graphics.setLineWidth(math.max(1, size * 0.022))
    for _, side in ipairs(visible) do
        love.graphics.polygon("line", side.polygon)
    end
    love.graphics.pop()
end

function love.load()
    love.window.setTitle("Dice Game")
    love.graphics.setBackgroundColor(252 / 255, 229 / 255, 205 / 255)
end

function love.mousepressed(x, y, button, isTouch)
    if button == 1 and not isTouch then
        tryRoll(x, y)
    end
end

function love.touchpressed(_, x, y)
    tryRoll(x, y)
end

function love.update(dt)
    if not roll then
        return
    end

    roll.elapsed = roll.elapsed + dt
    if roll.elapsed >= ZOOM_END and not roll.particles then
        roll.particles = makeBurst()
    end
    if roll.elapsed >= LAND_TIME and not roll.landed then
        face = roll.result
        roll.landed = true
    end
    if roll.elapsed >= ROLL_END then
        roll = nil
    end
end

function love.draw()
    local centerX, centerY, size = layout()
    local scale, shakeX, shakeY = cameraPose()

    -- Camera and die use separate stacks. Screen-space HUD can be drawn after pop.
    love.graphics.push("all")
    love.graphics.translate(centerX + shakeX, centerY + shakeY)
    love.graphics.scale(scale, scale)
    local offset, pitch, yaw = diePose(size)
    drawShadow(size, offset)
    drawDie(size, offset, pitch, yaw)
    drawBurst(size)
    love.graphics.pop()
end

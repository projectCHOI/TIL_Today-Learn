local ZOOM_END = 0.3
local LAND_TIME = 0.25
local SHAKE_END = 0.30
local CAMERA_END = 0.5
local PARTICLE_LIFE = 0.35
local ROLL_END = 0.70
local PEAK_ZOOM = 1.35
local PARTICLE_COUNT = 24

local pipLayouts = {
    {{0, 0}},
    {{-1, -1}, {1, 1}},
    {{-1, -1}, {0, 0}, {1, 1}},
    {{-1, -1}, {1, -1}, {-1, 1}, {1, 1}},
    {{-1, -1}, {1, -1}, {0, 0}, {-1, 1}, {1, 1}},
    {{-1, -1}, {1, -1}, {-1, 0}, {1, 0}, {-1, 1}, {1, 1}},
}

local face = 1
local roll

local function layout()
    local width, height = love.graphics.getDimensions()
    return width / 2, height / 2, math.min(260, math.min(width, height) * 0.33)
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
    if not roll or roll.elapsed < ZOOM_END or roll.elapsed >= LAND_TIME then
        return 0, 0
    end

    local flightTime = LAND_TIME - ZOOM_END
    local time = roll.elapsed - ZOOM_END
    -- Constant acceleration returns the die to its starting height at landing.
    local launchVelocity = -4 * (size * 0.34) / flightTime
    local gravity = -2 * launchVelocity / flightTime
    local offset = launchVelocity * time + 0.5 * gravity * time^2
    return offset, 2 * math.pi * easeOutCubic(time / flightTime)
end

local function dieContains(screenX, screenY)
    local centerX, centerY, size = layout()
    local scale, shakeX, shakeY = cameraPose()
    local offset, angle = diePose(size)

    -- Undo the camera first, then the die's translation and rotation.
    local x = (screenX - centerX - shakeX) / scale
    local y = (screenY - centerY - shakeY) / scale - offset
    local cosAngle, sinAngle = math.cos(angle), math.sin(angle)
    local localX = x * cosAngle + y * sinAngle
    local localY = -x * sinAngle + y * cosAngle
    return math.abs(localX) <= size / 2 and math.abs(localY) <= size / 2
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

local function drawDie(size)
    local offset, rotation = diePose(size)
    love.graphics.push("all")
    love.graphics.translate(0, offset)
    love.graphics.rotate(rotation)

    local half = size / 2
    love.graphics.setColor(164 / 255, 1, 244 / 255)
    love.graphics.rectangle("fill", -half, -half, size, size)
    love.graphics.setColor(0, 0, 0)
    love.graphics.setLineWidth(math.max(1, size * 0.022))
    love.graphics.rectangle("line", -half, -half, size, size)

    local highlight = 0
    local pulse = 1
    if roll and roll.landed then
        local progress = (roll.elapsed - LAND_TIME) / (ROLL_END - LAND_TIME)
        highlight = (1 - progress)^2
        pulse = 1 + 0.30 * highlight * math.sin(3 * math.pi * progress)^2
    end

    for _, pip in ipairs(pipLayouts[face]) do
        local x, y = pip[1] * size * 0.24, pip[2] * size * 0.24
        local radius = size * 0.073 * pulse
        if highlight > 0 then
            for ring = 3, 1, -1 do
                love.graphics.setColor(1, 1, 1, highlight * (0.30 - ring * 0.055))
                love.graphics.circle("fill", x, y, radius + size * 0.020 * ring)
            end
            love.graphics.setColor(1, 1, 1, highlight)
            love.graphics.setLineWidth(math.max(1, size * 0.016))
            love.graphics.circle("line", x, y, radius + size * 0.012)
        end
        love.graphics.setColor(0, 0, 0)
        love.graphics.circle("fill", x, y, radius)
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
    drawDie(size)
    drawBurst(size)
    love.graphics.pop()
end

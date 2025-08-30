Object = require 'libraries/classic/classic'
Input = require 'libraries/input/input'
Timer = require 'libraries/hump/timer'
WF = require 'libraries/windfield/windfield'

function love.run()
    if love.math then love.math.setRandomSeed(os.time()) end
    if love.load then love.load(arg) end
    if love.timer then love.timer.step() end
    
    local dt = 0
    local fixed_dt = 1/60
    local accumulator = 0
    
    while true do
        if love.event then
            love.event.pump()
            for name, a,b,c,d,e,f in love.event.poll() do
                if name == 'quit' then
                    if not love.quit or not love.quit() then
                        return a
                    end
                end
                love.handlers[name](a,b,c,d,e,f)
            end
        end

        if love.timer then
            love.timer.step()
            dt = love.timer.getDelta()
        end

        accumulator = accumulator + dt
        while accumulator >= fixed_dt do
            if love.update then love.update(fixed_dt) end
            accumulator = accumulator - fixed_dt
        end

        if love.graphics and love.graphics.isActive() then
            love.graphics.clear(love.graphics.getBackgroundColor())
            love.graphics.origin()
            if love.draw then love.draw() end
            love.graphics.present()
        end
        
        if love.timer then love.timer.sleep(0.001) end
    end
end

function love.load()
    local object_files = {}
    recursiveEnumerate('objects', object_files)
    requireFiles(object_files)

    input = Input()
    input:bind('w', 'up')
    input:bind('up', 'up')
    input:bind('s', 'down')
    input:bind('down', 'down')
    input:bind('a', 'left')
    input:bind('left', 'left')
    input:bind('d', 'right')
    input:bind('right', 'right')
    input:bind('mouse1', 'pulse_increase')
    input:bind('mouse2', 'pulse_decrease')
    input:bind('space', 'jump')
    input:bind('lshift', 'shift')

    world = WF.newWorld(0, 400)
    world:setQueryDebugDrawing(true)
    world:addCollisionClass('Platform')
    world:addCollisionClass('Player')
    world:addCollisionClass('PlatformLeft')
    world:addCollisionClass('PlatformRight')
    player = world:newRectangleCollider(400 - 50/2, 0, 40, 40)
    player:setCollisionClass('Player')
    platform = world:newRectangleCollider(0, 350, 800, 20)
    platformLeft = world:newRectangleCollider(0, 0, 20, 600)
    platformRight = world:newRectangleCollider(780, 0, 20, 600)
    platform:setType('static')
    platformLeft:setType('static')
    platformRight:setType('static')
    platform:setCollisionClass('Platform')
    platformLeft:setCollisionClass('PlatformLeft')
    platformRight:setCollisionClass('PlatformRight')
    
    dashDistance = 100       -- exact units to move during a dash
    dashDuration = 0.18      -- how long the dash lasts (seconds)
    dashCooldown = 0.5       -- seconds between allowed dashes
    dashTimer = 0            -- cooldown timer
    dashActive = false       -- whether a dash is currently running
    dashTimeLeft = 0         -- remaining time for the active dash
    dashDirection = 0        -- -1 for left, 1 for right
    friction = 0.7
    playerSpeed = 200
end

function love.draw()
    world:draw()
end

function love.update(dt)
    world:update(dt)

    vx, vy = player:getLinearVelocity()

    if dashTimer and dashTimer > 0 then
        dashTimer = math.max(0, dashTimer - dt)
    end

    if player:enter("Platform") then
        grounded = true
    elseif player:exit("Platform") then
        grounded = false
    end

    if input:pressed('shift') and dashTimer == 0 then
        dashActive = true
        dashTimeLeft = dashDuration
        dashTimer = dashCooldown
        local dashSpeed = dashDistance / dashDuration

        if input:down('left') then
            dashDirection = -1
            player:setLinearVelocity(dashDirection * dashSpeed, vy)
        elseif input:down('right') then
            dashDirection = 1
            player:setLinearVelocity(dashDirection * dashSpeed, vy)
        end
    end

    if dashActive then
        dashTimeLeft = dashTimeLeft - dt
        local dashSpeed = dashDistance / dashDuration
        player:setLinearVelocity(dashDirection * dashSpeed, vy)

        if dashTimeLeft <= 0 then
            dashActive = false
            applyHorizontalFriction()
        end
    else
        if input:down('left') then
            player:setLinearVelocity(-playerSpeed, vy)
        elseif input:down('right') then
            player:setLinearVelocity(playerSpeed, vy)
        else
            applyHorizontalFriction()
        end
    end

    -- Jump
    if input:pressed('jump') and grounded then
        player:applyLinearImpulse(0, -800)
    end
end

function applyHorizontalFriction()
    -- new velocity x (horizontal velocity - hv) of a player, calculated by current vx multiplied by friction
    local nvx = vx * friction

    -- we check if absolute value is less than 6 then we set our nvx to 0, otherwise we set our player velocity to nvx
    -- (absolute means that if the number is negative we will take it's positive value)
    if math.abs(nvx) < 6 then nvx = 0 end
    player:setLinearVelocity(nvx, vy)
end

function recursiveEnumerate(folder, file_list)
    local items = love.filesystem.getDirectoryItems(folder)
    for _, item in ipairs(items) do
        local file = folder .. '/' .. item
        if love.filesystem.getInfo(file) then
            table.insert(file_list, file)
        elseif love.filesystem.isDirectory(file) then
            recursiveEnumerate(file, file_list)
        end
    end
end

function requireFiles(files)
    for _, file in ipairs(files) do
        local file = file:sub(1, -5)
        require(file)
    end
end
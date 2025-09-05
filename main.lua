Object = require 'libraries/classic/classic'
Input = require 'libraries/input/input'
Timer = require 'libraries/hump/timer'
WF = require 'libraries/windfield/windfield'
Camera = require 'libraries/hump/camera'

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
    input:bind('w', 'jump')
    input:bind('lshift', 'shift')
    input:bind('rshift', 'shift')
    input:bind('r', 'restart')

    world = WF.newWorld(0, 1000)
    camera = Camera()
    world:setQueryDebugDrawing(true)
    world:addCollisionClass('Platform')
    world:addCollisionClass('Player')
    world:addCollisionClass('PlatformLeft')
    world:addCollisionClass('PlatformRight')
    player = world:newBSGRectangleCollider(100, 100, 40, 80, 14)
    player:setCollisionClass('Player')
    player:setFixedRotation(true)
    platform = world:newRectangleCollider(0, 350, 800, 20)
    platformLeft = world:newRectangleCollider(0, 0, 20, 600)
    platformRight = world:newRectangleCollider(780, 0, 20, 600)
    platform:setType('static')
    platformLeft:setType('static')
    platformRight:setType('static')
    platform:setCollisionClass('Platform')
    platformLeft:setCollisionClass('PlatformLeft')
    platformRight:setCollisionClass('PlatformRight')
    
    dashDistance = 100
    dashDuration = 0.18
    dashActive = false
    dashTimeLeft = 0
    dashSpeed = dashDistance / dashDuration
    friction = 0.7
    playerSpeed = 200
    playerDirection = 0
    postDashDelay = 0.3
    postDashTimer = 0
    continuing = false
    jumpHeight = -600
end

function love.draw()
    camera:attach()
        world:draw()
    camera:detach()
end

function love.update(dt)
    world:update(dt)

    vx, vy = player:getLinearVelocity()
    x, y = player:getWorldCenter()

    if player:enter("Platform") then
        grounded = true
    elseif player:exit("Platform") then
        grounded = false
    end

    if input:down('left') then playerDirection = -1
    elseif input:down('right') then playerDirection = 1
    else playerDirection = 0 end

    if dashActive then
        player:setLinearVelocity(dashSpeed * playerDirection, vy)
    elseif continuing then
        player:setLinearVelocity(playerSpeed * 2 * playerDirection, vy)
    elseif playerDirection ~= 0 then
        player:setLinearVelocity(playerSpeed * playerDirection, vy)
    else
        applyHorizontalFriction()
    end

    if input:pressed('shift') and not dashActive and playerDirection ~= 0 then
        enableDash()
    end

    if dashActive then
        dashTimeLeft = dashTimeLeft - dt
        player:setLinearVelocity(dashSpeed * playerDirection, vy)
        if dashTimeLeft <= 0 then
            dashActive = false
            postDashTimer = postDashDelay
        end
    end

    if postDashTimer > 0 then
        postDashTimer = postDashTimer - dt
        if postDashTimer <= 0 then
            if input:down('shift') and playerDirection ~= 0 then
                continuing = true
            else
                applyHorizontalFriction()
            end
        end
    end

    if continuing and not input:down('shift') then
        continuing = false
        applyHorizontalFriction()
    end

    -- variable jump height
    if input:down('jump') and grounded then
        player:setLinearVelocity(0, jumpHeight)
    else
        if input:released('jump') then
            player:setLinearVelocity(0, vy * 0.4)
        end
    end

    -- Restart
    if input:pressed("restart") then
        player:setPosition(400, 0)
        dashActive = false
        dashTimeLeft = 0
        postDashPending = false
        postDashTimeLeft = 0
        continueDashActive = false
        player:setLinearVelocity(0, 0)
    end

    camera:lookAt(x, y)
end

function applyHorizontalFriction()
    -- new velocity x (horizontal velocity - hv) of a player, calculated by current vx multiplied by friction
    local nvx = vx * friction

    -- we check if absolute value is less than 6 then we set our nvx to 0, otherwise we set our player velocity to nvx
    -- (absolute means that if the number is negative we will take it's positive value)
    if math.abs(nvx) < 6 then nvx = 0 end
    player:setLinearVelocity(nvx, vy)
end

function enableDash()
    dashActive = true
    dashTimeLeft = dashDuration
    postDashPending = false
    postDashTimeLeft = 0
    continueDashActive = false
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
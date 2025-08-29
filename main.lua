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

    world = WF.newWorld(0, 400)
    world:setQueryDebugDrawing(true)
    player = world:newRectangleCollider(400 - 50/2, 0, 40, 40)
    platform = world:newRectangleCollider(300, 350, 200, 20)
    platform:setType('static')  
end

function love.draw()
    world:draw()
end

function love.update(dt)
    world:update(dt)

    local vx, vy = player:getLinearVelocity()
    local speed = 200
    local friction = 0.7

    if input:pressed('jump') then
        player:applyLinearImpulse(0, -800)
    elseif input:down('left') then
        player:setLinearVelocity(-speed, vy)
    elseif input:down('right') then
        player:setLinearVelocity(speed, vy)
    else
        local nvx = vx * friction
        if math.abs(nvx) < 6 then nvx = 0 end
        player:setLinearVelocity(nvx, vy)
    end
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
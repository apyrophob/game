Circle = Object:extend()

function Circle:new(params)
    self.mode = params.mode or 'fill' -- fill/line mode for drawing
    self.x = params.x or 0
    self.y = params.y or 0
    self.radius = params.radius or 0
    self.speed = params.speed or 200 -- default speed for movement
    self.creation_time = love.timer.getTime()
end

function Circle:update(dt, input)
    local speed = self.speed
    if input then
        local move_x, move_y = 0, 0
        if input:down('up') then move_y = move_y - 1 end
        if input:down('down') then move_y = move_y + 1 end
        if input:down('left') then move_x = move_x - 1 end
        if input:down('right') then move_x = move_x + 1 end

        if move_x ~= 0 and move_y ~= 0 then
            local norm = math.sqrt(2)/2
            move_x = move_x * norm
            move_y = move_y * norm
        end

        if move_x ~= 0 or move_y ~= 0 then
            self.x = self.x + move_x * speed * dt
            self.y = self.y + move_y * speed * dt
        end
    end
end

function Circle:draw()
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle(self.mode, self.x, self.y, self.radius)
end
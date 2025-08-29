Circle = Object:extend()

function Circle:new(params)
    self.mode = params.mode or 'fill' -- fill/line mode for drawing
    self.x = params.x or 0
    self.y = params.y or 0
    self.radius = params.radius or 0
    self.speed = params.speed or 200 -- default speed for movement
    self.creation_time = love.timer.getTime()
    self.color = {1, 1, 1}
    -- Pulsing properties (optional)
    self.min_radius = params.min_radius or self.radius
    self.max_radius = params.max_radius or self.radius
    self.pulse_speed = params.pulse_speed or 0
    self.pulse_direction = 1

end

function Circle:pulse(dt)
    if self.pulse_speed > 0 and self.min_radius < self.max_radius then
        self.radius = self.radius + self.pulse_direction * self.pulse_speed * dt
        if self.radius > self.max_radius then
            self.radius = self.max_radius
            self.pulse_direction = -1
        elseif self.radius < self.min_radius then
            self.radius = self.min_radius
            self.pulse_direction = 1
        end
    end
end

function Circle:setColor(r, g, b)
    self.color = {r, g, b}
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
    self:pulse(dt)
end

function Circle:draw()
    love.graphics.setColor(self.color[1], self.color[2], self.color[3])
    love.graphics.circle(self.mode, self.x, self.y, self.radius)
end
local UI = {}

local COLORS = {
    normal   = { 0.20, 0.22, 0.28 },
    hover    = { 0.27, 0.30, 0.38 },
    selected = { 0.25, 0.48, 0.85 },
    disabled = { 0.16, 0.17, 0.20 },
    text     = { 0.95, 0.95, 0.97 },
    track    = { 0.25, 0.27, 0.33 },
    fill     = { 0.25, 0.48, 0.85 },
    knob     = { 0.95, 0.95, 0.97 },
    muted    = { 0.60, 0.63, 0.70 },
}

local function inside(mx, my, x, y, w, h)
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end

local Button = {}
Button.__index = Button

function UI.newButton(label, x, y, w, h, onClick)
    return setmetatable({
        label = label, x = x, y = y, w = w, h = h,
        onClick = onClick, selected = false, enabled = true,
    }, Button)
end

function Button:draw()
    local mx, my = love.mouse.getPosition()
    local color
    if not self.enabled then
        color = COLORS.disabled
    elseif self.selected then
        color = COLORS.selected
    elseif inside(mx, my, self.x, self.y, self.w, self.h) then
        color = COLORS.hover
    else
        color = COLORS.normal
    end
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", self.x, self.y, self.w, self.h, 6, 6)

    love.graphics.setColor(COLORS.text)
    local font = love.graphics.getFont()
    love.graphics.printf(self.label, self.x, self.y + (self.h - font:getHeight()) / 2, self.w, "center")
end

function Button:mousepressed(mx, my, button)
    if button == 1 and self.enabled and inside(mx, my, self.x, self.y, self.w, self.h) then
        self.onClick(self)
        return true
    end
    return false
end

local Slider = {}
Slider.__index = Slider

function UI.newSlider(x, y, w, t, format, onChange)
    return setmetatable({
        x = x, y = y, w = w, t = t,
        format = format, onChange = onChange, dragging = false,
    }, Slider)
end

function Slider:setFromMouse(mx)
    local t = (mx - self.x) / self.w
    t = math.max(0, math.min(1, t))
    if t ~= self.t then
        self.t = t
        self.onChange(t)
    end
end

function Slider:update()
    if self.dragging then self:setFromMouse(love.mouse.getX()) end
end

function Slider:mousepressed(mx, my, button)
    if button == 1 and inside(mx, my, self.x - 8, self.y - 10, self.w + 16, 20) then
        self.dragging = true
        self:setFromMouse(mx)
        return true
    end
    return false
end

function Slider:mousereleased()
    self.dragging = false
end

function Slider:draw()
    love.graphics.setColor(COLORS.text)
    love.graphics.print(self.format(self.t), self.x, self.y - 26)

    love.graphics.setColor(COLORS.track)
    love.graphics.rectangle("fill", self.x, self.y - 3, self.w, 6, 3, 3)
    love.graphics.setColor(COLORS.fill)
    love.graphics.rectangle("fill", self.x, self.y - 3, self.w * self.t, 6, 3, 3)
    love.graphics.setColor(COLORS.knob)
    love.graphics.circle("fill", self.x + self.w * self.t, self.y, 8)
end

local TextBox = {}
TextBox.__index = TextBox

function UI.newTextBox(x, y, w, h, placeholder, onEnter)
    return setmetatable({
        x = x, y = y, w = w, h = h, text = "",
        placeholder = placeholder, onEnter = onEnter, focused = false,
    }, TextBox)
end

function TextBox:draw()
    love.graphics.setColor(self.focused and COLORS.hover or COLORS.normal)
    love.graphics.rectangle("fill", self.x, self.y, self.w, self.h, 6, 6)
    if self.focused then
        love.graphics.setColor(COLORS.selected)
        love.graphics.rectangle("line", self.x, self.y, self.w, self.h, 6, 6)
    end

    local font = love.graphics.getFont()
    local ty = self.y + (self.h - font:getHeight()) / 2

    if self.text == "" and not self.focused then
        love.graphics.setColor(COLORS.muted)
        love.graphics.print(self.placeholder, self.x + 8, ty)
        return
    end

    -- show only the end of the text if it is too long
    local shown = self.text
    while #shown > 0 and font:getWidth(shown) > self.w - 20 do
        shown = shown:sub(2)
    end
    -- blinking cursor
    if self.focused and math.floor(love.timer.getTime() * 2) % 2 == 0 then
        shown = shown .. "|"
    end
    love.graphics.setColor(COLORS.text)
    love.graphics.print(shown, self.x + 8, ty)
end

-- Clicking inside focuses the box, clicking outside unfocuses it
function TextBox:mousepressed(mx, my, button)
    if button ~= 1 then return false end
    self.focused = inside(mx, my, self.x, self.y, self.w, self.h)
    return self.focused
end

-- Accept only digits, spaces, commas, minus and dot
function TextBox:textinput(t)
    if self.focused and t:match("^[%d%s,%-%.]$") then
        self.text = self.text .. t
    end
end

function TextBox:keypressed(key)
    if not self.focused then return false end
    if key == "backspace" then
        self.text = self.text:sub(1, -2)
    elseif key == "return" or key == "kpenter" then
        if self.onEnter then self.onEnter(self.text) end
    elseif key == "escape" then
        self.focused = false
    end
    return true
end

return UI
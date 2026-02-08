--[[
    Linoria Library

    This library is based on:
    - Original by violin-suzutsuki
    - Modified by wally
]]

local repo = 'https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/'

-- Library Core
local Library = { Toggles = {}, Options = {}, Themes = {}, Unloaded = false }
Library.__index = Library

local RunService = game:GetService('RunService')
local UserInputService = game:GetService('UserInputService')
local TweenService = game:GetService('TweenService')
local Players = game:GetService('Players')
local HttpService = game:GetService('HttpService')
local CoreGui = game:GetService('CoreGui')
local TextService = game:GetService('TextService')

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- Utility Functions
local function Create(class, properties)
    local object = Instance.new(class)
    
    for property, value in pairs(properties) do
        object[property] = value
    end
    
    return object
end

local function Round(num, places)
    if not places then
        return math.floor(num + 0.5)
    end
    
    local multiplier = 10 ^ places
    return math.floor(num * multiplier + 0.5) / multiplier
end

local function Tween(Object, Info, Properties, Callback)
    local Tween = TweenService:Create(Object, Info, Properties)
    Tween:Play()
    
    if Callback then
        Tween.Completed:Connect(Callback)
    end
    
    return Tween
end

-- Color Functions
local function Color3ToHex(color)
    return string.format('%02X%02X%02X', math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
end

local function HexToColor3(hex)
    hex = hex:gsub('#', '')
    return Color3.fromRGB(
        tonumber(hex:sub(1, 2), 16),
        tonumber(hex:sub(3, 4), 16),
        tonumber(hex:sub(5, 6), 16)
    )
end

-- Dragging Functionality
local function MakeDraggable(Frame, DragPoint)
    local Dragging = false
    local DragInput, DragStart, StartPos
    
    Frame.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 then
            Dragging = true
            DragStart = Input.Position
            StartPos = Frame.Position
            
            Input.Changed:Connect(function()
                if Input.UserInputState == Enum.UserInputState.End then
                    Dragging = false
                end
            end)
        end
    end)
    
    Frame.InputChanged:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseMovement then
            DragInput = Input
        end
    end)
    
    UserInputService.InputChanged:Connect(function(Input)
        if Input == DragInput and Dragging then
            local Delta = Input.Position - DragStart
            Frame.Position = UDim2.new(
                StartPos.X.Scale,
                StartPos.X.Offset + Delta.X,
                StartPos.Y.Scale,
                StartPos.Y.Offset + Delta.Y
            )
        end
    end)
end

-- Keybind Handling
local KeybindNames = {}
for _, Enum in pairs(Enum.KeyCode:GetEnumItems()) do
    KeybindNames[Enum.Value] = Enum.Name
end

local function ValidateKey(Key)
    if KeybindNames[Key] then
        return Key
    end
    
    if typeof(Key) == 'string' then
        local Lower = Key:lower()
        
        if Lower == 'mousebutton1' then
            return Enum.UserInputType.MouseButton1
        elseif Lower == 'mousebutton2' then
            return Enum.UserInputType.MouseButton2
        elseif Lower == 'mousebutton3' then
            return Enum.UserInputType.MouseButton3
        end
        
        for _, Enum in pairs(Enum.KeyCode:GetEnumItems()) do
            if Enum.Name:lower() == Lower then
                return Enum.Value
            end
        end
    end
    
    return nil
end

-- Widget Classes
local Widget = {}
Widget.__index = Widget

function Widget:SetValue() end
function Widget:Update() end

-- Toggle Widget
local Toggle = setmetatable({}, Widget)
Toggle.__index = Toggle

function Toggle:New(Cfg)
    local self = setmetatable({
        Type = 'Toggle',
        Title = Cfg.Text or 'Toggle',
        Callback = Cfg.Callback or function() end,
        Flag = Cfg.Flag,
        Value = Cfg.Default or false,
        Location = Cfg.Location,
        Parent = Cfg.Parent,
        Locked = Cfg.Locked or false,
        Conditional = Cfg.Conditional,
        Location = Cfg.Location
    }, Toggle)
    
    Library.Toggles[self.Flag] = self
    
    if Cfg.Location then
        Cfg.Location[self.Flag] = self
    end
    
    self:Build()
    self:SetValue(self.Value)
    
    return self
end

function Toggle:Build()
    self.Container = Create('Frame', {
        Name = 'Toggle',
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = self.LayoutOrder or 1
    })
    
    self.TitleLabel = Create('TextLabel', {
        Name = 'Title',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 5, 0, 0),
        Size = UDim2.new(1, -35, 1, 0),
        Font = Enum.Font.Gotham,
        Text = self.Title,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    self.Button = Create('TextButton', {
        Name = 'Button',
        Parent = self.Container,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.5,
        BorderColor3 = Color3.fromRGB(27, 42, 53),
        Position = UDim2.new(1, -5, 0.5, 0),
        Size = UDim2.new(0, 20, 0, 20),
        AutoButtonColor = false,
        Font = Enum.Font.SourceSans,
        Text = '',
        TextColor3 = Color3.fromRGB(0, 0, 0),
        TextSize = 14
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Button
    })
    
    self.ToggleDot = Create('Frame', {
        Name = 'ToggleDot',
        Parent = self.Button,
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0,
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, 10, 0, 10)
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.ToggleDot
    })
    
    self.Button.MouseButton1Click:Connect(function()
        if not self.Locked then
            self:SetValue(not self.Value)
        end
    end)
end

function Toggle:SetValue(Value, CallCallback)
    if self.Conditional and not self.Conditional() then
        return
    end
    
    self.Value = Value
    
    Tween(self.ToggleDot, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Value and UDim2.new(0, 10, 0, 10) or UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = Value and Color3.fromRGB(80, 245, 245) or Color3.fromRGB(255, 255, 255)
    })
    
    Tween(self.Button, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundColor3 = Value and Color3.fromRGB(80, 245, 245) or Color3.fromRGB(0, 0, 0)
    })
    
    if CallCallback ~= false then
        self.Callback(Value)
    end
    
    Library:UpdateConfig()
end

function Toggle:OnChanged(Callback)
    self.Changed = Callback
    return self
end

function Toggle:Update()
    if self.Changed then
        self.Changed(self.Value)
    end
end

-- Slider Widget
local Slider = setmetatable({}, Widget)
Slider.__index = Slider

function Slider:New(Cfg)
    local self = setmetatable({
        Type = 'Slider',
        Title = Cfg.Text or 'Slider',
        Callback = Cfg.Callback or function() end,
        Flag = Cfg.Flag,
        Value = Cfg.Default or Cfg.Min,
        Min = Cfg.Min or 0,
        Max = Cfg.Max or 100,
        Rounding = Cfg.Rounding or 0,
        Suffix = Cfg.Suffix or '',
        Compact = Cfg.Compact or false,
        HideMax = Cfg.HideMax or false,
        Parent = Cfg.Parent,
        Location = Cfg.Location
    }, Slider)
    
    Library.Options[self.Flag] = self
    
    if Cfg.Location then
        Cfg.Location[self.Flag] = self
    end
    
    self:Build()
    self:SetValue(self.Value)
    
    return self
end

function Slider:Build()
    local Height = self.Compact and 25 or 35
    
    self.Container = Create('Frame', {
        Name = 'Slider',
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, Height),
        LayoutOrder = self.LayoutOrder or 1
    })
    
    if not self.Compact then
        self.TitleLabel = Create('TextLabel', {
            Name = 'Title',
            Parent = self.Container,
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 5, 0, 0),
            Size = UDim2.new(1, -10, 0, 15),
            Font = Enum.Font.Gotham,
            Text = self.Title,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left
        })
    end
    
    self.SliderBack = Create('Frame', {
        Name = 'SliderBack',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 5, self.Compact and 0.5 or 1, -15),
        Size = UDim2.new(1, -10, 0, 6),
        AnchorPoint = Vector2.new(0, self.Compact and 0.5 or 1)
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(1, 0),
        Parent = self.SliderBack
    })
    
    self.SliderFill = Create('Frame', {
        Name = 'SliderFill',
        Parent = self.SliderBack,
        BackgroundColor3 = Color3.fromRGB(80, 245, 245),
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0)
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(1, 0),
        Parent = self.SliderFill
    })
    
    self.ValueLabel = Create('TextLabel', {
        Name = 'Value',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -5, self.Compact and 0.5 or 1, -15),
        Size = UDim2.new(0, 50, 0, 15),
        AnchorPoint = Vector2.new(1, self.Compact and 0.5 or 1),
        Font = Enum.Font.Gotham,
        Text = '',
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right
    })
    
    -- Dragging logic
    local Dragging = false
    
    local function Update(Input)
        local Pos = UDim2.fromScale(
            math.clamp((Input.Position.X - self.SliderBack.AbsolutePosition.X) / self.SliderBack.AbsoluteSize.X, 0, 1),
            1
        )
        
        self.SliderFill.Size = Pos
        
        local RawValue = self.Min + (self.Max - self.Min) * Pos.X.Scale
        local Value = Round(RawValue, self.Rounding)
        
        self:SetValue(Value)
    end
    
    self.SliderBack.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 then
            Dragging = true
            Update(Input)
        end
    end)
    
    self.SliderBack.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 then
            Dragging = false
        end
    end)
    
    UserInputService.InputChanged:Connect(function(Input)
        if Dragging and Input.UserInputType == Enum.UserInputType.MouseMovement then
            Update(Input)
        end
    end)
end

function Slider:SetValue(Value, CallCallback)
    Value = math.clamp(Round(Value, self.Rounding), self.Min, self.Max)
    self.Value = Value
    
    local Percent = (Value - self.Min) / (self.Max - self.Min)
    self.SliderFill.Size = UDim2.fromScale(Percent, 1)
    
    local DisplayText = self.HideMax and 
        string.format('%s%s', Value, self.Suffix) or
        string.format('%s/%s%s', Value, self.Max, self.Suffix)
    
    self.ValueLabel.Text = DisplayText
    
    if CallCallback ~= false then
        self.Callback(Value)
    end
    
    Library:UpdateConfig()
end

function Slider:OnChanged(Callback)
    self.Changed = Callback
    return self
end

function Slider:Update()
    if self.Changed then
        self.Changed(self.Value)
    end
end

-- Dropdown Widget
local Dropdown = setmetatable({}, Widget)
Dropdown.__index = Dropdown

function Dropdown:New(Cfg)
    local self = setmetatable({
        Type = 'Dropdown',
        Title = Cfg.Text or 'Dropdown',
        Callback = Cfg.Callback or function() end,
        Flag = Cfg.Flag,
        Values = Cfg.Values or {},
        Value = Cfg.Default or 1,
        Multi = Cfg.Multi or false,
        SpecialType = Cfg.SpecialType,
        Parent = Cfg.Parent,
        Location = Cfg.Location
    }, Dropdown)
    
    Library.Options[self.Flag] = self
    
    if Cfg.Location then
        Cfg.Location[self.Flag] = self
    end
    
    self:Build()
    
    if self.SpecialType == 'Player' then
        self:SetupPlayerDropdown()
    else
        self:SetValue(self.Value)
    end
    
    return self
end

function Dropdown:Build()
    self.Container = Create('Frame', {
        Name = 'Dropdown',
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = self.LayoutOrder or 1
    })
    
    self.TitleLabel = Create('TextLabel', {
        Name = 'Title',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 5, 0, 0),
        Size = UDim2.new(1, -35, 1, 0),
        Font = Enum.Font.Gotham,
        Text = self.Title,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    self.Button = Create('TextButton', {
        Name = 'Button',
        Parent = self.Container,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.5,
        Position = UDim2.new(1, -5, 0.5, 0),
        Size = UDim2.new(0, 20, 0, 20),
        AutoButtonColor = false,
        Font = Enum.Font.SourceSans,
        Text = '▼',
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 14
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Button
    })
    
    self.ValueLabel = Create('TextLabel', {
        Name = 'Value',
        Parent = self.Button,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Enum.Font.Gotham,
        Text = '',
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12
    })
    
    self.Button.MouseButton1Click:Connect(function()
        self:ToggleList()
    end)
    
    self.List = Create('ScrollingFrame', {
        Name = 'List',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        BorderSizePixel = 0,
        Position = UDim2.new(0, 5, 1, 5),
        Size = UDim2.new(1, -10, 0, 0),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Color3.fromRGB(80, 245, 245),
        Visible = false,
        ZIndex = 5
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.List
    })
    
    Create('UIListLayout', {
        Parent = self.List,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 1)
    })
end

function Dropdown:SetupPlayerDropdown()
    local function UpdatePlayers()
        local PlayersList = {}
        for _, Player in pairs(Players:GetPlayers()) do
            if Player ~= LocalPlayer then
                table.insert(PlayersList, Player.Name)
            end
        end
        self.Values = PlayersList
        self:RefreshList()
    end
    
    UpdatePlayers()
    Players.PlayerAdded:Connect(UpdatePlayers)
    Players.PlayerRemoving:Connect(UpdatePlayers)
end

function Dropdown:RefreshList()
    for _, Child in pairs(self.List:GetChildren()) do
        if Child:IsA('TextButton') then
            Child:Destroy()
        end
    end
    
    local TotalHeight = 0
    
    for Index, Value in pairs(self.Values) do
        local OptionButton = Create('TextButton', {
            Name = Value,
            Parent = self.List,
            BackgroundColor3 = Color3.fromRGB(40, 40, 40),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 25),
            Font = Enum.Font.Gotham,
            Text = Value,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextSize = 12,
            AutoButtonColor = false,
            ZIndex = 6
        })
        
        Create('UICorner', {
            CornerRadius = UDim.new(0, 4),
            Parent = OptionButton
        })
        
        OptionButton.MouseButton1Click:Connect(function()
            if self.Multi then
                -- Handle multi-select
            else
                self:SetValue(Index)
                self:ToggleList()
            end
        end)
        
        TotalHeight = TotalHeight + 26
    end
    
    self.List.CanvasSize = UDim2.new(0, 0, 0, TotalHeight)
end

function Dropdown:ToggleList()
    self.List.Visible = not self.List.Visible
    
    if self.List.Visible then
        Tween(self.List, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, -10, 0, math.min(150, self.List.CanvasSize.Y.Offset))
        })
    else
        Tween(self.List, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, -10, 0, 0)
        })
    end
end

function Dropdown:SetValue(Value, CallCallback)
    if self.Multi then
        -- Handle multi-select
    else
        if typeof(Value) == 'number' then
            self.Value = Value
            self.ValueLabel.Text = self.Values[Value] or ''
        elseif typeof(Value) == 'string' then
            for Index, Val in pairs(self.Values) do
                if Val == Value then
                    self.Value = Index
                    self.ValueLabel.Text = Value
                    break
                end
            end
        end
    end
    
    if CallCallback ~= false then
        if self.Multi then
            self.Callback(self.Value)
        else
            self.Callback(self.Values[self.Value] or self.Value)
        end
    end
    
    Library:UpdateConfig()
end

function Dropdown:OnChanged(Callback)
    self.Changed = Callback
    return self
end

function Dropdown:Update()
    if self.Changed then
        if self.Multi then
            self.Changed(self.Value)
        else
            self.Changed(self.Values[self.Value] or self.Value)
        end
    end
end

-- Textbox Widget
local Textbox = setmetatable({}, Widget)
Textbox.__index = Textbox

function Textbox:New(Cfg)
    local self = setmetatable({
        Type = 'Textbox',
        Title = Cfg.Text or 'Textbox',
        Callback = Cfg.Callback or function() end,
        Flag = Cfg.Flag,
        Value = Cfg.Default or '',
        Numeric = Cfg.Numeric or false,
        Finished = Cfg.Finished or false,
        Placeholder = Cfg.Placeholder or '',
        Parent = Cfg.Parent,
        Location = Cfg.Location
    }, Textbox)
    
    Library.Options[self.Flag] = self
    
    if Cfg.Location then
        Cfg.Location[self.Flag] = self
    end
    
    self:Build()
    
    return self
end

function Textbox:Build()
    self.Container = Create('Frame', {
        Name = 'Textbox',
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = self.LayoutOrder or 1
    })
    
    self.TitleLabel = Create('TextLabel', {
        Name = 'Title',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 5, 0, 0),
        Size = UDim2.new(1, -10, 0, 15),
        Font = Enum.Font.Gotham,
        Text = self.Title,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    self.Input = Create('TextBox', {
        Name = 'Input',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 5, 1, -20),
        Size = UDim2.new(1, -10, 0, 20),
        Font = Enum.Font.Gotham,
        PlaceholderText = self.Placeholder,
        Text = self.Value,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Input
    })
    
    Create('UIPadding', {
        Parent = self.Input,
        PaddingLeft = UDim.new(0, 5),
        PaddingRight = UDim.new(0, 5)
    })
    
    if self.Finished then
        self.Input.FocusLost:Connect(function(EnterPressed)
            if EnterPressed then
                self:SetValue(self.Input.Text)
            end
        end)
    else
        self.Input:GetPropertyChangedSignal('Text'):Connect(function()
            self:SetValue(self.Input.Text)
        end)
    end
    
    self.Input.Focused:Connect(function()
        Tween(self.Input, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.3
        })
    end)
    
    self.Input.FocusLost:Connect(function()
        Tween(self.Input, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.5
        })
    end)
end

function Textbox:SetValue(Value, CallCallback)
    if self.Numeric then
        Value = tonumber(Value) or 0
    end
    
    self.Value = Value
    self.Input.Text = tostring(Value)
    
    if CallCallback ~= false then
        self.Callback(Value)
    end
    
    Library:UpdateConfig()
end

function Textbox:OnChanged(Callback)
    self.Changed = Callback
    return self
end

function Textbox:Update()
    if self.Changed then
        self.Changed(self.Value)
    end
end

-- Button Widget
local Button = setmetatable({}, Widget)
Button.__index = Button

function Button:New(Cfg)
    local self = setmetatable({
        Type = 'Button',
        Title = Cfg.Text or 'Button',
        Callback = Cfg.Func or function() end,
        DoubleClick = Cfg.DoubleClick or false,
        Tooltip = Cfg.Tooltip,
        Parent = Cfg.Parent,
        Location = Cfg.Location
    }, Button)
    
    self:Build()
    
    return self
end

function Button:Build()
    self.Container = Create('TextButton', {
        Name = 'Button',
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -10, 0, 25),
        Position = UDim2.new(0, 5, 0, 0),
        Font = Enum.Font.Gotham,
        Text = self.Title,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        AutoButtonColor = false,
        LayoutOrder = self.LayoutOrder or 1
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Container
    })
    
    local LastClick = 0
    self.Container.MouseButton1Click:Connect(function()
        local Now = tick()
        
        if not self.DoubleClick or (Now - LastClick < 0.5) then
            self.Callback()
        end
        
        LastClick = Now
    end)
    
    self.Container.MouseEnter:Connect(function()
        Tween(self.Container, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.3
        })
    end)
    
    self.Container.MouseLeave:Connect(function()
        Tween(self.Container, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.5
        })
    end)
end

function Button:AddButton(Cfg)
    return Button:New(Cfg)
end

-- Label Widget
local Label = setmetatable({}, Widget)
Label.__index = Label

function Label:New(Cfg)
    local self = setmetatable({
        Type = 'Label',
        Text = Cfg.Text or 'Label',
        DoesWrap = Cfg.DoesWrap or false,
        Parent = Cfg.Parent
    }, Label)
    
    self:Build()
    
    return self
end

function Label:Build()
    self.Container = Create('TextLabel', {
        Name = 'Label',
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -10, 0, self.DoesWrap and 40 or 20),
        Position = UDim2.new(0, 5, 0, 0),
        Font = Enum.Font.Gotham,
        Text = self.Text,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextWrapped = self.DoesWrap,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = self.LayoutOrder or 1
    })
end

function Label:SetText(Text)
    self.Container.Text = Text
end

function Label:AddColorPicker(Cfg)
    local ColorPicker = ColorPicker:New(Cfg)
    ColorPicker.Parent = self.Parent
    return ColorPicker
end

function Label:AddKeyPicker(Cfg)
    local KeyPicker = KeyPicker:New(Cfg)
    KeyPicker.Parent = self.Parent
    return KeyPicker
end

-- ColorPicker Widget
local ColorPicker = setmetatable({}, Widget)
ColorPicker.__index = ColorPicker

function ColorPicker:New(Cfg)
    local self = setmetatable({
        Type = 'ColorPicker',
        Title = Cfg.Title or 'Color Picker',
        Callback = Cfg.Callback or function() end,
        Flag = Cfg.Flag,
        Value = Cfg.Default or Color3.new(1, 1, 1),
        Transparency = Cfg.Transparency or 0,
        Parent = Cfg.Parent,
        Location = Cfg.Location
    }, ColorPicker)
    
    Library.Options[self.Flag] = self
    
    if Cfg.Location then
        Cfg.Location[self.Flag] = self
    end
    
    self:Build()
    
    return self
end

function ColorPicker:Build()
    self.Container = Create('Frame', {
        Name = 'ColorPicker',
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = self.LayoutOrder or 1
    })
    
    self.Preview = Create('TextButton', {
        Name = 'Preview',
        Parent = self.Container,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = self.Value,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -5, 0.5, 0),
        Size = UDim2.new(0, 20, 0, 20),
        AutoButtonColor = false,
        Text = ''
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Preview
    })
    
    self.Preview.MouseButton1Click:Connect(function()
        self:ShowPicker()
    end)
end

function ColorPicker:ShowPicker()
    -- Color picker implementation would go here
    -- This is a simplified version
end

function ColorPicker:SetValue(Value, CallCallback)
    self.Value = Value
    self.Preview.BackgroundColor3 = Value
    
    if CallCallback ~= false then
        self.Callback(Value)
    end
    
    Library:UpdateConfig()
end

function ColorPicker:OnChanged(Callback)
    self.Changed = Callback
    return self
end

function ColorPicker:Update()
    if self.Changed then
        self.Changed(self.Value)
    end
end

-- KeyPicker Widget
local KeyPicker = setmetatable({}, Widget)
KeyPicker.__index = KeyPicker

function KeyPicker:New(Cfg)
    local self = setmetatable({
        Type = 'KeyPicker',
        Title = Cfg.Text or 'Key Picker',
        Callback = Cfg.Callback or function() end,
        ChangedCallback = Cfg.ChangedCallback or function() end,
        Flag = Cfg.Flag,
        Value = Cfg.Default or 'None',
        Mode = Cfg.Mode or 'Toggle',
        SyncToggleState = Cfg.SyncToggleState or false,
        NoUI = Cfg.NoUI or false,
        Parent = Cfg.Parent,
        Location = Cfg.Location
    }, KeyPicker)
    
    Library.Options[self.Flag] = self
    
    if Cfg.Location then
        Cfg.Location[self.Flag] = self
    end
    
    if not self.NoUI then
        self:Build()
    end
    
    self:SetValue({self.Value, self.Mode})
    
    return self
end

function KeyPicker:Build()
    self.Container = Create('Frame', {
        Name = 'KeyPicker',
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = self.LayoutOrder or 1
    })
    
    self.TitleLabel = Create('TextLabel', {
        Name = 'Title',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 5, 0, 0),
        Size = UDim2.new(1, -85, 1, 0),
        Font = Enum.Font.Gotham,
        Text = self.Title,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    self.Button = Create('TextButton', {
        Name = 'Button',
        Parent = self.Container,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.5,
        Position = UDim2.new(1, -5, 0.5, 0),
        Size = UDim2.new(0, 60, 0, 20),
        AutoButtonColor = false,
        Font = Enum.Font.Gotham,
        Text = 'None',
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Button
    })
    
    local Listening = false
    
    self.Button.MouseButton1Click:Connect(function()
        if not Listening then
            Listening = true
            self.Button.Text = '...'
            
            local Connection
            Connection = UserInputService.InputBegan:Connect(function(Input)
                local Key = Input.KeyCode.Name == 'Unknown' and Input.UserInputType.Name or Input.KeyCode.Name
                
                if Key == 'MouseButton1' or Key == 'MouseButton2' or Key == 'MouseButton3' then
                    Key = string.upper(Key)
                end
                
                self:SetValue({Key, self.Mode})
                Listening = false
                Connection:Disconnect()
            end)
        end
    end)
end

function KeyPicker:SetValue(Value, CallCallback)
    local Key, Mode = Value[1], Value[2] or self.Mode
    
    self.Value = Key
    self.Mode = Mode
    
    if self.Button then
        self.Button.Text = Key
    end
    
    if CallCallback ~= false then
        self.ChangedCallback(Key)
    end
    
    Library:UpdateConfig()
end

function KeyPicker:GetState()
    if self.Mode == 'Always' then
        return true
    elseif self.Mode == 'Toggle' then
        -- Toggle logic
        return false
    elseif self.Mode == 'Hold' then
        return UserInputService:IsKeyDown(Enum.KeyCode[self.Value])
    end
    
    return false
end

function KeyPicker:OnClick(Callback)
    self.ClickCallback = Callback
    return self
end

function KeyPicker:OnChanged(Callback)
    self.Changed = Callback
    return self
end

function KeyPicker:Update()
    if self.Changed then
        self.Changed(self.Value)
    end
end

-- Groupbox Class
local Groupbox = {}
Groupbox.__index = Groupbox

function Groupbox:New(Title, Side, Tab)
    local self = setmetatable({
        Title = Title,
        Side = Side,
        Tab = Tab,
        Parent = Tab.Content[Side],
        Widgets = {},
        Size = 0
    }, Groupbox)
    
    self.Container = Create('Frame', {
        Name = Title,
        Parent = self.Parent,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = self.Tab.GroupboxCount[Side] or 1
    })
    
    self.TitleLabel = Create('TextLabel', {
        Name = 'Title',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 25),
        Font = Enum.Font.GothamSemibold,
        Text = Title,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.TitleLabel
    })
    
    self.Content = Create('Frame', {
        Name = 'Content',
        Parent = self.Container,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 30),
        Size = UDim2.new(1, 0, 0, 0)
    })
    
    Create('UIListLayout', {
        Parent = self.Content,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 5)
    })
    
    Create('UIPadding', {
        Parent = self.Content,
        PaddingLeft = UDim.new(0, 5),
        PaddingRight = UDim.new(0, 5),
        PaddingTop = UDim.new(0, 5),
        PaddingBottom = UDim.new(0, 5)
    })
    
    self.Tab.GroupboxCount[Side] = (self.Tab.GroupboxCount[Side] or 0) + 1
    
    return self
end

function Groupbox:AddToggle(Cfg)
    Cfg.Parent = self.Content
    Cfg.LayoutOrder = #self.Widgets + 1
    Cfg.Location = self.Widgets
    
    local Toggle = Toggle:New(Cfg)
    table.insert(self.Widgets, Toggle)
    
    self:Resize()
    return Toggle
end

function Groupbox:AddSlider(Cfg)
    Cfg.Parent = self.Content
    Cfg.LayoutOrder = #self.Widgets + 1
    Cfg.Location = self.Widgets
    
    local Slider = Slider:New(Cfg)
    table.insert(self.Widgets, Slider)
    
    self:Resize()
    return Slider
end

function Groupbox:AddDropdown(Cfg)
    Cfg.Parent = self.Content
    Cfg.LayoutOrder = #self.Widgets + 1
    Cfg.Location = self.Widgets
    
    local Dropdown = Dropdown:New(Cfg)
    table.insert(self.Widgets, Dropdown)
    
    self:Resize()
    return Dropdown
end

function Groupbox:AddTextbox(Cfg)
    Cfg.Parent = self.Content
    Cfg.LayoutOrder = #self.Widgets + 1
    Cfg.Location = self.Widgets
    
    local Textbox = Textbox:New(Cfg)
    table.insert(self.Widgets, Textbox)
    
    self:Resize()
    return Textbox
end

function Groupbox:AddButton(Cfg)
    Cfg.Parent = self.Content
    Cfg.LayoutOrder = #self.Widgets + 1
    Cfg.Location = self.Widgets
    
    local Button = Button:New(Cfg)
    table.insert(self.Widgets, Button)
    
    self:Resize()
    return Button
end

function Groupbox:AddLabel(Cfg)
    Cfg.Parent = self.Content
    Cfg.LayoutOrder = #self.Widgets + 1
    
    local Label = Label:New(Cfg)
    table.insert(self.Widgets, Label)
    
    self:Resize()
    return Label
end

function Groupbox:AddDivider()
    local Divider = Create('Frame', {
        Name = 'Divider',
        Parent = self.Content,
        BackgroundColor3 = Color3.fromRGB(100, 100, 100),
        BackgroundTransparency = 0.7,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 1),
        LayoutOrder = #self.Widgets + 1
    })
    
    table.insert(self.Widgets, {Container = Divider})
    self:Resize()
    
    return {
        Container = Divider
    }
end

function Groupbox:AddDependencyBox()
    -- Simplified dependency box
    local Depbox = {
        Parent = self.Content,
        LayoutOrder = #self.Widgets + 1,
        Widgets = {}
    }
    
    table.insert(self.Widgets, Depbox)
    self:Resize()
    
    return setmetatable(Depbox, {
        __index = function(self, Key)
            if Key == 'AddToggle' then
                return function(Cfg)
                    Cfg.Parent = self.Parent
                    Cfg.LayoutOrder = #self.Widgets + 1
                    Cfg.Location = self.Widgets
                    
                    local Toggle = Toggle:New(Cfg)
                    table.insert(self.Widgets, Toggle)
                    
                    Groupbox.Resize(self)
                    return Toggle
                end
            elseif Key == 'AddSlider' then
                return function(Cfg)
                    Cfg.Parent = self.Parent
                    Cfg.LayoutOrder = #self.Widgets + 1
                    Cfg.Location = self.Widgets
                    
                    local Slider = Slider:New(Cfg)
                    table.insert(self.Widgets, Slider)
                    
                    Groupbox.Resize(self)
                    return Slider
                end
            elseif Key == 'AddDropdown' then
                return function(Cfg)
                    Cfg.Parent = self.Parent
                    Cfg.LayoutOrder = #self.Widgets + 1
                    Cfg.Location = self.Widgets
                    
                    local Dropdown = Dropdown:New(Cfg)
                    table.insert(self.Widgets, Dropdown)
                    
                    Groupbox.Resize(self)
                    return Dropdown
                end
            end
        end
    })
end

function Groupbox:Resize()
    local Height = 30 -- Title height
    for _, Widget in pairs(self.Widgets) do
        if Widget.Container then
            Height = Height + Widget.Container.Size.Y.Offset + 5
        end
    end
    
    self.Container.Size = UDim2.new(1, 0, 0, Height)
    self.Content.Size = UDim2.new(1, 0, 0, Height - 30)
    self.Size = Height
end

-- Tab Class
local Tab = {}
Tab.__index = Tab

function Tab:New(Name, Window)
    local self = setmetatable({
        Name = Name,
        Window = Window,
        GroupboxCount = {Left = 0, Right = 0},
        Groupboxes = {}
    }, Tab)
    
    self.Button = Create('TextButton', {
        Name = Name,
        Parent = Window.Tabs,
        BackgroundColor3 = Color3.fromRGB(40, 40, 40),
        BorderSizePixel = 0,
        Size = UDim2.new(0, 100, 1, 0),
        Position = UDim2.new(0, (#Window.Tabs:GetChildren() - 1) * 100, 0, 0),
        Font = Enum.Font.Gotham,
        Text = Name,
        TextColor3 = Color3.fromRGB(200, 200, 200),
        TextSize = 12,
        AutoButtonColor = false
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Button
    })
    
    self.Content = {
        Left = Create('ScrollingFrame', {
            Name = 'Left',
            Parent = Window.Content,
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BackgroundTransparency = 1,
            Size = UDim2.new(0.5, -5, 1, 0),
            Position = UDim2.new(0, 0, 0, 0),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Color3.fromRGB(80, 245, 245),
            Visible = false
        }),
        Right = Create('ScrollingFrame', {
            Name = 'Right',
            Parent = Window.Content,
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BackgroundTransparency = 1,
            Size = UDim2.new(0.5, -5, 1, 0),
            Position = UDim2.new(0.5, 5, 0, 0),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Color3.fromRGB(80, 245, 245),
            Visible = false
        })
    }
    
    Create('UIListLayout', {
        Parent = self.Content.Left,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 10)
    })
    
    Create('UIListLayout', {
        Parent = self.Content.Right,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 10)
    })
    
    Create('UIPadding', {
        Parent = self.Content.Left,
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10)
    })
    
    Create('UIPadding', {
        Parent = self.Content.Right,
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10)
    })
    
    self.Button.MouseButton1Click:Connect(function()
        self.Window:SelectTab(self)
    end)
    
    return self
end

function Tab:AddLeftGroupbox(Title)
    local Groupbox = Groupbox:New(Title, 'Left', self)
    table.insert(self.Groupboxes, Groupbox)
    return Groupbox
end

function Tab:AddRightGroupbox(Title)
    local Groupbox = Groupbox:New(Title, 'Right', self)
    table.insert(self.Groupboxes, Groupbox)
    return Groupbox
end

function Tab:AddLeftTabbox()
    local Tabbox = {
        Tabs = {},
        Parent = self.Content.Left
    }
    
    return setmetatable(Tabbox, {
        __index = function(self, Key)
            if Key == 'AddTab' then
                return function(Name)
                    local Tab = {
                        Name = Name,
                        Parent = self.Parent,
                        Widgets = {}
                    }
                    
                    table.insert(self.Tabs, Tab)
                    
                    return setmetatable(Tab, {
                        __index = function(tab, method)
                            if method == 'AddToggle' then
                                return function(Cfg)
                                    Cfg.Parent = tab.Parent
                                    local Toggle = Toggle:New(Cfg)
                                    table.insert(tab.Widgets, Toggle)
                                    return Toggle
                                end
                            end
                        end
                    })
                end
            end
        end
    })
end

function Tab:AddRightTabbox()
    local Tabbox = {
        Tabs = {},
        Parent = self.Content.Right
    }
    
    return setmetatable(Tabbox, {
        __index = function(self, Key)
            if Key == 'AddTab' then
                return function(Name)
                    local Tab = {
                        Name = Name,
                        Parent = self.Parent,
                        Widgets = {}
                    }
                    
                    table.insert(self.Tabs, Tab)
                    
                    return setmetatable(Tab, {
                        __index = function(tab, method)
                            if method == 'AddToggle' then
                                return function(Cfg)
                                    Cfg.Parent = tab.Parent
                                    local Toggle = Toggle:New(Cfg)
                                    table.insert(tab.Widgets, Toggle)
                                    return Toggle
                                end
                            end
                        end
                    })
                end
            end
        end
    })
end

-- Window Class
local Window = {}
Window.__index = Window

function Window:New(Cfg)
    local self = setmetatable({
        Title = Cfg.Title or 'Linoria Library',
        Size = Cfg.Size or UDim2.new(0, 500, 0, 400),
        Position = Cfg.Position or UDim2.new(0.5, -250, 0.5, -200),
        Center = Cfg.Center or false,
        AutoShow = Cfg.AutoShow or false,
        TabPadding = Cfg.TabPadding or 8,
        MenuFadeTime = Cfg.MenuFadeTime or 0.2,
        Tabs = {},
        SelectedTab = nil
    }, Window)
    
    self.ScreenGui = Create('ScreenGui', {
        Name = 'LinoriaLib',
        Parent = CoreGui,
        ResetOnSpawn = false,
        DisplayOrder = 999
    })
    
    self.Main = Create('Frame', {
        Name = 'Main',
        Parent = self.ScreenGui,
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        BorderSizePixel = 0,
        Size = self.Size,
        Position = self.Position,
        Visible = self.AutoShow
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Main
    })
    
    Create('UIStroke', {
        Parent = self.Main,
        Color = Color3.fromRGB(60, 60, 60),
        Thickness = 1
    })
    
    -- Title Bar
    self.TitleBar = Create('Frame', {
        Name = 'TitleBar',
        Parent = self.Main,
        BackgroundColor3 = Color3.fromRGB(40, 40, 40),
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 30)
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.TitleBar
    })
    
    self.TitleLabel = Create('TextLabel', {
        Name = 'Title',
        Parent = self.TitleBar,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -60, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        Font = Enum.Font.GothamSemibold,
        Text = self.Title,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    self.CloseButton = Create('TextButton', {
        Name = 'Close',
        Parent = self.TitleBar,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Color3.fromRGB(255, 80, 80),
        BorderSizePixel = 0,
        Position = UDim2.new(1, -5, 0.5, 0),
        Size = UDim2.new(0, 20, 0, 20),
        Font = Enum.Font.Gotham,
        Text = 'X',
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        AutoButtonColor = false
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.CloseButton
    })
    
    self.CloseButton.MouseButton1Click:Connect(function()
        self:Unload()
    end)
    
    -- Tabs Container
    self.TabsContainer = Create('Frame', {
        Name = 'Tabs',
        Parent = self.Main,
        BackgroundColor3 = Color3.fromRGB(40, 40, 40),
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 30),
        Size = UDim2.new(1, 0, 0, 30)
    })
    
    -- Content Area
    self.Content = Create('Frame', {
        Name = 'Content',
        Parent = self.Main,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 60),
        Size = UDim2.new(1, 0, 1, -60)
    })
    
    -- Watermark
    self.Watermark = Create('TextLabel', {
        Name = 'Watermark',
        Parent = self.ScreenGui,
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        BorderSizePixel = 0,
        Position = UDim2.new(0, 10, 0, 10),
        Size = UDim2.new(0, 200, 0, 25),
        Font = Enum.Font.Gotham,
        Text = 'Linoria Library',
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = false
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.Watermark
    })
    
    Create('UIPadding', {
        Parent = self.Watermark,
        PaddingLeft = UDim.new(0, 10)
    })
    
    -- Keybind Frame
    self.KeybindFrame = Create('Frame', {
        Name = 'KeybindFrame',
        Parent = self.ScreenGui,
        BackgroundColor3 = Color3.fromRGB(30, 30, 30),
        BorderSizePixel = 0,
        Position = UDim2.new(1, -210, 0, 10),
        Size = UDim2.new(0, 200, 0, 25),
        Visible = false
    })
    
    Create('UICorner', {
        CornerRadius = UDim.new(0, 4),
        Parent = self.KeybindFrame
    })
    
    self.KeybindLabel = Create('TextLabel', {
        Name = 'KeybindLabel',
        Parent = self.KeybindFrame,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Enum.Font.Gotham,
        Text = 'Keybinds',
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Center
    })
    
    -- Make draggable
    MakeDraggable(self.Main, self.TitleBar)
    
    -- Center if requested
    if self.Center then
        local ViewportSize = workspace.CurrentCamera.ViewportSize
        self.Main.Position = UDim2.new(
            0.5, -self.Size.X.Offset / 2,
            0.5, -self.Size.Y.Offset / 2
        )
    end
    
    -- Close button hover effects
    self.CloseButton.MouseEnter:Connect(function()
        Tween(self.CloseButton, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = Color3.fromRGB(255, 120, 120)
        })
    end)
    
    self.CloseButton.MouseLeave:Connect(function()
        Tween(self.CloseButton, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = Color3.fromRGB(255, 80, 80)
        })
    end)
    
    Library.Window = self
    return self
end

function Window:AddTab(Name)
    local Tab = Tab:New(Name, self)
    table.insert(self.Tabs, Tab)
    
    if #self.Tabs == 1 then
        self:SelectTab(Tab)
    end
    
    return Tab
end

function Window:SelectTab(Tab)
    if self.SelectedTab then
        self.SelectedTab.Button.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        self.SelectedTab.Content.Left.Visible = false
        self.SelectedTab.Content.Right.Visible = false
    end
    
    Tab.Button.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    Tab.Content.Left.Visible = true
    Tab.Content.Right.Visible = true
    
    self.SelectedTab = Tab
end

function Window:SetWatermark(Text)
    self.Watermark.Text = Text
end

function Window:SetWatermarkVisibility(Visible)
    self.Watermark.Visible = Visible
end

function Window:Show()
    self.Main.Visible = true
end

function Window:Hide()
    self.Main.Visible = false
end

function Window:Unload()
    Library:Unload()
end

-- Library Functions
function Library:CreateWindow(Cfg)
    local Window = Window:New(Cfg)
    self.Window = Window
    return Window
end

function Library:SetWatermark(Text)
    if self.Window then
        self.Window:SetWatermark(Text)
    end
end

function Library:SetWatermarkVisibility(Visible)
    if self.Window then
        self.Window:SetWatermarkVisibility(Visible)
    end
end

function Library:UpdateConfig()
    -- Save configuration if needed
end

function Library:OnUnload(Callback)
    self.UnloadCallback = Callback
end

function Library:Unload()
    if self.Unloaded then return end
    
    if self.UnloadCallback then
        self.UnloadCallback()
    end
    
    if self.Window and self.Window.ScreenGui then
        self.Window.ScreenGui:Destroy()
    end
    
    self.Unloaded = true
end

-- Theme Manager
local ThemeManager = {
    Themes = {
        Default = {
            MainColor = Color3.fromRGB(80, 245, 245),
            BackgroundColor = Color3.fromRGB(30, 30, 30),
            TextColor = Color3.fromRGB(255, 255, 255),
            AccentColor = Color3.fromRGB(40, 40, 40)
        },
        Dark = {
            MainColor = Color3.fromRGB(255, 85, 127),
            BackgroundColor = Color3.fromRGB(20, 20, 20),
            TextColor = Color3.fromRGB(240, 240, 240),
            AccentColor = Color3.fromRGB(50, 50, 50)
        },
        Light = {
            MainColor = Color3.fromRGB(0, 162, 255),
            BackgroundColor = Color3.fromRGB(245, 245, 245),
            TextColor = Color3.fromRGB(30, 30, 30),
            AccentColor = Color3.fromRGB(220, 220, 220)
        },
        Purple = {
            MainColor = Color3.fromRGB(162, 0, 255),
            BackgroundColor = Color3.fromRGB(30, 30, 30),
            TextColor = Color3.fromRGB(255, 255, 255),
            AccentColor = Color3.fromRGB(50, 50, 50)
        }
    },
    CurrentTheme = 'Default'
}

function ThemeManager:SetLibrary(Lib)
    self.Library = Lib
end

function ThemeManager:SetFolder(Folder)
    self.Folder = Folder
end

function ThemeManager:ApplyToTab(Tab)
    -- Apply theme to a tab
end

function ThemeManager:ApplyToGroupbox(Groupbox)
    -- Apply theme to a groupbox
end

-- Save Manager
local SaveManager = {
    IgnoreIndexes = {},
    Folder = 'LinoriaLib'
}

function SaveManager:SetLibrary(Lib)
    self.Library = Lib
end

function SaveManager:SetFolder(Folder)
    self.Folder = Folder
end

function SaveManager:SetIgnoreIndexes(Indexes)
    self.IgnoreIndexes = Indexes
end

function SaveManager:IgnoreThemeSettings()
    -- Ignore theme settings in saves
end

function SaveManager:BuildConfigSection(Tab)
    -- Build config section in UI
end

function SaveManager:LoadAutoloadConfig()
    -- Load auto-load config
end

-- Module returns
Library.ThemeManager = ThemeManager
Library.SaveManager = SaveManager

getgenv().Library = Library
getgenv().ThemeManager = ThemeManager
getgenv().SaveManager = SaveManager

return Library

--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RebirthContract = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RebirthContract"))

local localPlayer = Players.LocalPlayer
if not localPlayer then return end

local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
local remotes = RebirthContract.GetRemotes()

local function addCorner(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function makeLabel(name: string, order: number, sizeY: number, textSize: number, bold: boolean, color: Color3, text: string, parent: Instance): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name, lbl.LayoutOrder = name, order
	lbl.Size = UDim2.new(1, -8, 0, sizeY)
	lbl.AutomaticSize = if sizeY == 0 then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
	lbl.BackgroundTransparency = 1
	lbl.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	lbl.TextSize, lbl.TextColor3 = textSize, color
	lbl.TextXAlignment, lbl.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	lbl.TextWrapped, lbl.Text = true, text
	lbl.Parent = parent
	return lbl
end

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "RebirthGui", false, false

local toggleBtn = Instance.new("TextButton")
toggleBtn.Name, toggleBtn.AnchorPoint = "RebirthToggleButton", Vector2.new(0.5, 0)
toggleBtn.Position, toggleBtn.Size = UDim2.new(0.5, 0, 0, 12), UDim2.fromOffset(80, 46)
toggleBtn.BackgroundColor3, toggleBtn.BorderSizePixel = Color3.fromRGB(168, 74, 214), 0
toggleBtn.Font, toggleBtn.TextSize, toggleBtn.TextColor3 = Enum.Font.GothamBold, 14, Color3.fromRGB(255, 255, 255)
toggleBtn.Text = "Rebirth"
local toggleConstraint = Instance.new("UISizeConstraint")
toggleConstraint.MinSize = Vector2.new(76, 44)
toggleConstraint.Parent = toggleBtn
addCorner(toggleBtn, 10)

local modal = Instance.new("Frame")
modal.Name, modal.Visible, modal.AnchorPoint = "RebirthModal", false, Vector2.new(0.5, 0)
modal.Position, modal.Size = UDim2.new(0.5, 0, 0, 64), UDim2.new(0.92, 0, 1, -228)
modal.BackgroundColor3, modal.BackgroundTransparency, modal.BorderSizePixel = Color3.fromRGB(34, 20, 42), 0.06, 0
local modalConstraint = Instance.new("UISizeConstraint")
modalConstraint.MinSize, modalConstraint.MaxSize = Vector2.new(250, 80), Vector2.new(320, 340)
modalConstraint.Parent = modal
local modalPadding = Instance.new("UIPadding")
modalPadding.PaddingTop, modalPadding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
modalPadding.PaddingLeft, modalPadding.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
modalPadding.Parent = modal
addCorner(modal, 12)

local body = Instance.new("ScrollingFrame")
body.Name, body.Size = "ModalBody", UDim2.new(1, 0, 1, 0)
body.BackgroundTransparency, body.BorderSizePixel, body.ScrollBarThickness = 1, 0, 6
body.CanvasSize, body.AutomaticCanvasSize = UDim2.fromOffset(0, 0), Enum.AutomaticSize.Y
local bodyLayout = Instance.new("UIListLayout")
bodyLayout.FillDirection, bodyLayout.SortOrder, bodyLayout.Padding = Enum.FillDirection.Vertical, Enum.SortOrder.LayoutOrder, UDim.new(0, 6)
bodyLayout.Parent = body

local titleLabel = makeLabel("TitleLabel", 1, 20, 14, true, Color3.fromRGB(255, 240, 255), "Rebirth", body)
local costLabel = makeLabel("CostLabel", 2, 0, 12, true, Color3.fromRGB(255, 218, 120), "Next: Brunch | Cost: 25,000 Syrup", body)
local statusLabel = makeLabel("StatusLabel", 3, 18, 11, false, Color3.fromRGB(215, 200, 235), "Syncing...", body)
makeLabel("ResetLabel", 4, 0, 11, false, Color3.fromRGB(255, 165, 165), "RESETS:\n- " .. table.concat(RebirthContract.RESET_SUMMARY, "\n- "), body)
makeLabel("KeepLabel", 5, 0, 11, false, Color3.fromRGB(165, 245, 185), "KEEPS:\n- " .. table.concat(RebirthContract.KEEP_SUMMARY, "\n- "), body)

local actionsRow = Instance.new("Frame")
actionsRow.Name, actionsRow.LayoutOrder = "ActionsRow", 6
actionsRow.Size = UDim2.new(1, -8, 0, 46)
actionsRow.BackgroundTransparency = 1

local cancelBtn = Instance.new("TextButton")
cancelBtn.Name, cancelBtn.Position, cancelBtn.Size = "CancelButton", UDim2.fromOffset(0, 0), UDim2.new(0.48, 0, 0, 44)
cancelBtn.BackgroundColor3, cancelBtn.BorderSizePixel = Color3.fromRGB(78, 72, 92), 0
cancelBtn.Font, cancelBtn.TextSize, cancelBtn.TextColor3 = Enum.Font.GothamBold, 13, Color3.fromRGB(245, 245, 255)
cancelBtn.Text = "Cancel"
local cancelConstraint = Instance.new("UISizeConstraint")
cancelConstraint.MinSize = Vector2.new(88, 44)
cancelConstraint.Parent = cancelBtn
addCorner(cancelBtn, 8)
cancelBtn.Parent = actionsRow

local confirmBtn = Instance.new("TextButton")
confirmBtn.Name, confirmBtn.AnchorPoint = "ConfirmRebirthButton", Vector2.new(1, 0)
confirmBtn.Position, confirmBtn.Size = UDim2.new(1, 0, 0, 0), UDim2.new(0.48, 0, 0, 44)
confirmBtn.BackgroundColor3, confirmBtn.BorderSizePixel = Color3.fromRGB(182, 68, 224), 0
confirmBtn.Font, confirmBtn.TextSize, confirmBtn.TextColor3 = Enum.Font.GothamBold, 13, Color3.fromRGB(255, 255, 255)
confirmBtn.Text = "Confirm"
local confirmConstraint = Instance.new("UISizeConstraint")
confirmConstraint.MinSize = Vector2.new(88, 44)
confirmConstraint.Parent = confirmBtn
addCorner(confirmBtn, 8)
confirmBtn.Parent = actionsRow

actionsRow.Parent = body
body.Parent = modal
toggleBtn.Parent = gui
modal.Parent = gui
gui.Parent = playerGui

local connections: { RBXScriptConnection } = {}
local isOpen, pendingRebirth, cleaned = false, false, false

local function setModalOpen(open: boolean)
	isOpen = open
	modal.Visible = open
	toggleBtn.Text = if open then "Close" else "Rebirth"
	if open then remotes.RebirthIntent:FireServer({ Action = "Sync" }) end
end

local function renderState(state: RebirthContract.RebirthStatePayload)
	pendingRebirth = false
	titleLabel.Text = string.format("Rebirth %d   •   %.0f Syrup", state.Rebirth, math.floor(state.Syrup))
	if state.NextTier and state.NextCost then
		local bonus = RebirthContract.IncomeFactor(state.NextTier)
		costLabel.Text = string.format("%.0f Syrup   •   %s   •   ×%.3f income", state.NextCost, state.NextUnlockZone or "Next", bonus)
		confirmBtn.Interactable = state.CanRebirth
		confirmBtn.Text = if state.CanRebirth then "Confirm" else "Need Syrup"
		confirmBtn.BackgroundColor3 = if state.CanRebirth then Color3.fromRGB(72, 186, 102) else Color3.fromRGB(110, 74, 128)
	else
		costLabel.Text = "Loading…"
		confirmBtn.Text = "Wait"
		confirmBtn.BackgroundColor3 = Color3.fromRGB(90, 84, 102)
	end
	if state.Accepted == true and state.Action == "Rebirth" then
		statusLabel.Text = string.format("Rebirth #%d complete!", state.Rebirth)
		setModalOpen(false)
	elseif state.Accepted == false and state.Reason then
		statusLabel.Text = "Rejected: " .. state.Reason
	else
		statusLabel.Text = if state.CanRebirth then "Ready to Rebirth" else "Earn more Syrup to Rebirth"
	end
end

table.insert(connections, ReplicatedStorage.Remotes.TowerState.OnClientEvent:Connect(function()
	if isOpen and not pendingRebirth then remotes.RebirthIntent:FireServer({Action = "Sync"}) end
end))
local function cleanup()
	if cleaned then return end
	cleaned = true
	for _, conn in connections do conn:Disconnect() end
	table.clear(connections)
	if gui.Parent then gui:Destroy() end
end

table.insert(connections, toggleBtn.Activated:Connect(function() setModalOpen(not isOpen) end))
table.insert(connections, cancelBtn.Activated:Connect(function() setModalOpen(false) end))
table.insert(connections, confirmBtn.Activated:Connect(function()
	if pendingRebirth or not isOpen or confirmBtn.Text ~= "Confirm" then return end
	pendingRebirth = true
	statusLabel.Text = "Confirming Rebirth..."
	remotes.RebirthIntent:FireServer({ Action = "Rebirth" })
end))
table.insert(connections, remotes.RebirthState.OnClientEvent:Connect(function(payload: unknown)
	if type(payload) == "table" then renderState(payload :: RebirthContract.RebirthStatePayload) end
end))
table.insert(connections, script.Destroying:Connect(cleanup))
table.insert(connections, localPlayer.AncestryChanged:Connect(function(_, parent) if parent == nil then cleanup() end end))

remotes.RebirthIntent:FireServer({ Action = "Sync" })

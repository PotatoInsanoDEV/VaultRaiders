-- Card of a weapon skill (Shared/WeaponSkills): icon, name, element, rarity, facts, text.
--
--   SkillCard.new(parent, skill, props) -> Frame
--       props = { Width = 340, Compact = false, Text = true (the description), Glow = true }
--       plus any property of a Frame (Position, AnchorPoint, ZIndex, LayoutOrder, ...).
--       The height follows from the content: read it from card.Size.Y.Offset or ask
--       SkillCard.height(skill, props) before. A Size with an X offset also sets the width.
--       Compact = icon, name, element and the two main numbers, 72 high.
--   SkillCard.icon(parent, skill, props) -> ImageLabel
--       only the painted icon; Mark = true adds the small mark of the element
--   SkillCard.color(skill), .rarity(skill), .element(skill), .rarityName("Epic")   colours and names
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ItemData = require(Modules:WaitForChild("ItemData"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local SkillIcons = require(script.Parent:WaitForChild("SkillIcons"))
require(script.Parent:WaitForChild("BuffIcons")) -- the icons of the second skills

local SkillCard = {}

local C = Kit.Colors
local make, label = Kit.make, Kit.label
local v2, px = Vector2.new, UDim2.fromOffset
local WHITE = Color3.new(1, 1, 1)
local LEFT = Enum.TextXAlignment.Left
local RARITY = { Common = "COMUM", Rare = "RARO", Epic = "ÉPICO", Legendary = "LENDÁRIO", Mythic = "MÍTICO" }
local OWN = { Width = true, Compact = true, Text = true, Glow = true, Size = true, Mark = true } -- not properties of the frame

local FACT, TEXT = 14, 15 -- letter sizes: never smaller, phones show them as they are

function SkillCard.element(skill)
	local element = WeaponSkills.Elements[skill.Element]
	return Kit.upper(element.Name), element.Color:Lerp(WHITE, 0.25)
end

function SkillCard.color(skill)
	return WeaponSkills.Elements[skill.Element].Color
end

function SkillCard.rarity(skill)
	return RARITY[skill.Rarity], ItemData.Rarity[skill.Rarity].Color
end

function SkillCard.letters(text) -- an accented one has two bytes
	return select(2, string.gsub(text, "[^\128-\191]", ""))
end

function SkillCard.rarityName(rarity)
	return RARITY[rarity]
end

local letters = SkillCard.letters

-- About how wide a text gets in the body font, in pixels.
local function measure(text, size)
	return letters(text) * size * 0.6
end

local function linesOf(text, size, width)
	local lines, at = 1, 0
	for word in string.gmatch(text, "%S+") do
		local wide = measure(word .. " ", size)
		if at > 0 and at + wide > width then
			lines, at = lines + 1, 0
		end
		at += wide
	end
	return lines
end

-- Places the facts in rows: { { text, x, row, width }, ... } and the number of rows.
local function chips(facts, width)
	local list, x, row = {}, 0, 0
	for _, fact in ipairs(facts) do
		local wide = math.ceil(measure(fact, FACT) + 20)
		if x > 0 and x + wide > width then
			x, row = 0, row + 1
		end
		table.insert(list, { fact, x, row, wide })
		x += wide + 6
	end
	return list, row + 1
end

local function widthOf(props)
	local size = props and props.Size
	return props and props.Width or size and size.X.Scale == 0 and size.X.Offset > 0 and size.X.Offset or props and props.Compact and 300 or 340
end

function SkillCard.height(skill, props)
	props = props or {}
	if props.Compact then
		return 72
	end
	local inside = widthOf(props) - 32
	local _, rows = chips(WeaponSkills.Facts(skill), inside)
	local text = props.Text ~= false and linesOf(skill.Text, TEXT, inside) * (TEXT + 4) + 6 or 0
	return 100 + text + rows * 30 + 10
end

---------------------------------------------------------------- pieces
function SkillCard.icon(parent, skill, props)
	local all = {}
	for key, value in pairs(props or {}) do
		if key ~= "Mark" then
			all[key] = value
		end
	end
	local image = Kit.picture(parent, SkillIcons.name(skill), all)
	if props and props.Mark then
		Kit.picture(image, "element/" .. skill.Element, { AnchorPoint = v2(0.5, 0.5), Position = UDim2.fromScale(0.94, 0.9), Size = UDim2.fromScale(0.42, 0.42), ZIndex = (all.ZIndex or 1) + 1 })
	end
	return image
end

-- Icon on a burst of its element.
local function emblem(card, skill, x, y, size, glow)
	local holder = make("Frame", card, { Position = px(x, y), Size = px(size, size), BackgroundTransparency = 1, ZIndex = 2 })
	if glow ~= false then
		Kit.picture(holder, "burst", { AnchorPoint = v2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.42, 1.42), ImageColor3 = SkillCard.color(skill):Lerp(C.Night, 0.62) })
	end
	SkillCard.icon(holder, skill, { ZIndex = 2 })
	return holder
end

local function tag(card, skill, x, y)
	local name, color = SkillCard.element(skill)
	Kit.picture(card, "element/" .. skill.Element, { Position = px(x, y), Size = px(22, 22), ZIndex = 2 })
	local wide = math.ceil(letters(name) * 10 + 8)
	label(card, { Display = true, Position = px(x + 26, y), Size = px(wide, 22), TextSize = 18, TextColor3 = color, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 2, Text = name })
	return x + 26 + wide
end

---------------------------------------------------------------- the card
function SkillCard.new(parent, skill, props)
	props = props or {}
	local width, height = widthOf(props), SkillCard.height(skill, props)
	local grade, color = SkillCard.rarity(skill)
	local bright = color:Lerp(WHITE, 0.3)
	local card = Kit.frame(parent, { Name = "SkillCard", Size = px(width, height), BackgroundColor3 = color }, 8)
	for key, value in pairs(props) do
		if not OWN[key] then
			card[key] = value
		end
	end
	Kit.skin(card, props.Compact and "strip" or "plaque", 3, true, props.Compact and 1 or 0.9)

	if props.Compact then
		emblem(card, skill, 14, 10, 52, props.Glow)
		local x = 80
		label(card, { Display = true, Position = px(x, 9), Size = px(width - x - 14, 26), TextSize = 22, TextColor3 = WHITE, TextXAlignment = LEFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Text = skill.Name })
		local after = tag(card, skill, x, 37)
		local facts = WeaponSkills.Facts(skill)
		local short = facts[1] .. " • " .. string.gsub(facts[#facts], "Recarga ", "")
		label(card, { Position = px(after + 2, 37), Size = px(width - after - 14, 22), TextSize = FACT, TextColor3 = C.Muted, TextXAlignment = LEFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Text = short })
		return card
	end

	emblem(card, skill, 18, 16, 68, props.Glow)
	label(card, { Display = true, Position = px(100, 11), Size = px(width - 116, 50), TextSize = measure(skill.Name, 27) * 0.8 > (width - 116) * 1.8 and 23 or 27, TextColor3 = WHITE, TextXAlignment = LEFT, ZIndex = 2, Text = skill.Name })
	local after = tag(card, skill, 100, 64)
	label(card, { Display = true, Position = px(after + 6, 64), Size = px(width - after - 20, 22), TextSize = 18, TextColor3 = bright, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 2, Text = grade })
	local y = 98
	if props.Text ~= false then
		local tall = linesOf(skill.Text, TEXT, width - 32) * (TEXT + 4)
		label(card, { Position = px(18, y), Size = px(width - 32, tall), TextSize = TEXT, TextColor3 = C.Text, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2, Text = skill.Text })
		y += tall + 6
	end
	for i, chip in ipairs(chips(WeaponSkills.Facts(skill), width - 32)) do
		local back = Kit.frame(card, { Position = px(17 + chip[2], y + chip[3] * 30), Size = px(chip[4], 25), BackgroundColor3 = i == 1 and SkillCard.color(skill):Lerp(C.Night, 0.55) or C.Card, ZIndex = 2 }, 5)
		Kit.stroke(back, SkillCard.color(skill), 1.5, 0.35)
		label(back, { Size = UDim2.fromScale(1, 1), TextSize = FACT, TextWrapped = false, ZIndex = 2, Text = chip[1] })
	end
	return card
end

return SkillCard

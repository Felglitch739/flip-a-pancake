--!strict
local Flip = require(script.Parent.FlipContract)
local P = {}
export type Gear = {
	Pan: {[string]: boolean}, Griddle: {[string]: boolean},
	ActivePan: string, PreferredPan: string, ActiveGriddle: string,
}
export type Levels = {Pan: number, Griddle: number, Batter: number, Training: number, Slots: number}
export type ModelDef = {Id: string, Level: number, Base: number, Tier: number}

-- Trial values. Base adjusts relative weights, never percentage points.
P.Step, P.Milestone = 0.075, 0.135
P.Interval, P.MaxLevel = 5, 15
P.Catalog = {
	Pan = {
		{Id = "Hierro", Level = 0, Base = 1, Tier = 1},
		{Id = "Cobre", Level = 5, Base = 1.075, Tier = 2},
		{Id = "Glaciar", Level = 10, Base = 1.135, Tier = 3},
	},
	Griddle = {
		{Id = "Coral", Level = 0, Base = 1, Tier = 1},
		{Id = "Menta", Level = 5, Base = 1.075, Tier = 2},
		{Id = "Uva", Level = 10, Base = 1.135, Tier = 3},
	},
} :: {[string]: {ModelDef}}

function P.Factor(level: number): number
	local special = math.floor(level / P.Interval)
	return 1 + (level - special) * P.Step + special * P.Milestone
end

function P.Cap(rebirth: number): number
	return math.min(P.MaxLevel, (rebirth + 1) * P.Interval)
end

function P.Find(category: string, id: string): ModelDef?
	for _, item in P.Catalog[category] or {} do
		if item.Id == id then return item end
	end
	return nil
end

function P.DefaultGear(): Gear
	return {Pan = {Hierro = true}, Griddle = {Coral = true},
		PreferredPan = "Hierro", ActivePan = "Hierro", ActiveGriddle = "Coral"}
end

function P.Unlock(gear: Gear, upgrades: Levels): ()
	for category, items in P.Catalog do
		for _, item in items do
			if (upgrades :: any)[category] >= item.Level then
				(gear :: any)[category][item.Id] = true
			end
		end
	end
end

function P.ResolvePan(gear: Gear, force: number): ()
	local best = "Hierro"
	for _, item in P.Catalog.Pan do
		if gear.Pan[item.Id] and force >= Flip.GetRequiredForceForPan(item.Tier) then
			best = item.Id
			if item.Id == gear.PreferredPan then break end
		end
	end
	gear.ActivePan = best
end

function P.Multipliers(gear: Gear, levels: Levels, home: boolean, perfect: boolean): (number, number, number)
	local pan = assert(P.Find("Pan", gear.ActivePan))
	local plate = assert(P.Find("Griddle", gear.ActiveGriddle))
	local boost = if perfect then Flip.PERFECT_RARE_BOOST else 1
	local gap = if home then (1 - Flip.HOME_RATE_MULTIPLIER) / (plate.Base * P.Factor(levels.Griddle)) else 0
	local other = if home then Flip.HOME_RATE_MULTIPLIER else 1
	return boost * (1 - gap), boost * other * pan.Base * P.Factor(levels.Pan), boost * other * P.Factor(levels.Batter)
end

return P

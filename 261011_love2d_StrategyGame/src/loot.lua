-- Exact weights out of 6000: no rounding of the twelve 1/30 gem probabilities.
local L={weights={990,660,660,660,330,200,200,200,200,200,200,200,200,200,200,200,200,300}}
function L.field(random)
 local roll=(random or math.random)(1,6000)
 for index,weight in ipairs(L.weights) do roll=roll-weight;if roll<=0 then return index end end
 error('Invalid loot RNG result')
end
function L.tutorial(kind,random)
 random=random or math.random
 if kind=='heal' then return random(1,5) end
 if kind=='gem' then return random(6,17) end
 return 18
end
return L

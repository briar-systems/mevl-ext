-- a line comment
--[[ a block comment
that runs on ]] local after = 1
--[==[ a block with a level
]] is not its end ]==]
local text = "a \"quoted\" word" .. 'single'
local long = [[ a long string
over two lines ]]
local deep = [==[ with ]] inside ]==]
local n = 0x1F + 1.5e-3 + 10
local limit <const> = 3
local log <close> = io.open("greet.log", "a")

local function greet(name)
  if name == nil then
    return "nobody"
  elseif #name > 0 and not false then
    print(string.format("hello %s", name))
  end
  for i = 1, 3 do goto done end
  ::done::
  return true
end

Point = {}
function Point.new(x, y) return setmetatable({x = x, y = y}, Point) end
while n < 3 do n = n + 1 end
repeat n = n - 1 until n == 0

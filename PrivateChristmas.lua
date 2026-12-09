local ReplicatedStorage = game:GetService("ReplicatedStorage")

local pack = ReplicatedStorage
    :WaitForChild("SharedModules", 10)
    :WaitForChild("ContentPacks", 10)
    :WaitForChild("Winter2026", 10)
    :WaitForChild("Game", 10)
    :WaitForChild("IceSkating", 10)

local IceSkating = require(pack:WaitForChild("IceSkatingInteriorClient", 10))
local originalRender = IceSkating.render

IceSkating.render = function(...)
    local interior = select(1, ...)
    if typeof(interior) == "Instance" then
        print("[MarkerCheck] Inspecting interior:", interior:GetFullName())
        for _, desc in ipairs(interior:GetDescendants()) do
            if desc.Name == "GingerbreadMarkers" or desc.Name == "#GingerbreadMarkers" then
                local children = desc:GetChildren()
                print("[MarkerCheck] Found folder:", desc:GetFullName(), "count:", #children)
                for i = 1, math.min(#children, 5) do
                    print("  sample child:", children[i].Name, children[i].ClassName)
                end
            end
        end
    end

    local ok, res = pcall(originalRender, ...)
    if not ok then
        warn("[MarkerCheck] originalRender error:", tostring(res))
        return nil
    end
    return res
end

print("[MarkerCheck] Hooked. Trigger IceSkating.render in MainMap!Winter26.")

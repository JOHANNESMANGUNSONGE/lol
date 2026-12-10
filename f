print("[H1] start")
local sample
for _, obj in ipairs(game:GetDescendants()) do
    if obj:IsA("RemoteEvent") then
        local ok, conns = pcall(getconnections, obj.OnClientEvent)
        if ok and typeof(conns) == "table" and #conns > 0 then
            for _, c in ipairs(conns) do
                if c.Function then sample = { remote = obj, conn = c }; break end
            end
        end
        if sample then break end
    end
end

if not sample then
    print("[H2] tidak ada callback aktif untuk dites.")
    return
end

print("[H2] target:", sample.remote:GetFullName())
local oldFn = sample.conn.Function
print("[H3] oldFn:", typeof(oldFn))

local okHook, newFn = pcall(function()
    return hookfunction(oldFn, function(...)
        return oldFn(...)   -- pass-through murni, tidak log, tidak blokir
    end)
end)
print("[H4] hookfunction result:", okHook, typeof(newFn))

if okHook and typeof(newFn) == "function" then
    print("[H5] hook terpasang. Mainkan game 10 detik.")
    print("[H6] Lepas: hookfunction(oldFn, newFn)")
end
print("[H7] DONE")

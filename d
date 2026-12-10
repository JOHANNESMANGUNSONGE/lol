print("[T1] start")
local ok1, desc = pcall(function() return game:GetDescendants() end)
print("[T2] GetDescendants:", ok1, ok1 and #desc or "err")

local remoteCount = 0
local sampleRemote = nil
for _, obj in ipairs(desc) do
    if obj:IsA("RemoteEvent") then
        remoteCount = remoteCount + 1
        if not sampleRemote then sampleRemote = obj end
    end
end
print("[T3] RemoteEvent ditemukan:", remoteCount)
print("[T4] sample:", sampleRemote and sampleRemote:GetFullName() or "none")

if sampleRemote then
    local ok5, conns = pcall(getconnections, sampleRemote.OnClientEvent)
    print("[T5] getconnections:", ok5, ok5 and typeof(conns) or "err")
    if ok5 and typeof(conns) == "table" then
        print("[T6] jumlah koneksi:", #conns)
        for i, c in ipairs(conns) do
            local hasFn = (c and c.Function ~= nil)
            print(string.format("  [conn %d] Function ada: %s", i, tostring(hasFn)))
        end
    end
end
print("[T7] DONE. Tidak ada hook, tidak ada modifikasi.")

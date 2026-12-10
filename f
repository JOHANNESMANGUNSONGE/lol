print("A:", typeof(getgenv))
print("B:", typeof(getrawmetatable))
print("C:", typeof(hookmetamethod))
print("D:", typeof(newcclosure))
print("E:", typeof(setreadonly))
print("F:", typeof(checkcaller))

local ok, mt = pcall(getrawmetatable, game)
print("G:", ok, typeof(mt))

local ok2, old = pcall(function() return mt.__namecall end)
print("H:", ok2, typeof(old))

local ok3, err3 = pcall(function()
    local wrapped = newcclosure(function(self, ...)
        return old(self, ...)   -- pass-through, tidak mengubah apa pun
    end)
    hookmetamethod(game, "__namecall", wrapped)
end)
print("I:", ok3, err3)

print("J: hook no-op terpasang. Mainkan game 10 detik.")
print("K: untuk lepas: hookmetamethod(game, '__namecall', old)")

Helper = Helper or {}

---Check if a table contains a value
---@param tbl table
---@param val any
---@return boolean
function Helper.tbl_contains(tbl, val)
    for _, v in pairs(tbl) do
        if v == val then return true end
    end
    return false
end

---Converts a string to hex
---@param str string
---@return integer
function Helper.to_hex(str)
    return tonumber(str, 16)
end

return Helper

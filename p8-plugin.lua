---@diagnostic disable lowercase-global

---@param plugin Plugin
function init(plugin)
    app.alert("Pico8 loader loaded")
    local success, result = pcall(function()
        plugin:newFileFormat {
            binary = false,
            name = "Pico8 Cart File",
            supports = FormatSupport.INDEXED,
            onload = function(ev)
                app.alert("TODO")
                return false
            end,
            onsave = function(ev)
                app.alert("TODO")
                return false
            end,
            extension = "p8",
        }
    end)
    if not success then
        app.alert("Failure adding p8 file format")
        return
    end
end

---@diagnostic disable lowercase-global
require "cart"
require "p8-reader"
---@type Cartridge?
local open_cart = nil

---@param plugin Plugin
function init(plugin)
    app.alert("Pico8 loader loaded")
    local success, result = pcall(function()
        plugin:newFileFormat {
            binary = false,
            name = "Pico8 Cart File",
            supports = FormatSupport.INDEXED,
            onload = function(ev)
                if not ev.filename:match("%.p8$") then
                    app.alert("Not a valid cart file (p8.png not supported)")
                    return false
                end
                local success, cart = pcall(P8Reader.import, ev.file)
                if (not success) or (not cart) then
                    app.alert("Error loading cart (may be invalid)")
                    return false
                end
                local sprite_data = cart.gfx
                local image = Image(128, 128, ColorMode.INDEXED)
                for y, row in ipairs(sprite_data) do
                    for x, px in ipairs(row) do
                        -- 1 indexed arrays were a mistake
                        image:drawPixel(x - 1, y - 1, px)
                    end
                end
                local sprite = Sprite(image.spec)
                sprite:setPalette(Palette { fromResource = "PICO-8" })
                sprite.cels[1].image = image
                sprite.gridBounds = Rectangle(0, 0, 8, 8)

                local sprite_prefs = app.preferences.document(sprite)
                sprite_prefs.bg.color1 = Color { r = 0, g = 0, b = 0 }
                sprite_prefs.bg.color2 = Color { r = 0, g = 0, b = 0 }
                return sprite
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

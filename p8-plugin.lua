---@diagnostic disable lowercase-global
require "cart"
require "p8-reader"

local PLUGIN_KEY = "bbrainstormer/pico8-loader"

---Load a pico8 cart
---@param ev fileLoadTable
---@return Sprite|false
function load_p8(ev)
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
    sprite_prefs.show.grid = true

    sprite.properties(PLUGIN_KEY).cart_data = cart
    return sprite
end

---Save a pico8 cart
---@param ev fileSaveTable
---@return boolean
function save_p8(ev)
    local cart = ev.sprite.properties(PLUGIN_KEY).cart_data --[[@as Cartridge]]
    if not cart then
        app.alert("Must save a pico8 cart")
        return false
    end
    local image = Image(ev.sprite)
    assert(#ev.sprite.palettes[1] == 16, "Must have 16 colors")
    assert(image.width == 128 and image.height == 128,
        ("Spritesheet must be 128x128, not %ix%i"):format(image.width, image.height)
    )
    ---@type (integer[])[]
    local gfx = {}
    for y = 0, 127 do
        gfx[y + 1] = {}
        for x = 0, 127 do
            gfx[y + 1][x + 1] = image:getPixel(x, y)
        end
    end
    cart.gfx = gfx
    local success, result = pcall(P8Reader.dump, cart, ev.filename, true)
    if not success then
        app.alert("error: " .. tostring(result))
    end
    return success
end

---@param plugin Plugin
function init(plugin)
    app.alert("Pico8 loader loaded")
    local success, result = pcall(function()
        plugin:newFileFormat {
            binary = false,
            name = "Pico8 Cart File",
            supports = FormatSupport.INDEXED,
            onload = load_p8,
            onsave = save_p8,
            extension = "p8",
        }
    end)
    if not success then
        app.alert("Failure adding p8 file format")
        return
    end
end

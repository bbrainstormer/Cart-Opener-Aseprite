require "cart"
require "helper"
P8Reader = P8Reader or {}

---@type string[]
P8Reader.valid_sections = {
    "header",
    "__lua__",
    "__gfx__",
    "__gff__",
    "__label__",
    "__map__",
    "__sfx__",
    "__music__"
}

---parse a spritesheet from raw data from a cart file
---@param data string[]?
---@return (sprite_px[])[]?
function P8Reader.parse_spritesheet(data)
    if data == nil then return nil end
    ---@type (sprite_px[])[]
    local spritesheet = {}
    for _, row in ipairs(data) do
        spritesheet[#spritesheet + 1] = {}
        local curr_row = spritesheet[#spritesheet]
        for char in row:gmatch(".") do
            curr_row[#curr_row + 1] = tonumber(char, 16) or 0
        end
    end
    return spritesheet
end

---Parse the sprite flags
---@param data string[]
---@return sprite_flag[]
function P8Reader.parse_flags(data)
    ---@type sprite_flag[]
    local result = {}
    for _, row in ipairs(data) do
        for byte in row:gmatch("..") do
            result[#result + 1] = tonumber(byte, 16) or 0
        end
    end
    return result
end

---Parse the label data. Hidden colors are shown as 128-143
---@param data string[]
---@return (sprite_px[])[]
function P8Reader.parse_label(data)
    ---@type (sprite_px[])[]
    local result = {}
    for y, row in ipairs(data) do
        result[y] = {}
        local x = 1
        for px in row:gmatch(".") do
            result[y][x] = tonumber(px, 32) or 0
            if result[y][x] >= 16 then -- hidden palette
                result[y][x] = result[y][x] + 112
            end
            x = x + 1
        end
    end
    return result
end

---Parses the map data
--- Note that the bottom half of the map data is stored in gfx
---@param data string[]
---@return (sprite_id[])[]
function P8Reader.parse_map(data)
    ---@type (sprite_id[])[]
    local result = {}
    for y, row in ipairs(data) do
        result[y] = {}
        for tile in row:gmatch("..") do
            table.insert(result[y], Helper.to_hex(tile) or 0)
        end
    end
    return result
end

---Parses the sound effects of the cart
---@param data string[]
--- @return sound_effect[]
function P8Reader.parse_sfx(data)
    ---@type sound_effect[]
    local effects = {}
    for _, effect_data in ipairs(data) do
        assert(#effect_data == 168, "sfx must be 84 bytes")
        local flags = Helper.to_hex(effect_data:sub(1, 2))
        local speed = Helper.to_hex(effect_data:sub(3, 4))
        local loop_start = Helper.to_hex(effect_data:sub(5, 6))
        local loop_end = Helper.to_hex(effect_data:sub(7, 8))

        local notes = {} ---@type note[]
        for note_str in effect_data:sub(9):gmatch(".....") do
            table.insert(notes, Cart.Note:new(
                Helper.to_hex(note_str:sub(1, 2)),
                Helper.to_hex(note_str:sub(3, 3)),
                Helper.to_hex(note_str:sub(4, 4)),
                Helper.to_hex(note_str:sub(5, 5))
            ))
        end
        table.insert(effects, Cart.SoundEffect:new(
            flags,
            speed,
            loop_start, loop_end,
            notes
        ))
    end
    return effects
end

---Parse the music from a .p8 cart file
---@param data string[]
---@return music_frame[]
function P8Reader.parse_music(data)
    local frames = {} ---@type music_frame[]
    for i, frame in ipairs(data) do
        if (#frame == 0) then
            print("skipping empty string...")
            goto continue
        end
        local split = assert(frame:find(" "), "malformed music data")
        local flags = Helper.to_hex(frame:sub(1, split - 1))
        local channels = {} ---@type integer[]
        -- Lua 5.2 strikes again
        for channel in frame:sub(split + 1):gmatch("..") do
            table.insert(channels, Helper.to_hex(channel))
        end
        table.insert(frames, Cart.MusicFrame:new(channels, flags))
        ::continue::
    end
    return frames
end

---Imports a pico8 cart file
---@param filename string
---@return Cartridge?
function P8Reader.import(filename)
    if not filename:match("%.p8$") then
        print("Not a valid pico8 cart file (.p8.png not supported)")
        return nil
    end

    ---@type table<string, string[]> Each section is a list of lines
    local sections = {}

    local section_name = "header"
    ---@type string[]
    local section = {}
    for l in io.lines(filename) do
        if type(l) ~= "string" then
            goto continue
        end
        ---@type string
        local new_header = l:match("^__%l+__$")
        if new_header and new_header ~= "" then
            sections[section_name] = section
            section_name = new_header
            section = {}
        else
            section[#section + 1] = l
        end
        ::continue::
    end
    sections[section_name] = section

    for name, _ in pairs(sections) do
        assert(
            Helper.tbl_contains(P8Reader.valid_sections, name),
            ("section %s is not valid"):format(name)
        )
    end

    return Cart.Cartridge:new {
        header = sections["header"] and table.concat(sections["header"], "\n") or "",
        code = sections["__lua__"] and table.concat(sections["__lua__"], "\n"),
        gfx = sections["__gfx__"] and P8Reader.parse_spritesheet(sections["__gfx__"]) or {},
        sprite_flags = sections["__gff__"] and P8Reader.parse_flags(sections["__gff__"]),
        label = sections["__label__"] and P8Reader.parse_label(sections["__label__"]),
        map = sections["__map__"] and P8Reader.parse_map(sections["__map__"]),
        sfx = sections["__sfx__"] and P8Reader.parse_sfx(sections["__sfx__"]),
        music = sections["__music__"] and P8Reader.parse_music(sections["__music__"]),
    }
end

---Dumps a cart to a file
---Returns true on success, false on failure
---@param cart Cartridge
---@param filename string
---@param overwrite boolean?
---@return boolean
function P8Reader.dump(cart, filename, overwrite)
    if (overwrite == nil) then overwrite = true end
    -- Check if the file already exists
    if not overwrite then
        local f = io.open(filename, "r")
        if f ~= nil then
            io.close(f)
            return false
        end
    end
    local f, err = io.open(filename, "w")
    if type(f) == "nil" then
        print(err)
        return false
    end

    -- Start with the header
    f:write(cart.header .. "\n")

    -- Code time
    if cart.code then
        f:write("__lua__\n" .. cart.code .. "\n")
    end
    -- Now the spritesheet
    if cart.gfx and cart.gfx ~= {} then
        f:write("__gfx__" .. "\n")
        for _, line in ipairs(cart.gfx) do
            for _, px in ipairs(line) do
                local hex_code = ("%x"):format(px)
                if #hex_code ~= 1 then
                    print(("%d is not a valid sprite code"):format(px))
                    hex_code = "0"
                end
                f:write(hex_code)
            end
            f:write("\n")
        end
    end
    -- Sprite flags next
    if cart.sprite_flags and #cart.sprite_flags > 0 then
        print("saving sprite flags")
        if #cart.sprite_flags ~= 256 then
            print("Error: There must be 256 sprite flags")
        end
        f:write("__gff__" .. "\n")
        for _, flag in ipairs({ table.unpack(cart.sprite_flags, 1, 128) }) do
            f:write(("%02x"):format(flag))
        end
        f:write("\n")
        for _, flag in ipairs({ table.unpack(cart.sprite_flags, 129) }) do
            f:write(("%02x"):format(flag))
        end
        f:write("\n")
    end

    if cart.label then
        local values = "0123456789abcdefghijklmnopqrstuv"
        f:write("__label__" .. "\n")
        for _, row in ipairs(cart.label) do
            for _, px in ipairs(row) do
                -- Map to 0-31
                -- Check for negatives (since there's two values for the hiden palette)
                if -16 <= px and px < -1 then px = px + 32 end
                --128-143
                if 128 <= px and px < 144 then px = px - 112 end
                if px < 0 or px >= 32 then
                    print(("Invalid px (%d), defaulting to 0"):format(px))
                    px = 0
                end
                f:write(values:sub(px + 1, px + 1))
            end
            f:write("\n")
        end
    end

    if cart.map then
        f:write("__map__\n")
        for _, row in ipairs(cart.map) do
            for _, id in ipairs(row) do
                f:write(("%02x"):format(id))
            end
            f:write("\n")
        end
    end

    if cart.sfx then
        f:write("__sfx__\n")
        for _, effect in ipairs(cart.sfx) do
            f:write(("%02x"):format(effect.flags))
            f:write(("%02x"):format(effect.speed))
            f:write(("%02x"):format(effect.loop_start))
            f:write(("%02x"):format(effect.loop_end))
            for _, note in ipairs(effect.notes) do
                f:write(("%02x"):format(note.pitch))
                f:write(("%x"):format(note.waveform))
                f:write(("%x"):format(note.volume))
                f:write(("%x"):format(note.effect))
            end
            f:write("\n")
        end
    end

    if cart.music then
        print(#cart.music)
        f:write("__music__\n")
        for _, frame in ipairs(cart.music) do
            f:write(("%02x"):format(frame.flags))
            f:write(" ")
            for _, id in ipairs(frame.effect_ids) do
                f:write(("%02x"):format(id))
            end
            f:write("\n")
        end
    end

    f:close()
    return true
end

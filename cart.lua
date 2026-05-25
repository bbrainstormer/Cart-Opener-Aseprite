Cart = Cart or {}

---@alias sprite_px integer -- An integer from 0 to 15

---@alias sprite_flag integer -- Each sprite has 8 flags
---flag 0 is the ones bit, flag 1 is the twos bit, and so on
---Lua doesn't have a byte type, so we make do

---@alias sprite_id integer

---@class note
---@field pitch integer 0-63
---@field waveform integer 0-15
---@field volume integer 0-7
---@field effect integer 0-7
Cart.Note = {}

---Creates a new Note
---@param pitch integer
---@param waveform integer
---@param volume integer
---@param effect integer
---@return note
function Cart.Note:new(pitch, waveform, volume, effect)
    self.__index = self
    assert(0 <= pitch and pitch < 64, "Pitch out of range (" .. pitch .. ")")
    assert(0 <= waveform and waveform < 16, "Waveform out of range (" .. waveform .. ")")
    assert(0 <= volume and volume < 8, "Volume out of range (" .. volume .. ")")
    assert(0 <= effect and effect < 8, "Effect out of range (" .. effect .. ")")
    local o = {
        pitch = pitch,
        waveform = waveform,
        volume = volume,
        effect = effect
    }
    return setmetatable(o, self)
end

---@class sound_effect
---@field flags integer It's weird, just treat it as a black box
---@field speed integer
---@field loop_start integer
---@field loop_end integer
---@field notes note[]
Cart.SoundEffect = {}

---@param flags integer
---@param speed integer
---@param loop_start integer
---@param loop_end integer
---@param notes note[]
---@return sound_effect
function Cart.SoundEffect:new(flags, speed, loop_start, loop_end, notes)
    self.__index = self
    -- Validate inputs
    assert(#notes == 32, "A sound effect has 32 notes")
    assert(0 <= loop_start and loop_start < 64, ("loop_start must be in range (not %d)"):format(loop_start))
    assert(0 <= loop_end and loop_end < 64, ("loop_end must be in range (not %d"):format(loop_end))
    assert(0 <= speed and speed < 256, ("speed must be in range (not %d)"):format(speed))
    assert(0 <= flags and flags < 256, "flags is one byte")
    local o = {
        flags = flags,
        speed = speed,
        loop_start = loop_start,
        loop_end = loop_end,
        notes = notes
    }
    return setmetatable(o, self)
end

---@class music_frame
---@field effect_ids integer[] The 4 different channels from 0-63. If a channel is disabled, add 64
---@field flags integer
Cart.MusicFrame = {}

---Create a new musicFrame (with validation)
---@param effect_ids integer[]
---@param flags integer
---@return music_frame
function Cart.MusicFrame:new(effect_ids, flags)
    self.__index = self
    assert(#effect_ids == 4, "requires exactly 4 effect ids")
    for idx, id in ipairs(effect_ids) do
        assert(
            0 <= id and id < 128,
            string.format("%d is not a valid effect id (channel %d)", id, idx)
        )
    end
    local o = {
        effect_ids = effect_ids,
        flags = flags
    }
    return setmetatable(o, self)
end

---@class Cartridge
---@field header string The header of the file (version #, etc.)
---@field code string Lua code from the cart
---@field gfx (sprite_px[])[] the sprite data for the cart (a pixel is accessed as gfx[y][x])
---@field sprite_flags sprite_flag[]? The flags for each sprite
---@field label (sprite_px[])[]? The label image; uses 128-143 for hidden colors (may not exist)
---@field map (sprite_id[])[] The map data; each item is an id for the sprite
---@field sfx sound_effect[] Each of the 64 sound effects
---@field music music_frame[] The 64 different music frames
Cart.Cartridge = {}

---Create a new Cartridge
---@param o {
--- header: string,
--- code: string?,
--- gfx: (sprite_px[])[],
--- flags: sprite_flag[]?,
--- label: (sprite_px[])[]?,
--- map: (sprite_id[])[]?,
--- sfx: sound_effect[]?,
--- music: music_frame[]?}
---@return Cartridge
function Cart.Cartridge:new(o)
    self.__index = self

    return setmetatable(o, self)
end

Cart.Defaults = Cart.Defaults or {}

return Cart

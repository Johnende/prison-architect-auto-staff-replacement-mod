-- Auto-replace staff when they die. Requires a hired Chief (Properties Scripted).

local Get   = Object.GetProperty
local Spawn = Object.Spawn
local Time  = Game.Time

local interval = 2.0
local nextScan = 0
local spawnSlot = 0

local SCAN_RANGE = 9999
local STARTUP_DELAY = 3.0
local DEAD_DAMAGE = 0.99
local trackingReadyAt = 0

local lastAlive = {}
local seeded = false

local staffTypes = {
    "Guard", "ArmedGuard", "DogHandler", "Workman", "Cook", "Doctor",
    "Janitor", "Gardener", "Accountant", "Lawyer", "Psychologist", "Orderly",
    "Sniper", "RiotGuard"
}

local function getUid( obj )
    if not obj then
        return nil
    end

    local uid = Get( obj, "Id.u" )
    if uid then
        return uid
    end

    local id = obj.Id
    if id and id.u then
        return id.u
    end

    id = Get( obj, "Id" )
    if id and id.u then
        return id.u
    end

    return nil
end

local function isLivingStaff( obj )
    local dmg = Get( obj, "Damage" )
    if dmg and dmg >= DEAD_DAMAGE then
        return false
    end
    return true
end

local function findNearbyStaff( staffType )
    local nearby = this.GetNearbyObjects( staffType, SCAN_RANGE )
    if nearby and next( nearby ) then
        return nearby
    end
    return Object.GetNearbyObjects( staffType, SCAN_RANGE )
end

local function collectAlive()
    local alive = {}
    local seen = {}

    for _, staffType in ipairs( staffTypes ) do
        local nearby = findNearbyStaff( staffType )
        if nearby then
            for obj, _ in pairs( nearby ) do
                if isLivingStaff( obj ) then
                    local uid = getUid( obj )
                    if uid and not seen[uid] then
                        seen[uid] = true
                        alive[uid] = staffType
                    end
                end
            end
        end
    end

    return alive
end

local function spawnReplacement( staffType )
    spawnSlot = spawnSlot + 1
    local x = this.Pos.x + ( spawnSlot % 5 ) * 1.0
    local y = this.Pos.y + ( math.floor( spawnSlot / 5 ) % 5 ) * 1.0

    pcall( function()
        Spawn( staffType, x, y )
    end )
end

local function scanStaff()
    if Time() < trackingReadyAt then
        return
    end

    local aliveNow = collectAlive()

    if not seeded then
        lastAlive = aliveNow
        seeded = true
        return
    end

    for uid, staffType in pairs( lastAlive ) do
        if not aliveNow[uid] then
            spawnReplacement( staffType )
        end
    end

    lastAlive = aliveNow
end

function Create()
    trackingReadyAt = Time() + STARTUP_DELAY
    nextScan = Time() + 1.0
    seeded = false
    lastAlive = {}
end

function Update()
    if trackingReadyAt == 0 then
        trackingReadyAt = Time() + STARTUP_DELAY
        seeded = false
    end

    if Time() < nextScan then
        return
    end

    nextScan = Time() + interval
    pcall( scanStaff )
end

local vehiclesData = {}

-- Lista licencji administratorów po stronie serwera
local adminLicenses = {
    ["fivem:12705961"] = true
}

-- Tworzenie tabeli w bazie przy starcie skryptu (jeśli nie istnieje)
AddEventHandler("onResourceStart", function(resourceName)
    if GetCurrentResourceName() == resourceName then
        local coreState = GetResourceState("gg_core")

        for _ = 1, 50 do
            if coreState == "started" then break end
            if coreState == "missing" or coreState == "stopped" then break end
            Wait(100)
            coreState = GetResourceState("gg_core")
        end

        if coreState ~= "started" then
            print("^1[gg_limitki] Prosze najpierw zainstalowac gg_core lub upewnic sie, ze nazwa folderu jest taka sama: gg_core (kontakt Discord: Greg_GGPL)^7")
            StopResource(GetCurrentResourceName())
            return
        end

        MySQL.ready(function()
            MySQL.query([[
                CREATE TABLE IF NOT EXISTS `limitki` (
                  `id` INT(11) NOT NULL AUTO_INCREMENT,
                  `model` VARCHAR(50) NOT NULL,
                  `license` VARCHAR(100) NOT NULL,
                  PRIMARY KEY (`id`),
                  UNIQUE KEY `unique_vehicle_license` (`model`, `license`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
            ]], {}, function()
                LoadDataFromDB()
            end)
        end)
    end
end)

-- Funkcja ładowania danych z bazy SQL do pamięci
function LoadDataFromDB(cb)
    MySQL.query('SELECT model, license FROM limitki', {}, function(results)
        vehiclesData = {}
        if results then
            for _, row in ipairs(results) do
                local model = string.lower(row.model)
                local lic = row.license

                if not vehiclesData[model] then
                    vehiclesData[model] = {}
                end

                if lic and lic ~= "" then
                    table.insert(vehiclesData[model], lic)
                end
            end
        end

        if cb then cb() end
    end)
end

-- Pobieranie licencji gracza
local function GetPlayerLicense(src)
    local identifiers = GetPlayerIdentifiers(src)

    for _, identifier in ipairs(identifiers) do
        if string.match(identifier, "^fivem:") then
            return identifier
        end
    end

    for _, identifier in ipairs(identifiers) do
        if string.match(identifier, "^license:") then
            return identifier
        end
    end

    return GetPlayerIdentifier(src, 0) or "brak_licencji"
end

-- Sprawdzanie uprawnień admina
local function IsPlayerAdmin(src, license)
    if adminLicenses[license] then return true end
    if IsPlayerAceAllowed(src, "command") then return true end
    return false
end

-- Event wysyłania pełnych danych do gracza (gdy otwiera menu)
RegisterNetEvent("limitki:requestData", function()
    local src = source
    local license = GetPlayerLicense(src)
    local isAdmin = IsPlayerAdmin(src, license)
    
    LoadDataFromDB(function()
        TriggerClientEvent("limitki:openUI", src, vehiclesData, license, isAdmin)
    end)
end)

-- Event cichej synchronizacji w tle (wywoływany gdy gracz dołącza)
RegisterNetEvent("limitki:requestSync", function()
    local src = source
    local license = GetPlayerLicense(src)
    local adminState = IsPlayerAdmin(src, license)
    
    TriggerClientEvent("limitki:syncData", src, vehiclesData, license, adminState)
end)

-- Dodawanie pojazdu do bazy
RegisterNetEvent("limitki:addVehicle", function(model)
    local src = source
    local license = GetPlayerLicense(src)
    
    if IsPlayerAdmin(src, license) then
        model = string.lower(model)
        
        MySQL.insert('INSERT IGNORE INTO limitki (model, license) VALUES (?, ?)', { model, "" }, function(id)
            LoadDataFromDB(function()
                TriggerClientEvent("limitki:updateGlobalVehicles", -1, vehiclesData)
            end)
        end)
    end
end)

-- Dodawanie licencji do pojazdu
RegisterNetEvent("limitki:addLicense", function(model, newLicense)
    local src = source
    local license = GetPlayerLicense(src)
    
    if IsPlayerAdmin(src, license) then
        model = string.lower(model)
        
        MySQL.query('DELETE FROM limitki WHERE model = ? AND license = ""', { model }, function()
            MySQL.insert('INSERT IGNORE INTO limitki (model, license) VALUES (?, ?)', { model, newLicense }, function(id)
                LoadDataFromDB(function()
                    TriggerClientEvent("limitki:updateGlobalVehicles", -1, vehiclesData)
                end)
            end)
        end)
    end
end)

-- Usuwanie licencji
RegisterNetEvent("limitki:removeLicense", function(model, targetLicense)
    local src = source
    local license = GetPlayerLicense(src)
    
    if IsPlayerAdmin(src, license) then
        model = string.lower(model)
        
        MySQL.query('DELETE FROM limitki WHERE model = ? AND license = ?', { model, targetLicense }, function(affectedRows)
            LoadDataFromDB(function()
                if not vehiclesData[model] or #vehiclesData[model] == 0 then
                    MySQL.insert('INSERT IGNORE INTO limitki (model, license) VALUES (?, ?)', { model, "" }, function()
                        LoadDataFromDB(function()
                            TriggerClientEvent("limitki:updateGlobalVehicles", -1, vehiclesData)
                        end)
                    end)
                else
                    TriggerClientEvent("limitki:updateGlobalVehicles", -1, vehiclesData)
                end
            end)
        end)
    end
end)

-- Spawn pojazdu dla gracza, który posiada licencję
RegisterNetEvent("limitki:spawnVehicle", function(modelName)
    local src = source
    local license = GetPlayerLicense(src)
    modelName = string.lower(modelName)

    -- Sprawdzenie czy gracz ma uprawnienie do tego auta w bazie danych
    local hasAccess = false
    if vehiclesData[modelName] then
        for _, lic in ipairs(vehiclesData[modelName]) do
            if lic == license then
                hasAccess = true
                break
            end
        end
    end

    if hasAccess then
        TriggerClientEvent("limitki:executeSpawn", src, modelName)
    else
        TriggerClientEvent("limitki:noLicense", src)
    end
end)
local ESX = exports["es_extended"]:getSharedObject()

local isUIOpen = false
local restrictedVehicles = {}
local myLicense = ""
local isAdmin = false

-- Wymuś pobranie bazy ograniczeń i licencji po załadowaniu gracza na serwer
CreateThread(function()
    Wait(3000)
    TriggerServerEvent("limitki:requestSync")
end)

-- Rejestracja komendy otwierania panelu
RegisterCommand("limitki", function()
    TriggerServerEvent("limitki:requestData")
end, false)

-- Ciche przypisywanie danych do gracza w tle (przy wejściu na serwer)
RegisterNetEvent("limitki:syncData", function(vehiclesData, userLicense, adminState)
    restrictedVehicles = vehiclesData or {}
    myLicense = userLicense or ""
    isAdmin = adminState or false
end)

-- Odbieranie danych z serwera i otwieranie UI
RegisterNetEvent("limitki:openUI", function(vehiclesData, userLicense, adminState)
    isUIOpen = true
    restrictedVehicles = vehiclesData or {}
    myLicense = userLicense or ""
    isAdmin = adminState or false

    SetNuiFocus(true, true)
    SendNUIMessage({
        action = "open",
        vehicles = restrictedVehicles,
        myLicense = myLicense,
        isAdmin = isAdmin
    })
end)

-- Odświeżenie danych o pojazdach u WSZYSTKICH graczy bez nadpisywania uprawnień (wywoływane gdy admin wprowadzi zmianę)
RegisterNetEvent("limitki:updateGlobalVehicles", function(vehiclesData)
    restrictedVehicles = vehiclesData or {}

    if isUIOpen then
        SendNUIMessage({
            action = "update",
            vehicles = restrictedVehicles,
            myLicense = myLicense,
            isAdmin = isAdmin
        })
    end
end)

-- Callback NUI: Zamykanie UI
RegisterNUICallback("closeUI", function(data, cb)
    isUIOpen = false
    SetNuiFocus(false, false)
    cb("ok")
end)

-- Callback NUI: Dodawanie pojazdu
RegisterNUICallback("addVehicle", function(data, cb)
    if data and data.model then
        TriggerServerEvent("limitki:addVehicle", data.model)
    end
    cb("ok")
end)

-- Callback NUI: Dodawanie licencji do pojazdu
RegisterNUICallback("addLicense", function(data, cb)
    if data and data.model and data.license then
        TriggerServerEvent("limitki:addLicense", data.model, data.license)
    end
    cb("ok")
end)

-- Callback NUI: Usuwanie licencji
RegisterNUICallback("removeLicense", function(data, cb)
    if data and data.model and data.license then
        TriggerServerEvent("limitki:removeLicense", data.model, data.license)
    end
    cb("ok")
end)

-- Callback NUI: Żądanie spawnu pojazdu z menu
RegisterNUICallback("spawnVehicle", function(data, cb)
    if data and data.model then
        TriggerServerEvent("limitki:spawnVehicle", data.model)
    end
    cb("ok")
end)

-- Powiadomienie o braku licencji
RegisterNetEvent("limitki:noLicense", function()
    ESX.ShowNotification("~r~Nie posiadasz licencji na ten pojazd limitowany!")
end)

-- Realizacja spawnu pojazdu przez klienta
RegisterNetEvent("limitki:executeSpawn", function(modelName)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)
    local heading = GetEntityHeading(playerPed)
    local hash = GetHashKey(modelName)

    RequestModel(hash)
    while not HasModelLoaded(hash) do
        Wait(10)
    end

    local vehicle = CreateVehicle(hash, coords.x, coords.y, coords.z, heading, true, false)
    SetPedIntoVehicle(playerPed, vehicle, -1)
    SetModelAsNoLongerNeeded(hash)

    SetNotificationTextEntry("STRING")
    AddTextComponentString("~g~Pomyślnie zespawnowano pojazd limitowany!")
    DrawNotification(false, true)
end)

-- Wątek sprawdzający dostęp do pojazdu limitowanego
CreateThread(function()
    while true do
        Wait(1000)
        local ped = PlayerPedId()

        if IsPedInAnyVehicle(ped, false) then
            local vehicle = GetVehiclePedIsIn(ped, false)

            if GetPedInVehicleSeat(vehicle, -1) == ped then
                local modelHash = GetEntityModel(vehicle)

                for modelName, licenses in pairs(restrictedVehicles) do
                    if GetHashKey(modelName) == modelHash then
                        local hasAccess = false

                        for _, lic in ipairs(licenses) do
                            if lic == myLicense then
                                hasAccess = true
                                break
                            end
                        end

                        if not hasAccess then
                            ClearPedTasksImmediately(ped)
                            TaskLeaveVehicle(ped, vehicle, 0)
                            ESX.ShowNotification("~r~Nie posiadasz licencji na ten pojazd limitowany!")
                        end

                        break
                    end
                end
            end
        end
    end
end)
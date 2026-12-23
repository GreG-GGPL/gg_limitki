fx_version 'cerulean'
game 'gta5'

author 'GreG_GGPL'
description 'Limited Vehicles System'
version '1.0.0'

client_script 'client/client.lua'
ui_page 'html/ui.html'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/server.lua'
}

dependencies {
    'oxmysql'
}

files {
    'html/ui.html',
    'html/style.css',
    'html/script.js'
}
fx_version 'cerulean'
game 'gta5'

author 'NGT Development'
description 'Advanced Police Job System for QBCore'
version '1.0.0'

shared_scripts {
    '@qb-core/shared/locale.lua',
    'locales/en.lua',
    'config.lua'
}

client_scripts {
    'client/main.lua',
    'client/interactions.lua',
    'client/evidence.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/database.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/sounds/*.ogg'
}

dependencies {
    'qb-core',
    'qb-target',
    'qb-menu',
    'oxmysql'
}

lua54 'yes'

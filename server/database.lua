-- Create necessary database tables
CreateThread(function()
    -- Police duty time tracking
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `police_duty_time` (
            `citizenid` varchar(50) NOT NULL,
            `total_time` int(11) DEFAULT 0,
            `session_start` timestamp NULL DEFAULT NULL,
            `last_updated` timestamp DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`citizenid`)
        )
    ]])

    -- Police certifications
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `police_certifications` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `citizenid` varchar(50) NOT NULL,
            `certification` varchar(100) NOT NULL,
            `issued_by` varchar(50) NOT NULL,
            `issued_date` timestamp DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`)
        )
    ]])

    -- Police subdivisions
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `police_subdivisions` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `citizenid` varchar(50) NOT NULL,
            `subdivision` varchar(100) NOT NULL,
            `assigned_by` varchar(50) NOT NULL,
            `assigned_date` timestamp DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`)
        )
    ]])

    -- Arrest logs
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `police_arrests` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `officer_citizenid` varchar(50) NOT NULL,
            `suspect_citizenid` varchar(50) NOT NULL,
            `charges` text NOT NULL,
            `arrest_date` timestamp DEFAULT CURRENT_TIMESTAMP,
            `location` varchar(255) DEFAULT NULL,
            PRIMARY KEY (`id`)
        )
    ]])

    -- Evidence storage
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `police_evidence` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `officer_citizenid` varchar(50) NOT NULL,
            `evidence_type` varchar(100) NOT NULL,
            `description` text DEFAULT NULL,
            `location` varchar(255) DEFAULT NULL,
            `collected_date` timestamp DEFAULT CURRENT_TIMESTAMP,
            `case_number` varchar(50) DEFAULT NULL,
            PRIMARY KEY (`id`)
        )
    ]])

    print('^2[NGT-PoliceJob]^7 Database tables created successfully')
end)

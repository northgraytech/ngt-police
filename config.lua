Config = {}

-- General Settings
Config.UseTarget = GetConvar('UseTarget', 'false') == 'true'
Config.Locale = 'en'

-- Job Settings
Config.PoliceJobs = {
    'police',
    'bcso',
    'sahp',
    'fbi'
}

-- Grades and Permissions
Config.BossGrades = {4, 5, 6, 7, 8, 9, 10}
Config.SupervisorGrades = {3, 4, 5, 6, 7, 8, 9, 10}

-- Handcuff Settings
Config.HandcuffItem = 'handcuffs'
Config.HandcuffBreakChance = 15 -- Percentage chance to break free
Config.HandcuffBreakTime = 30 -- Seconds before allowing break attempt

-- Evidence Settings
Config.EvidenceLifetime = 604800 -- 7 days in seconds
Config.MaxEvidenceDistance = 100.0

-- Spike Strip Settings
Config.SpikeStripModel = 'p_ld_stinger_s'
Config.SpikeStripDamage = 1000.0

-- Impound Settings
Config.ImpoundPrice = 1500
Config.ImpoundLocations = {
    vector3(409.0, -1623.0, 29.3),
    vector3(-234.0, 6199.0, 31.5)
}

-- Subdivisions
Config.Subdivisions = {
    {name = 'Patrol', description = 'General patrol duties'},
    {name = 'Traffic', description = 'Traffic enforcement'},
    {name = 'Detective', description = 'Criminal investigations'},
    {name = 'SWAT', description = 'Special weapons and tactics'},
    {name = 'K9', description = 'Canine unit'},
    {name = 'Air Support', description = 'Helicopter operations'},
    {name = 'Motorcycle', description = 'Motorcycle patrol'},
    {name = 'Undercover', description = 'Undercover operations'}
}

-- Certifications
Config.Certifications = {
    {name = 'Basic Law Enforcement', description = 'Basic police training'},
    {name = 'Advanced Driving', description = 'High-speed pursuit training'},
    {name = 'Firearms Instructor', description = 'Weapons training certification'},
    {name = 'Field Training Officer', description = 'Training new recruits'},
    {name = 'SWAT Operator', description = 'Special tactics certification'},
    {name = 'K9 Handler', description = 'Canine unit certification'},
    {name = 'Pilot License', description = 'Aircraft operation license'},
    {name = 'Detective', description = 'Criminal investigation certification'}
}

-- Animations
Config.Animations = {
    handcuff = {dict = 'mp_arrest_paired', anim = 'cop_p2_back_right'},
    search = {dict = 'custom@police', anim = 'frisking_01'},
    drag = {dict = 'missfinale_c2mcs_1', anim = 'fin_c2_mcs_1_camman'}
}

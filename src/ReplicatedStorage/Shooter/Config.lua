local Config = {}

Config.Weapon = {
    Damage = 25,
    Range = 500,
    FireCooldown = 0.18,
    MagazineSize = 24,
    ReserveAmmo = 96,
    ReloadSeconds = 1.8,
    HipFov = 70,
    AimFov = 55,
    SprintFov = 78,
}

Config.HitZones = {
    Head = { Kind = "Fatal", Damage = 100 },
    Core = { Kind = "Fatal", Damage = 100 },
    Critical = { Kind = "Critical", Damage = 35, BleedoutSeconds = 30 },
    LeftArm = { Kind = "Arm", Damage = 20 },
    RightArm = { Kind = "Arm", Damage = 20 },
    LeftLeg = { Kind = "Leg", Damage = 20 },
    RightLeg = { Kind = "Leg", Damage = 20 },
    Default = { Kind = "Normal", Damage = Config.Weapon.Damage },
}

return Config

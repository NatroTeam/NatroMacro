PlanterRules := {
    Slots: 3, EmptyTime: 2147483647,
    Hour: 3600, NectarHours: 24, Cap: 100,
    AutoHours: [6, 4, 3, 2, 1.5],
    Automatic: 2, Manual: 1, Off: 0,
    DiceWindowStart: 360, DiceWindowEnd: 900,
    ProgressRetry: 300, MissingRetry: 1800,
    PlacementAttempts: 10, HarvestAttempts: 5, InventoryScroll: 4,
    PollMs: 100, FrameMs: 200, HarvestPromptMs: 2000, WalkTimeout: "T120 L", WalkStart: "D T5 L",
    AutoConfig: "settings\nm_config.ini", ManualConfig: "settings\manual_planters.ini"
}

PlanterRules.SecondsPerPercent := PlanterRules.Hour * PlanterRules.NectarHours / PlanterRules.Cap
PlanterRules.CoverageSeconds := Round(Min(PlanterRules.AutoHours*) * PlanterRules.Hour)
PlanterRules.DaySeconds := PlanterRules.Hour * PlanterRules.NectarHours

PlanterData := Map()
PlanterData.CaseSense := false
PlanterData.Consumables := Map()
PlanterData.Consumables.CaseSense := false
PlanterData.Consumables.Set("PaperPlanter", true, "TicketPlanter", true, "FestivePlanter", true, "StickerPlanter", true)

PlanterData["Dandelion"] := {Nectar: "Comforting", Types: [
    {Name: "PetalPlanter", Rate: 2.13525, GrowTime: 35424},
    {Name: "TackyPlanter", Rate: 1.875, GrowTime: 19188},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "HydroponicPlanter", Rate: 1.4679, GrowTime: 41220},
    {Name: "BlueClayPlanter", Rate: 1.2291, GrowTime: 21096},
    {Name: "HeatTreatedPlanter", Rate: 1.028, GrowTime: 42048},
    {Name: "RedClayPlanter", Rate: 1.014, GrowTime: 21312},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "PesticidePlanter", Rate: 1, GrowTime: 36000},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Bamboo"] := {Nectar: "Comforting", Types: [
    {Name: "HydroponicPlanter", Rate: 1.925, GrowTime: 31428},
    {Name: "PetalPlanter", Rate: 1.6875, GrowTime: 44820},
    {Name: "PesticidePlanter", Rate: 1.6, GrowTime: 22500},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "BlueClayPlanter", Rate: 1.425, GrowTime: 18216},
    {Name: "TackyPlanter", Rate: 1.25, GrowTime: 28800},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "RedClayPlanter", Rate: 1, GrowTime: 21600},
    {Name: "HeatTreatedPlanter", Rate: 1, GrowTime: 43200},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Pine Tree"] := {Nectar: "Comforting", Types: [
    {Name: "HydroponicPlanter", Rate: 1.988, GrowTime: 30456},
    {Name: "PetalPlanter", Rate: 1.62, GrowTime: 46692},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "BlueClayPlanter", Rate: 1.452, GrowTime: 17856},
    {Name: "TackyPlanter", Rate: 1.25, GrowTime: 28800},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "RedClayPlanter", Rate: 1, GrowTime: 21600},
    {Name: "PesticidePlanter", Rate: 1, GrowTime: 36000},
    {Name: "HeatTreatedPlanter", Rate: 1, GrowTime: 43200},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Coconut"] := {Nectar: "Refreshing", Types: [
    {Name: "PlanterOfPlenty", Rate: 2.25, GrowTime: 38412},
    {Name: "CandyPlanter", Rate: 1.5, GrowTime: 9612},
    {Name: "PetalPlanter", Rate: 1.447, GrowTime: 34848},
    {Name: "HydroponicPlanter", Rate: 1.4322, GrowTime: 42264},
    {Name: "BlueClayPlanter", Rate: 1.2138, GrowTime: 21384},
    {Name: "HeatTreatedPlanter", Rate: 1.03, GrowTime: 41976},
    {Name: "RedClayPlanter", Rate: 1.015, GrowTime: 21312},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "TackyPlanter", Rate: 1, GrowTime: 28800},
    {Name: "PesticidePlanter", Rate: 1, GrowTime: 36000},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Strawberry"] := {Nectar: "Refreshing", Types: [
    {Name: "PesticidePlanter", Rate: 1.6, GrowTime: 22500},
    {Name: "CandyPlanter", Rate: 1.5, GrowTime: 9612},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "HydroponicPlanter", Rate: 1.4, GrowTime: 43200},
    {Name: "HeatTreatedPlanter", Rate: 1.345, GrowTime: 32148},
    {Name: "BlueClayPlanter", Rate: 1.2, GrowTime: 21600},
    {Name: "RedClayPlanter", Rate: 1.1725, GrowTime: 18432},
    {Name: "PetalPlanter", Rate: 1.155, GrowTime: 43668},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "TackyPlanter", Rate: 1, GrowTime: 28800},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Blue Flower"] := {Nectar: "Refreshing", Types: [
    {Name: "HydroponicPlanter", Rate: 1.883, GrowTime: 32148},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "TackyPlanter", Rate: 1.5, GrowTime: 19224},
    {Name: "BlueClayPlanter", Rate: 1.407, GrowTime: 18432},
    {Name: "PetalPlanter", Rate: 1.155, GrowTime: 43668},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "RedClayPlanter", Rate: 1, GrowTime: 21600},
    {Name: "PesticidePlanter", Rate: 1, GrowTime: 36000},
    {Name: "HeatTreatedPlanter", Rate: 1, GrowTime: 43200},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Pineapple"] := {Nectar: "Satisfying", Types: [
    {Name: "PetalPlanter", Rate: 2.1675, GrowTime: 34884},
    {Name: "CandyPlanter", Rate: 1.5, GrowTime: 9612},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "PesticidePlanter", Rate: 1.3, GrowTime: 36000},
    {Name: "TackyPlanter", Rate: 1.25, GrowTime: 28800},
    {Name: "RedClayPlanter", Rate: 1.218, GrowTime: 21312},
    {Name: "HeatTreatedPlanter", Rate: 1.03, GrowTime: 41976},
    {Name: "HydroponicPlanter", Rate: 1.025, GrowTime: 42156},
    {Name: "BlueClayPlanter", Rate: 1.0125, GrowTime: 21348},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Sunflower"] := {Nectar: "Satisfying", Types: [
    {Name: "PetalPlanter", Rate: 2.01225, GrowTime: 37584},
    {Name: "TackyPlanter", Rate: 1.875, GrowTime: 19224},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "PesticidePlanter", Rate: 1.3, GrowTime: 36000},
    {Name: "RedClayPlanter", Rate: 1.2501, GrowTime: 20736},
    {Name: "HeatTreatedPlanter", Rate: 1.0835, GrowTime: 39888},
    {Name: "HydroponicPlanter", Rate: 1.075, GrowTime: 40212},
    {Name: "BlueClayPlanter", Rate: 1.0375, GrowTime: 20844},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Pumpkin"] := {Nectar: "Satisfying", Types: [
    {Name: "PetalPlanter", Rate: 1.9275, GrowTime: 39240},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "PesticidePlanter", Rate: 1.3, GrowTime: 36000},
    {Name: "RedClayPlanter", Rate: 1.266, GrowTime: 20484},
    {Name: "TackyPlanter", Rate: 1.25, GrowTime: 28800},
    {Name: "HeatTreatedPlanter", Rate: 1.11, GrowTime: 38952},
    {Name: "HydroponicPlanter", Rate: 1.105, GrowTime: 39096},
    {Name: "BlueClayPlanter", Rate: 1.0525, GrowTime: 20556},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Stump"] := {Nectar: "Motivating", Types: [
    {Name: "PlanterOfPlenty", Rate: 2.25, GrowTime: 38412},
    {Name: "HeatTreatedPlanter", Rate: 1.442, GrowTime: 41940},
    {Name: "HydroponicPlanter", Rate: 1.375, GrowTime: 31428},
    {Name: "PesticidePlanter", Rate: 1.3, GrowTime: 36000},
    {Name: "CandyPlanter", Rate: 1.2, GrowTime: 14400},
    {Name: "BlueClayPlanter", Rate: 1.1875, GrowTime: 18216},
    {Name: "PetalPlanter", Rate: 1.095, GrowTime: 46044},
    {Name: "RedClayPlanter", Rate: 1.015, GrowTime: 21312},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "TackyPlanter", Rate: 1, GrowTime: 28800},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Spider"] := {Nectar: "Motivating", Types: [
    {Name: "PesticidePlanter", Rate: 2.08, GrowTime: 22500},
    {Name: "PetalPlanter", Rate: 1.5, GrowTime: 33588},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "HeatTreatedPlanter", Rate: 1.4, GrowTime: 43200},
    {Name: "CandyPlanter", Rate: 1.2, GrowTime: 14400},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "BlueClayPlanter", Rate: 1, GrowTime: 21600},
    {Name: "RedClayPlanter", Rate: 1, GrowTime: 21600},
    {Name: "TackyPlanter", Rate: 1, GrowTime: 28800},
    {Name: "HydroponicPlanter", Rate: 1, GrowTime: 43200},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Mushroom"] := {Nectar: "Motivating", Types: [
    {Name: "HeatTreatedPlanter", Rate: 1.8795, GrowTime: 32184},
    {Name: "TackyPlanter", Rate: 1.5, GrowTime: 19224},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "PesticidePlanter", Rate: 1.3, GrowTime: 36000},
    {Name: "CandyPlanter", Rate: 1.2, GrowTime: 14400},
    {Name: "RedClayPlanter", Rate: 1.17125, GrowTime: 18432},
    {Name: "PetalPlanter", Rate: 1.1575, GrowTime: 43560},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "BlueClayPlanter", Rate: 1, GrowTime: 21600},
    {Name: "HydroponicPlanter", Rate: 1, GrowTime: 43200},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Rose"] := {Nectar: "Motivating", Types: [
    {Name: "HeatTreatedPlanter", Rate: 1.974, GrowTime: 30672},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "PesticidePlanter", Rate: 1.3, GrowTime: 36000},
    {Name: "RedClayPlanter", Rate: 1.205, GrowTime: 17928},
    {Name: "CandyPlanter", Rate: 1.2, GrowTime: 14400},
    {Name: "PetalPlanter", Rate: 1.09, GrowTime: 46260},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "BlueClayPlanter", Rate: 1, GrowTime: 21600},
    {Name: "TackyPlanter", Rate: 1, GrowTime: 28800},
    {Name: "HydroponicPlanter", Rate: 1, GrowTime: 43200},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Pepper"] := {Nectar: "Invigorating", Types: [
    {Name: "PlanterOfPlenty", Rate: 2.25, GrowTime: 38412},
    {Name: "HeatTreatedPlanter", Rate: 2.044, GrowTime: 29592},
    {Name: "RedClayPlanter", Rate: 1.476, GrowTime: 17568},
    {Name: "PetalPlanter", Rate: 1.04, GrowTime: 48492},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "BlueClayPlanter", Rate: 1, GrowTime: 21600},
    {Name: "TackyPlanter", Rate: 1, GrowTime: 28800},
    {Name: "PesticidePlanter", Rate: 1, GrowTime: 36000},
    {Name: "HydroponicPlanter", Rate: 1, GrowTime: 43200},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Mountain Top"] := {Nectar: "Invigorating", Types: [
    {Name: "PlanterOfPlenty", Rate: 2.25, GrowTime: 38412},
    {Name: "HeatTreatedPlanter", Rate: 1.75, GrowTime: 34560},
    {Name: "RedClayPlanter", Rate: 1.35, GrowTime: 19224},
    {Name: "HydroponicPlanter", Rate: 1.25, GrowTime: 34560},
    {Name: "BlueClayPlanter", Rate: 1.125, GrowTime: 19224},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "TackyPlanter", Rate: 1, GrowTime: 28800},
    {Name: "PesticidePlanter", Rate: 1, GrowTime: 36000},
    {Name: "PetalPlanter", Rate: 1, GrowTime: 50400},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Clover"] := {Nectar: "Invigorating", Types: [
    {Name: "HeatTreatedPlanter", Rate: 1.638, GrowTime: 36936},
    {Name: "TackyPlanter", Rate: 1.5, GrowTime: 19224},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "RedClayPlanter", Rate: 1.302, GrowTime: 19908},
    {Name: "HydroponicPlanter", Rate: 1.17, GrowTime: 38052},
    {Name: "PetalPlanter", Rate: 1.16, GrowTime: 43452},
    {Name: "BlueClayPlanter", Rate: 1.085, GrowTime: 19908},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "PesticidePlanter", Rate: 1, GrowTime: 36000},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

PlanterData["Cactus"] := {Nectar: "Invigorating", Types: [
    {Name: "HeatTreatedPlanter", Rate: 1.701, GrowTime: 35568},
    {Name: "PlanterOfPlenty", Rate: 1.5, GrowTime: 57600},
    {Name: "RedClayPlanter", Rate: 1.329, GrowTime: 19512},
    {Name: "HydroponicPlanter", Rate: 1.25, GrowTime: 34560},
    {Name: "BlueClayPlanter", Rate: 1.125, GrowTime: 19224},
    {Name: "PetalPlanter", Rate: 1.035, GrowTime: 48708},
    {Name: "PlasticPlanter", Rate: 1, GrowTime: 7200},
    {Name: "CandyPlanter", Rate: 1, GrowTime: 14400},
    {Name: "TackyPlanter", Rate: 1, GrowTime: 28800},
    {Name: "PesticidePlanter", Rate: 1, GrowTime: 36000},
    {Name: "PaperPlanter", Rate: 0.75, GrowTime: 3600},
    {Name: "TicketPlanter", Rate: 2, GrowTime: 7200}
]}

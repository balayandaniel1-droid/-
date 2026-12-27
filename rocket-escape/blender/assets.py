from rockets import ROCKETS
from pets import PETS
from props import PROPS
from lands import LANDS
from sky import SKIES
from space import SPACE
from eggs import EGGS
from auras import AURAS
from stickers import STICKERS
from outlines import plates
PACKS = {"Rockets": ROCKETS, "Pets": PETS, "Eggs": EGGS, "Auras": AURAS, "Props": PROPS, "Lands": LANDS, "Sky": SKIES, "Space": SPACE, "Stickers": STICKERS}
# models that the interface shows as 3D icons
ICONS = [*ROCKETS, *PETS, *EGGS,
         "PlanetEarth", "PlanetMoon", "PlanetMars", "PlanetIce", "PlanetCrystal", "PlanetGolden",
         "Planter", "Lamp", "MushroomSmall", "Dish", "Rover", "CrystalCluster", "HoloGlobe", "Astrolabe", "GoldTree", "Obelisk",
         "PortalGate", "Meteor", "SpaceRing", "FuelOrb", "Booster", "Artifact"]
PACKS["Outlines"] = plates(PACKS.values(), ICONS)

from rockets import ROCKETS
from pets import PETS
from props import PROPS
from lands import LANDS
from sky import SKIES
from space import SPACE
from eggs import EGGS
from auras import AURAS
from stickers import STICKERS
import titans, titans2, landmarks, landmarks2, themes, fleet  # noqa: add their models to the packs above
from outlines import plates
PACKS = {"Rockets": ROCKETS, "Pets": PETS, "Eggs": EGGS, "Auras": AURAS, "Props": PROPS, "Lands": LANDS, "Sky": SKIES, "Space": SPACE, "Stickers": STICKERS}
# models that the interface shows as 3D icons
ICONS = [*ROCKETS, *PETS, *EGGS, *[name for name in LANDS if name.startswith("Planet")],
         "Planter", "Lamp", "MushroomSmall", "Dish", "Rover", "CrystalCluster", "HoloGlobe", "Astrolabe", "GoldTree", "Obelisk",
         "PortalGate", "Meteor", "SpaceRing", "FuelOrb", "Booster", "Artifact"]
PACKS["Outlines"] = plates(PACKS.values(), ICONS)

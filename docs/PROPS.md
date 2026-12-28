# Props

The maps' cars, street lights, barriers, barrels and other props (M7,
`docs/M7_LOOK_DESIGN.md`) are free models from the Roblox Creator Store, all
by verified creators. They live in `assets/Props.rbxm`, which Rojo puts in
`ServerStorage.Props`; `MapKit.prop` places them by name.

Before saving, every model was stripped of scripts, sounds, click detectors,
proximity prompts and seats. Its parts were anchored with touch events off,
its lights set to cast no shadows (range 24 at most, tagged `PropLight`), and
it was pivoted to its bottom centre at the origin. Each model keeps its
source in the attribute `SourceAssetId`.

Thanks to the creators:

| Prop | Store item | Creator |
|---|---|---|
| WreckedCar | [PBR Wrecked Car](https://create.roblox.com/store/asset/8027653806) | eatnoodls |
| BoxVan | [Mesh Van / Truck / Box Truck (closed back)](https://create.roblox.com/store/asset/7170735914) | alosks |
| CarGordw | [Car mesh](https://create.roblox.com/store/asset/11328031226) | Gordw |
| CarArti | [Car (Mesh)](https://create.roblox.com/store/asset/11573553721) | ArtiDemonBoy |
| SandbagBarrier | [Sandbag Barrier](https://create.roblox.com/store/asset/5678434293) | vx0rn |
| SandbagCorner | [Sandbags Corner](https://create.roblox.com/store/asset/5678429543) | vx0rn |
| ConcreteBarrier | [Concrete Barrier](https://create.roblox.com/store/asset/91071319) | HabaneroDude |
| StreetLight | [Street light](https://create.roblox.com/store/asset/404475960) | Simoon68 |
| StreetLamp | [Street Lamp Light](https://create.roblox.com/store/asset/15472204631) | BryanROBLOXgamer10 |
| HangingLantern | [Hanging Lantern](https://create.roblox.com/store/asset/5761621625) | Saudiperson |
| Dumpster | [Trash Dumpster](https://create.roblox.com/store/asset/96257169) | TofuBytes |
| Container | [Shipping container](https://create.roblox.com/store/asset/11915902478) | DesiredDestinyx1 |
| OilBarrel | [PBR Oil Barrel](https://create.roblox.com/store/asset/9021582812) | Wabbiits |
| Pallet | [Wood Pallet (Mesh)](https://create.roblox.com/store/asset/4113295011) | bearduckmonkey |
| TireStack | [Tire Stack](https://create.roblox.com/store/asset/9504148189) | RealgrumpyKitten1 |
| Cone | [Traffic Cone](https://create.roblox.com/store/asset/23153487) | Roblox |
| RoadClosed | [Road Closed Sign](https://create.roblox.com/store/asset/250378973) | NewYorkStateRoadgeek |

`Vehicles.car` (`src/server/Maps/Vehicles.luau`) places CarArti with its own texture taken off and smooth paint
instead, and `Vehicles.van` does the same to the BoxVan's roller door. CarGordw is
in the file but no map places it.

The meshes and textures stay hosted by Roblox under the creators' accounts:
the file holds references to them, not copies. If a creator takes an item
down, that prop's mesh stops loading in the game.

## Adding a prop

1. Insert a free model from a verified creator in Studio.
2. Strip it as above and keep it small: under about 20 parts, no unions.
3. Add it to `ServerStorage.Props`, export the folder over `assets/Props.rbxm`
   and add a row here.
4. Place it with `MapKit.prop(map, "<Name>", base, yaw, scale)`. If players
   take cover behind it, use `MapKit.propCover`, so a grey-box block stands in
   if it fails to load. `lune run tests/Map01.spec.luau` (to `Map13`) checks that it stands
   on ground and clear of walls, spawns and other props.

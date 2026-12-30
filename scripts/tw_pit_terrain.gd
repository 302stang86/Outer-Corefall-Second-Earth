extends Terrain
# Stand-in "terrain" for the Orrery Pit: CraterWall only asks a Terrain for height_at(x, z) in world metres, so this answers from the pit's own heightmap.

var pit: Node3D

func height_at(x: float, z: float) -> float:
	return pit.height_at(x - pit.ORIGIN.x, z - pit.ORIGIN.z)

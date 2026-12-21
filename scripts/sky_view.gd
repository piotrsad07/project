class_name SkyView
extends Node3D
## Draws the time of day and the weather: tints the sun and drops rain or snow around the camera.

const NIGHT_COLOR := Color(0.45, 0.55, 0.9)
const NIGHT_ENERGY := 0.3

var _state: GameState
var _sun: DirectionalLight3D
var _camera_rig: Node3D
var _particles := CPUParticles3D.new()


func setup(state: GameState, sun: DirectionalLight3D, camera_rig: Node3D) -> void:
	_state = state
	_sun = sun
	_camera_rig = camera_rig
	var drop := BoxMesh.new()
	drop.size = Vector3(0.06, 0.25, 0.06)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	drop.material = material
	_particles.mesh = drop
	_particles.amount = 600
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = Vector3(30.0, 0.5, 30.0)
	_particles.direction = Vector3.DOWN
	_particles.spread = 0.0
	_particles.initial_velocity_min = 8.0
	_particles.initial_velocity_max = 10.0
	_particles.gravity = Vector3.ZERO
	_particles.lifetime = 1.6
	_particles.emitting = false
	add_child(_particles)


func _process(_delta: float) -> void:
	if _state == null:
		return
	var weather := WeatherService.today(_state.rules.weather, _state.clock)
	var color := weather.light_color if weather != null else Color.WHITE
	var energy := weather.light_energy if weather != null else 1.0
	var night := _state.clock.is_night()
	_sun.light_color = color * NIGHT_COLOR if night else color
	_sun.light_energy = energy * NIGHT_ENERGY if night else energy
	var wet := weather != null and weather.particle_color.a > 0.0
	_particles.emitting = wet
	_particles.speed_scale = 0.0 if _state.clock.paused else 1.0
	if wet:
		_particles.color = weather.particle_color
		_particles.position = _camera_rig.position + Vector3(0.0, 12.0, 0.0)

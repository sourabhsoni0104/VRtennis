class_name CourtConstants
extends RefCounted



const FIXED_DT: float = 1.0 / 120.0
const GRAVITY: float = 9.81
const AIR_DENSITY: float = 1.21

const BALL_MASS: float = 0.057
const BALL_RADIUS: float = 0.0335
const BALL_AREA: float = PI * BALL_RADIUS * BALL_RADIUS
const DRAG_COEFFICIENT: float = 0.55
const HIGH_SPIN_DRAG_COEFFICIENT: float = 0.65
const HIGH_SPIN_THRESHOLD_RPM: float = 4000.0
const SPIN_FLIGHT_RETAINED_PER_SECOND: float = 0.95
const SPIN_BOUNCE_RETENTION: float = 0.70
const SECONDS_PER_MINUTE: float = 60.0
const AERODYNAMIC_FORCE_FACTOR: float = 0.50
const LIFT_COEFFICIENT_NUMERATOR: float = 0.60
const LIFT_COEFFICIENT_DENOMINATOR: float = 2.60

const HALF_COURT_LENGTH: float = 11.885
const SERVICE_LINE_DISTANCE: float = 6.40
const SINGLES_HALF_WIDTH: float = 4.115
const DOUBLES_HALF_WIDTH: float = 5.485
const NET_POST_X: float = 6.40
const NET_CENTRE_HEIGHT: float = 0.914
const NET_POST_HEIGHT: float = 1.07
const NET_CORD_BAND: float = 0.05
const LINE_WIDTH: float = 0.05

const HARD_VERTICAL_COR: float = 0.75
const HARD_FRICTION: float = 0.60
const CLAY_VERTICAL_COR: float = 0.85
const CLAY_FRICTION: float = 0.75
const GRASS_VERTICAL_COR: float = 0.70
const GRASS_FRICTION: float = 0.45







const BASELINE_RUNBACK: float = 6.40
const SIDELINE_RUNOFF: float = 3.66
const FENCE_OFFSET: float = 0.05
const FENCE_HEIGHT: float = 3.66
const FENCE_HALF_WIDTH: float = DOUBLES_HALF_WIDTH + SIDELINE_RUNOFF + FENCE_OFFSET
const FENCE_HALF_LENGTH: float = HALF_COURT_LENGTH + BASELINE_RUNBACK + FENCE_OFFSET





const OUT_OF_PLAY_CLEARANCE: float = 2.0
const OUT_OF_PLAY_MARGIN: float = BASELINE_RUNBACK + FENCE_OFFSET + OUT_OF_PLAY_CLEARANCE
const NET_POSITION_EPSILON: float = 0.001


const VECTOR_EPSILON: float = 0.000001
const SLIP_EPSILON_SQUARED: float = 0.0000001


const ROLLING_LINEAR_IMPULSE_FACTOR: float = 2.0 / 7.0
const ROLLING_ANGULAR_IMPULSE_FACTOR: float = 2.5
const NET_DRIBBLE_CHANCE: float = 0.40
const NET_DRIBBLE_SPEED_SCALE: float = 0.15
const NET_CORD_UPWARD_SPEED: float = 1.5










const GROUND_REST_SPEED: float = 0.3
const GROUND_CONTACT_EPSILON: float = 0.0001
const HARD_ROLLING_DECELERATION: float = 0.49
const CLAY_ROLLING_DECELERATION: float = 0.78
const GRASS_ROLLING_DECELERATION: float = 0.64
const ROLL_STOP_SPEED: float = 0.02





const FENCE_COR: float = 0.30
const FENCE_TANGENTIAL_RETENTION: float = 0.50
const FENCE_SPIN_RETENTION: float = 0.30







const NET_POST_RADIUS: float = 0.042
const NET_POST_COR: float = 0.55
const NET_POST_TANGENTIAL_RETENTION: float = 0.80
const NET_POST_SPIN_RETENTION: float = 0.70








const NET_TAPE_COR: float = 0.40
const NET_TAPE_TANGENTIAL_RETENTION: float = 0.80
const NET_TAPE_ROLL_OFF_SPEED: float = 0.30
const NET_TAPE_TOP_NORMAL_MIN_Y: float = 0.7071



const SWEEP_SAMPLE_SPACING_RADII: float = 0.5
const SWEEP_BISECTION_ITERATIONS: int = 12
const SWEEP_BISECTION_SPLIT: float = 0.5
const SWEEP_MAX_SAMPLES: int = 256





const BODY_COR: float = 0.20
const BODY_TANGENTIAL_RETENTION: float = 0.60
const BODY_SPIN_RETENTION: float = 0.30
const PLAYER_BODY_HEIGHT: float = 1.75
const PLAYER_BODY_RADIUS: float = 0.20

const BODY_SEPARATION_EPSILON: float = 0.0001


const RACKET_TIMING_WINDOW_MS: float = 60.0
const RACKET_MIN_PACE_SCALE: float = 0.60
const RACKET_POWER_SCALE_RANGE: float = 0.40
const RACKET_MAX_AIM_YAW_DEGREES: float = 25.0
const RACKET_AIM_TIMING_BASE: float = 0.50
const RACKET_MISHIT_YAW_STD_DEGREES: float = 8.0
const RACKET_AIM_LAUNCH_DEGREES: float = 6.0
const RACKET_MISHIT_LAUNCH_STD_DEGREES: float = 4.0
const LOW_CONTACT_HEIGHT: float = 0.50
const LOW_CONTACT_LAUNCH_ADDITION_DEGREES: float = 6.0
const LOW_CONTACT_PACE_SCALE: float = 0.85
const OVERHEAD_CONTACT_HEIGHT: float = 1.60
const OVERHEAD_LAUNCH_REDUCTION_DEGREES: float = 5.0
const OVERHEAD_PACE_SCALE: float = 1.20
const SECOND_SERVE_POWER_CAP: float = 0.80


const FLAT_SPEED: float = 40.0
const TOPSPIN_SPEED: float = 34.0
const SLICE_SPEED: float = 28.0
const LOB_SPEED: float = 18.0
const DROP_SPEED: float = 10.0
const FLAT_SERVE_SPEED: float = 45.0
const KICK_SERVE_SPEED: float = 36.0


const FLAT_SPIN_RPM: float = 300.0
const TOPSPIN_RPM: float = 3200.0
const SLICE_SPIN_RPM: float = -2400.0
const LOB_SPIN_RPM: float = 1500.0
const DROP_SPIN_RPM: float = -1800.0
const KICK_SERVE_SPIN_RPM: float = 3200.0


const FLAT_LAUNCH_DEGREES: float = 4.0
const TOPSPIN_LAUNCH_DEGREES: float = 9.0
const SLICE_LAUNCH_DEGREES: float = 6.0
const LOB_LAUNCH_DEGREES: float = 38.0
const DROP_LAUNCH_DEGREES: float = 20.0
const SERVE_LAUNCH_DEGREES: float = -6.0


const RNG_MULTIPLIER: int = 1103515245
const RNG_INCREMENT: int = 12345
const RNG_MASK: int = 0x7fffffff
const RNG_DIVISOR: float = 2147483648.0
const CONTACT_TICK_HASH: int = 73856093
const CONTACT_TYPE_HASH: int = 19349663
const CONTACT_TIMING_HASH: int = 83492791
const CONTACT_AIM_X_HASH: int = 2654435761
const CONTACT_AIM_Y_HASH: int = 97531
const NET_RNG_SALT: int = 0x4e4554
const CONTACT_TIMING_QUANTIZATION: float = 10.0
const CONTACT_AIM_QUANTIZATION: float = 1000.0



const TEAM_COUNT: int = 2
const TEAM_HOST: int = 0
const TEAM_GUEST: int = 1
const NO_PLAYER: int = -1
const SINGLES_PLAYER_COUNT: int = 2
const DOUBLES_PLAYER_COUNT: int = 4
const PLAYERS_PER_TEAM_DOUBLES: int = 2
const LAST_SIDE_INDEX: int = 1


const POINTS_TO_WIN_GAME: int = 4
const DEUCE_POINT_COUNT: int = 3
const POINT_MARGIN_TO_WIN_GAME: int = 2
const GAMES_TO_WIN_SET: int = 6
const GAME_MARGIN_TO_WIN_SET: int = 2
const TIEBREAK_TRIGGER_GAMES: int = 6
const TIEBREAK_POINTS_TO_WIN: int = 7
const SUPER_TIEBREAK_POINTS_TO_WIN: int = 10
const TIEBREAK_POINT_MARGIN: int = 2
const TIEBREAK_CHANGE_ENDS_INTERVAL: int = 6
const TIEBREAK_SERVE_TURN_LENGTH: int = 2
const TIEBREAK_FIRST_TURN_OFFSET: int = 1
const SERVES_PER_POINT: int = 2
const MAX_BOUNCES_PER_SIDE: int = 1
const MAX_HITS_PER_SIDE: int = 1


const BEST_OF_ONE_SET: int = 1
const BEST_OF_THREE_SETS: int = 3
const BEST_OF_FIVE_SETS: int = 5
const SET_MAJORITY_DIVISOR: int = 2
const SET_MAJORITY_OFFSET: int = 1
const ZERO_BASED_OFFSET: int = 1


const GAMES_PER_END_CHANGE: int = 2
const ODD_GAME_REMAINDER: int = 1
const SERVE_SIDE_ALTERNATION: int = 2


const POINT_NAMES: Array[StringName] = [&"love", &"15", &"30", &"40"]
const POINT_NAME_ADVANTAGE: StringName = &"advantage"
const POINT_NAME_DEUCE: StringName = &"deuce"

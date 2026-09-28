class_name RallyUmpire
extends RefCounted











var engine: ScoreEngine



var _serve_clipped_cord: bool = false


func _init(score_engine: ScoreEngine = null) -> void:
	engine = score_engine if score_engine != null else ScoreEngine.new()



func observe_ball(event: BallEvent) -> Array[RuleOutcome]:
	match event.type:
		BallEvent.Type.BOUNCE:
			return _observe_bounce(event)
		BallEvent.Type.NET_CORD:
			
			
			if engine.state.serve_in_flight:
				_serve_clipped_cord = true
			return []
		BallEvent.Type.NET_STOP:
			return engine.apply(PointEvent.ball_dead(PointEvent.CAUSE_NET_STOP))
		BallEvent.Type.OUT_OF_PLAY, BallEvent.Type.FENCE, BallEvent.Type.NET_POST:
			
			
			
			return engine.apply(PointEvent.ball_bounced(ScoreEngine.ZONE_OUT, false))
		_:
			return []


func _observe_bounce(event: BallEvent) -> Array[RuleOutcome]:
	var clipped: bool = _serve_clipped_cord
	_serve_clipped_cord = false
	
	
	
	
	if (
		clipped
		and engine.state.serve_in_flight
		and event.in_bounds
		and event.zone == engine.required_service_zone()
	):
		return engine.apply(PointEvent.let_call())
	return engine.apply(PointEvent.ball_bounced(event.zone, event.in_bounds))




func observe_hit(player_id: int, hit_count: int = CourtConstants.MAX_HITS_PER_SIDE) -> Array[RuleOutcome]:
	return engine.apply(PointEvent.ball_hit(player_id, hit_count))



func observe_unreturned() -> Array[RuleOutcome]:
	return engine.apply(PointEvent.ball_dead(PointEvent.CAUSE_NOT_RETURNED))


func observe_net_touch(player_id: int) -> Array[RuleOutcome]:
	return engine.apply(PointEvent.ball_dead(PointEvent.CAUSE_NET_TOUCH, player_id))


func observe_body_touch(player_id: int) -> Array[RuleOutcome]:
	return engine.apply(PointEvent.ball_dead(PointEvent.CAUSE_BODY_TOUCH, player_id))



func observe_service_fault() -> Array[RuleOutcome]:
	_serve_clipped_cord = false
	return engine.apply(PointEvent.serve_fault())


func reset() -> void:
	_serve_clipped_cord = false

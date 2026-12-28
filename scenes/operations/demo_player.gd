class_name DemoPlayer
extends RefCounted
## Plays one correct move of an operation. Used by the demo mode's auto-play.


static func act(view: OperationView) -> void:
	var logic := view.logic
	if not logic.is_playing():
		return
	if logic is TuningLogic:
		var t := logic as TuningLogic
		if t.is_on_station() and t.nearest_station().target:
			t.lock()
		else:
			t.set_dial(move_toward(t.dial, t.target, 12.0))
	elif logic is MorseLogic:
		var m := logic as MorseLogic
		var symbol := m.expected()[m.entered.length()]
		if m.phase == MorseLogic.Phase.RECEIVE:
			m.enter_symbol(symbol)
			return
		if m.use_battery and m.battery < 0.4:
			m.charge()
			return
		if m.stealth and m.exposure > 0.5:
			m.tick(0.8)
			return
		m.key_down()
		m.tick(m.dot_time if symbol == "." else m.dash_time)
		m.key_up()
	elif logic is CipherLogic:
		var c := logic as CipherLogic
		for i in c.groups.size():
			if c.slots[i] != c.answer_for(i):
				c.select(i)
				c.place(c.answer_for(i))
				return
		c.submit()
	elif logic is MapLogic:
		var mp := logic as MapLogic
		mp.mark(str(mp.targets[mp.marked.size()].place))
	elif logic is ChoiceLogic:
		var ch := logic as ChoiceLogic
		(view as ChoiceView).pick(str(ch.answers()[ch.picked.size()]))
	elif logic is RelayLogic:
		var r := logic as RelayLogic
		if r.battery[r.marching()] <= 0 and r.fuel > 0:
			r.charge()
		else:
			r.swap()
	elif logic is PowerLogic:
		var p := logic as PowerLogic
		p.level = 0.5
		p.tick(0.5)

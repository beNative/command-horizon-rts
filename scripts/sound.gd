extends Node
var levels=[0.35,0.65,0.65,0.65]
var groups=["music","effects","ui","voices"]
var bank={}
var voices=[]
var engine
var last={}
var muted=false
var faction=0

func _ready():
	for i in 18:
		var player=AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	loop(0,"music/horizon",0.76)
	loop(1,"effects/wind",0.76)
	loop(2,"effects/engine",0.0)
	engine=voices[2]

func set_faction(index):
	if faction==index: return
	faction=index
	loop(0,["music/horizon","music/iron","music/dust"][index],.76)

func stream(key):
	if faction and key.begins_with("voices/"):
		key="voices/"+["","iron_","dust_"][faction]+key.get_file()
	if not bank.has(key):
		var path="user://audio/"+key+".wav"
		bank[key]=AudioStreamWAV.load_from_file(path) if FileAccess.file_exists(path) else load("res://audio/"+key+".wav")
	return bank[key]

func loop(i,key,gain):
	var p=voices[i]
	p.stream=stream(key)
	if not p.stream: return
	p.stream.loop_end=p.stream.get_length()*p.stream.mix_rate
	p.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	p.set_meta("group",0 if i==0 else 1)
	p.set_meta("gain",gain)
	p.play()
	mix(false)

func mix(driving):
	voices[2].set_meta("gain",0.39 if driving else 0.0)
	for i in 3:
		var p=voices[i]
		if p.has_meta("group"):
			p.volume_db=linear_to_db(maxf(0.0001,levels[p.get_meta("group")]*p.get_meta("gain")))

func play(key):
	var group=groups.find(key.get_slice("/",0))
	var now=Time.get_ticks_msec()
	if muted or now-last.get(key,-10000)<[0,105,70,1300][group]: return
	last[key]=now
	for i in range(3,voices.size()):
		var p=voices[i]
		if group==3 and i!=3: break
		if group!=3 and (i==3 or p.playing): continue
		p.stream=stream(key)
		p.volume_db=linear_to_db(maxf(0.0001,levels[group]*(0.39 if group==1 else 0.84)))
		p.pitch_scale=randf_range(0.86,1.08) if group==1 else 1.0
		p.play()
		break

func drain():
	muted=true
	for player in voices:
		player.stop()
		player.stream=null
	bank.clear()
	# The audio thread advances in real time. A long render/capture frame
	# can consume a scene timer before the mixer has released its streams.
	var deadline=Time.get_ticks_msec()+400
	while Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	for i in 4: await get_tree().process_frame

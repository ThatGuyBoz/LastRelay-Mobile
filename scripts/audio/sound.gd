extends Node

var enabled = true
var clips = {}
var voices = []
var last = {}
var next = 0

var music=AudioStreamPlayer.new()
var tracks={}
var active_track=""
var flame=AudioStreamPlayer.new()
var flame_time=0.0
var groans=[]
const BANK={
 "tap": [
  "res://assets/audio/relay_audio/ui/click.wav"
 ],
 "error": [
  "res://assets/audio/relay_audio/ui/error.wav"
 ],
 "wave": [
  "res://assets/audio/relay_audio/stings/night_falls.wav"
 ],
 "clear": [
  "res://assets/audio/relay_audio/stings/day_breaks.wav"
 ],
 "win": [
  "res://assets/audio/relay_audio/stings/wave_cleared.wav"
 ],
 "loss": [
  "res://assets/audio/relay_audio/stings/game_over.wav"
 ],
 "pump": [
  "res://assets/audio/relay_audio/guns/shotgun_0.wav",
  "res://assets/audio/relay_audio/guns/shotgun_1.wav",
  "res://assets/audio/relay_audio/guns/shotgun_2.wav"
 ],
 "rifle": [
  "res://assets/audio/relay_audio/guns/rifle_0.wav",
  "res://assets/audio/relay_audio/guns/rifle_1.wav",
  "res://assets/audio/relay_audio/guns/rifle_2.wav"
 ],
 "turret": [
  "res://assets/audio/relay_audio/guns/turret_0.wav",
  "res://assets/audio/relay_audio/guns/turret_1.wav",
  "res://assets/audio/relay_audio/guns/turret_2.wav"
 ],
 "smg": [
  "res://assets/audio/relay_audio/guns/pistol_0.wav",
  "res://assets/audio/relay_audio/guns/pistol_1.wav",
  "res://assets/audio/relay_audio/guns/pistol_2.wav"
 ],
 "reload": [
  "res://assets/audio/relay_audio/guns/reload.wav"
 ],
 "flesh": [
  "res://assets/audio/relay_audio/hits/flesh_0.wav",
  "res://assets/audio/relay_audio/hits/flesh_1.wav",
  "res://assets/audio/relay_audio/hits/flesh_2.wav"
 ],
 "splat": [
  "res://assets/audio/relay_audio/hits/kill_splat_0.wav",
  "res://assets/audio/relay_audio/hits/kill_splat_1.wav",
  "res://assets/audio/relay_audio/hits/kill_splat_2.wav"
 ],
 "critical": [
  "res://assets/audio/relay_audio/hits/critical.wav"
 ],
 "build": [
  "res://assets/audio/relay_audio/build/place.wav"
 ],
 "wall": [
  "res://assets/audio/relay_audio/build/barricade_hit.wav"
 ],
 "upgrade": [
  "res://assets/audio/relay_audio/build/upgrade.wav"
 ],
 "sell": [
  "res://assets/audio/relay_audio/build/sell.wav"
 ],
 "repair": [
  "res://assets/audio/relay_audio/build/repair.wav"
 ],
 "burn": [
  "res://assets/audio/relay_audio/build/flamethrower_loop.wav"
 ],
 "howl": [
  "res://assets/audio/relay_audio/boss/cinder_roar.wav"
 ],
 "slam": [
  "res://assets/audio/relay_audio/boss/cinder_slam.wav"
 ],
 "hurt": [
  "res://assets/audio/impact_grunt.wav"
 ],
 "death": [
  "res://assets/audio/relay_audio/player/death.wav"
 ],
 "step": [
  "res://assets/audio/relay_audio/player/step.wav"
 ],
 "spit": [
  "res://assets/audio/relay_audio/zombies/spitter_spit.wav"
 ],
 "break": [
  "res://assets/audio/relay_audio/build/barricade_break.wav"
 ],
 "walker_death": [
  "res://assets/audio/relay_audio/zombies/walker_death_0.wav",
  "res://assets/audio/relay_audio/zombies/walker_death_1.wav"
 ],
 "walker_groan": [
  "res://assets/audio/relay_audio/zombies/walker_groan_0.wav",
  "res://assets/audio/relay_audio/zombies/walker_groan_1.wav",
  "res://assets/audio/relay_audio/zombies/walker_groan_2.wav"
 ],
 "walker_attack": [
  "res://assets/audio/relay_audio/zombies/walker_attack.wav"
 ],
 "runner_death": [
  "res://assets/audio/relay_audio/zombies/runner_death_0.wav",
  "res://assets/audio/relay_audio/zombies/runner_death_1.wav"
 ],
 "runner_groan": [
  "res://assets/audio/relay_audio/zombies/runner_groan_0.wav",
  "res://assets/audio/relay_audio/zombies/runner_groan_1.wav",
  "res://assets/audio/relay_audio/zombies/runner_groan_2.wav"
 ],
 "runner_attack": [
  "res://assets/audio/relay_audio/zombies/runner_attack.wav"
 ],
 "brute_death": [
  "res://assets/audio/relay_audio/zombies/brute_death_0.wav",
  "res://assets/audio/relay_audio/zombies/brute_death_1.wav"
 ],
 "brute_groan": [
  "res://assets/audio/relay_audio/zombies/brute_groan_0.wav",
  "res://assets/audio/relay_audio/zombies/brute_groan_1.wav",
  "res://assets/audio/relay_audio/zombies/brute_groan_2.wav"
 ],
 "brute_attack": [
  "res://assets/audio/relay_audio/zombies/brute_attack.wav"
 ],
 "spitter_death": [
  "res://assets/audio/relay_audio/zombies/spitter_death_0.wav",
  "res://assets/audio/relay_audio/zombies/spitter_death_1.wav"
 ],
 "spitter_groan": [
  "res://assets/audio/relay_audio/zombies/spitter_groan_0.wav",
  "res://assets/audio/relay_audio/zombies/spitter_groan_1.wav",
  "res://assets/audio/relay_audio/zombies/spitter_groan_2.wav"
 ]
}
func _ready():
	for i in 12:
		var player = AudioStreamPlayer.new()
		player.volume_db = -10.0
		add_child(player)
		voices.append(player)
	# Pitch sequence, note duration, noise mix, volume, end pitch ratio.
	make_latch()
	make("heart",[88,62],.18,.06,.61,.4)
	make("launch",[83],.45,.72,.9,.24)
	make("shot",[820],0.15,0.48,0.23,0.22)
	make("click",[490,330],.05,.5,.38,.47)
	make("hit",[155],0.12,0.37,0.4,0.33)
	make("blade",[1480,990],0.06,0.33,0.24,0.98)
	make("deposit",[987,1318],0.075,0,0.19,1)

	for key in BANK:
		var variants=[]
		for path in BANK[key]:
			var stream=load(path)
			if stream:variants.append(stream)
		clips[key]=variants
	clips["pistol"]=clips["smg"]
	clips["hound_attack"]=clips["runner_attack"]
	clips["cinder_attack"]=clips["slam"]
	add_child(music)
	add_child(flame)
	flame.volume_db=-16
	flame.stream=clips.burn[0]
	flame.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	flame.stream.loop_end=flame.stream.get_length()*flame.stream.mix_rate
	for name_id in ["menu","day","night"]:
		var track=load("res://assets/audio/relay_audio/music/"+name_id+"_loop.ogg")
		track.loop=true
		tracks[name_id]=track
	for i in 3:
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		voice.volume_db=-19
		groans.append(voice)

# Two damped impacts, with a quiet sliding sound in between. The whole
# sample ends before the voice can be triggered again.
func make_latch():
	var audio=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=22050
	var noise=RandomNumberGenerator.new()
	noise.seed=713
	var data=PackedByteArray()
	data.resize(2*1588)
	var low=0.0
	for i in 1588:
		var t=float(i)/audio.mix_rate
		var u=maxf(0,t-.024)
		var n=noise.randf_range(-1,1)
		low=lerpf(low,n,.33)
		var click=(n-low)*.31*exp(-t*290)*minf(1,t*2400)
		var slide=low*.12*exp(-t*65)
		var stop=(low*.72+.25*sin(TAU*u*(213-1050*u)))*exp(-u*130)*minf(1,u*1800)
		data.encode_s16(i*2,int((click+slide+stop)*27000*minf(1,(1588-i)/65.0)))
	audio.data=data
	clips["ammo_latch"]=audio

func make(key,notes,seconds,noise_mix,gain,bend):
	var rng = RandomNumberGenerator.new()
	rng.seed = 128
	var audio = AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	var length = int(seconds*audio.mix_rate)
	var data = PackedByteArray()
	data.resize(2*length*notes.size())
	var offset = 0
	for freq in notes:
		var phase = 0.0
		for i in length:
			var u = float(i)/length
			phase += TAU*freq*lerpf(1,bend,u)/audio.mix_rate
			var tone = 0.74*sin(phase)+0.26*sin(phase*2.01)
			var envelope = min(1.0,i/65.0)*pow(1-u,1.65)
			var sample = lerpf(tone,rng.randf_range(-1,1),noise_mix)
			data.encode_s16(offset,int(sample*envelope*gain*32767))
			offset += 2
	audio.data = data
	clips[key] = audio

func update_music(phase,delta):
	var target="menu" if phase=="home" else ("night" if phase=="night" else "day")
	if phase in ["lost","won"] or not enabled:target=""
	if target!=active_track:
		music.volume_db=move_toward(music.volume_db,-50,delta*130)
		if music.volume_db<=-50 or not music.playing:
			music.stop()
			active_track=target
			if target!="":
				music.stream=tracks[target]
				music.volume_db=-50
				music.play()
	elif target!="":
		music.volume_db=move_toward(music.volume_db,-12 if phase=="home" else -17,delta*58)
	flame_time-=delta
	if flame_time<=0 or phase!="night":flame.stop()

func groan(kind):
	if not enabled or randf()>.42:return
	for voice in groans:
		if not voice.playing:
			voice.pitch_scale=randf_range(.95,1.05)
			voice.stream=clips[kind+"_groan"].pick_random()
			voice.play()
			return

# Reuse the recorded transients. Split player fire from turret cooldowns,
# with narrower pitch scatter so long bursts stay coherent.
func weapon_shot(id,mode):
	if mode==2:
		play("burn")
		return
	var key="pump" if mode==1 else ("pistol" if id in [0,12,3,6,13] else "rifle")
	var pitch=[1.05,.95,1.0,1.26,1.0,.8,1.18,.9,1.09,1.08,.87,.76,.93,1.1,.82,1.03,.81][id]
	var volume=-15 if id in [3,6,10,11,13,16] else (-10 if id in [1,5,9,15] else -12)
	play(key,pitch,volume)

func play(key,shot_pitch=0.0,shot_db=-12):
	if not enabled:return
	if key=="burn":
		flame_time=.20
		if not flame.playing:flame.play()
		return
	var now=Time.get_ticks_msec()
	var gap=55 if key=="smg" else (170 if key in ["splat","flesh","wall"] else 85)
	var group="equipped" if shot_pitch>0 else key
	if now-last.get(group,-1000)<(36 if shot_pitch>0 else gap):return
	last[group]=now
	var player=voices[next]
	next=(next+1)%voices.size()
	var clip=clips.get(key)
	if clip==null or (clip is Array and clip.is_empty()):return
	player.stream=clip.pick_random() if clip is Array else clip
	player.pitch_scale=randf_range(.95,1.05) if clip is Array else 1.0
	player.volume_db=-12 if clip is Array else -4
	if key.begins_with("walker_") or key.begins_with("runner_") or key.begins_with("brute_") or key.begins_with("spitter_"):player.volume_db=-16
	if key=="ammo_latch":
		player.pitch_scale=randf_range(.97,1.03)
		player.volume_db=-7
	if key=="hurt":player.volume_db=-4
	if key in ["step","flesh","wall","splat"]:player.volume_db=-19
	if key=="smg":player.pitch_scale*=1.23
	if shot_pitch>0:
		player.pitch_scale=shot_pitch*randf_range(.978,1.022)
		player.volume_db=shot_db
	player.play()

func toggle():
	enabled=not enabled
	if not enabled:
		for v in voices+groans:v.stop()
		flame.stop()
		music.stop()
		active_track=""
	play("tap")

func _exit_tree():
	music.stop()
	flame.stop()
	for v in voices+groans:v.stop()

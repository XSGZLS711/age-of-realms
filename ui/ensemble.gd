extends AudioStreamPlayer
# Original eight-part counterpoint over the travel score. Mix rates match the base loop.
const SR=22050
const MODES=[
	[0,7,12,9,7,4,2,7],[0,4,7,12,14,12,9,7],
	[7,0,2,7,9,12,14,19],[12,16,14,9,7,9,12,16],
	[0,12,7,16,12,7,4,7],[9,12,16,19,16,14,9,7],
	[12,19,21,14,16,12,9,14],[16,19,24,19,16,12,14,7]]
const ROOTS=[53,49,56,51,53,46,49,51]
var cycle=-1
var bank={}
var bar=-1

func theme(k):
	# One two-voice phrase. The intervals, attacks and timbre evolve with each age.
	if bank.has(k): return bank[k]
	var length=SR*4
	var buffer=PackedFloat32Array()
	buffer.resize(length)
	for j in 8:
		if k==0 and j%2: continue
		var start=int((j*.5+(.084 if k in [2,3] and j%2 else .0))*SR)
		var note=MODES[k][j]
		var pitch=TAU*220.*pow(2.,(53.+note-57.)/12.)/SR
		var duration=int(SR*(1.55 if k in [0,1,5] else 1.04))
		var amp=.32 if j%2==0 else .21
		for n in duration:
			var t=float(n)/duration
			var phase=pitch*n
			var reed=sin(phase+.057*sin(31.*t))+.16*sin(phase*2.002)+.045*sin(phase*3.)
			var bell=sin(phase)+.36*sin(phase*2.004)+.12*sin(phase*4.03)*exp(-6.*t)
			var tone=lerpf(reed,bell,[.06,.31,.18,.56,.75,.34,.84,.97][k])
			var env=minf(1.,t*(18.+11*k))*exp(-t*(3.1+.28*k))*minf(1.,(1.-t)*12.)
			buffer[(start+n)%length]+=tone*env*amp
	var pcm=PackedByteArray()
	pcm.resize(2*length)
	for n in length:
		var v=buffer[n]+.23*buffer[posmod(n-7102,length)]+.09*buffer[posmod(n-11610,length)]
		pcm.encode_s16(n*2,clampi(roundi(v*29900),-32767,32767))
	var src=AudioStreamWAV.new()
	src.mix_rate=SR
	src.format=AudioStreamWAV.FORMAT_16_BITS
	src.data=pcm
	bank[k]=src
	return src

func follow(k,seconds):
	if cycle!=k:
		cycle=k
		bar=-1
	var beat=clampi(int(seconds/4.),0,7)
	if beat==bar: return
	bar=beat
	if (k==0 and beat%2) or (k<4 and beat==6):
		stop()
		return
	stream=theme(k)
	pitch_scale=pow(2.,(ROOTS[beat]-53.)/12.)
	volume_db=-16.5
	play()

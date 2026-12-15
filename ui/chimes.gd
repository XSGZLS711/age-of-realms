extends RefCounted

# Six short, original bell cadences. Stagger the attacks and let the high
# partials fade first. Synthesized on first use, cached by the audio node.
const MOTIFS=[[0,7,12,16,19],[0,5,9,12,17],[12,7,11,14,19],[0,7,9,14,16],[0,12,7,16,24],[7,11,14,18,23]]
const RATE=22050
static func render(index):
	var mix=PackedFloat32Array()
	mix.resize(RATE*3)
	var offsets=[0.,.23,.51,.92,1.15]
	for j in 5:
		var start=roundi(RATE*offsets[j])
		var step=TAU*261.625565*pow(2.,MOTIFS[index][j]/12.)/RATE
		for n in mix.size()-start:
			var u=float(n)/RATE
			var angle=n*step
			var env=minf(1.,u*66.)*exp(-2.85*u)
			var tone=sin(angle)+.29*exp(-5.*u)*sin(angle*2.013)+.105*sin(angle*3.91)*exp(-9.*u)
			mix[n+start]+=env*tone*(.33 if j!=4 else .41)
	var data=PackedByteArray()
	data.resize(mix.size()*2)
	for j in mix.size():
		var tail=clampf((mix.size()-j)/2600.,0.,1.)
		var v=mix[j]+(.18*mix[j-3877] if j>=3877 else .0)
		data.encode_s16(j*2,clampi(roundi(v*tail*29500.),-32767,32767))
	var sound=AudioStreamWAV.new()
	sound.mix_rate=RATE
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.data=data
	return sound

//
//     ^ ^
//   <(O_o)>
//    ( . )
// ----"-"------>>
// jfuentesaguilar
//
//
// Krewell patch (jul-nov mmxxvi)
// Dedicated to Mila
//
//
// ///////////////////////////////////////////////////
// -- Evaluate blocks in order:
// select a ( ) block, then [shift] + [enter]
// ///////////////////////////////////////////////////
// 1 -- Boot server and XY scope
(
~f = 48000 / 1024;
s.options.numWireBufs = 1024;
s.waitForBoot {
	var win = Window("krewell", Rect(10, 256, 512, 512));
	~scopeBuf = ScopeBuffer.alloc(s, 2);
	~sine = Buffer.loadCollection(s, Signal.sineFill(16384, [1]));
	s.sync;
	~scope = ScopeView(win, 512@512)
		.bufnum_(~scopeBuf.bufnum).server_(s).style_(2)
	.background_(Color.gray).waveColors_([Color.blue]);
	~scope.start;
	win.alwaysOnTop_(true).front;
	~scopeFn = { { ScopeOut2.ar(In.ar(0, 2), ~scopeBuf.bufnum, 4096, 2048) }.play(addAction: \addToTail) };
	~scopeFn.value;
	CmdPeriod.remove(~scopeFn); CmdPeriod.add(~scopeFn);
};
)

// ///////////////////////////////////////////////////
// 2 -- Define modules
(
// Two sines rotated in the stereo field
~rot = { |fa, fb, phase = 0, rate = 0.1, quant = 0|
	var a = SinOsc.ar(fa, phase, 0.5) + SinOsc.ar(fa * 2.003, 0, 0.07);
	var b = SinOsc.ar(fb, 0, 0.5) + SinOsc.ar(fb * 1.498, 0, 0.05);
	var sig = Rotate2.ar(a, b, SinOsc.kr(rate) + LFNoise2.kr(rate * 0.5, 0.1));
	if (quant > 0) { sig = sig.round(Demand.kr(Impulse.kr(3), 0, Dwhite(0, quant, inf))) };
	sig
};

// Chaotic oscillator at two rates
~chaos = { |ugen, params, amp|
	var sig = [10, rrand(20, 40)].collect { |div, i|
		ugen.ar(SampleRate.ir / div, *params) * [1, 0.5][i]
	}.sum * amp;
	[Delay1.ar(sig), sig]
};

// Stutter and grains
~grain = { |noise = false, quant = false|
	var f = 48 * [10, 20, 30].choose, n = 50;
	var trig = CoinGate.kr(0.9, Impulse.kr(rrand(12, 24)));
	var lmax = TRand.kr(0.5, 4, trig);
	var levels = { TRand.kr(0.5, lmax, trig) } ! n;
	var durs = Array.rand(n, 1, 100).normalizeSum / f;
	var sig = SinOsc.ar(f, [0, 1.5pi]);
	if (noise) { sig = sig * BrownNoise.ar.range(0.2, 0.4) };
	sig = sig * DemandEnvGen.ar(Dseq(levels, inf), Dseq(durs, inf), 4) * 0.2;
	sig = sig * Decay2.kr(Trig.kr(trig, 0.1), 0.001, 0.2, 0.05);
	sig = sig + ({ TRand.kr(-0.7, 0.7, trig) } ! 2);
	if (quant) { sig = sig.round(Demand.kr(trig, 0, Drand([0, 0.4, 0.05, 0.1], inf))) };
	sig
};

~modules = (
	phasorWarp: {
		var n = BufFrames.ir(~sine), cf = ~f * [0.5, 1, 2].choose;
		var curve = LFSaw.ar(rrand(0.05, 0.3) * [1, 2]) * LFNoise2.kr(0.1).range(40, 140);
		var sig = [1, 1.003, 0.997].sum { |det|
			var ph = Phasor.ar(0, n * cf * det / SampleRate.ir, 0, n);
			BufRd.ar(1, ~sine, ph.lincurve(0, n, 0, n, curve))
		};
		LeakDC.ar(sig * 0.25)
	},

	linkFM: {
		var lf = rrand(0.75, 3.0);
		var ramp = Phasor.ar(0, 8192 * lf / SampleRate.ir, 0, 8192 * [1, 2]);
		ramp = ramp.lincurve(0, 8192, 0, 8192,
			LFTri.ar(rrand(5, 25) * [1, 2]).unipolar * LFNoise2.kr(0.2).range(200, 700));
		ramp = LeakDC.ar(ramp);
		SinOsc.ar(lf + ramp, 0, 0.4) + SinOsc.ar(lf * 32 + (ramp * 0.01), 0, 0.1)
	},

	latoo: { ~chaos.(LatoocarfianN, [
		LFNoise2.kr(2, 1.5, 1.5), LFNoise2.kr(2, 1.5, 1.5),
		LFNoise2.kr(2, 0.5, 1.5), LFNoise2.kr(2, 0.5, 1.5)], 0.22) },

	fbSine: { ~chaos.(FBSineN, [
		LFNoise2.kr(1, 32, 33), LFNoise2.kr(1, 0.5),
		LFNoise2.kr(1, 0.05, 1.05), LFNoise2.kr(1, 0.3, 0.3)], 0.35) },

	rotUnison: { ~rot.(400, 400) },
	rotBeat:   { ~rot.(401, 400) },
	rotQuad:   { ~rot.(400, 400, 0.5pi, 1) },
	rotGrit:   { ~rot.(41, 40, quant: 0.1) },

	rotB2: {
		var w, x, y;
		#w, x, y = PanB2.ar(SinOsc.ar(410, 0, 0.5), LFNoise2.kr(0.07, 0.3, -0.5))
		         + PanB2.ar(SinOsc.ar(400, 0, 0.5), LFNoise2.kr(0.05, 0.3, 0.5));
		#x, y = Rotate2.ar(x, y, SinOsc.kr(0.1));
		[x + w, y + w]
	},

	grainNoise: { ~grain.(noise: true) },
	grainQuant: { ~grain.(quant: true) },

	additive: { |harm = 10, fmAmt = 3|
		var n = 64, f0 = [50, 100, 150].choose, fmFreq = f0 / 2 + 0.1, fMod = f0 + 0.1;
		var f = { |i| ((i + 1) * f0).trunc(0.1.rand * SinOsc.kr(3.0.rand).unipolar) } ! n;
		var a = { 0.1.rand * SinOsc.ar(1.5.rand).unipolar } ! n;
		var sig = SinOsc.ar(f, 0, a * Blip.ar(fmFreq, harm, fmAmt).unipolar);
		sig = sig * ((1 - log2(f * Lag.kr(SinOsc.kr(0.01).range(0, 0.01), 0.1)).sin.abs)
			** SinOsc.ar(fMod).unipolar(5));
		sig = (sig[0, 2..].sum + ([-1, 1] * sig[1, 3..].sum) * 5.dbamp).fold2;
		Rotate2.ar(sig[0], sig[1], LFSaw.ar(0.3))
	}
);
)

// ///////////////////////////////////////////////////
// 3 -- Define the main chain
// main layer + occasional layer -> chorus, saturation, reverb
(
Ndef(\out, { |wet = 0.8, chorus = 0.15, drive = 2.0, layer = 0.5 |
	var dry = Ndef.ar(\x, 2) + (Ndef.ar(\y, 2) * layer);
	var sig = dry + (DelayC.ar(dry, 0.1, LFNoise2.kr([0.11, 0.13]).range(0.003, 0.012)) * chorus);
	var verb = HPF.ar(sig, 200);
	verb = FreeVerb2.ar(verb[0], verb[1], 1, 2, 2);
	sig = (sig * drive).tanh / drive.tanh;
	Limiter.ar(sig + (verb * wet), 0.3)
}).play(addAction: \addToHead);
)

// ///////////////////////////////////////////////////
// 4 -- Conductor
(
Tdef(\krewell, {
	var keys = ~modules.keys.asArray, last;
	loop {
		var next = keys.reject(_ == last).choose;
		var fade = [exprand(4, 15), exprand(0.5, 3), 0.02].wchoose([0.6, 0.3, 0.1]);
		Ndef(\x).fadeTime = fade;
		Ndef(\x, ~modules[next]);
		"% -> fade %s".format(next, fade.round(0.01)).postln;
		last = next;

		case
		{ 0.3.coin } {
			var k = keys.reject(_ == next).choose;
			Ndef(\y).fadeTime = exprand(3, 12);
			Ndef(\y, ~modules[k]);
			"   + layer %".format(k).postln;
		}
		{ 0.5.coin } { Ndef(\y).fadeTime = exprand(3, 12); Ndef(\y, { Silent.ar(2) }) };

		(fade + rrand(8.0, 30.0)).wait;
	}
}).play;
)

// ///////////////////////////////////////////////////
// Stop and end the piece
(
Tdef(\krewell).stop;
[\x, \y, \out].do { |k| Ndef(k).end(4) };
)
extends RefCounted

# 엔진 바람과 편지를 주울 때의 짧은 효과음
var samples := {}
var voices := []
var next := 0

func setup(scene: Node) -> void:
    for i in 5:
        var player := AudioStreamPlayer.new()
        scene.add_child(player)
        voices.append(player)
    for key in ["up", "stamp", "hit", "done"]:
        var wav := AudioStreamWAV.new()
        wav.format = AudioStreamWAV.FORMAT_16_BITS
        wav.mix_rate = 22050
        var seconds: float = {"up":0.115, "stamp":0.22, "hit":0.32, "done":0.52}[key]
        var count := int(seconds * wav.mix_rate)
        var buf := PackedByteArray()
        buf.resize(count * 2)
        var rng := RandomNumberGenerator.new()
        rng.seed = 17
        var noise := 0.0
        for i in count:
            var t := float(i) / wav.mix_rate
            var u := t / seconds
            var amp := minf(1.0, t * 180.0) * (1.0 - u) ** 2
            noise = 0.6 * noise + 0.4 * rng.randf_range(-1, 1)
            var s := 0.0
            match key:
                "up": s = 0.085 * sin(TAU * (200 + 970 * t) * t) + 0.1 * noise
                "stamp": s = 0.16 * sin(TAU * (990 + 380 * t) * t) + 0.045 * sin(1977 * TAU * t)
                "hit": s = 0.32 * sin(TAU * (172 - 234 * t) * t) + 0.25 * noise
                "done": s = 0.18 * sin(TAU * 803 * t) + 0.08 * sin(TAU * 1603 * t)
            buf.encode_s16(2*i, int(s * amp * 32767))
        wav.data = buf
        samples[key] = wav

func play(key: String) -> void:
    var voice: AudioStreamPlayer = voices[next]
    next = (next + 1) % voices.size()
    voice.stream = samples[key]
    voice.play()

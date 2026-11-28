extends SceneTree

## Every synthesized feedback cue stays below clipping and within a sane
## loudness band of the others, so no cue jumps out of the mix.

const PEAK_CEILING := 0.98          # about -0.2 dBFS
const MAX_DB_ABOVE_MEDIAN := 9.0
const MIN_DB_BELOW_MEDIAN := 18.0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var feedback := OfficeAudioFeedback.new()
	root.add_child(feedback)
	await process_frame
	var levels: Dictionary = {}
	for field: String in OfficeAudioFeedback.SOUND_FIELDS:
		var stream := feedback.get(field) as AudioStreamWAV
		if stream == null:
			failures.append("%s did not synthesize" % field)
			continue
		var measured := _measure(stream)
		if measured.is_empty():
			continue
		levels[field] = measured
		if float(measured["peak"]) > PEAK_CEILING:
			failures.append("%s peaks at %.3f (clipping risk)" % [field, float(measured["peak"])])
	var rms_db: Array[float] = []
	for field: String in levels:
		rms_db.append(float((levels[field] as Dictionary)["rms_db"]))
	rms_db.sort()
	var median := rms_db[rms_db.size() / 2] if not rms_db.is_empty() else 0.0
	var report: PackedStringArray = []
	for field: String in levels:
		var level := float((levels[field] as Dictionary)["rms_db"])
		report.append("%s %.1f dB" % [field, level])
		if level > median + MAX_DB_ABOVE_MEDIAN:
			failures.append("%s is %.1f dB louder than the median cue" % [field, level - median])
		if level < median - MIN_DB_BELOW_MEDIAN:
			failures.append("%s is %.1f dB quieter than the median cue (inaudible in the mix)" % [field, median - level])
	if levels.size() < 20:
		failures.append("expected the whole cue bank, measured %d" % levels.size())
	feedback.queue_free()
	await process_frame
	if not failures.is_empty():
		for failure in failures:
			push_error("AUDIO_CUE_LOUDNESS_TEST_FAILED: %s" % failure)
		print("levels: ", ", ".join(report))
		quit(1)
		return
	print("AUDIO_CUE_LOUDNESS_TEST_PASSED cues=%d median=%.1f dB" % [levels.size(), median])
	quit(0)


func _measure(stream: AudioStreamWAV) -> Dictionary:
	if stream.format != AudioStreamWAV.FORMAT_16_BITS:
		return {}
	var data := stream.data
	var samples := data.size() / 2
	if samples == 0:
		return {}
	var peak := 0.0
	var energy := 0.0
	for i in samples:
		var value := float(data.decode_s16(i * 2)) / 32768.0
		peak = maxf(peak, absf(value))
		energy += value * value
	var rms := sqrt(energy / samples)
	return {"peak": peak, "rms_db": linear_to_db(maxf(rms, 0.000001))}

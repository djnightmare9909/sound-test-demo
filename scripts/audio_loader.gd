class_name AudioLoader
extends RefCounted

## Loads an external user-selected audio file (.mp3, .wav, .ogg) at runtime
## without needing editor import.
static func load_audio_file(path: String) -> Dictionary:
	if path.is_empty():
		return {"ok": false, "error": "No file path provided.", "stream": null}

	if path.begins_with("res://"):
		var res_stream: Resource = load(path)
		if res_stream is AudioStream:
			return {
				"ok": true,
				"error": "",
				"stream": res_stream,
				"title": path.get_file(),
			}
		return {"ok": false, "error": "Could not load bundled audio resource.", "stream": null}

	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "File not found: " + path, "stream": null}

	var ext: String = path.get_extension().to_lower()
	var stream: AudioStream = null

	match ext:
		"mp3":
			stream = AudioStreamMP3.load_from_file(path)
		"ogg":
			stream = AudioStreamOggVorbis.load_from_file(path)
		"wav":
			stream = AudioStreamWAV.load_from_file(path)
		_:
			return {
				"ok": false,
				"error": "Unsupported audio format '." + ext + "'. Please select .mp3, .wav, or .ogg.",
				"stream": null,
			}

	if stream == null:
		return {
			"ok": false,
			"error": "Failed to decode audio file: " + path.get_file(),
			"stream": null,
		}

	return {
		"ok": true,
		"error": "",
		"stream": stream,
		"title": path.get_file(),
	}

static func set_stream_loop(stream: AudioStream, should_loop: bool) -> void:
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = should_loop
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = should_loop
	elif stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if should_loop else AudioStreamWAV.LOOP_DISABLED

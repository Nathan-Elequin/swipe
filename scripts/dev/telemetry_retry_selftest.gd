extends SceneTree
## godot --headless --path . --script res://scripts/dev/telemetry_retry_selftest.gd
const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var server := TCPServer.new()
	var port := 18765
	while server.listen(port, "127.0.0.1") != OK:
		port += 1
	TELEMETRY.set_sharing(true)
	var t = TELEMETRY.new()
	root.add_child(t)
	t.setup()
	t._enabled = true
	t._anon = "TEST-audit-1227"
	t._session = "TEST-session"
	t._cfg = {"url": "http://127.0.0.1:%d/" % port, "token": "test"}
	t.capture("fight_end", {"monster": "TEST"})
	t.capture("item_used", {"id": "TEST"})
	check(FileAccess.file_exists(TELEMETRY.PENDING_PATH), "pending events saved")
	var first_id: String = t._queue[0]["eid"]

	for status in [500, 201]:
		t.flush()
		var peer: StreamPeerTCP = null
		var request := ""
		for i in range(300):
			await process_frame
			if peer == null and server.is_connection_available():
				peer = server.take_connection()
			if peer != null:
				peer.poll()
				var n := peer.get_available_bytes()
				if n > 0:
					request += peer.get_utf8_string(n)
				if request.contains("\r\n\r\n"):
					var parts := request.split("\r\n\r\n", true, 1)
					var length := 0
					for line in parts[0].split("\r\n"):
						if line.to_lower().begins_with("content-length:"):
							length = int(line.split(":")[1].strip_edges())
					if parts[1].to_utf8_buffer().size() >= length:
						break
		check(request.contains(first_id), "same event sent")
		if peer != null:
			peer.put_data(("HTTP/1.1 %d Test\r\nContent-Type: application/json\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}" % status).to_utf8_buffer())
		for i in range(300):
			await process_frame
			if not t._busy:
				break
		if peer != null:
			peer.disconnect_from_host()
		if status == 500:
			check(t._queue.size() == 2, "failed batch retained")
			check(FileAccess.file_exists(TELEMETRY.PENDING_PATH), "failed batch remains saved")
			var restored = TELEMETRY.new()
			root.add_child(restored)
			restored.setup()
			restored._enabled = true
			restored._session = "TEST-restored"
			restored._restore_pending()
			check(restored._queue.size() == 2, "pending events restored")
			if restored._queue.size() > 0:
				check(restored._queue[0]["session"] == "TEST-session", "original session retained")
			restored._enabled = false
			restored.queue_free()
		else:
			check(t._queue.is_empty() and t._inflight.is_empty(), "successful batch removed")
			check(not FileAccess.file_exists(TELEMETRY.PENDING_PATH), "successful batch cleared from storage")

	t.capture("run_end", {})
	TELEMETRY.set_sharing(false)
	t.flush()
	t.capture("run_end", {})
	check(t._queue.is_empty(), "opt-out clears and stops events")
	check(not FileAccess.file_exists(TELEMETRY.PENDING_PATH), "opt-out clears saved events")
	TELEMETRY.set_sharing(true)
	server.stop()
	t.queue_free()
	print("TELEMETRY_RETRY_OK" if failures == 0 else "TELEMETRY_RETRY_FAIL")
	quit(0 if failures == 0 else 1)

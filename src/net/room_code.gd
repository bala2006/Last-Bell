extends RefCounted

const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"


static func encode(address: String, port: int, nonce: int) -> String:
	var parts = address.split(".")
	if parts.size() != 4 or port < 1 or port > 65535:
		return ""
	var bytes = PackedByteArray()
	for part in parts:
		if not part.is_valid_int() or int(part) < 0 or int(part) > 255:
			return ""
		bytes.append(int(part))
	bytes.append((port >> 8) & 255)
	bytes.append(port & 255)
	for shift in [24, 16, 8, 0]:
		bytes.append((nonce >> shift) & 255)
	var checksum = _checksum(bytes)
	bytes.append(checksum >> 8)
	bytes.append(checksum & 255)
	var result = "LB1"
	var buffer = 0
	var bits = 0
	var count = 0
	for byte in bytes:
		buffer = (buffer << 8) | byte
		bits += 8
		while bits >= 5:
			bits -= 5
			if count % 5 == 0:
				result += "-"
			result += ALPHABET[(buffer >> bits) & 31]
			count += 1
		buffer &= (1 << bits) - 1
	if bits > 0:
		result += ALPHABET[(buffer << (5 - bits)) & 31]
	return result


static func decode(code: String) -> Dictionary:
	var input = code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if not input.begins_with("LB1") or input.length() != 23:
		return {"error": "Enter the full LB1 room code."}
	var bytes = PackedByteArray()
	var buffer = 0
	var bits = 0
	for letter in input.substr(3):
		var value = ALPHABET.find(letter)
		if value < 0:
			return {"error": "That room code contains an invalid character."}
		buffer = (buffer << 5) | value
		bits += 5
		if bits >= 8:
			bits -= 8
			bytes.append((buffer >> bits) & 255)
		buffer &= (1 << bits) - 1
	if buffer != 0:
		return {"error": "Room code has a typo. Copy it again."}
	var expected = (bytes[10] << 8) | bytes[11] if bytes.size() == 12 else -1
	if bytes.size() != 12 or _checksum(bytes.slice(0, 10)) != expected:
		return {"error": "Room code has a typo. Copy it again."}
	var port = (bytes[4] << 8) | bytes[5]
	if port == 0:
		return {"error": "Invalid room port."}
	var nonce = 0
	for i in range(6, 10):
		nonce = (nonce << 8) | bytes[i]
	return {"address": "%d.%d.%d.%d" % [bytes[0], bytes[1], bytes[2], bytes[3]], "port": port, "nonce": nonce}


static func _checksum(bytes: PackedByteArray) -> int:
	var result = 0xB311
	for byte in bytes:
		result = ((result * 31) + byte) & 65535
	return result

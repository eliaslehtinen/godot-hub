class_name HTTPResponse
extends RefCounted

var result: int = HTTPRequest.RESULT_CANT_CONNECT
var response_code: int = 0
var headers: PackedStringArray = PackedStringArray()
var body: PackedByteArray = PackedByteArray()
var error: Error = OK


# Creates a new HTTPResponse object.
# [param p_result] A HTTP Request result code (HTTPRequest.RESULT_*).
# [param p_response_code] A HTTP Status code (For example: 200 or 404).
# [param p_headers] Response headers.
# [param p_body] Response body.
# [param p_error] Error (OK if no error happened).
#func _init(p_result, p_response_code, p_headers, p_body, p_error) -> void:
	#self.result = p_result
	#self.response_code = p_response_code
	#self.headers = p_headers
	#self.body = p_body
	#self.error = p_error

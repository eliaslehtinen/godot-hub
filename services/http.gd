extends Node


func fetch(url: String, headers: PackedStringArray) -> HTTPResponse:
	var http: HTTPRequest = HTTPRequest.new()
	http.request(url, headers, HTTPClient.METHOD_GET)
	await http.request_completed

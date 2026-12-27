extends Node


## Fetches the given url using HTTP GET and returns a HTTPResponse object
## containing the HTTP response or an error if the request couldn't be formed.
## [param url] URL for the get request.
## [param headers] Request headers.
## [param timeout_s] Request timeout in seconds (default=0.0, no timeout).
## Returns a HTTPResponse object.
func fetch(
		url: String, 
		headers: PackedStringArray, 
		timeout_s: float = 0.0) -> HTTPResponse:
	# Create an object for the response
	var response: HTTPResponse = HTTPResponse.new()
	# Create a new http request object
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http) # HttpRequest has to be in the node tree to work
	http.use_threads = true # Enable threads for http request
	http.timeout = timeout_s
	# Semd the actual request and save the possible error to a variable
	var err: Error = http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		# If an error happened while forming the request, 
		# return a response object with that error.
		response.error = err
		http.queue_free() # Free the http object that is no longer needed
		return response
	# If no error happened, wait for the completion of the request
	var response_content: Array = await http.request_completed
	# Free the node after the request:
	http.queue_free()
	# response_content is an array which contains the signal parameters 
	# [result, response_code, headers, body]
	response.result = response_content[0]
	response.response_code = response_content[1]
	response.headers = response_content[2]
	response.body = response_content[3]
	return response

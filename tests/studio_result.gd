extends RefCounted
## Machine-readable QA events. Keep human-readable logs separate.
static func emit(suite: String, data: Dictionary) -> void:
	print("STUDIO_RESULT ", JSON.stringify({"schema":1,"suite":suite,"data":data}))

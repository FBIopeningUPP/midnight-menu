class_name OrderTicket
extends RefCounted
enum Status {QUEUED, COOKING, SERVED, FAILED}
var id: int
var customer_id: String
var recipe_id: String
var table_id: int
var status: Status = Status.QUEUED
var quality: float = 1
var assigned_chef: String = ""
var reserved: Dictionary = {}
var time_left: float = 45

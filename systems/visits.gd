extends RefCounted
## One small, versioned record per city. IDs survive camera changes and unloading.
const VERSION:=1
var visited:Dictionary={}
var path:=""
var city_id:=""
var notice:=""

func _init(id:String,filename:String="") -> void:
    city_id=id
    path=filename
    if path.is_empty() or not FileAccess.file_exists(path): return
    var parser:=JSON.new()
    if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary:
        notice="到访记录格式异常，本次仅在内存中记录"
        path=""
        return
    var data:Dictionary=parser.data
    if data.get("schema",0)!=VERSION or data.get("city","")!=city_id or not data.get("visited") is Dictionary:
        notice="到访记录版本不兼容，本次仅在内存中记录"
        path=""
        return
    visited=data.visited

func record(id:String) -> bool:
    if visited.has(id):return false
    visited[id]=int(Time.get_unix_time_from_system())
    if not path.is_empty():
        var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
        if file:
            file.store_string(JSON.stringify({"schema":VERSION,"city":city_id,"visited":visited},"  "))
            file.flush()
            var ok:=file.get_error()==OK
            file.close()
            if ok and DirAccess.rename_absolute(path+".tmp",path)==OK: return true
        notice="写入失败，本次到访已保存在内存中"
    return true

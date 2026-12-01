class_name DataLoader
extends RefCounted
## Small shared helper for data-driven folders.


## Returns the sorted resource paths inside a res:// folder.
## Note: DirAccess cannot list imported resources in an exported build; a
## prototype-only limitation that a manifest file can replace later.
static func resource_paths(dir_path: String, extension: String = ".tres") -> Array[String]:
	var paths: Array[String] = []
	if not DirAccess.dir_exists_absolute(dir_path):
		push_warning("Data folder not found: %s" % dir_path)
		return paths
	for file_name in DirAccess.get_files_at(dir_path):
		if file_name.ends_with(extension):
			paths.append(dir_path.path_join(file_name))
	paths.sort()
	return paths

# Keep upstream Flutter registration and PDFium linkage. Compile the local
# Windows adapter without touching Flutter's generated files or the Pub cache.
get_target_property(printing_source printing_plugin SOURCE_DIR)
target_include_directories(printing_plugin PRIVATE "${printing_source}")
set_property(TARGET printing_plugin PROPERTY SOURCES
  "${CMAKE_CURRENT_LIST_DIR}/printing_plugin.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/printing.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/print_job.cpp"
  "${CMAKE_CURRENT_LIST_DIR}/print_job.h")

cmake_minimum_required(VERSION 3.22.1)
project(aeroflora_node CXX)

set(CMAKE_CXX_STANDARD 17)

# libnode.so 由 nodejs-mobile 提供，随 APK 打进 jniLibs。
# 注意：它自身 NEEDED libc++_shared.so，必须一并打进 APK，否则 dlopen 直接失败。
add_library(libnode SHARED IMPORTED)
set_target_properties(libnode PROPERTIES
    IMPORTED_LOCATION ${CMAKE_CURRENT_SOURCE_DIR}/../jniLibs/${ANDROID_ABI}/libnode.so)

add_library(aeroflora_node SHARED node_launcher.cpp)

target_link_libraries(aeroflora_node libnode android log)

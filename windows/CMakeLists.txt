cmake_minimum_required(VERSION 3.14)
set(PROJECT_NAME "desktop_webview_window")
project(${PROJECT_NAME} LANGUAGES CXX)

# This value is used when generating builds using this plugin, so it must
# not be changed
set(PLUGIN_NAME "desktop_webview_window_plugin")

add_library(${PLUGIN_NAME} SHARED
        "desktop_webview_window_plugin.cpp"
        "webview_window.h"
        "webview_window.cc"
        "strconv.h"
        "utils.h"
        "utils.cc"
        "flutter_view.h"
        "flutter_view.cc"
        "web_view.h"
        "web_view.cc"
        "message_channel_plugin.h"
        "message_channel_plugin.cc"
        "web_view_window_plugin.h"
        "web_view_window_plugin.cc"
        )

apply_standard_settings(${PLUGIN_NAME})
set_target_properties(${PLUGIN_NAME} PROPERTIES
        CXX_VISIBILITY_PRESET hidden)
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)
target_include_directories(${PLUGIN_NAME} INTERFACE
        "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(${PLUGIN_NAME} PRIVATE flutter flutter_wrapper_plugin flutter_wrapper_app)

# --- 架构自适应：根据构建目标选择正确的 WebView2Loader ---
if("${CMAKE_VS_PLATFORM_NAME}" STREQUAL "ARM64" OR "${CMAKE_GENERATOR_PLATFORM}" STREQUAL "ARM64")
    set(WEBVIEW2_ARCH "arm64")
else()
    set(WEBVIEW2_ARCH "x64")
endif()

set(WEBVIEW2_LOADER_DIR "${CMAKE_CURRENT_SOURCE_DIR}/libs/${WEBVIEW2_ARCH}")

# 如果 ARM64 的 loader 不存在，或者存在的 .lib 是 x64 的（清理后重新下载）
if(WEBVIEW2_ARCH STREQUAL "arm64")
    set(NUGET_PKG_DIR "${CMAKE_BINARY_DIR}/nuget_webview2")
    set(WEBVIEW2_NUPKG_FILE "${NUGET_PKG_DIR}/webview2.nupkg")
    set(WEBVIEW2_NUPKG_URL "https://www.nuget.org/api/v2/package/Microsoft.Web.WebView2/1.0.2792.45")

    # 必须强制清除旧的 arm64 目录，防止遗留的 x64 .lib 造成链接错误
    if(EXISTS "${WEBVIEW2_LOADER_DIR}")
        message(STATUS "Cleaning stale ARM64 WebView2 loader dir: ${WEBVIEW2_LOADER_DIR}")
        file(REMOVE_RECURSE "${WEBVIEW2_LOADER_DIR}")
    endif()
    file(MAKE_DIRECTORY "${WEBVIEW2_LOADER_DIR}")
    file(MAKE_DIRECTORY "${NUGET_PKG_DIR}")

    # 下载 NuGet 包（nupkg 实质上是 zip）
    if(NOT EXISTS "${WEBVIEW2_NUPKG_FILE}")
        message(STATUS "Downloading ARM64 WebView2Loader from NuGet...")
        file(DOWNLOAD
            "${WEBVIEW2_NUPKG_URL}"
            "${WEBVIEW2_NUPKG_FILE}"
            SHOW_PROGRESS
            STATUS DOWNLOAD_STATUS
        )
        list(GET DOWNLOAD_STATUS 0 DOWNLOAD_CODE)
        if(NOT DOWNLOAD_CODE EQUAL 0)
            message(FATAL_ERROR "Failed to download WebView2 NuGet package.")
        endif()
    endif()

    # 解压 nupkg
    execute_process(
        COMMAND ${CMAKE_COMMAND} -E tar xf "${WEBVIEW2_NUPKG_FILE}"
        WORKING_DIRECTORY "${NUGET_PKG_DIR}"
        RESULT_VARIABLE EXTRACT_RESULT
    )
    if(NOT EXTRACT_RESULT EQUAL 0)
        # 可能是上次下载的 nupkg 损坏，删除后重试
        file(REMOVE "${WEBVIEW2_NUPKG_FILE}")
        message(FATAL_ERROR "Failed to extract WebView2 NuGet package. Deleted cached file, please re-run build.")
    endif()

    # 提取 ARM64 的 DLL 和 LIB（注意两个都必须是 arm64 版本！）
    if(NOT EXISTS "${NUGET_PKG_DIR}/build/native/arm64/WebView2Loader.dll")
        message(FATAL_ERROR "ARM64 WebView2Loader.dll not found in NuGet package at ${NUGET_PKG_DIR}/build/native/arm64/")
    endif()

    file(COPY "${NUGET_PKG_DIR}/build/native/arm64/WebView2Loader.dll"
         DESTINATION "${WEBVIEW2_LOADER_DIR}/")
    # ★ 关键修复：必须用 arm64 的 .lib，x64 的会导致 LNK4272
    file(COPY "${NUGET_PKG_DIR}/build/native/arm64/WebView2Loader.dll.lib"
         DESTINATION "${WEBVIEW2_LOADER_DIR}/")
    # 重命名为小写（与原始文件名一致）
    file(RENAME
        "${WEBVIEW2_LOADER_DIR}/WebView2Loader.dll.lib"
        "${WEBVIEW2_LOADER_DIR}/Webview2Loader.dll.lib"
    )
    message(STATUS "ARM64 WebView2Loader (DLL + LIB) extracted to ${WEBVIEW2_LOADER_DIR}")
endif()


add_library(Webview2 SHARED IMPORTED GLOBAL)
SET_PROPERTY(TARGET Webview2 PROPERTY IMPORTED_LOCATION "${WEBVIEW2_LOADER_DIR}/Webview2Loader.dll")
SET_PROPERTY(TARGET Webview2 PROPERTY IMPORTED_IMPLIB "${WEBVIEW2_LOADER_DIR}/Webview2Loader.dll.lib")

target_link_libraries(${PLUGIN_NAME} PRIVATE Webview2 uxtheme)

# List of absolute paths to libraries that should be bundled with the plugin
set(desktop_webview_window_bundled_libraries
        "$<TARGET_FILE:Webview2>"
        PARENT_SCOPE
        )

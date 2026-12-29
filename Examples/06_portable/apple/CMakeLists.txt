cmake_minimum_required(VERSION 3.28)
project(FieldNotes LANGUAGES C)
if(NOT APPLE OR NOT CMAKE_GENERATOR STREQUAL "Xcode")
  message(FATAL_ERROR "Generate on the Mac with -G Xcode and one CMAKE_OSX_ARCHITECTURES value")
endif()

get_filename_component(root "${CMAKE_CURRENT_SOURCE_DIR}/../../.." ABSOLUTE)
set(PSG_ARCHIVES "${root}/Bin/Apple" CACHE PATH "Output of Tools/build-apple-archive.sh")
set(SDL3_XCFRAMEWORK "" CACHE PATH "SDL3.xcframework directory")
set(SDL3_TTF_XCFRAMEWORK "" CACHE PATH "SDL3_ttf.xcframework directory")
set(PSG_APP NativeProbe CACHE STRING "NativeProbe or PortableCallbacks")
if(NOT PSG_APP MATCHES "^(NativeProbe|PortableCallbacks)$")
  message(FATAL_ERROR "Set PSG_APP to NativeProbe or PortableCallbacks")
endif()
include(Slices.cmake)

set(images ../Portable.assets/Postcards.png ../Portable.assets/Journal.ini
           ../Portable.assets/LiberationSans-Regular.ttf ../Portable.assets/OFL.txt)
set(notices "${root}/THIRD_PARTY_NOTICES.md" "${root}/LICENSE"
            "${root}/Lib/SDL3/LICENSE.md" "${root}/Tests/Unicode/LICENSE.txt")
set_source_files_properties(${images} PROPERTIES MACOSX_PACKAGE_LOCATION "Resources/Portable.assets")
set_source_files_properties(${notices} PROPERTIES MACOSX_PACKAGE_LOCATION "Resources/Licenses")

add_executable(FieldNotes MACOSX_BUNDLE "${root}/Source/Native/psg_main.c" ${images} ${notices})
set(layout "${PSG_ARCHIVES}/${psg_target}/NativeProbeLayout.c")
if(PSG_APP STREQUAL "NativeProbe" AND EXISTS "${layout}")
  message(STATUS "Checking SDL record sizes and field offsets for ${psg_target}")
  target_sources(FieldNotes PRIVATE "${layout}")
endif()
target_compile_features(FieldNotes PRIVATE c_std_11)
target_compile_options(FieldNotes PRIVATE "-F${SDL3_XCFRAMEWORK}/${psg_slice}")
target_link_libraries(FieldNotes PRIVATE "${archive}" "${sdl}" "${ttf}"
  "-framework Foundation" "-framework CoreFoundation" "-framework CoreGraphics" iconv objc c++abi)
# Delphi 37 emits unaligned relocations in its data and the compiler's
# Darwin link step also disables chained fixups.
target_link_options(FieldNotes PRIVATE "LINKER:-no_fixup_chains" "LINKER:-S")
if(psg_platform STREQUAL "macosx")
  target_link_libraries(FieldNotes PRIVATE "-framework CoreServices")
  set(rpath "@executable_path/../Frameworks")
else()
  set(rpath "@executable_path/Frameworks")
  set_target_properties(FieldNotes PROPERTIES XCODE_ATTRIBUTE_TARGETED_DEVICE_FAMILY "1,2")
endif()
set_target_properties(FieldNotes PROPERTIES
  MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_SOURCE_DIR}/Info.plist.in"
  XCODE_GENERATE_SCHEME YES
  XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER "org.passdl3gui.${PSG_APP}"
  XCODE_ATTRIBUTE_LD_RUNPATH_SEARCH_PATHS "${rpath}"
  XCODE_ATTRIBUTE_SUPPORTED_PLATFORMS "${psg_platform}"
  XCODE_EMBED_FRAMEWORKS "${sdl};${ttf}"
  XCODE_EMBED_FRAMEWORKS_CODE_SIGN_ON_COPY YES
  XCODE_EMBED_FRAMEWORKS_REMOVE_HEADERS_ON_COPY YES)

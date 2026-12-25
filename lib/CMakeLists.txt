set(VORBIS_PUBLIC_HEADERS
    ../include/vorbis/codec.h
    ../include/vorbis/vorbisenc.h
    ../include/vorbis/vorbisfile.h
)

set(VORBIS_HEADERS
    envelope.h
    lpc.h
    lsp.h
    codebook.h
    misc.h
    psy.h
    masking.h
    os.h
    mdct.h
    smallft.h
    highlevel.h
    registry.h
    scales.h
    window.h
    lookup.h
    lookup_data.h
    codec_internal.h
    backends.h
    bitrate.h
)

set(VORBIS_SOURCES
    mdct.c
    smallft.c
    block.c
    envelope.c
    window.c
    lsp.c
    lpc.c
    analysis.c
    synthesis.c
    psy.c
    info.c
    floor1.c
    floor0.c
    res0.c
    mapping0.c
    registry.c
    codebook.c
    sharedbook.c
    lookup.c
    bitrate.c
)

set(VORBISFILE_SOURCES
    vorbisfile.c
)

set(VORBISENC_SOURCES
    vorbisenc.c
)

if(WIN32)
    list(APPEND VORBIS_SOURCES vorbisenc.c)
endif()

if(WIN32)
    list(APPEND VORBIS_SOURCES ../win32/vorbis.def)
    list(APPEND VORBISENC_SOURCES ../win32/vorbisenc.def)
    list(APPEND VORBISFILE_SOURCES ../win32/vorbisfile.def)
endif()

if(MSVC)
    add_definitions(-D_CRT_SECURE_NO_WARNINGS)
    add_definitions(-D_CRT_SECURE_NO_DEPRECATE)
    add_definitions(-D_CRT_NONSTDC_NO_DEPRECATE)
    # Legacy code triggers these implicit conversion warnings at MSVC's
    # default /W3 level; GCC/Clang do not report them without -Wconversion.
    add_compile_options(/wd4244 /wd4305 /wd4267)
endif()

# A framework bundle keeps its headers flat, while consumers include them as
# <vorbis/...>. Mirror the public headers into Headers/vorbis inside the
# bundle so the framework can be consumed with the usual includes.
set(VORBIS_FRAMEWORK_HEADER_COPIES)
if(BUILD_FRAMEWORK)
    foreach(_vorbis_header IN LISTS VORBIS_PUBLIC_HEADERS)
        get_filename_component(_vorbis_header_name "${_vorbis_header}" NAME)
        set(_vorbis_header_copy "${CMAKE_CURRENT_BINARY_DIR}/framework-headers/vorbis/${_vorbis_header_name}")
        configure_file("${_vorbis_header}" "${_vorbis_header_copy}" COPYONLY)
        list(APPEND VORBIS_FRAMEWORK_HEADER_COPIES "${_vorbis_header_copy}")
    endforeach()
    set_source_files_properties(${VORBIS_FRAMEWORK_HEADER_COPIES} PROPERTIES
        MACOSX_PACKAGE_LOCATION "Headers/vorbis"
    )
endif()

set(VORBIS_TARGET_SOURCES ${VORBIS_HEADERS} ${VORBIS_SOURCES})
if(BUILD_FRAMEWORK)
    list(APPEND VORBIS_TARGET_SOURCES
        ${VORBIS_PUBLIC_HEADERS}
        ${VORBIS_FRAMEWORK_HEADER_COPIES}
        ${VORBISFILE_SOURCES}
        ${VORBISENC_SOURCES}
    )
endif()

add_library(vorbis ${VORBIS_TARGET_SOURCES})

if(BUILD_FRAMEWORK)
    set(_vorbis_install_include_dir "${CMAKE_INSTALL_LIBDIR}/Vorbis.framework/Headers")
else()
    set(_vorbis_install_include_dir "${CMAKE_INSTALL_INCLUDEDIR}")
endif()

target_include_directories(vorbis
    PUBLIC
        $<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>
        $<INSTALL_INTERFACE:${_vorbis_install_include_dir}>
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}
)

target_link_libraries(vorbis
    PUBLIC Ogg::ogg
    PRIVATE $<$<BOOL:${HAVE_LIBM}>:m>
)

if(BUILD_SHARED_LIBS AND NOT WIN32)
    if(APPLE)
        set(VORBIS_INSTALL_RPATH "@loader_path")
    else()
        set(VORBIS_INSTALL_RPATH "$ORIGIN")
    endif()
endif()

if(BUILD_FRAMEWORK)
    set_target_properties(vorbis PROPERTIES
        FRAMEWORK TRUE
        FRAMEWORK_VERSION ${PROJECT_VERSION}
        MACOSX_FRAMEWORK_IDENTIFIER org.xiph.vorbis
        MACOSX_FRAMEWORK_SHORT_VERSION_STRING ${PROJECT_VERSION}
        MACOSX_FRAMEWORK_BUNDLE_VERSION ${PROJECT_VERSION}
        XCODE_ATTRIBUTE_INSTALL_PATH "@rpath"
        PUBLIC_HEADER "${VORBIS_PUBLIC_HEADERS}"
        OUTPUT_NAME Vorbis
        # Framework binary lives in <lib>/Vorbis.framework/Versions/<ver>/,
        # so @loader_path/../../.. points at <lib> where sibling frameworks
        # (e.g. Ogg.framework) are installed. Using the install RPATH in the
        # build tree too avoids an absolute build-tree RPATH.
        INSTALL_RPATH "@loader_path/../../.."
        BUILD_WITH_INSTALL_RPATH ON
    )

    install(TARGETS vorbis
        EXPORT VorbisTargets
        FRAMEWORK DESTINATION ${CMAKE_INSTALL_LIBDIR}
    )
else()
    add_library(vorbisenc ${VORBISENC_SOURCES})
    add_library(vorbisfile ${VORBISFILE_SOURCES})

    get_version_info(VORBIS_VERSION_INFO "V_LIB_CURRENT" "V_LIB_AGE" "V_LIB_REVISION")
    set_target_properties(vorbis PROPERTIES SOVERSION ${VORBIS_VERSION_INFO})
    get_version_info(VORBISENC_VERSION_INFO "VE_LIB_CURRENT" "VE_LIB_AGE" "VE_LIB_REVISION")
    set_target_properties(vorbisenc PROPERTIES SOVERSION ${VORBISENC_VERSION_INFO})
    get_version_info(VORBISFILE_VERSION_INFO "VF_LIB_CURRENT" "VF_LIB_AGE" "VF_LIB_REVISION")
    set_target_properties(vorbisfile PROPERTIES SOVERSION ${VORBISFILE_VERSION_INFO})

    if(VORBIS_INSTALL_RPATH)
        set_target_properties(vorbis vorbisenc vorbisfile PROPERTIES
            INSTALL_RPATH "${VORBIS_INSTALL_RPATH}"
            BUILD_WITH_INSTALL_RPATH ON
        )
    endif()

    if(APPLE AND BUILD_SHARED_LIBS)
        set_target_properties(vorbis vorbisenc vorbisfile PROPERTIES
            MACOSX_RPATH ON
            INSTALL_NAME_DIR "@rpath"
        )
    endif()

    target_include_directories(vorbisenc
        PUBLIC
            $<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>
            $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
        PRIVATE
            ${CMAKE_CURRENT_SOURCE_DIR}
    )
    target_include_directories(vorbisfile
        PUBLIC
            $<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>
            $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )

    target_link_libraries(vorbisenc PUBLIC vorbis)
    target_link_libraries(vorbisfile PUBLIC vorbis)

    install(FILES ${VORBIS_PUBLIC_HEADERS} DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/vorbis)

    install(TARGETS vorbis vorbisenc vorbisfile
        EXPORT VorbisTargets
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
        LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
        ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
        FRAMEWORK DESTINATION ${CMAKE_INSTALL_LIBDIR}
    )
endif()

export(EXPORT VorbisTargets NAMESPACE Vorbis:: FILE VorbisTargets.cmake)

if(INSTALL_CMAKE_PACKAGE_MODULE)
    set(CMAKE_INSTALL_CONFIGDIR ${CMAKE_INSTALL_LIBDIR}/cmake/Vorbis)

    install(EXPORT VorbisTargets
        DESTINATION ${CMAKE_INSTALL_CONFIGDIR}
        NAMESPACE Vorbis::
    )

    include(CMakePackageConfigHelpers)

    if(BUILD_FRAMEWORK)
        set(VORBIS_FRAMEWORK_BUILD TRUE)
    else()
        set(VORBIS_FRAMEWORK_BUILD FALSE)
    endif()

    configure_package_config_file(${PROJECT_SOURCE_DIR}/cmake/VorbisConfig.cmake.in ${PROJECT_BINARY_DIR}/VorbisConfig.cmake
        INSTALL_DESTINATION ${CMAKE_INSTALL_CONFIGDIR}
        PATH_VARS CMAKE_INSTALL_FULL_INCLUDEDIR CMAKE_INSTALL_FULL_LIBDIR
    )

    write_basic_package_version_file(${PROJECT_BINARY_DIR}/VorbisConfigVersion.cmake
        VERSION "${PROJECT_VERSION}"
        COMPATIBILITY SameMajorVersion
    )

    install(FILES ${PROJECT_BINARY_DIR}/VorbisConfig.cmake ${PROJECT_BINARY_DIR}/VorbisConfigVersion.cmake
        DESTINATION ${CMAKE_INSTALL_CONFIGDIR}
    )
endif()

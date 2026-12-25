#[=======================================================================[.rst:

FindOgg
--------

Find the native Ogg includes and library.

IMPORTED Targets
^^^^^^^^^^^^^^^^

This module defines :prop_tgt:`IMPORTED` target ``Ogg::ogg``, if
Ogg has been found.

Result Variables
^^^^^^^^^^^^^^^^

This module defines the following variables:

::

  OGG_INCLUDE_DIRS    - where to find ogg.h, etc.
  OGG_LIBRARIES       - List of libraries when using ogg.
  OGG_FOUND           - True if ogg found.

::

  OGG_VERSION_STRING  - The version of ogg found (x.y.z)

Hints
^^^^^

A user may set ``OGG_ROOT`` to a ogg installation root to tell this
module where to look. On Apple platforms the module looks for
``Ogg.framework`` when ``BUILD_FRAMEWORK`` is true and for a plain
``libogg`` otherwise.
#]=======================================================================]

if(OGG_INCLUDE_DIR)
  # Already in cache, be silent
  set(OGG_FIND_QUIETLY TRUE)
endif()

# On Apple platforms look for Ogg.framework when the caller builds a framework
# itself and for a plain libogg otherwise. The choice follows BUILD_FRAMEWORK
# so that a framework build links against Ogg.framework while a regular build
# links against libogg.
set(_ogg_want_framework FALSE)
if(APPLE AND BUILD_FRAMEWORK)
    set(_ogg_want_framework TRUE)
endif()

# Drop cached results of the other kind, so switching BUILD_FRAMEWORK
# re-searches instead of reusing a stale framework/library.
if(_ogg_want_framework)
    if(OGG_LIBRARY AND NOT OGG_LIBRARY MATCHES "\\.framework/?$")
        unset(OGG_LIBRARY CACHE)
    endif()
    if(OGG_INCLUDE_DIR AND NOT OGG_INCLUDE_DIR MATCHES "\\.framework/")
        unset(OGG_INCLUDE_DIR CACHE)
    endif()
else()
    if(OGG_LIBRARY MATCHES "\\.framework/?$")
        unset(OGG_LIBRARY CACHE)
    endif()
    if(OGG_INCLUDE_DIR MATCHES "\\.framework/")
        unset(OGG_INCLUDE_DIR CACHE)
    endif()
endif()

find_package(PkgConfig QUIET)
pkg_check_modules(PC_OGG QUIET ogg)

set(OGG_VERSION_STRING ${PC_OGG_VERSION})

if(NOT _ogg_want_framework)
    find_path(OGG_INCLUDE_DIR ogg/ogg.h
        HINTS
            ${PC_OGG_INCLUDEDIR}
            ${PC_OGG_INCLUDE_DIRS}
            ${OGG_ROOT}
        PATH_SUFFIXES
            include
    )
endif()

if(_ogg_want_framework)
    set(_ogg_library_names Ogg)
    set(_ogg_framework_mode ONLY)
else()
    # MSVC built ogg may be named ogg_static.
    # The provided project files name the library with the lib prefix.
    set(_ogg_library_names ogg ogg_static libogg libogg_static)
    set(_ogg_framework_mode NEVER)
endif()

if(APPLE)
    set(_ogg_find_framework_saved "${CMAKE_FIND_FRAMEWORK}")
    set(CMAKE_FIND_FRAMEWORK "${_ogg_framework_mode}")
endif()

find_library(OGG_LIBRARY
    NAMES
        ${_ogg_library_names}
    HINTS
        ${PC_OGG_LIBDIR}
        ${PC_OGG_LIBRARY_DIRS}
        ${OGG_ROOT}
    PATH_SUFFIXES
        lib
)

if(APPLE)
    set(CMAKE_FIND_FRAMEWORK "${_ogg_find_framework_saved}")
endif()

if(OGG_LIBRARY MATCHES "\\.framework/?$")
    get_filename_component(_ogg_framework_dir "${OGG_LIBRARY}" ABSOLUTE)
    get_filename_component(_ogg_framework_name "${_ogg_framework_dir}" NAME_WE)
endif()

# A framework bundle exposes its headers through Headers/; the ogg framework
# keeps the <ogg/...> layout there (Headers/ogg/ogg.h), which is what the
# sources and ogg.h itself include.
if(NOT OGG_INCLUDE_DIR AND _ogg_framework_dir)
    file(GLOB _ogg_framework_header_dirs LIST_DIRECTORIES TRUE
        "${_ogg_framework_dir}/Headers"
        "${_ogg_framework_dir}/Versions/*/Headers")
    foreach(_ogg_header_dir IN LISTS _ogg_framework_header_dirs)
        if(EXISTS "${_ogg_header_dir}/ogg/ogg.h")
            set(OGG_INCLUDE_DIR "${_ogg_header_dir}"
                CACHE PATH "Ogg include directory" FORCE)
            break()
        endif()
    endforeach()
endif()

# Handle the QUIETLY and REQUIRED arguments and set OGG_FOUND
# to TRUE if all listed variables are TRUE.
include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(Ogg
    REQUIRED_VARS
        OGG_LIBRARY
        OGG_INCLUDE_DIR
    VERSION_VAR
        OGG_VERSION_STRING
)

if(OGG_FOUND)
    set(OGG_LIBRARIES ${OGG_LIBRARY})
    set(OGG_INCLUDE_DIRS ${OGG_INCLUDE_DIR})

    if(NOT TARGET Ogg::ogg)
        add_library(Ogg::ogg UNKNOWN IMPORTED)

        # On Apple platforms find_library() returns the framework bundle
        # directory; point IMPORTED_LOCATION to the library inside it so
        # CMake links against the framework (compatible with CMake < 3.28).
        set(_ogg_imported_location "${OGG_LIBRARY}")
        if(_ogg_framework_dir)
            set(_ogg_imported_location "${_ogg_framework_dir}/${_ogg_framework_name}")
        endif()

        set_target_properties(Ogg::ogg PROPERTIES
            INTERFACE_INCLUDE_DIRECTORIES "${OGG_INCLUDE_DIRS}"
            IMPORTED_LOCATION "${_ogg_imported_location}"
        )
    endif()
endif()

mark_as_advanced(OGG_INCLUDE_DIR OGG_LIBRARY)

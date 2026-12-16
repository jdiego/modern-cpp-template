include(${CMAKE_CURRENT_LIST_DIR}/CPM.cmake)

# enables sanitizers support using the the `USE_SANITIZER` flag available values are: Address,
# Memory, MemoryWithOrigins, Undefined, Thread, Leak, 'Address;Undefined'
if(USE_SANITIZER OR USE_STATIC_ANALYZER)
    CPMAddPackage("gh:StableCoder/cmake-scripts@23.04")

    if(USE_SANITIZER)
        include(${cmake-scripts_SOURCE_DIR}/sanitizers.cmake)
    endif()

    if(USE_STATIC_ANALYZER)
        if("clang-tidy" IN_LIST USE_STATIC_ANALYZER)
        set(CLANG_TIDY ON CACHE INTERNAL "")
    else()
        set(CLANG_TIDY OFF CACHE INTERNAL "")
    endif()

    if("iwyu" IN_LIST USE_STATIC_ANALYZER)
        set(IWYU ON CACHE INTERNAL "")
    else()
        set(IWYU OFF CACHE INTERNAL "")
    endif()
    
    if("cppcheck" IN_LIST USE_STATIC_ANALYZER)
        set(CPPCHECK ON CACHE INTERNAL "")
    else()
        set(CPPCHECK OFF CACHE INTERNAL "")
    endif()

    include(${cmake-scripts_SOURCE_DIR}/tools.cmake)

    clang_tidy(${CLANG_TIDY_ARGS})
    include_what_you_use(${IWYU_ARGS})
    cppcheck(${CPPCHECK_ARGS})
  endif()
endif()

# enables CCACHE support through the USE_CCACHE flag possible values are: YES, NO or equivalent
if(USE_CCACHE)
    CPMAddPackage("gh:TheLartians/Ccache.cmake@1.2.4")
endif()

#
# enable_static_analyzers(<target>)
#
# Runs the analyzers selected by the `*_ENABLE_CLANG_TIDY` and `*_ENABLE_CPPCHECK` options while <target> is compiled.
# They are set per target, so third-party dependencies are not analyzed.
function(enable_static_analyzers target_name)
    if(${PROJECT_NAME_UPPERCASE}_ENABLE_CLANG_TIDY)
        find_program(CLANG_TIDY_EXECUTABLE clang-tidy)
        if(NOT CLANG_TIDY_EXECUTABLE)
            message(FATAL_ERROR "${PROJECT_NAME_UPPERCASE}_ENABLE_CLANG_TIDY is ON, but clang-tidy was not found.")
        endif()
        set_target_properties(${target_name} PROPERTIES CXX_CLANG_TIDY "${CLANG_TIDY_EXECUTABLE}")
    endif()

    if(${PROJECT_NAME_UPPERCASE}_ENABLE_CPPCHECK)
        find_program(CPPCHECK_EXECUTABLE cppcheck)
        if(NOT CPPCHECK_EXECUTABLE)
            message(FATAL_ERROR "${PROJECT_NAME_UPPERCASE}_ENABLE_CPPCHECK is ON, but cppcheck was not found.")
        endif()
        set_target_properties(
            ${target_name}
            PROPERTIES
                CXX_CPPCHECK
                    "${CPPCHECK_EXECUTABLE};--enable=warning,performance,portability;--inline-suppr;--suppress=missingIncludeSystem"
        )
    endif()
endfunction()

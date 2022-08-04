find_package(cx_freeze 5.0 REQUIRED)

configure_file(${CMAKE_CURRENT_LIST_DIR}/setup_win32.py.in setup.py @ONLY)
add_custom_target(build_bundle)
add_dependencies(packaging build_bundle)
add_dependencies(build_bundle projects)
set(CPACK_GENERATOR "NSIS")

add_custom_command(
    TARGET build_bundle PRE_LINK
    COMMAND ${CMAKE_COMMAND} -E remove_directory ${CMAKE_BINARY_DIR}/package
    COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_BINARY_DIR}/package
    COMMENT "cleaning old package/ directory"
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}
)

add_custom_command(
    TARGET build_bundle POST_BUILD
    COMMAND ${Python3_EXECUTABLE} setup.py build_exe
    COMMENT "running cx_Freeze"
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}
)

add_custom_command(
    TARGET build_bundle POST_BUILD
    # NOTE: Needs testing here, whether CPACK_SYSTEM_NAME is working good for 64bit builds, too.
    COMMAND ${CMAKE_COMMAND} -E copy ${CMAKE_SOURCE_DIR}/packaging/cura.ico ${CMAKE_BINARY_DIR}/package/
    COMMAND ${CMAKE_COMMAND} -E rename ${CMAKE_BINARY_DIR}/package/cura.ico ${CMAKE_BINARY_DIR}/package/Cura.ico
    COMMENT "copying cura.ico as Cura.ico into package/"
)

# Should be fixed since Qt5.15.1 -- Since we'll now using Qt5.15.2,
#   and the build fails on the patch (since that DLL was fixed), disable it.
# Don't dare remove it yet, though. Can be done later anyway.
#
##
## CURA-6074
## QTBUG-57832
## Patch Qt dialogplugin.dll to avoid adding all available drives as shortcuts for FileDialog.
##
#if(BUILD_OS_WINDOWS)
#    add_custom_command(
#        TARGET build_bundle POST_BUILD
#        # NOTE: Needs testing here, whether CPACK_SYSTEM_NAME is working good for 64bit builds, too.
#        COMMAND ${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/packaging/patch_qt5.10_dialogplugin.py ${CMAKE_BINARY_DIR}/package
#        COMMENT "CURA-6074 Patching dialogplugin.dll in ${CMAKE_BINARY_DIR}/package"
#    )
#endif()

install(DIRECTORY ${CMAKE_BINARY_DIR}/package/
        DESTINATION "."
        USE_SOURCE_PERMISSIONS
        COMPONENT "_cura" # Note: _ prefix is necessary to make sure the Cura component is always listed first
)

if(CPACK_GENERATOR MATCHES "NSIS64" OR CPACK_GENERATOR MATCHES "NSIS")
    # Only NSIS needs to have arduino and vcredist
    install(DIRECTORY ${EXTERNALPROJECT_INSTALL_PREFIX}/arduino
            DESTINATION "."
            COMPONENT "arduino"
    )

    install(FILES ${EXTERNALPROJECT_INSTALL_PREFIX}/vcredist_x64.exe
            DESTINATION "."
            COMPONENT "vcredist"
    )

    set(CPACK_NSIS_PACKAGE_ARCHITECTURE "64")

    include(packaging/cpackconfig_nsis.cmake)

    add_custom_command(
        TARGET build_bundle POST_BUILD
        # NOTE: Needs testing here, whether CPACK_SYSTEM_NAME is working good for 64bit builds, too.
        COMMAND ${CMAKE_COMMAND} -E copy_directory ${CMAKE_SOURCE_DIR}/NSIS "${CMAKE_CURRENT_BINARY_DIR}/_CPack_Packages/${CPACK_SYSTEM_NAME}/NSIS"
        COMMENT "Copying NSIS scripts from [${CMAKE_SOURCE_DIR}/NSIS] to [${CMAKE_CURRENT_BINARY_DIR}/_CPack_Packages/${CPACK_SYSTEM_NAME}/NSIS]"
    )

    include(CPackComponent)
    cpack_add_component(cura DISPLAY_NAME "Cura Executable and Data Files" REQUIRED)
    cpack_add_component(drivers DISPLAY_NAME "Install RAMBo Drivers" REQUIRED)
    cpack_add_component(vcredist DISPLAY_NAME "Install Visual Studio 2015 Redistributable")

    # list(APPEND CPACK_NSIS_EXTRA_INSTALL_COMMANDS "\${If} \${SectionIsSelected} \${drivers}")
    # list(APPEND CPACK_NSIS_EXTRA_INSTALL_COMMANDS "ExecWait 'rundll32.exe setupapi,InstallHinfSection DefaultInstall 132 $INSTDIR\\\\drivers\\\\rambo.inf'")
    # list(APPEND CPACK_NSIS_EXTRA_INSTALL_COMMANDS "\${EndIf}")

    string(REPLACE ";" "\n" CPACK_NSIS_EXTRA_INSTALL_COMMANDS "${CPACK_NSIS_EXTRA_INSTALL_COMMANDS}")

    message("CPACK_PACKAGE_VERSION_MAJOR ${CURA_VERSION_MAJOR}")
    message("CPACK_PACKAGE_VERSION_MINOR ${CURA_VERSION_MINOR}")
    message("CPACK_PACKAGE_VERSION_PATCH ${CURA_VERSION_PATCH}")

    set(CPACK_PACKAGE_NAME "cura-lulzbot")
    set(CPACK_PACKAGE_VENDOR "Lulzbot")
    set(CPACK_PACKAGE_VERSION_MAJOR ${CURA_VERSION_MAJOR})
    set(CPACK_PACKAGE_VERSION_MINOR ${CURA_VERSION_MINOR})
    set(CPACK_PACKAGE_VERSION_PATCH ${CURA_VERSION_PATCH})
    set(CPACK_PACKAGE_VERSION ${CURA_VERSION_MAJOR}.${CURA_VERSION_MINOR}.${CURA_VERSION_PATCH})
    set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "Cura LulzBot Edition 3D Printing Software")
    set(CPACK_PACKAGE_CONTACT "Lulzbot <it@lulzbot.com>")
    set(CPACK_PACKAGE_EXECUTABLES cura-lulzbot "cura-lulzbot ${CURA_MAJOR_VERSION}.${CURA_MINOR_VERSION}.${CURA_PATCH_VERSION}")
    set(CPACK_PACKAGE_INSTALL_DIRECTORY "cura-lulzbot ${CURA_VERSION_MAJOR}.${CURA_VERSION_MINOR}")

    message("CPACK_PACKAGE_VERSION ${CPACK_PACKAGE_VERSION}")
    message("INSTALL DIRECTORY ${CPACK_PACKAGE_INSTALL_DIRECTORY}")

    set(CPACK_NSIS_ENABLE_UNINSTALL_BEFORE_INSTALL ON)
    set(CPACK_NSIS_EXECUTABLES_DIRECTORY ".")
    set(CPACK_NSIS_MUI_FINISHPAGE_RUN "cura-lulzbot.exe")
    set(CPACK_NSIS_MENU_LINKS "https://gitlab.com/lulzbot3d/cura-le.git" "Cura Development Resources")

endif()

include(CPack)

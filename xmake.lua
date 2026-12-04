set_xmakever("3.0.0")
set_project("dobby")

set_allowedplats("windows", "linux")
set_allowedarchs("windows|x64", "linux|x86_64")
set_allowedmodes("debug", "release")
set_defaultmode("release")
add_rules("mode.debug", "mode.release")

if is_host("windows") then
    set_config("toolchain", "mingw[clang]")
    set_config("toolchain_host", "mingw[clang]")
end

target("dobby")
    set_kind("$(kind)")
    set_languages("gnu11", "gnuxx11")
    add_includedirs("include", {public = true})
    add_includedirs(".", "source", "source/include", "source/UserMode", "external",
        "external/logging", "external/xnucxx")
    add_headerfiles("include/dobby.h")
    add_defines("DETOURS_X64")
    add_files("source/dobby.cpp", "source/Interceptor.cpp",
        "source/core/arch/CpuFeature.cc", "source/core/arch/CpuRegister.cc",
        "source/core/arch/x86/cpu-x86.cc",
        "source/core/modules/assembler/assembler.cc", "source/core/modules/assembler/assembler-x64.cc",
        "source/core/modules/codegen/codegen-x64.cc",
        "source/MemoryAllocator/*.cc", "source/MemoryAllocator/CodeBuffer/CodeBufferBase.cc",
        "source/MemoryAllocator/CodeBuffer/code-buffer-x64.cc",
        "source/InstructionRelocation/x64/X64InstructionRelocation.cc",
        "source/InstructionRelocation/x86/x86_insn_decode/x86_insn_decode.c",
        "source/InterceptRouting/InterceptRouting.cpp",
        "source/InterceptRouting/Routing/FunctionInlineReplace/*.cc",
        "source/InterceptRouting/RoutingPlugin/RoutingPlugin.cc",
        "source/InterceptRouting/RoutingPlugin/NearBranchTrampoline/NeaBranchTrampoline.cc",
        "source/TrampolineBridge/Trampoline/x64/trampoline-x64.cc",
        "source/UserMode/ExecMemory/clear-cache-tool-all.c", "external/xnucxx/*.cc")

    if is_plat("windows") then
        set_languages("gnu11", "gnuxx17")
        set_runtimes("none")
        set_exceptions("no-cxx")
        add_defines("DOBBY_NO_CRT", "LOGGING_DISABLE", "NDEBUG", "WIN32_LEAN_AND_MEAN",
            "NOMINMAX", "_WIN32_WINNT=0x0A00")
        add_cxflags("-fno-stack-protector", {force = true})
        add_cxxflags("-fno-rtti", "-fno-threadsafe-statics", {force = true})
        add_files("source/Runtime/windows-no-crt.cc", {cxxflags = "-fno-builtin"})
        add_files("source/UserMode/ExecMemory/code-patch-tool-windows.cc",
            "source/UserMode/PlatformUtil/Windows/ProcessRuntimeUtility.cc",
            "source/UserMode/UnifiedInterface/platform-windows.cc")
        add_syslinks("kernel32")

        if is_kind("shared") then
            add_defines("DOBBY_NO_CRT_DLL")
            add_shflags("-nostdlib", "-Wl,--entry=DobbyNoCRTEntry,--exclude-all-symbols",
                "-Wl,--Xlink=/NODEFAULTLIB,--Xlink=/MAP,--disable-auto-import,--disable-runtime-pseudo-reloc",
                "-Wl,--Xlink=/EXPORT:DobbyPrepare,--Xlink=/EXPORT:DobbyCommit,--Xlink=/EXPORT:DobbyHook",
                "-Wl,--Xlink=/EXPORT:DobbyDestroy,--Xlink=/EXPORT:DobbyBuildVersion",
                {force = true})
        end
    elseif is_plat("linux") then
        set_toolchains("clang")
        add_files("external/logging/logging.c", "external/logging/cxxlogging.cc",
            "source/UserMode/ExecMemory/code-patch-tool-posix.cc",
            "source/UserMode/PlatformUtil/Linux/ProcessRuntimeUtility.cc",
            "source/UserMode/UnifiedInterface/platform-posix.cc")
        add_cxflags("-fPIC")
        add_syslinks("dl")
    end

    on_load(function (target)
        local version = "Dobby-" .. os.date("%Y%m%d")
        if os.isdir(path.join(os.projectdir(), ".git")) then
            local revision = os.iorunv("git", {"rev-parse", "--short", "HEAD"})
            version = version .. "-" .. revision:trim()
        end
        target:add("defines", '__DOBBY_BUILD_VERSION__="' .. version .. '"')
    end)

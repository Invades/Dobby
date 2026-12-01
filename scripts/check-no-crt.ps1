param([string]$BuildDirectory = "$PSScriptRoot/../build/windows")
$ErrorActionPreference = 'Stop'
$sourceDirectory = [IO.Path]::GetFullPath("$PSScriptRoot/..")
$BuildDirectory = [IO.Path]::GetFullPath($BuildDirectory)

& cmake -S $sourceDirectory -B $BuildDirectory -G Ninja `
    "-DCMAKE_C_COMPILER=clang-cl" "-DCMAKE_CXX_COMPILER=clang-cl" `
    "-DCMAKE_LINKER=lld-link" "-DCMAKE_SYSTEM_NAME=Windows" `
    "-DCMAKE_SYSTEM_PROCESSOR=x86_64" "-DCMAKE_BUILD_TYPE=Release" `
    "-DCMAKE_POLICY_VERSION_MINIMUM=3.5" `
    "-DDOBBY_NO_CRT=ON" "-DDOBBY_GENERATE_SHARED=ON" "-DDOBBY_DEBUG=OFF" `
    "-DDynamicBinaryInstrument=OFF" "-DPlugin.SymbolResolver=OFF" `
    "-DPlugin.GlobalOffsetTableHook=OFF"
if ($LASTEXITCODE) { throw 'CRT-free configuration failed' }
& cmake --build $BuildDirectory --target dobby
if ($LASTEXITCODE) { throw 'CRT-free DLL build failed' }

& clang-cl /nologo /MT /Zl /GS- /GR- /EHs-c- `
    /D_HAS_EXCEPTIONS=0 /D_ITERATOR_DEBUG_LEVEL=0 /D_USE_STD_VECTOR_ALGORITHMS=0 `
    -fno-builtin "$sourceDirectory/tests/crt-free-smoke.cc" `
    "$sourceDirectory/source/Runtime/windows-no-crt.cc" `
    "/Fe$BuildDirectory/no-crt-test.exe" "/Fo$BuildDirectory/" `
    /link /NODEFAULTLIB /ENTRY:test_entry /SUBSYSTEM:CONSOLE kernel32.lib
if ($LASTEXITCODE) { throw 'CRT-free test build failed' }

foreach ($binary in @('dobby.dll', 'no-crt-test.exe')) {
    $imports = & llvm-readobj --coff-imports "$BuildDirectory/$binary"
    if ($LASTEXITCODE) { throw "Could not inspect $binary" }
    $names = $imports | Select-String '^\s+Name: (.*)' | ForEach-Object { $_.Matches[0].Groups[1].Value }
    if (-not $names -or @($names | Where-Object { $_ -ine 'KERNEL32.dll' }).Count) {
        throw "Unexpected imports in ${binary}: $names"
    }
}
& "$BuildDirectory/no-crt-test.exe"
if ($LASTEXITCODE) { throw "CRT-free memory/hook checks failed: $LASTEXITCODE" }
Write-Output 'PASS: no CRT imports; allocation/memory checks; 100 hook lifecycle cycles'

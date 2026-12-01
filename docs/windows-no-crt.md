# Windows without the MSVC runtime

This fork adds `DOBBY_NO_CRT=ON` for release Windows x64 inline hooks. The normal
build and other platforms keep the upstream configuration. The CRT-free mode
supports MSVC and clang-cl, with logging, instrumentation and optional plugins off.
CRT-free builds do not pass `/MT` or `/MD`; automatic runtime selection is disabled.

The engine uses Win32 heap allocation and local memory/string helpers instead of
the MSVC C/C++ runtime libraries. C++ exceptions, RTTI, security-cookie instrumentation
and thread-safe static initialization are disabled in this mode. Allocation failure
from `new` and failed STL preconditions terminate through Windows fail-fast APIs.
The STL headers are still required at build time; its compiled runtime is not linked.
Memory layout enumeration uses local containers, so no CRT startup or global STL
destructors are required.

Configure with the flags below, or run `scripts/check-no-crt.ps1` from an x64
Visual Studio Native Tools terminal with LLVM, Ninja and CMake on PATH:

```powershell
cmake -S . -B build/windows -G Ninja `
  "-DCMAKE_C_COMPILER=clang-cl" "-DCMAKE_CXX_COMPILER=clang-cl" `
  "-DCMAKE_LINKER=lld-link" "-DCMAKE_SYSTEM_NAME=Windows" `
  "-DCMAKE_SYSTEM_PROCESSOR=x86_64" "-DCMAKE_BUILD_TYPE=Release" `
  "-DCMAKE_POLICY_VERSION_MINIMUM=3.5" `
  "-DDOBBY_NO_CRT=ON" "-DDOBBY_GENERATE_SHARED=ON" "-DDOBBY_DEBUG=OFF" `
  "-DDynamicBinaryInstrument=OFF" "-DPlugin.SymbolResolver=OFF" `
  "-DPlugin.GlobalOffsetTableHook=OFF"
cmake --build build/windows --target dobby
```

The standalone DLL is linked with `/NODEFAULTLIB` and an explicit entry point. Its
only imported DLL must be `KERNEL32.dll`. The check also builds a CRT-free test
executable and exercises allocation, overlapping moves and 100 prepare/commit/
destroy hook cycles, including calling the original trampoline.

For embedding, use `DOBBY_GENERATE_SHARED=OFF`. Consumers must also exclude default
runtime libraries and supply their own entry point. Use `_HAS_EXCEPTIONS=0`,
`_ITERATOR_DEBUG_LEVEL=0` and `_USE_STD_VECTOR_ALGORITHMS=0` consistently. A consumer
with large stack frames may need its compiler's stack-probe builtin. This is separate
from the MSVC C/C++ runtime.

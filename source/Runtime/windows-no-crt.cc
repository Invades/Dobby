// Win32-backed support for freestanding Windows x64 builds. This file must be
// compiled without builtins so loop optimizations cannot call these functions.
#include <windows.h>
#include <stddef.h>
#include <stdint.h>
#include <new>
#include <exception>

#if defined(_MSC_VER) && !defined(__clang__)
#pragma function(memcpy, memmove, memset, memcmp, strlen, strcmp, wcslen, wcscmp)
#endif

extern "C" {
__declspec(noreturn) void abort(void) {
  RaiseFailFastException(nullptr, nullptr, 0);
  TerminateProcess(GetCurrentProcess(), 3);
  __assume(0);
}

void *malloc(size_t size) { return HeapAlloc(GetProcessHeap(), 0, size ? size : 1); }
void free(void *memory) { if (memory) HeapFree(GetProcessHeap(), 0, memory); }
void *calloc(size_t count, size_t size) {
  if (size && count > SIZE_MAX / size) return nullptr;
  const size_t bytes = count * size;
  return HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, bytes ? bytes : 1);
}
void *realloc(void *memory, size_t size) {
  if (!memory) return malloc(size);
  if (!size) { free(memory); return nullptr; }
  return HeapReAlloc(GetProcessHeap(), 0, memory, size);
}
void *memcpy(void *destination, const void *source, size_t size) {
  auto *out = static_cast<volatile unsigned char *>(destination);
  auto *in = static_cast<const volatile unsigned char *>(source);
  for (size_t i = 0; i < size; ++i) out[i] = in[i];
  return destination;
}
void *memmove(void *destination, const void *source, size_t size) {
  auto *out = static_cast<volatile unsigned char *>(destination);
  auto *in = static_cast<const volatile unsigned char *>(source);
  if (reinterpret_cast<uintptr_t>(destination) < reinterpret_cast<uintptr_t>(source)) {
    for (size_t i = 0; i < size; ++i) out[i] = in[i];
  } else {
    while (size) { --size; out[size] = in[size]; }
  }
  return destination;
}
void *memset(void *destination, int value, size_t size) {
  auto *out = static_cast<volatile unsigned char *>(destination);
  for (size_t i = 0; i < size; ++i) out[i] = static_cast<unsigned char>(value);
  return destination;
}
int memcmp(const void *first, const void *second, size_t size) {
  auto *left = static_cast<const volatile unsigned char *>(first);
  auto *right = static_cast<const volatile unsigned char *>(second);
  for (size_t i = 0; i < size; ++i) if (left[i] != right[i]) return left[i] < right[i] ? -1 : 1;
  return 0;
}
size_t strlen(const char *text) { const volatile char *in = text; size_t size = 0; while (in[size]) ++size; return size; }
int strcmp(const char *left, const char *right) {
  while (*left && *left == *right) { ++left; ++right; }
  return static_cast<unsigned char>(*left) - static_cast<unsigned char>(*right);
}
const char *strstr(const char *text, const char *needle) {
  if (!*needle) return text;
  for (; *text; ++text) {
    const char *a = text, *b = needle;
    while (*a && *b && *a == *b) { ++a; ++b; }
    if (!*b) return text;
  }
  return nullptr;
}
size_t wcslen(const wchar_t *text) { const volatile wchar_t *in = text; size_t size = 0; while (in[size]) ++size; return size; }
int wcscmp(const wchar_t *left, const wchar_t *right) {
  while (*left && *left == *right) { ++left; ++right; }
  return (*left > *right) - (*left < *right);
}
wchar_t *wmemcpy(wchar_t *out, const wchar_t *in, size_t size) {
  memcpy(out, in, size * sizeof(wchar_t)); return out;
}
int _purecall() { abort(); }
int _fltused = 0;

#if defined(DOBBY_NO_CRT_DLL)
BOOL WINAPI DobbyNoCRTEntry(HINSTANCE, DWORD, LPVOID) { return TRUE; }
#endif
}

void *operator new(size_t size) { void *value = malloc(size); if (!value) abort(); return value; }
void *operator new[](size_t size) { return ::operator new(size); }
void operator delete(void *value) noexcept { free(value); }
void operator delete[](void *value) noexcept { free(value); }
void operator delete(void *value, size_t) noexcept { free(value); }
void operator delete[](void *value, size_t) noexcept { free(value); }

// With exceptions disabled, failed STL preconditions cannot unwind. Fail fast
// instead of silently continuing with an invalid size or a missing map entry.
namespace std {
void (__cdecl *_Raise_handler)(const stdext::exception &) = nullptr;
__declspec(noreturn) void _Xbad_alloc() { abort(); }
__declspec(noreturn) void _Xlength_error(const char *) { abort(); }
__declspec(noreturn) void _Xout_of_range(const char *) { abort(); }
}

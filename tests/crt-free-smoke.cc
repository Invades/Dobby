#include <windows.h>
#include <stddef.h>
#include <stdint.h>
#include <new>
#include <string.h>

typedef int (*Function)(int);
static Function original;
extern "C" __declspec(noinline) int subject(int value) { return value * 3 + 7; }
extern "C" __declspec(noinline) int replacement(int value) { return original(value) + 100; }
extern "C" void *malloc(size_t);
extern "C" void free(void *);
extern "C" void *realloc(void *,size_t);
extern "C" void *calloc(size_t,size_t);
extern "C" void test_entry() {
  auto *memory = static_cast<unsigned char *>(calloc(32,1));
  if (!memory) ExitProcess(1);
  for (int i=0;i<32;++i) if(memory[i]) ExitProcess(2);
  for (int i=0;i<32;++i) memory[i]=static_cast<unsigned char>(i);
  memory=static_cast<unsigned char *>(realloc(memory,128));
  if(!memory)ExitProcess(3);
  for(int i=0;i<32;++i)if(memory[i]!=i)ExitProcess(4);
  memmove(memory+1,memory,31);
  for(int i=1;i<32;++i)if(memory[i]!=i-1)ExitProcess(5);
  memmove(memory,memory+1,31);
  for(int i=0;i<31;++i)if(memory[i]!=i)ExitProcess(6);
  free(memory);
  if(calloc(SIZE_MAX,2))ExitProcess(7);
  auto module=LoadLibraryW(L"dobby.dll");if(!module)ExitProcess(8);
  auto prepare=reinterpret_cast<int(*)(void *,void *,void **)>(GetProcAddress(module,"DobbyPrepare"));
  auto commit=reinterpret_cast<int(*)(void *)>(GetProcAddress(module,"DobbyCommit"));
  auto destroy=reinterpret_cast<int(*)(void *)>(GetProcAddress(module,"DobbyDestroy"));
  if(!prepare||!commit||!destroy)ExitProcess(9);
  Function volatile call=subject;
  for(int cycle=0;cycle<100;++cycle){
    if(call(2)!=13)ExitProcess(10);
    if(prepare(reinterpret_cast<void*>(subject),reinterpret_cast<void*>(replacement),reinterpret_cast<void**>(&original))!=0)ExitProcess(11);
    if(!original||call(2)!=13||original(2)!=13)ExitProcess(12);
    if(commit(reinterpret_cast<void*>(subject))!=0||call(2)!=113)ExitProcess(13);
    if(destroy(reinterpret_cast<void*>(subject))!=0||call(2)!=13)ExitProcess(14);
  }
  FreeLibrary(module);
  ExitProcess(0);
}

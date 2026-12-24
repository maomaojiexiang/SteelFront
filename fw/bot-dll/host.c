// loads the bot stand-in and, by ordinal like the game does, our dsound.dll
#include <windows.h>
#include <stdio.h>
typedef struct { const char* id; long long kind; const char* a; const char* b; const char* c; } Row;
typedef HRESULT (WINAPI *En)(void*,void*); typedef HRESULT (WINAPI *Cr)(void*,void**,void*);
static int dev; static BOOL CALLBACK cb(void* g,const char* d,const char* m,void* c){dev++;return TRUE;}
int main(void){ char me[MAX_PATH]; HMODULE b,d; Row* t; En e; Cr c; void* o=0; HRESULT r1,r2; int i;
 b=LoadLibraryA("dinput8.dll"); d=LoadLibraryA("dsound.dll"); GetModuleFileNameA(d,me,MAX_PATH);
 e=(En)GetProcAddress(d,(LPCSTR)2); c=(Cr)GetProcAddress(d,(LPCSTR)11); r1=e(cb,0); r2=c(0,&o,0);
 Sleep(3500); printf("sound list %08lx devices %d, create %08lx %s | ",r1,dev,r2,o?"object":"none"); t=b?(Row*)GetProcAddress(b,"table"):0;
 if(t)for(i=0;i<6;i++)printf("%s/%lld/%s ",t[i].id,t[i].kind,t[i].c?t[i].c:"-"); printf("\n"); return 0; }

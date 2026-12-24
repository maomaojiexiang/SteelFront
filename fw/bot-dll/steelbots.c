// STEEL bot tanks: dsound.dll for the OFFLINE Battlefield 1 folder.
// Lets the bots of BF1BOT v0.5.1 deploy the tanks of our mod. Put the file next to the game to switch it on, delete it to switch it off.
// All sound calls go to the dsound.dll of Windows. No file of the game or of the bot program is changed; closing the game undoes everything.
// It writes only when: the bot program is loaded, this process is not a joining client, our mod is loaded, and the bot's table is exactly the known one.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <psapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
#define TOOL_VERSION "1.1"
#define TABLE_RVA 0x7d94bf0
#define ROWS 6
typedef struct { const char* id; long long kind; const char* folder; const char* crew1; const char* crew2; } Row;
static const Row STOCK[ROWS] = {
 {"assaulttank",8,"/FRA_Saint-Chamond/","U_FRA_StChamond_Package_Standoff",""},
 {"heavytank",16,"/GER_A7V/","U_GER_A7V_Package_Breakthrough","U_GER_A7V_Package_Assault"},
 {"landship",32,"/GBR_MarkV/","U_GBR_MarkV_Package_SquadSupport","U_GBR_MarkV_Package_AntiTank"},
 {"lighttank",1,"/FRA_Renault-FT17/","U_FRA_FT_Package_37mm",""},
 {"assaulttruck",64,"/RU_PutilovGarford/","U_RU_PutilovGarford_Package_AssaultGun",""},
 {"armoredtruck",2,"/GBR_PierceArrow_ArmoredCar/","U_GBR_PierceArrow_Package_Mortar",""}};
// kinds 16 and 32 only: 1, 8 and 64 have built-in fallbacks to stock vehicles. All six rows are ours, on every map.
static const Row OURS[ROWS] = {
 {"ivf1",32,"/Custom_IVF1/","U_IVF1_Package_F1","U_IVF1_Package_F1B"},
 {"tigere",16,"/Custom_Tiger_E/","U_TigerE_Package_88","U_TigerE_Package_88B"},
 {"t3485",16,"/Custom_T3485/","U_T3485_Package_88","U_T3485_Package_88B"},
 {"ivj",16,"/Custom_IVJ/","U_IVJ_Package_J","U_IVJ_Package_JB"},
 {"t3457",32,"/Custom_T3457/","U_T3457_Package_57","U_T3457_Package_57B"},
 {"is2",16,"/Custom_IS2/","U_IS2_Package_122","U_IS2_Package_122B"}};

static wchar_t g_dir[MAX_PATH];
static HMODULE g_self;

static void say(const char* text) {
 wchar_t p[MAX_PATH+32]; FILE* f; SYSTEMTIME t;
 _snwprintf_s(p, _countof(p), _TRUNCATE, L"%s\\steel-bots.log", g_dir);
 if (_wfopen_s(&f, p, L"wb")) return;
 GetLocalTime(&t);
 fprintf(f, "STEEL bot tanks %s  %04d-%02d-%02d %02d:%02d:%02d  process %lu\r\n%s\r\n", TOOL_VERSION, t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, GetCurrentProcessId(), text);
 fclose(f);
}
static int copy_mem(const void* a, void* out, size_t n) { SIZE_T r = 0; return a && ReadProcessMemory(GetCurrentProcess(), a, out, n, &r) && r == n; }
static int same_text(const char* p, const char* want) {
 char b[64]; size_t n = strlen(want) + 1;
 if (!p) return !*want;
 return copy_mem(p, b, n) && !memcmp(b, want, n);
}
static int same_row(const Row* r, const Row* w) { return r->kind == w->kind && same_text(r->id, w->id) && same_text(r->folder, w->folder) && same_text(r->crew1, w->crew1) && same_text(r->crew2, w->crew2); }

// the game may also hold the dinput8.dll of Windows, so compare folders
static HMODULE bot_module(void) {
 HMODULE m[1024]; DWORD need = 0, i; wchar_t p[MAX_PATH], w[MAX_PATH+16];
 _snwprintf_s(w, _countof(w), _TRUNCATE, L"%s\\dinput8.dll", g_dir);
 if (!EnumProcessModules(GetCurrentProcess(), m, sizeof m, &need)) return NULL;
 for (i = 0; i < need / sizeof *m && i < 1024; i++) if (GetModuleFileNameW(m[i], p, MAX_PATH) && !_wcsicmp(p, w)) return m[i];
 return NULL;
}
static int mod_name_ok(const char* s) {
 while ((s = strstr(s, "\"name\"")) != NULL) {
  s += 6; while (*s == ' ' || *s == '\t' || *s == ':') s++;
  if (!strncmp(s, "\"STEEL", 6) || !strncmp(s, "\"GangTieQianXian Vehicle Pack", 29)) return 1;
 }
 return 0;
}
// the mod folder comes from -dataPath, or from GAME_DATA_DIR which some launchers use
static int our_mod_loaded(void) {
 wchar_t d[MAX_PATH] = L"", p[2*MAX_PATH]; const wchar_t* c = GetCommandLineW(); size_t n = 0; FILE* f; char* b; long z; int ok = 0;
 for (; *c; c++) if (!_wcsnicmp(c, L"-dataPath", 9) && (c[9] == L' ' || c[9] == L'=')) {
  wchar_t e = L' '; c += 9; while (*c == L' ' || *c == L'=') c++;
  if (*c == L'"') { e = L'"'; c++; }
  while (*c && *c != e && n < MAX_PATH - 1) d[n++] = *c++;
  d[n] = 0; break; }
 if (!d[0] && !GetEnvironmentVariableW(L"GAME_DATA_DIR", d, MAX_PATH)) return 0;
 if (d[0] && (d[1] == L':' || d[0] == L'\\')) _snwprintf_s(p, _countof(p), _TRUNCATE, L"%s\\Patch\\mods.json", d);
 else _snwprintf_s(p, _countof(p), _TRUNCATE, L"%s\\%s\\Patch\\mods.json", g_dir, d);
 if (_wfopen_s(&f, p, L"rb")) return 0;
 fseek(f, 0, SEEK_END); z = ftell(f); fseek(f, 0, SEEK_SET);
 if (z > 0 && z < 4*1024*1024 && (b = (char*)malloc(z + 1)) != NULL) { z = (long)fread(b, 1, z, f); b[z] = 0; ok = mod_name_ok(b); free(b); }
 fclose(f); return ok;
}
static Row* find_table(HMODULE m) {
#ifdef SELFTEST
 return (Row*)GetProcAddress(m, "table");
#else
 MODULEINFO q; if (!GetModuleInformation(GetCurrentProcess(), m, &q, sizeof q) || q.SizeOfImage < TABLE_RVA + sizeof(Row) * ROWS) return NULL;
 return (Row*)((char*)m + TABLE_RVA);
#endif
}
static DWORD WINAPI work(void* unused) {
 HMODULE m = NULL; Row* t; Row now[ROWS]; DWORD old, x; int i, k, ours = 0;
#ifdef SELFTEST
 const int tries = 10;
#else
 const int tries = 240;
#endif
 for (i = 0; i < tries && !(m = bot_module()); i++) Sleep(250);
 if (!m) return 0;                                                   // no bots: stay silent
 if (wcsstr(GetCommandLineW(), L"-Client.ServerIp")) return 0;       // joined somebody: the bots run there
 if (!our_mod_loaded()) { say("Nothing done: the STEEL mod with the tanks is not loaded in this game."); return 0; }
 t = find_table(m);
 for (i = 0; t && i < tries; i++, Sleep(250)) {
  if (!copy_mem(t, now, sizeof now)) continue;
  for (k = 0, ours = 0; k < ROWS; k++) {
   if (same_row(&now[k], &OURS[k])) ours++;
   else if (!same_row(&now[k], &STOCK[k])) break;
  }
  if (k == ROWS) {
   if (ours == ROWS) { say("OK: the bots already use the STEEL tanks."); return 0; }
   if (!VirtualProtect(t, sizeof OURS, PAGE_READWRITE, &old)) { say("FAILED: the bot's table cannot be written."); return 0; }
   memcpy(t, OURS, sizeof OURS);
   VirtualProtect(t, sizeof OURS, old, &x);
   say(copy_mem(t, now, sizeof now) && !memcmp(now, OURS, sizeof OURS) ? "OK: the bots now deploy Tiger E, Pz IV F1, Pz IV J, T-34-85, T-34-57 and IS-2." : "FAILED: the table was not written correctly.");
   return 0;
  }
 }
 say("Nothing done: this bot program is not BF1BOT v0.5.1 (its vehicle table is different). A newer dsound.dll is needed.");
 return 0;
}

// ---- pass-through to the dsound.dll of Windows
static HMODULE real(void) {
 static HMODULE volatile r; wchar_t p[MAX_PATH+16]; UINT n;
 if (!r) { n = GetSystemDirectoryW(p, MAX_PATH); if (n && n < MAX_PATH) { wcscat_s(p, _countof(p), L"\\dsound.dll"); r = LoadLibraryW(p); } }
 return r;
}
#define FAIL ((HRESULT)0x88780078L) /* DSERR_NODRIVER */
#define PASS(name, types, args) HRESULT WINAPI My##name types { typedef HRESULT (WINAPI *F) types; HMODULE r = real(); F f = r ? (F)GetProcAddress(r, #name) : NULL; return f ? f args : FAIL; }
PASS(DirectSoundCreate, (void* a, void* b, void* c), (a,b,c))
PASS(DirectSoundEnumerateA, (void* a, void* b), (a,b))
PASS(DirectSoundEnumerateW, (void* a, void* b), (a,b))
PASS(DllCanUnloadNow, (void), ())
PASS(DllGetClassObject, (void* a, void* b, void* c), (a,b,c))
PASS(DirectSoundCaptureCreate, (void* a, void* b, void* c), (a,b,c))
PASS(DirectSoundCaptureEnumerateA, (void* a, void* b), (a,b))
PASS(DirectSoundCaptureEnumerateW, (void* a, void* b), (a,b))
PASS(GetDeviceID, (void* a, void* b), (a,b))
PASS(DirectSoundFullDuplexCreate, (void* a, void* b, void* c, void* d, void* e, DWORD f1, void* g, void* h, void* i, void* j), (a,b,c,d,e,f1,g,h,i,j))
PASS(DirectSoundCreate8, (void* a, void* b, void* c), (a,b,c))
PASS(DirectSoundCaptureCreate8, (void* a, void* b, void* c), (a,b,c))

BOOL WINAPI DllMain(HINSTANCE h, DWORD why, void* r) {
 if (why == DLL_PROCESS_ATTACH) {
  HANDLE t; HMODULE pin; wchar_t* s; (void)r;
  DisableThreadLibraryCalls(h); g_self = h;
  if (GetModuleFileNameW(h, g_dir, MAX_PATH) && (s = wcsrchr(g_dir, L'\\')) != NULL) {
   *s = 0;
   GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_PIN | GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (const wchar_t*)&g_self, &pin); // the bot's table points into this file
   t = CreateThread(NULL, 0, work, NULL, 0, NULL); if (t) CloseHandle(t);
  }
 }
 return TRUE;
}

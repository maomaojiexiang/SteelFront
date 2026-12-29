// STEEL bot tanks: dsound.dll for the OFFLINE Battlefield 1 folder.
// 1) Lets the bots of BF1BOT v0.4 and v0.5.1 deploy the tanks and four planes of our mod. Only data in memory is written, never code: closing the game undoes it.
// 2) Raises the sound memory limit (512 -> 999 MB) in the settings copy inside OUR mod folder (ModData\\<pack>\\Patch\\initfs_win32).
//    The game's own files and the bot program's file are never written.
// Put the file next to the game to switch it on, delete it to switch it off. All sound calls go to the dsound.dll of Windows.
// It writes only when: the bot program is loaded, this process is not a joining client, our mod is loaded, and the bot's table is exactly the known one.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <psapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
#define TOOL_VERSION "1.5"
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

// ---- planes: the bot knows attack planes by one id and one loadout folder, both plain data. They take turns, so all four get flown, one German and one Soviet by turns.
// Where things are in each known bot program. picks = what each bot has picked: 0x68 bytes each, spawn point first, id at 0x38
typedef struct { const char* name; DWORD table, id, folder, picks, picks_n; } Bot;
static const Bot BOTS[] = {
 {"v0.5.1", 0x7d94bf0, 0x443048, 0x44339a, 0x7921330, 0x74fe660},
 {"v0.4",   0x7c69e40, 0x3a761b, 0x3a7982, 0x7922ad0, 0x74af338}};
#define NBOTS 2
#define ID_ROOM 8
#define FOLDER_ROOM 19
static const char STOCK_ID[] = "2seater", STOCK_FOLDER[] = "/Aircraft/2Seater/";
static const struct { const char* id; const char* folder; } FLYERS[4] = {
 {"stukad5","/Custom_StukaD5/"}, {"il2m","/Custom_Il2M/"}, {"ju87g2","/Custom_PlaneTest/"}, {"il2n","/Custom_Il2N/"}};
#define TURN_MS 10000
#define HOLD_MS 30000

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
  if (!strncmp(s, "\"STEEL", 6) || !_strnicmp(s, "\"Steel Front", 12) || !strncmp(s, "\"GangTieQianXian Vehicle Pack", 29)) return 1;
 }
 return 0;
}
static int put_text(char* at, const char* text, size_t room) {
 char b[32] = {0}, now[32]; SIZE_T w = 0; size_t n = strlen(text); if (n >= room || room > sizeof b) return 0;
 memcpy(b, text, n); // the rest stays zero
 return WriteProcessMemory(GetCurrentProcess(), at, b, room, &w) && w == room && copy_mem(at, now, room) && !memcmp(now, b, room);
}
static int set_plane(char* m, const Bot* v, const char* id, const char* folder) { return put_text(m + v->folder, folder, FOLDER_ROOM) && put_text(m + v->id, id, ID_ROOM); }
static int is_picked(char* m, const Bot* v, const char* id) { // is a bot on its way into this plane? then the names must stay
 DWORD n = 0, i; char e[0x68];
 if (!copy_mem(m + v->picks_n, &n, 4)) return 0;
 for (i = 0; i < n && i < 128; i++) if (copy_mem(m + v->picks + i * sizeof e, e, sizeof e) && *(long long*)e && !strncmp(e + 0x38, id, 0x30)) return 1;
 return 0;
}
// the names are writable data of the known program and still the stock ones
static int planes_possible(char* m, const Bot* v, size_t size) {
 MEMORY_BASIC_INFORMATION q; char b[32]; const DWORD at[2] = {v->id, v->folder}; int i;
 if (size < v->picks + 128 * 0x68) return 0;
 for (i = 0; i < 2; i++) if (!VirtualQuery(m + at[i], &q, sizeof q) || q.State != MEM_COMMIT || q.Protect != PAGE_READWRITE) return 0;
 return copy_mem(m + v->id, b, ID_ROOM) && !memcmp(b, STOCK_ID, ID_ROOM) && copy_mem(m + v->folder, b, FOLDER_ROOM) && !memcmp(b, STOCK_FOLDER, FOLDER_ROOM);
}
// the mod folder comes from -dataPath, or from GAME_DATA_DIR which some launchers use
static wchar_t g_patch[2*MAX_PATH]; // <mod folder>\\Patch
static int our_mod_loaded(void) {
 wchar_t d[MAX_PATH] = L"", p[2*MAX_PATH+16]; const wchar_t* c = GetCommandLineW(); size_t n = 0; FILE* f; char* b; long z; int ok = 0;
 for (; *c; c++) if (!_wcsnicmp(c, L"-dataPath", 9) && (c[9] == L' ' || c[9] == L'=')) {
  wchar_t e = L' '; c += 9; while (*c == L' ' || *c == L'=') c++;
  if (*c == L'"') { e = L'"'; c++; }
  while (*c && *c != e && n < MAX_PATH - 1) d[n++] = *c++;
  d[n] = 0; break; }
 if (!d[0] && !GetEnvironmentVariableW(L"GAME_DATA_DIR", d, MAX_PATH)) return 0;
 if (d[0] && (d[1] == L':' || d[0] == L'\\')) _snwprintf_s(p, _countof(p), _TRUNCATE, L"%s\\Patch", d);
 else _snwprintf_s(p, _countof(p), _TRUNCATE, L"%s\\%s\\Patch", g_dir, d);
 wcscpy_s(g_patch, _countof(g_patch), p); wcscat_s(p, _countof(p), L"\\mods.json");
 if (_wfopen_s(&f, p, L"rb")) return 0;
 fseek(f, 0, SEEK_END); z = ftell(f); fseek(f, 0, SEEK_SET);
 if (z > 0 && z < 4*1024*1024 && (b = (char*)malloc(z + 1)) != NULL) { z = (long)fread(b, 1, z, f); b[z] = 0; ok = mod_name_ok(b); free(b); }
 fclose(f); return ok;
}
// sound memory: more vehicles need more than the stock 512 MB, else sounds and icons go missing. Runs before the game reads its settings.
static int raise_sound_limit(const wchar_t* patch) { // 1 written, 2 was done already, 0 not possible
 static const char OLD[] = "Audio.DataManagerCacheSize 512000000", NEW[] = "Audio.DataManagerCacheSize 999000000";
 wchar_t p[2*MAX_PATH+32], w[2*MAX_PATH+64]; HANDLE h; DWORD n = 0, r = 0, i, at = 0, hits = 0, done = 0; char* b; int ok = 0;
 const DWORD z = sizeof OLD - 1;
 _snwprintf_s(p, _countof(p), _TRUNCATE, L"%s\\initfs_win32", patch);
 _snwprintf_s(w, _countof(w), _TRUNCATE, L"%s.%lu.new", p, GetCurrentProcessId());
 h = CreateFileW(p, GENERIC_READ, FILE_SHARE_READ|FILE_SHARE_WRITE|FILE_SHARE_DELETE, NULL, OPEN_EXISTING, 0, NULL);
 if (h == INVALID_HANDLE_VALUE) return 0;
 n = GetFileSize(h, NULL);
 b = n > z && n < 16*1024*1024 ? (char*)HeapAlloc(GetProcessHeap(), 0, n) : NULL;
 if (b && ReadFile(h, b, n, &r, NULL) && r == n)
  for (i = 0; i + z <= n; i++) if (b[i] == 'A') { if (!memcmp(b + i, OLD, z)) { hits++; at = i; } else if (!memcmp(b + i, NEW, z)) done++; }
 CloseHandle(h);
 if (done == 1 && !hits) ok = 2;
 else if (hits == 1 && !done) { // a new file takes the place of the old one: a link to the game's own file is never written through
  memcpy(b + at, NEW, z);
  h = CreateFileW(w, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, 0, NULL);
  if (h != INVALID_HANDLE_VALUE) {
   ok = WriteFile(h, b, n, &r, NULL) && r == n; CloseHandle(h);
   if (!ok || !MoveFileExW(w, p, MOVEFILE_REPLACE_EXISTING)) { DeleteFileW(w); ok = 0; }
  }
 }
 if (b) HeapFree(GetProcessHeap(), 0, b);
 return ok;
}
static void sound_part(void) {
 wchar_t p[MAX_PATH+32]; HANDLE h; DWORD n; int r; const char* t;
 if (!our_mod_loaded()) return;
 r = raise_sound_limit(g_patch); if (r == 2) return;
 t = r ? "OK: sound memory limit raised to 999 MB in the mod folder.\r\n" : "FAILED: the sound memory limit in the mod folder could not be raised. Sounds and icons may go missing.\r\n";
 _snwprintf_s(p, _countof(p), _TRUNCATE, L"%s\\steel-sound.log", g_dir);
 h = CreateFileW(p, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, 0, NULL);
 if (h != INVALID_HANDLE_VALUE) { WriteFile(h, t, (DWORD)strlen(t), &n, NULL); CloseHandle(h); }
}
static Row* table_at(HMODULE m, const Bot* v) {
#ifdef SELFTEST
 (void)v; return (Row*)GetProcAddress(m, "table");
#else
 MODULEINFO q; if (!GetModuleInformation(GetCurrentProcess(), m, &q, sizeof q) || q.SizeOfImage < v->table + sizeof(Row) * ROWS) return NULL;
 return (Row*)((char*)m + v->table);
#endif
}
// how many rows are ours already, or -1: this is not the table we know
static int check_table(const Row* t, Row* now) {
 int k, ours = 0;
 if (!t || !copy_mem(t, now, sizeof(Row) * ROWS)) return -1;
 for (k = 0; k < ROWS; k++) { if (same_row(&now[k], &OURS[k])) ours++; else if (!same_row(&now[k], &STOCK[k])) return -1; }
 return ours;
}
static DWORD WINAPI work(void* unused) {
 HMODULE m = NULL; Row* t; Row now[ROWS]; DWORD old, x; int i, k, ours = -1; const Bot* v = BOTS;
#ifdef SELFTEST
 const int tries = 10;
#else
 const int tries = 240;
#endif
 for (i = 0; i < tries && !(m = bot_module()); i++) Sleep(250);
 if (!m) return 0;                                                   // no bots: stay silent
 if (wcsstr(GetCommandLineW(), L"-Client.ServerIp")) return 0;       // joined somebody: the bots run there
 if (!our_mod_loaded()) { say("Nothing done: the STEEL mod with the tanks is not loaded in this game."); return 0; }
 for (i = 0; i < tries; i++, Sleep(250)) {
  for (k = 0; k < NBOTS && ours < 0; k++) { v = &BOTS[k]; t = table_at(m, v); ours = check_table(t, now); }
  if (ours >= 0) {
   if (ours == ROWS) { say("OK: the bots already use the STEEL tanks."); return 0; }
   if (!VirtualProtect(t, sizeof OURS, PAGE_READWRITE, &old)) { say("FAILED: the bot's table cannot be written."); return 0; }
   memcpy(t, OURS, sizeof OURS);
   VirtualProtect(t, sizeof OURS, old, &x);
   if (!copy_mem(t, now, sizeof now) || memcmp(now, OURS, sizeof OURS)) { say("FAILED: the table was not written correctly."); return 0; }
#ifndef SELFTEST
   { MODULEINFO q; char* b = (char*)m; int n = 0; DWORD held = 0;
     for (i = 0, k = 0; i < 120 && !k; i++) { k = GetModuleInformation(GetCurrentProcess(), m, &q, sizeof q) && planes_possible(b, v, q.SizeOfImage); if (!k) Sleep(250); }
     if (k && set_plane(b, v, FLYERS[0].id, FLYERS[0].folder)) {
      { char w[256]; _snprintf_s(w, sizeof w, _TRUNCATE, "OK (BF1BOT %s): the bots now deploy Tiger E, Pz IV F1, Pz IV J, T-34-85, T-34-57 and IS-2, and as attack planes both Ju 87 and both Il-2 in turns.", v->name); say(w); }
      for (;;) {
       Sleep(held ? 1000 : TURN_MS);
       if (is_picked(b, v, FLYERS[n].id) && held < HOLD_MS) { held += 1000; continue; }
       held = 0; n = (n + 1) % 4;
       if (!set_plane(b, v, FLYERS[n].id, FLYERS[n].folder)) { set_plane(b, v, STOCK_ID, STOCK_FOLDER); say("PARTLY: the bots deploy the six tanks. Changing the plane names failed, stock attack planes are used."); return 0; }
      }
     }
     if (k) set_plane(b, v, STOCK_ID, STOCK_FOLDER);
   }
   say("PARTLY: the bots deploy the six tanks. Nothing done for our planes: the bot program is not the known one.");
#else
   say("OK: the bots now deploy Tiger E, Pz IV F1, Pz IV J, T-34-85, T-34-57 and IS-2.");
#endif
   return 0;
  }
 }
 say("Nothing done: this bot program is neither BF1BOT v0.4 nor v0.5.1 (its vehicle table is different). A newer dsound.dll is needed.");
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
   sound_part(); // must finish before the game reads its settings, so not on the thread
   t = CreateThread(NULL, 0, work, NULL, 0, NULL); if (t) CloseHandle(t);
  }
 }
 return TRUE;
}

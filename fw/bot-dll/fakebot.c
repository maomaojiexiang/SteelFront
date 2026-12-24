#include <windows.h>
typedef struct { const char* id; long long kind; const char* a; const char* b; const char* c; } Row;
__declspec(dllexport) Row table[6] = {
 {"assaulttank",8,"/FRA_Saint-Chamond/","U_FRA_StChamond_Package_Standoff",""},
#ifdef OTHER
 {"heavytank",16,"/GER_A7V/","U_GER_A7V_Package_NEW","U_GER_A7V_Package_Assault"},
#else
 {"heavytank",16,"/GER_A7V/","U_GER_A7V_Package_Breakthrough","U_GER_A7V_Package_Assault"},
#endif
 {"landship",32,"/GBR_MarkV/","U_GBR_MarkV_Package_SquadSupport","U_GBR_MarkV_Package_AntiTank"},
 {"lighttank",1,"/FRA_Renault-FT17/","U_FRA_FT_Package_37mm",0},
 {"assaulttruck",64,"/RU_PutilovGarford/","U_RU_PutilovGarford_Package_AssaultGun",""},
 {"armoredtruck",2,"/GBR_PierceArrow_ArmoredCar/","U_GBR_PierceArrow_Package_Mortar",""}};
BOOL WINAPI DllMain(HINSTANCE h, DWORD w, void* r){return TRUE;}

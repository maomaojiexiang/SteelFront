// offline test of the plane names in a private copy of the data of both bot programs
#define DllMain UnusedDllMain
#include "steelbots.c"
#undef DllMain
static int bad; static void check(int ok, const char* t){ printf("%s %s\n", ok?"ok  ":"BAD ", t); if(!ok) bad++; }
static void one(const Bot* v, const Bot* other, const char* file, size_t len){
 size_t size=0x9b2d000,i,k; char* m=(char*)VirtualAlloc(0,size,MEM_RESERVE|MEM_COMMIT,PAGE_READWRITE); char* c=(char*)malloc(len); FILE* f=0; DWORD old; Row now[ROWS];
 printf("--- %s\n", v->name);
 if(!fopen_s(&f,file,"rb")){ check(fread(m,1,len,f)==len,"data loaded"); fclose(f);} memcpy(c,m,len);
 memcpy(m+v->table,STOCK,sizeof STOCK); check(check_table((Row*)(m+v->table),now)==0,"stock table known"); check(check_table((Row*)(m+other->table),now)==-1,"other version's place refused");
 memcpy(m+v->table,OURS,sizeof OURS); check(check_table((Row*)(m+v->table),now)==ROWS,"our table known"); m[v->table+8]^=1; check(check_table((Row*)(m+v->table),now)==-1,"changed table refused");
 check(planes_possible(m,v,size),"known names found"); check(!planes_possible(m,other,size),"other version's names refused"); m[v->id]^=1; check(!planes_possible(m,v,size),"unknown name refused"); m[v->id]^=1;
 VirtualProtect(m+v->id,8,PAGE_READONLY,&old); check(!planes_possible(m,v,size),"read-only page refused"); VirtualProtect(m+v->id,8,PAGE_READWRITE,&old);
 for(k=0;k<4;k++){ size_t out=0; check(set_plane(m,v,FLYERS[k].id,FLYERS[k].folder)&&!strcmp(m+v->id,FLYERS[k].id)&&!strcmp(m+v->folder,FLYERS[k].folder),FLYERS[k].id);
  for(i=0;i<len;i++) if(m[i]!=c[i]&&!(i>=v->id&&i<v->id+ID_ROOM)&&!(i>=v->folder&&i<v->folder+FOLDER_ROOM)) out++; check(!out&&!strcmp(m+v->id+ID_ROOM,"bomber")&&!strcmp(m+v->folder+FOLDER_ROOM,"/Aircraft/Bomber/"),"neighbours untouched"); }
 check(!is_picked(m,v,"il2m"),"nobody picked"); *(DWORD*)(m+v->picks_n)=32; *(long long*)(m+v->picks+5*0x68)=1; strcpy_s(m+v->picks+5*0x68+0x38,0x30,"il2m"); check(is_picked(m,v,"il2m")&&!is_picked(m,v,"il2n"),"pick seen");
 check(!put_text(m+v->id,"planetest",ID_ROOM),"too long a name refused"); check(set_plane(m,v,STOCK_ID,STOCK_FOLDER),"stock back"); check(!memcmp(m,c,len),"exactly as before");
 VirtualFree(m,0,MEM_RELEASE); free(c); }
int main(void){ one(&BOTS[0],&BOTS[1],"bot_code.bin",0x44a000); one(&BOTS[1],&BOTS[0],"bot_code04.bin",0x3b0000); printf("%s\n",bad?"FAILED":"ALL OK"); return bad; }

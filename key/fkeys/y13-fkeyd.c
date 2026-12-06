// y13-fkeyd: runs a shell command when a remapped Y13 function key is pressed.
// Config: ~/.config/y13-fkeys.conf, else /Library/Y13/fkeys.conf. Lines "F1 = command" (# comments), re-read on every key press.
#include <IOKit/hid/IOHIDManager.h>
#include <stdio.h>
#include <stdlib.h>
#include <signal.h>
#include <string.h>
#include <unistd.h>
// physical key -> (remapped usage). raw usages read below hidutil; hidutil moves these keys to F21..F24 and Execute so apps ignore them.
static const struct { const char *name; uint32_t usage; } K[] = {
  {"F1",0x3a},{"F2",0x3b},{"F10",0x43},{"F11",0x44},{"F12",0x45}};
static void run(const char *name){
  char path[1024]; snprintf(path,sizeof path,"%s/.config/y13-fkeys.conf",getenv("HOME"));
  FILE *f=fopen(path,"r"); if(!f) f=fopen("/Library/Y13/fkeys.conf","r"); if(!f) return;
  char line[2048]; size_t n=strlen(name);
  while(fgets(line,sizeof line,f)){
    char *p=line; while(*p==' '||*p=='\t') p++;
    if(*p=='#'||strncmp(p,name,n)) continue;
    p+=n; while(*p==' '||*p=='\t') p++;
    if(*p!='=') continue; p++; while(*p==' '||*p=='\t') p++;
    p[strcspn(p,"\r\n")]=0;
    if(*p && fork()==0){ execl("/bin/sh","sh","-c",p,(char*)0); _exit(1); }
    break;
  }
  fclose(f);
}
static void cb(void *c, IOReturn r, void *s, IOHIDValueRef v){
  IOHIDElementRef e=IOHIDValueGetElement(v);
  if(IOHIDElementGetUsagePage(e)!=7 || IOHIDValueGetIntegerValue(v)!=1) return;
  uint32_t u=IOHIDElementGetUsage(e);
  for(unsigned i=0;i<sizeof K/sizeof K[0];i++) if(K[i].usage==u) run(K[i].name);
}
int main(){
  signal(SIGCHLD,SIG_IGN);
  IOHIDManagerRef m=IOHIDManagerCreate(kCFAllocatorDefault,0);
  IOHIDManagerSetDeviceMatching(m,NULL);
  IOHIDManagerRegisterInputValueCallback(m,cb,NULL);
  IOHIDManagerScheduleWithRunLoop(m,CFRunLoopGetCurrent(),kCFRunLoopDefaultMode);
  IOHIDManagerOpen(m,0);
  CFRunLoopRun();
}

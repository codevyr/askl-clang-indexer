#define HDR "b.h"
#include HDR
#import "c.h"
#  include   <a.h>  
#if __has_include("b.h")
int has(void) { return 1; }
#endif

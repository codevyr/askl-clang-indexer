#include "defs.h"

struct mutex { int locked; };

int with_init = 42;
struct mutex lock;
int later = 1 + 2;
static const char *name = "x";

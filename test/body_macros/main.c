#define EMPTY
#define VALUE 42
#define TWICE(x) ((x) * 2)
#define NOARGS()
#define SPLICED \
    (1 + \
     2)
#define COMMENTED /* lead */ 7

int use = VALUE + TWICE(1) + SPLICED + COMMENTED;

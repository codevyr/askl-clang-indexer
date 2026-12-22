#define MAKE_STRUCT(n) struct n##_s { int v; }
MAKE_STRUCT(made);

#define DECL_FIELD(n) int n##_f
struct holder { DECL_FIELD(x); int y; };

#define MAKE_FN(n) int n##_fn(void) { return 1; }
MAKE_FN(g)

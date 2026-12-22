struct fwd_s;
union fwd_u;
enum fwd_e;

struct point {
    int x;
    int y;
};

union value {
    int i;
    float f;
};

enum color { RED, GREEN };

struct fwd_s { int a; };

struct commented /* { not the body */ { int z; };

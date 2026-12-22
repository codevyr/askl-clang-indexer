namespace ns {
struct S {
    int f;
    int m() { return f; }
};
}

class C {
    int g;
};

enum class E { A = 1, B };

int free_fn() { return 0; }

using alias_t = int;

template <typename T> struct Tmpl { T v; };

ns::S default_s;
ns::S braced_s{};

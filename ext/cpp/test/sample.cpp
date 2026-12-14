// cache.cpp: a small keyed cache
#include <concepts>
#include <string>
#include <unordered_map>
#include "cache.hpp"

#define CACHE_LIMIT 1'000'000
#if !defined(NDEBUG) && __cplusplus >= 202302L
#define TRACE(msg) std::println(stderr, "{}:{} {}", __FILE__, __LINE__, msg)
#elif __has_include(<format>)
#  define TRACE(msg) ((void)0)
#warning tracing is off, std::println isn't here
#else
#error this file needs C++23, don't build it without
#endif

/* a block comment
   over two lines */
namespace cache {

template <typename K>
concept Key = std::copyable<K> && requires(K k) { std::hash<K>{}(k); };

enum class Policy : std::uint8_t { Lru, Fifo = 0x1F, Mask = 0b1010'1010 };

template <Key K, typename V = std::string>
class Cache final : public Store<K, V> {
public:
    explicit Cache(std::size_t limit = CACHE_LIMIT) noexcept : limit_(limit) {}
    ~Cache() override = default;

    [[nodiscard]] constexpr auto size() const -> std::size_t { return items_.size(); }

    V* Find(const K& key) {
        if (auto it = items_.find(key); it != items_.end()) [[likely]] return &it->second;
        return nullptr;
    }

private:
    std::size_t limit_;
    std::unordered_map<K, V> items_;
};

static const char* kUsage = R"(usage: cache [options]
  -n "count"   how many (default 10)
)";
static const auto kPattern = LR"(\d+\.\d+)";
static const wchar_t kTab = L'\t';
static const auto kWide = std::tuple{L"wide", u"sixteen", U"thirty-two", u'x', U'\U0001F600', u8'-'};
static const auto kRaws = std::tuple{u8R"(a "b")", uR"(c)", UR"(d)"};
static const char8_t* kName = u8"caf\xc3\xa9";

// a slot of the cache, its members named as the wire format names them
struct slot { slot* Next; int Hits; };

slot* Touch(slot* at, const slot& from) {
    auto* made = new slot{at->Next, from.Hits + 1};
    if (made->Hits > CACHE_LIMIT) goto drop;
    return new slot(*made);
drop:
    delete made;
    return at;
}

bool IsSpace(char c) { return c == ' ' || c == '\t' || c == '\'' || c == '\\' || c == '\x0b'; }

} // namespace cache

int main(int argc, char** argv) {
    using namespace std::literals;
    cache::Cache<int> c{64uz};
    auto scale = 1.5e-3f * 0xFFull + 2.0 + 1'024;
    auto name = "label"s + std::string(1, '"');
    auto twice = [&c, scale](int x) mutable -> double { return x * scale * 2; };
    for (int i = 0; i < argc; ++i) {
        if (auto* v = c.Find(i); v != nullptr && not v->empty()) TRACE(*v);
    }
    throw std::runtime_error(name + cache::kUsage);
}

# 第 5 讲　模板与 STL：泛型编程的工业级武器

> 本讲目标：掌握函数模板/类模板、特化与 SFINAE、`auto` 返回与 `decltype`、可变参数模板与折叠表达式；理解 STL 的六大组件，熟练使用 vector/map/unordered_map 与常用算法、函数对象、迭代器，知道迭代器失效这条“生命线”。
> 学完你能回答：`typename` 在什么场合必须写？模板为什么要写在头文件里？`vector` 扩容后旧的指针为什么不能用了？`map` 和 `unordered_map` 怎么选？

---

## 5.1 函数模板：一份代码，多种类型

```cpp
#include <iostream>
#include <type_traits>

template <typename T>
T max2(T a, T b) {
    return a < b ? b : a;
}

int main() {
    std::cout << max2(1, 3) << "\n";            // T = int
    std::cout << max2(1.5, 2.5) << "\n";        // T = double
    // max2(1, 2.5);                            // ❌ T 矛盾：用两个参数或多个 auto 才行
}
```

- 编译器在**调用点**按实参推导 T，并为每种用到的类型生成一份代码（隐式实例化）。
- 模板是“编译期的多态”：零运行开销，但可能让二进制变大、编译变慢。
- **模板必须写在头文件里**：编译器看到使用时必须能看到完整定义（除非手动显式实例化 `template int max2<int>(int,int);`）。

### 非类型模板参数

```cpp
template <typename T, std::size_t N>   // N 是编译期常量
std::size_t size_of(T (&)[N]) { return N; }

int a[10];
static_assert(size_of(a) == 10);
```

C++20 起非类型参数可以是浮点、字面量类类型。

### auto 作为函数参数（C++20 简写）

```cpp
auto max2(auto a, auto b) { return a < b ? b : a; }   // 等价于模板
```

---

## 5.2 类模板

```cpp
template <typename T>
class Box {
    T v_;
public:
    explicit Box(T v) : v_(v) {}
    const T& get() const { return v_; }
    void set(const T& v) { v_ = v; }
};

Box<int> bi{1};          // 必须显式写类型（构造函数不参与推导）
Box b(3.14);             // C++17 CTAD 类模板参数推导：T = double
```

- 类模板里**成员函数只在被调用时才实例化**，所以可以写“只对某些 T 合法”的成员函数。
- `template <typename T> using Vec = std::vector<T>;` 是别名模板。

### typename 与 template 的_required_ 写法

```cpp
template <typename T>
void f(const T& c) {
    typename T::iterator it = c.begin();   // ✅ 必须写 typename
    // T::iterator it;                     // ❌ 依赖名，编译器不知道它是类型还是变量
    c.template g<int>();                   // 依赖的模板成员要写 template
}
```

规则：依赖模板参数的**嵌套类型名**前加 `typename`；依赖的**模板成员**前加 `template`。

---

## 5.3 特化与重载：给特定类型开小灶

```cpp
// 主模板
template <typename T> struct is_ptr { static const bool value = false; };
// 全特化
template <typename T> struct is_ptr<T*> { static const bool value = true; };

// 偏特化（只“特化一部分”，只对类模板可用）
template <typename T> struct Strip<T&> { using type = T; };
```

```cpp
template <typename T> void f(T);            // 主模板
template <> void f<int*>(int*);             // 全特化（放 .cpp 里也行）
```

> 函数模板**没有偏特化**，要“偏特化效果”请用重载或类模板。`std::enable_if` / `if constexpr` / C++20 `concept` 都能做条件分支（详见第 6 讲、第 7 讲附录）。

---

## 5.4 可变参数模板与折叠

```cpp
// 递归展开（C++11 老写法）
void log() { }
template <typename T, typename... Ts>
void log(T&& t, Ts&&... ts) {
    std::cout << t << " ";
    log(std::forward<Ts>(ts)...);     // 完美转发的参数包展开
}

// 折叠表达式（C++17，推荐）
template <typename... Ts>
auto sum(Ts... ts) { return (ts + ... + 0); }      // 一元左折：((0 + ts1) + ts2)...

template <typename... Ts>
bool all(Ts... ts) { return (ts && ...); }
```

`sizeof...(Ts)` 取参数个数；`std::tuple` 就是这一机制的集大成者。

---

## 5.5 STL 的六大组件

**容器、算法、迭代器、函数对象、适配器、分配器。**

核心思想：**算法通过迭代器操作容器，与容器解耦**——`std::sort` 既排 `vector` 也排 `deque`、原生数组。

### 常用容器速查

| 容器 | 特点 | 何时用 |
|---|---|---|
| `vector` | 连续内存，随机访问 O(1)，尾部增删摊还 O(1) | **默认首选** |
| `deque` | 双端队列，分段连续 | 队列/两端增删 |
| `list` | 双向链表 | 频繁中间插入（很少需要） |
| `array` | 定长数组 | 编译期固定大小 |
| `set/map` | 红黑树，有序，O(log n) | 需要有序/范围查询 |
| `unordered_map/set` | 哈希表，均摊 O(1) | 纯查找，**默认用这个** |
| `stack/queue/priority_queue` | 适配器 | 特定数据结构 |

### vector 实用要点

```cpp
std::vector<int> v;
v.reserve(1000);        // 预分配，避免反复扩容
for (int i = 0; i < 1000; ++i) v.push_back(i);
v.shrink_to_fit();
std::cout << v.size() << "/" << v.capacity() << "\n";
```

`size` 是元素数，`capacity` 是已分配容量。扩容时**整块搬移**，所有指向旧元素的指针/引用/迭代器全部失效——这就是著名的“迭代器失效”。

```cpp
for (auto it = v.begin(); it != v.end(); ) {
    if (*it % 2 == 0) it = v.erase(it);   // ✅ erase 返回下一个有效迭代器
    else ++it;
}
// ❌ erase 后继续用旧 it 是未定义行为
```

`map`/`unordered_map` 的 `erase` 只失效被删元素的迭代器；`vector` 的 `insert` 在容量不足时全部失效。

### map 与 unordered_map 怎么选

```cpp
std::map<std::string, int> m;              // 有序（红黑树），可范围查
auto [it, ok] = m.try_emplace("a", 1);     // C++17：不构造临时对象
if (int* p = &m["b"]) { }                  // 注意 [] 会“找不到就插入默认值”
```

- 需要有序遍历、范围查询 → `map`
- 只要快速查找、哈希键可用 → `unordered_map`（快，但哈希差时退化，且无序）

---

## 5.6 算法与 lambda 初见

```cpp
#include <algorithm>
#include <numeric>

std::vector<int> v{3, 1, 4, 1, 5};
std::sort(v.begin(), v.end());
std::sort(v.begin(), v.end(), [](int a, int b) { return a > b; });  // 降序
auto p = std::find(v.begin(), v.end(), 4);
auto n = std::count_if(v, [](int x){ return x > 2; });   // C++20 ranges 前需 begin/end
std::sort(v | std::ranges::views::all);                  // C++20
```

常用算法：`sort`、`find_if`、`binary_search`、`lower_bound`、`copy_if`、`transform`、`accumulate`、`max_element`、`rotate`、`unique`（先 sort 再去重，配合 erase-remove 惯用法）。

```cpp
v.erase(std::unique(v.begin(), v.end()), v.end());    // 去重
```

lambda 的完整语法、捕获列表、ranges 视图详见第 6 讲。

---

## 5.7 智能指针与容器

```cpp
#include <memory>
auto p = std::make_unique<Foo>(1, 2);
std::shared_ptr<Foo> sp = std::make_shared<Foo>();
std::weak_ptr<Foo> wp = sp;        // 不增加引用计数，打破 shared_ptr 循环引用
```

- 独占所有权 → `unique_ptr`（零开销，首选）
- 共享所有权 → `shared_ptr`（引用计数有原子开销）
- 观察但不拥有 → 裸指针/引用或 `weak_ptr`

容器里放 `unique_ptr<Base>` 是多态数组的现代写法（见第 4 讲末尾示例）。

---

## 5.8 一个综合例子：词频统计

```cpp
#include <iostream>
#include <string>
#include <unordered_map>
#include <vector>
#include <algorithm>

int main() {
    std::vector<std::string> words{"apple", "banana", "apple", "pear", "banana", "apple"};
    std::unordered_map<std::string, int> cnt;
    for (const auto& w : words) ++cnt[w];
    std::vector<std::pair<std::string,int>> top(cnt.begin(), cnt.end());
    std::sort(top.begin(), top.end(),
              [](auto& a, auto& b){ return a.second > b.second; });
    for (auto& [w, c] : top)        // 结构化绑定
        std::cout << w << ": " << c << "\n";
}
```

---

## 本讲要点回顾

1. 模板是编译期多态：零开销，写在头文件，每种类型生成一份代码
2. 依赖名的嵌套类型要写 `typename`，模板成员要写 `template`
3. 类模板可偏特化，函数模板只能重载；可变参数用折叠表达式
4. 容器默认选 `vector` + `unordered_map`，需要有序才用 `map`
5. 算法配迭代器；注意 vector 扩容/erase 导致的迭代器失效
6. 所有权：unique_ptr 优先，shared_ptr 共享，weak_ptr 破环

## 课后练习

1. 实现 `template<typename T> T clamp(T v, T lo, T hi)`。
2. 用可变参数模板实现 `print(...)`，逗号分隔输出任意类型。
3. 用 `unordered_map` 统计文件单词词频并按频率排序输出。
4. 验证 vector 扩容后旧迭代器失效（ASan 跑一遍）。
5. 偏特化一个 `is_same<T,U>` 类型特征。

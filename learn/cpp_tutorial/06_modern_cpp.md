# 第 6 讲　现代 C++：移动语义、lambda、智能指针与协程

> 本讲目标：从 C++11 到 C++20，掌握"现代 C++"的核心写法，知道哪些老写法该退休。

---

## 6.1 右值引用与移动语义（C++11 的最大变革）

### 问题：无谓的拷贝

```cpp
std::vector<int> make_big() { return std::vector<int>(1000000); }
std::vector<int> v = make_big();    // C++03：拷贝一百万个 int 再销毁临时对象
```

### 解法：移动——"偷"走临时对象的资源

```cpp
Buffer(Buffer&& o) noexcept : data(o.data), n(o.n) {   // 右值引用 &&
    o.data = nullptr;      // 把原对象掏空，析构时不会释放被偷走的指针
}
```

- **左值**：有名字、有固定地址的对象（`x`、`v[0]`）
- **右值**：即将销毁的临时值（`x+1`、`make_big()`）

`std::move(x)` 把左值**强制转成右值**，表示"我不要它了，可以偷"：

```cpp
std::string a = "hello";
std::string b = std::move(a);   // a 被掏空，b 直接接管内存（零拷贝）
```

**Rule of Five**：析构、拷贝构造、拷贝赋值、移动构造、移动赋值。

---

## 6.2 智能指针：告别内存泄漏

```cpp
#include <memory>

// unique_ptr：独占所有权（首选，零开销）
auto p = std::make_unique<Student>("Alice", 95);
auto p2 = std::move(p);       // 转移所有权，p 变空；不能拷贝

// shared_ptr：引用计数，最后一个销毁时释放
auto s1 = std::make_shared<Dog>("旺财");
auto s2 = s1;                 // 计数 = 2
std::cout << s1.use_count();  // 2

// weak_ptr：不增加计数的观察者，解决 shared_ptr 循环引用
std::weak_ptr<Dog> w = s1;
if (auto locked = w.lock()) locked->speak();
```

**规则**：优先 unique_ptr；确实共享才用 shared_ptr；观察者用 weak_ptr；用 make_ 系列创建。

---

## 6.3 lambda：匿名函数对象

```cpp
auto add = [](int a, int b) { return a + b; };

int base = 10;
auto f = [base](int x) { return x + base; };    // 按值捕获
auto g = [&base](int x) { return ++base + x; }; // 按引用捕获

std::sort(v.begin(), v.end(), [](int a, int b){ return a > b; });
```

捕获列表：`[]` 不捕、`[=]` 全部按值、`[&]` 全部按引用。**避免 `[=]`/`[&]` 一把抓，明确列出变量更安全**；注意 lambda 捕获的引用悬空问题。

泛型 lambda（C++14）：`auto f = [](auto a, auto b) { return a + b; };`

---

## 6.4 其他高频现代特性

### auto、decltype、范围 for

```cpp
auto x = 1 + 2.0;                 // double
decltype(x) y = x;                // 取表达式类型
for (auto& s : students) s.print();
```

### nullptr、enum class、强类型枚举

```cpp
enum class Color { Red, Green };  // 不污染外部，不能隐式转 int
Color c = Color::Red;
```

### 初始化列表与统一初始化

```cpp
std::vector<int> v{1, 2, 3};       // 花括号初始化（防窄化：int x{3.9} 编译报错）
```

### 结构化绑定（C++17）

```cpp
auto [k, v] = std::pair{1, "one"};
for (auto& [name, score] : mp) { ... }
```

### optional / variant / any（C++17）

```cpp
std::optional<int> find(const std::vector<int>& v, int x);  // 可能没有值
if (auto r = find(v, 3)) std::cout << *r;

std::variant<int, double, std::string> var;   // 类型安全的联合体
```

### 字符串视图 string_view（C++17）

```cpp
void f(std::string_view sv);      // 不拷贝字符串、可接受 string 与字面量
```

### std::format（C++20）：printf 的回归

```cpp
std::cout << std::format("我叫{}，今年{}岁\n", name, age);
```

### 概念 concepts（C++20）：模板参数的约束

```cpp
template <typename T>
concept Number = std::is_arithmetic_v<T>;

template <Number T> T add(T a, T b) { return a + b; }
// add(std::string{}, ...)  →  清晰的错误提示
```

### 范围 ranges（C++20）：管道式算法

```cpp
for (int x : v | std::views::filter([](int i){ return i%2==0; })
           | std::views::transform([](int i){ return i*i; }))
    std::cout << x;
```

### 协程 coroutines（C++20）

```cpp
// 无栈协程关键字：co_await / co_yield / co_return
Generator<int> seq() {
    for (int i = 0;; ++i) co_yield i;
}
```

写协程需要自定义返回类型（promise_type），比 Python 的 async/await 更底层；实践推荐用 cppcoro 库或直接用 std::generator（C++23）。

---

## 6.5 C++ 退坑指南（最佳实践清单）

1. 用 vector/string/array，不用裸数组
2. 用 unique_ptr/shared_ptr，不写 delete
3. 用 const& 传大对象，用 const 标记不改的成员函数
4. 用 override、nullptr、enum class、花括号初始化
5. 越界用 `.at()` 或 ASan 检查；`[]` 不检查
6. 头文件用 `#pragma once`，写 `<mutex>` 之类的守卫
7. 未定义行为（UB）是 C++ 最深的天坑：越界、悬垂引用、有符号溢出、数据竞争——**编译器默认假定 UB 不存在，你的程序可能"优化没了"**

> **恭喜**：能读到这里，你已经从"入门"走到了"入门到退坑"。C++ 的尽头不是语法，而是 UB、内存模型和模板元编程。

---

## 本讲要点回顾

- 移动语义让临时对象零拷贝；std::move 是"允许偷"
- 智能指针实现自动内存管理：unique 首选，weak 破环
- lambda 是日常主力；捕获要谨慎
- optional/variant/string_view/format/concepts/ranges 是现代常备
- 退坑主因：UB

## 课后练习

1. 给 Buffer 补全 Rule of Five，并测试移动构造次数。
2. 用 shared_ptr/weak_ptr 复现并解决循环引用。
3. 用 ranges 写出"取偶数→平方→前 5 个"。
4. 写一个 concepts 约束的 `print_all(容器)`。

---

## 全教程总结

从 `cout <<` 到协程，你已经看完了 C++ 的主干。接下来推荐阅读顺序：《makefile 精通》→《gcc/clang 参数列表》→《C/CPP 与蟒蛇的合作》。

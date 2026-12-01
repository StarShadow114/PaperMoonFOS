# 第 7 讲　附录：C++ 全部关键字逐个讲解（含替代写法与常见坑）

> 本讲目标：把 C++20 约 80 个关键字**一个不漏**地过一遍——每个都给「一句话解释 + 最小例子 + 坑」。前六讲没细讲的（四个 cast、`try/catch`、`noexcept`、`constexpr`、`concept`、协程等）在这里集中讲清。
> 可以作为字典查阅：遇到不认识的关键字，直接搜本讲小标题。

---

## 一、基础类型与字面量类（13 个）

| 关键字 | 一句话 | 例子 / 坑 |
|---|---|---|
| `char` | 1 字节字符 | 是否有符号由平台决定，做数值计算用 `signed/unsigned char` |
| `short` | 至少 2 字节整数 | `short s = 1;` |
| `int` | 至少 2 字节（通常 4）整数 | 现代机器 4 字节 |
| `long` | 至少 4 字节（LP64 上 8） | Windows 上还是 4 字节，跨平台别赌 |
| `float` | 单精度浮点 | 字面量 `3.14f` |
| `double` | 双精度浮点 | `3.14` |
| `signed` | 显式有符号 | `signed char c = -1;` |
| `unsigned` | 无符号 | `unsigned u = -1;` → 变成巨大正数，开 `-Wsign-conversion` |
| `void` | 无类型 | 无返回值 / `void*` 通用指针（C 里不能 `void* + 1`，C++ 也不能） |
| `bool` | 布尔 | `true/false` |
| `true` / `false` | 布尔字面量 | `bool b = true;` |
| `wchar_t` | 宽字符 | 平台相关（Windows 2 字节，Linux 4 字节），新代码别用 |
| `char8_t` / `char16_t` / `char32_t` | UTF-8/16/32 字符（C++11/20） | `u8'a' u'中' U'中'`；`char8_t` 起 `u8" "` 是 `const char8_t*`，不能再赋给 `const char*` |

## 二、控制流（12 个）

| 关键字 | 一句话 | 例子 / 坑 |
|---|---|---|
| `if` / `else` | 分支 | C++17 初始化器：`if (auto it = m.find(k); it != m.end())` |
| `switch` / `case` / `default` | 多分支 | 忘 `break` 会贯穿；C++20 可用 `[[fallthrough]]` 标注 |
| `for` | 循环 | 范围 for：`for (int x : v)` |
| `while` / `do` | 循环 | `do {...} while(cond);` 至少执行一次 |
| `break` | 跳出循环/switch | 只跳一层 |
| `continue` | 跳过本轮 | |
| `goto` | 跳转到标签 | 几乎不用；合法用途：跳出多层循环 |
| `return` | 返回 | |

## 三、结构与声明（8 个）

| 关键字 | 一句话 | 例子 / 坑 |
|---|---|---|
| `struct` | 结构体（默认 public） | 可有成员函数、构造函数 |
| `class` | 类（默认 private） | 与 struct 唯一区别是默认访问权限/继承方式 |
| `union` | 联合体（共用内存） | 非平凡成员要用 `std::variant` 更安全 |
| `enum` | 枚举 | **优先 `enum class`**：不污染命名空间、不隐式转 int |
| `typedef` | 类型别名 | 现代优先 `using X = Y;`（模板别名只有 using 能做） |
| `sizeof` | 字节数（运算符） | `sizeof(x)` 不求值；变长数组不是标准 C++ |
| `alignof` | 对齐要求 | `alignof(double)` 通常 8 |
| `alignas` | 指定对齐 | `alignas(64) int cache[16];` 缓存行对齐 |

## 四、存储期、作用域与 CV 限定（10 个）

| 关键字 | 一句话 | 例子 / 坑 |
|---|---|---|
| `const` | 只读 | `const int* p`（指向只读）、`int* const p`（指针只读）；成员函数加 const 才能被 const 对象调用 |
| `volatile` | 每次从内存读写 | **不是线程安全工具**；硬件寄存器/信号处理才用，多线程用 `atomic` |
| `static` | 静态 | 类内：属于类；函数内：持久变量；文件内：内部链接（匿名命名空间更现代） |
| `extern` | 声明在别处 | `extern "C"` 链接 C 符号 |
| `mutable` | const 函数里也能改 | 常用于 `mutable std::mutex mtx_;` 或缓存 |
| `thread_local` | 每线程一份 | 线程计数、随机数引擎 |
| `register` | **C++17 起保留，不可用** | 别写 |
| `auto`（C++11 起） | 自动推导类型 | 与 C 的 `auto`（无用存储类）完全不同；`auto x = init` 会退化引用/const，用 `auto&` / `const auto&` |
| `decltype` | 取表达式类型 | `decltype(auto) f() { return (x); }` 保留引用 |
| `consteval` / `constinit`（C++20） | 必须编译期求值 / 必须编译期初始化 | `constinit` 防静态初始化顺序灾难 |

## 五、类与面向对象（11 个）

| 关键字 | 一句话 | 例子 / 坑 |
|---|---|---|
| `public` / `protected` / `private` | 访问控制 | 见第 4 讲 |
| `friend` | 允许外部访问私有 | 破坏封装，慎用；`operator<<` 常用 |
| `virtual` | 虚函数 | 基类有虚函数就要虚析构 |
| `override` | 显式标注重写（标识符关键字） | 强烈建议每次写 |
| `final` | 禁止派生/重写 | 也可能帮助去虚拟化优化 |
| `this` | 当前对象指针 | `*this` 返回引用做链式调用 |
| `operator` | 重载运算符 | `bool operator==(const X&) const = default;` |
| `delete` | ①释放内存 ②`= delete` 删除函数 | 禁拷贝：`X(const X&) = delete;` |
| `default` | ①switch 默认分支 ②`= default` 让编译器生成 | `X(X&&) = default;` |
| `explicit` | 禁止隐式转换 | 单参构造函数**建议默认加**；C++20 起 `explicit(bool)` 条件式 |

## 六、模板与泛型（6 个）

| 关键字 | 一句话 | 例子 / 坑 |
|---|---|---|
| `template` | 声明模板 | 依赖模板成员调用写 `obj.template f<int>();` |
| `typename` | ①模板参数 ②标注嵌套类型 | 见第 5 讲 |
| `constexpr` | 编译期可求值 | C++14 起函数里可写循环/if；const 只保证“运行期不改”，constexpr 保证“编译期可知” |
| `concept`（C++20） | 给模板约束起名字 | `template<std::integral T> T f(T x);` |
| `requires`（C++20） | 约束模板 / 检查约束 | `requires T{ T f() { return {}; } }` 也用于 requires 表达式 |
| `export` | 曾经用于导出模板，**基本废弃** | 别用 |

## 七、类型转换（4 个 cast）

| 关键字 | 一句话 | 例子 |
|---|---|---|
| `static_cast` | 编译期合理的转换 | `double d = static_cast<double>(i) / 2;` 替代所有“正常”C 式强转 |
| `dynamic_cast` | 多态安全向下转 | `if (auto* d = dynamic_cast<Derived*>(p))` 失败返 nullptr；引用失败抛 `bad_cast` |
| `const_cast` | 增删 const/volatile | 只用于对接老 API；对真正的 const 对象改值写是未定义行为 |
| `reinterpret_cast` | 按位重新解释 | `auto p = reinterpret_cast<char*>(&obj);` 最危险，别乱用 |

C 式 `(T)x` 可能悄悄退化成 `reinterpret_cast`，**现代 C++ 建议只用上面四个**。

## 八、异常（3 + 1 个）

```cpp
try {
    throw std::runtime_error("出错了");
} catch (const std::runtime_error& e) {   // 按引用捕获，避免切片
    std::cerr << e.what();
} catch (...) {      // 捕获所有
    throw;           // 原样重新抛出
}
```

| 关键字 | 一句话 | 坑 |
|---|---|---|
| `try` | 包裹可能抛异常的代码块 | |
| `catch` | 捕获异常 | 按值捕获会切片；顺序从具体到通用 |
| `throw` | 抛异常 / 声明（已废弃） | 析构函数里**不要抛异常**（程序会 terminate） |
| `noexcept` | 承诺不抛 | 违反直接 `std::terminate`；移动构造/swap 建议 noexcept，容器扩容才能用移动而非拷贝 |

## 九、内存与对象创建（2 个）

| 关键字 | 一句话 | 坑 |
|---|---|---|
| `new` | 分配 + 构造 | 现代用 `std::make_unique` / `make_shared` 代替裸 `new`；定位 new `new(p) T(args)` 在预分配内存上构造 |
| `sizeof...` | 参数包元素个数 | `sizeof...(Ts)`；配合第 5 讲可变参数模板 |

## 十、现代 C++ 便利设施（5 个）

| 关键字 | 一句话 | 例子 |
|---|---|---|
| `nullptr` | 类型安全的空指针 | 永远用 `nullptr`，不要 `NULL` / `0` |
| `namespace` | 命名空间 | `namespace fs = std::filesystem;` 命名空间别名 |
| `using` | ①别名 ②引入名字 ③继承构造 | `using Base::Base;` |
| `static_assert` | 编译期断言 | `static_assert(sizeof(int) == 4);` |
| `decltype(auto)` | 保留引用性的推导 | 转发函数返回用 |

## 十一、替代记号（与符号完全等价）

`and`(`&&`) `or`(`||`) `not`(`!`) `bitand`(`&`) `bitor`(`|`) `xor`(`^`) `compl`(`~`) `not_eq`(`!=`) `and_eq`(`&=`) `or_eq`(`|=`) `xor_eq`(`^=`)

```cpp
if (a and not b) { }     // 等价 if (a && !b)
```

包含 `<iso646.h>`（C）或直接使用（C++）。

## 十二、协程（C++20，3 个）

| 关键字 | 一句话 | 例子 |
|---|---|---|
| `co_await` | 等待可等待对象 | `int v = co_await async_read();` |
| `co_yield` | 产出一个值（生成器） | `co_yield i;` |
| `co_return` | 协程返回 | `co_return 42;` |

函数只要出现这三个之一就是协程，返回类型需是满足要求的类型（如 `Task<int>`），编译器会把函数体改造成状态机。

## 十三、底层与其他（3 个）

| 关键字 | 一句话 | 坑 |
|---|---|---|
| `asm` | 内联汇编 | `asm("nop");` 不可移植 |
| `typeid` | 运行时类型 | `typeid(*p).name()` 名字可能被重整，需有虚函数才取动态类型 |
| `_Pragma` | 预处理宏形式 pragma | `#pragma once` 的标准化替代写法 |

---

## 自测清单

- [ ] 能说清 `const` 与 `constexpr` 的区别
- [ ] 四个 cast 各写一个例子
- [ ] `try/catch` 按引用捕获的原因
- [ ] `noexcept` 对容器移动优化的意义
- [ ] `co_await / co_yield / co_return` 各是什么
- [ ] 替代记号 `and / or / not` 对应的符号

## 课后练习

1. 把一段 C 式强转代码全部改成四个 cast 的正确版本。
2. 写 `constexpr` 编译期阶乘，用 `static_assert` 验证；再对比 `consteval`。
3. 用 `try/catch/throw` 写一个带重试的除法函数，并标 `noexcept` 观察违反后果。
4. 用 `concept` + `requires` 约束一个只接受整型的模板。
5. 用 `co_yield` 写一个生成斐波那契数列的生成器（需 C++20 协程库支持）。

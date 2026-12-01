# 第 1 讲　从 cout 开始：C++ 的世界观与第一个程序

> 本讲目标：理解 C++ 与 C 的关系，掌握命名空间、iostream、引用雏形，写出第一个 C++ 程序。

---

## 1.1 C++ 是什么：C 的"超集"，但不是同一个语言

C++ 由 Bjarne Stroustrup 在 1979 年于贝尔实验室发明，最初叫 "C with Classes"（带类的 C）。

**C++ ≈ C + 面向对象 + 泛型 + STL + 现代语法**

但注意：**C++ 不是 C 的简单升级**。它们在很多地方分道扬镳：

| | C | C++ |
|---|---|---|
| 输入输出 | printf / scanf | cout / cin（类型安全） |
| 字符串 | char[] / char* | std::string |
| 动态内存 | malloc / free | new / delete（推荐智能指针） |
| 容器 | 自己写 | STL（vector/map...） |
| 泛型 | 无（靠 void*） | 模板 template |
| 错误处理 | 返回码 | 异常 try/catch |
| 编译思考方式 | "函数操作数据" | "对象发送消息" |

---

## 1.2 第一个 C++ 程序

```cpp
#include <iostream>

int main() {
    std::cout << "Hello, C++!" << std::endl;
    return 0;
}
```

**逐行拆解**：

1. `#include <iostream>`：引入标准输入输出流库（input-output stream）。注意 C++ 的标准库头文件**不带 .h**（C 的 `stdio.h` 对应 C++ 的 `iostream`；C 头文件在 C++ 中写作 `cstdio`、`cstdlib`、`cstring`）
2. `int main()`：程序入口，和 C 一样必须有且只有一个
3. `std::cout`：`std` 是标准库的**命名空间**，`cout` 是"字符输出流对象"（character output）
4. `<<`：插入运算符。把右边的内容"插进"左边的流里
5. `std::endl`：end line，输出换行并**刷新缓冲区**

编译：

```bash
$ g++ hello.cpp -o hello      # 注意用 g++ 而不是 gcc！
$ ./hello
```

> **为什么用 g++ 而不是 gcc**：gcc 也能编译 .cpp，但不会自动链接 C++ 标准库（libstdc++），会在 `new`/`std` 上报链接错误。记住：**C 用 gcc，C++ 用 g++**。

---

## 1.3 cout 的链式妙处

`<<` 运算符有个特性：**返回左边的流本身**，所以可以无限链：

```cpp
std::cout << "年龄：" << 20 << "，身高：" << 1.75 << std::endl;
```

对比 C 的 printf：

```c
printf("年龄：%d，身高：%.2f\n", 20, 1.75);   // 类型写错就崩
```

**cout 的核心优势：类型安全**。你不用记 `%d` 还是 `%ld`——cout 通过运算符重载自动识别类型。写错类型？编译期就报错，不会运行时崩。

```cpp
std::cout << 3.14159 << std::endl;          // 自动识别 double
std::cout << (void*)0xdeadbeef << std::endl;// 指针
std::cout << std::boolalpha << true << std::endl;  // 输出 true 而不是 1
```

---

## 1.4 cin：输入再也不怕 scanf 的坑

```cpp
#include <iostream>
#include <string>

int main() {
    std::string name;
    int age;

    std::cout << "姓名：";
    std::cin >> name;              // 不需要 &，不需要 %s
    std::cout << "年龄：";
    std::cin >> age;

    std::cout << "你好，" << name << "，明年你" << age + 1 << "岁\n";
}
```

**cin 比 scanf 好的地方**：

1. **不用写 &**（cin 用引用接收，见第 2 讲）
2. **不用格式符**，不会 `%d` 配 `%s` 导致段错误
3. **自动类型识别**，变量是 int 就按 int 读
4. **字符串自动扩容**，不像 `char buf[100]` 有溢出风险

读一整行（含空格）：

```cpp
std::string line;
std::getline(std::cin, line);      // 读一整行
```

> **经典坑**：`cin >> n` 之后再 `getline`，会读到残留的换行符。解决：`cin.ignore()` 先吃掉换行。

---

## 1.5 格式化：iomanip

```cpp
#include <iomanip>

double pi = 3.1415926535;
std::cout << std::fixed << std::setprecision(2) << pi << "\n";   // 3.14
std::cout << std::setw(10) << std::setfill('0') << 42 << "\n";   // 0000000042
std::cout << std::hex << 255 << "\n";                            // ff
```

---

## 1.6 命名空间：解决名字冲突

大型项目里，你和第三方库可能都写了 `class List`。**命名空间（namespace）就是给名字加"姓氏"**。

```cpp
namespace MyLib {
    int add(int a, int b) { return a + b; }
}

namespace TheirLib {
    double add(double a, double b) { return a + b; }
}

int main() {
    std::cout << MyLib::add(1, 2) << "\n";        // 3，用 :: 指定
    std::cout << TheirLib::add(1.5, 2.5) << "\n"; // 4
}
```

std 是 C++ 标准库的命名空间（standard 的缩写），`cout`、`string`、`vector` 都在里面。

### 三种使用方式

```cpp
std::cout << "A\n";         // ✅ ① 完整写 std::（推荐）

using std::cout;            // ✅ ② 引入单个名字
cout << "B\n";

using namespace std;        // ⚠️ ③ 全部引入（新手常用，大型项目禁用）
```

**为什么头文件里绝不能写 `using namespace std;`**：它会污染所有包含该头文件的代码，本来能编译的代码可能因为名字冲突突然报错。

练习和小脚本可以写 `using namespace std;`，**正式项目请写 `std::`**。

---

## 1.7 const、constexpr 与 C 的差异初探

C++ 对 const 更严格：

```cpp
const int N = 10;
int arr[N];          // ✅ C++ 合法；C 里是变长数组（VLA）

// 比 const 更强的常量：编译期常量
constexpr int M = 20 * 30;    // 必须在编译期能算出
constexpr int sq(int x) { return x * x; }
constexpr int r = sq(9);      // 编译期就算好 81
```

`constexpr`（C++11）表示"编译期常量/函数"，能让计算在编译时完成，零运行时开销。

---

## 1.8 bool、nullptr 与 auto

C++ 新增了 C 没有的基础特性：

```cpp
bool ok = true;              // C 需要 stdbool.h，C++ 内建

int* p = nullptr;            // C++11 的空指针，代替 NULL（NULL 本质是 0）

auto x = 10;                 // auto 自动推导：x 是 int
auto y = 3.14;               // y 是 double
auto s = std::string("hi");  // s 是 std::string
```

**`nullptr` 为什么比 `NULL` 好**：`NULL` 就是整数 0，函数重载时 `f(int)` 和 `f(int*)` 传 NULL 会匹配到 `f(int)`，造成诡异 bug；`nullptr` 的类型是 `std::nullptr_t`，只匹配指针。

---

## 1.9 第一个完整程序：温度转换器

```cpp
#include <iostream>

int main() {
    double f;
    std::cout << "华氏度：";
    if (!(std::cin >> f)) {             // 输入失败检查
        std::cerr << "输入无效！\n";     // cerr = 标准错误流
        return 1;
    }
    double c = (f - 32) * 5.0 / 9.0;
    std::cout << "摄氏度：" << c << "\n";
    return 0;
}
```

三个输出流：`cout`（标准输出）、`cerr`（无缓冲错误输出）、`clog`（带缓冲日志）。

---

## 本讲要点回顾

- C++ 用 g++ 编译；头文件不带 .h（cstdio 对应 stdio.h）
- `cout <<` 链式输出、类型安全；`cin >>` 不用 &、不用格式符
- `std` 是标准库命名空间；头文件里禁止 `using namespace std`
- `bool` / `nullptr` / `auto` / `constexpr` 都是 C 没有的
- `endl` 会刷新缓冲区；频繁的 `\n` 性能更好

---

## 课后练习

1. 写程序读入圆的半径，输出面积和周长（用 constexpr 定义 PI）。
2. 用 iomanip 打印 1~12 的乘法表，右对齐。
3. 验证 `cin >> n` 后 `getline` 的坑，并用 `ignore()` 解决。
4. 把第 3 题用 printf/scanf 写一遍，对比两种写法的差异。

---

**下一讲预告**：引用、函数重载、默认值、new/delete——C++ 对 C 的第一波"体验升级"。

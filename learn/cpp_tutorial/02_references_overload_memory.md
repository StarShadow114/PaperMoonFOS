# 第 2 讲　引用、重载与内存：C++ 的第一波体验升级

> 本讲目标：彻底理解引用（reference），掌握函数重载、默认参数、new/delete、string/vector，理解 C++ 的值语义。

---

## 2.1 引用：C++ 最有辨识度的特性

### 什么是引用

**引用就是变量的"别名"**——给同一个内存区域起第二个名字。

```cpp
int a = 10;
int& ref = a;        // ref 是 a 的引用（注意 & 的位置）

ref = 20;
std::cout << a;      // 20！改 ref 就是改 a
```

**和指针的三点核心区别**：

| | 指针 | 引用 |
|---|---|---|
| 必须初始化 | ❌ 可先不初始化 | ✅ 必须 |
| 能改指向 | ✅ p = &b | ❌ 永远绑定 a |
| 能为 null | ✅ nullptr | ❌ 不存在空引用 |

底层上引用通常就是指针实现的，但语言层面**它就是变量本身**，用起来更安全。

### 引用最有用的场景：函数参数

交换两个数的 C 版和 C++ 版：

```c
// C：只能传指针
void swap(int* a, int* b) { int t=*a; *a=*b; *b=t; }
swap(&x, &y);
```

```cpp
// C++：用引用，像值一样传，效果是指针
void swap(int& a, int& b) { int t = a; a = b; b = t; }
swap(x, y);              // 不用写 &，干净
```

**引用参数 = 不用改调用语法就能修改实参**。这是 C++ 最优雅的设计之一。

### const 引用：只读且零拷贝

```cpp
void print(const std::string& s) {    // 传引用避免拷贝整个字符串
    std::cout << s;
}
```

**为什么不直接传 `std::string s`**：传值会复制整个字符串（可能几 KB）。`const&` 表示"我只读它，但不想拷贝"——C++ 高性能代码的铁律：**大对象传 const 引用**。

---

## 2.2 函数重载：同名不同参

C 里想给 int 和 double 各写一个加法，必须叫 `add_int`、`add_double`。C++ 允许同名：

```cpp
int add(int a, int b) { return a + b; }
double add(double a, double b) { return a + b; }
int add(int a, int b, int c) { return a + b + c; }

std::cout << add(1, 2);          // 调 int 版
std::cout << add(1.5, 2.5);      // 调 double 版
```

**重载只看参数列表（个数/类型/顺序），不看返回值**：

```cpp
int f();
double f();      // ❌ 编译错误：仅返回值不同不构成重载
```

**原理（name mangling 名字改编）**：编译器把参数类型编进函数名里，`add(int,int)` 实际叫 `_Z3addii`。这也是 C++ 要用 `extern "C"` 才能被 C 调用的原因（见《C/CPP 与蟒蛇的合作》）。

---

## 2.3 默认参数

```cpp
void log(const std::string& msg, const std::string& level = "INFO") {
    std::cout << "[" << level << "] " << msg << "\n";
}

log("启动完成");              // [INFO] 启动完成
log("磁盘满", "ERROR");       // [ERROR] 磁盘满
```

**规则**：默认参数必须从右往左连续；一般在**声明（.h）**里写默认参数，定义里不写。

---

## 2.4 new / delete：C++ 的动态内存

C 用 malloc/free，C++ 推荐 new/delete：

```cpp
int* p = new int(10);        // 分配并初始化为 10
int* arr = new int[5];       // 分配 5 个 int 的数组

delete p;                    // 释放单个
delete[] arr;                // 释放数组！[] 不能少

p = nullptr;                 // 释放后立刻置空（好习惯）
```

**new 与 malloc 的三大区别**：

1. new **会调用构造函数**，delete 会调用析构函数（类对象的关键，见第 3 讲）
2. new 按**类型**分配，不用算 sizeof，不用强转
3. malloc 失败返回 NULL，new 失败抛 `std::bad_alloc` 异常

> **现代 C++ 忠告**：裸 new/delete 容易内存泄漏，C++11 起推荐 `std::unique_ptr` / `std::shared_ptr`（见第 6 讲），**99% 的场景不该手写 delete**。

---

## 2.5 string：告别 strcpy

```cpp
#include <string>

std::string s = "Hello";
s += ", C++";                // + 号直接拼
s.append("!!!");
std::cout << s << ", 长度" << s.size() << "\n";

// 自动扩容，不怕溢出
std::string name;
std::cin >> name;            // 多长都能读

// 常用操作
s.substr(0, 5);              // 子串
s.find("C++");               // 查找，返回位置或 string::npos
s.empty();                   // 判空
```

**和 C 字符串互操作**（调老库时必须）：

```cpp
std::string s = "hello";
const char* cs = s.c_str();  // 取 C 风格指针（只读）
printf("%s\n", cs);
```

---

## 2.6 vector：动态数组的标准答案

C 里要自己写动态数组（malloc/realloc/free），C++ 直接用 `vector`：

```cpp
#include <vector>

std::vector<int> v;          // 动态数组
v.push_back(1);              // 尾部添加，自动扩容
v.push_back(2);
v.emplace_back(3);           // 更高效地在尾部构造
std::cout << v[0] << "\n";   // 1，像数组一样访问
std::cout << v.at(1) << "\n";// 2，带越界检查（越界抛异常）

// 遍历三法
for (size_t i = 0; i < v.size(); ++i) std::cout << v[i];
for (int x : v) std::cout << x;                     // 范围 for（C++11）
for (auto it = v.begin(); it != v.end(); ++it) std::cout << *it;  // 迭代器
```

vector 背后是"三指针"：开始、结束、容量末尾。`size()` 是已有元素数，`capacity()` 是已分配容量。

---

## 2.7 C++ 的值语义：拷贝构造函数（初见）

```cpp
std::string a = "hi";
std::string b = a;           // 拷贝构造：b 是 a 的独立副本
b += "!";
std::cout << a;              // hi（不受影响）
```

C++ 默认"传值即拷贝"。这带来安全和独立，但也有性能代价——所以才有 `const&` 和 C++11 的**移动语义**（第 6 讲）。

---

## 综合示例：学生成绩表

```cpp
#include <iostream>
#include <vector>
#include <string>

struct Student {
    std::string name;
    int score;
};

void print(const std::vector<Student>& list) {      // const& 避免拷贝
    for (const auto& s : list)                       // auto& 避免逐个拷贝
        std::cout << s.name << ": " << s.score << "\n";
}

int main() {
    std::vector<Student> students;
    students.push_back({"Alice", 95});
    students.push_back({"Bob", 88});

    int sum = 0;
    for (const auto& s : students) sum += s.score;
    std::cout << "平均：" << double(sum) / students.size() << "\n";
    print(students);
}
```

注意 `for (const auto& s : list)`：遍历容器时的标准写法，**别忘了 &**，否则每个元素都会被拷贝一份。

---

## 本讲要点回顾

- 引用是别名，必须初始化、不能改绑、不为 null
- 引用参数实现 swap；大对象用 `const&` 传参（零拷贝且只读）
- 重载看参数列表，不看返回值；原理是 name mangling
- `new/delete` 会调构造/析构，别混用 malloc/free、delete/delete[]
- `std::string` 和 `std::vector` 是 C++ 的日常主食
- 范围 for 写 `const auto&` 避免拷贝

---

## 课后练习

1. 写 `void minmax(const vector<int>& v, int& lo, int& hi)`，用引用返回两个结果。
2. 重载 `print` 函数，分别支持 int、double、vector<int>。
3. 用 vector 实现"输入若干成绩，输出最高/最低/平均"。
4. 验证 delete[] 漏写 [] 的后果（用 ASan：`-fsanitize=address`）。

---

**下一讲预告**：类与对象——构造函数、析构函数、this、拷贝控制，正式进入面向对象。

# 第 3 讲　类与对象：构造、析构、this 与拷贝控制

> 本讲目标：掌握 class 的访问控制、构造/析构函数、初始化列表、this 指针、拷贝构造与赋值运算符（ Rule of Three ）。

---

## 3.1 struct 到 class：C++ 的面向对象起点

C 的 struct 只能装数据。C++ 给它加了三样东西：**函数、访问控制、构造/析构**。

```cpp
class Student {
private:                     // 私有：外部无法访问
    std::string name;
    int score;

public:                      // 公有：对外接口
    Student(const std::string& n, int s);   // 构造函数声明
    void print() const;                      // 成员函数
    int  get_score() const { return score; }
};
```

**class 与 struct 的唯一区别**：class 默认 private，struct 默认 public。其余完全一样。

```cpp
Student s("Alice", 95);      // 构造
s.print();
// s.score = 999;            // ❌ private 不允许直接改
```

**封装的意义**：数据被保护起来，外部只能通过你提供的接口操作，对象永远处于合法状态。

---

## 3.2 构造函数：对象出生时自动调用

```cpp
// 类外定义（作用域解析符 ::）
Student::Student(const std::string& n, int s)
    : name(n), score(s)      // ← 初始化列表
{
    std::cout << "创建对象：" << name << "\n";
}
```

### 为什么必须用初始化列表

1. `const` 成员**只能**在初始化列表里初始化
2. 引用成员只能在这里初始化
3. 成员对象在这里只构造一次（在函数体里赋值是"先默认构造再赋值"，浪费）
4. 基类构造只能在这里传参（第 4 讲）

---

## 3.3 析构函数：对象死亡时自动回收

```cpp
class Student {
public:
    ~Student() { std::cout << "销毁：" << name << "\n"; }
};
```

**析构函数没有参数、没有返回值、不能重载，只有一个。**

构造/析构的调用时机：

```cpp
void f() {
    Student s("临时", 60);   // 构造
}                            // 离开作用域，自动析构
```

这和 C 手动 malloc/free 是本质区别：**C++ 对象的生命周期由作用域管理（RAII）**，这是 C++ 最强大的思想。

### RAII：资源获取即初始化

```cpp
class File {
    FILE* fp;
public:
    File(const char* path) { fp = fopen(path, "r"); }
    ~File() { if (fp) fclose(fp); }     // 无论如何都会关闭
};
```

对象创建时获取资源，对象销毁时自动释放——**再也不会忘关文件/忘释放内存**。

---

## 3.4 this 指针

每个成员函数里都有一个隐藏的 `this`，指向当前对象：

```cpp
class Counter {
    int n = 0;
public:
    Counter& inc() {
        ++n;
        return *this;        // 返回对象自身，支持链式调用
    }
    int get() const { return n; }
};

Counter c;
c.inc().inc().inc();
std::cout << c.get();        // 3
```

**const 成员函数**（如上面的 `get() const`）表示"此函数不修改对象"。`const` 对象只能调用 `const` 成员函数——这是编译器的强制承诺。

---

## 3.5 拷贝构造与赋值运算符（Rule of Three）

如果你的类管理了资源（比如裸指针），编译器自动生成的拷贝是**浅拷贝**——两个对象的指针指向同一块内存，析构时会**双重释放（double free）崩溃**。

```cpp
class Buffer {
    int* data;
    size_t n;
public:
    Buffer(size_t n) : n(n), data(new int[n]) {}

    // ① 拷贝构造：Buffer b = a;
    Buffer(const Buffer& other) : n(other.n), data(new int[other.n]) {
        std::copy(other.data, other.data + n, data);   // 深拷贝
    }

    // ② 拷贝赋值：b = a;
    Buffer& operator=(const Buffer& other) {
        if (this != &other) {                // 自赋值检查
            int* newdata = new int[other.n]; // 先分配（异常安全）
            std::copy(other.data, other.data + other.n, newdata);
            delete[] data;                   // 再释放
            data = newdata;
            n = other.n;
        }
        return *this;
    }

    // ③ 析构函数
    ~Buffer() { delete[] data; }
};
```

**Rule of Three（三法则）**：如果你需要手写析构函数、拷贝构造、拷贝赋值中的任何一个，通常三个都需要。

C++11 扩展为 **Rule of Five**（加上移动构造、移动赋值，见第 6 讲）；现代最佳实践是 **Rule of Zero**——用 vector/智能指针管理资源，三个都不用写。

---

## 3.6 static 成员

```cpp
class Student {
    static int count;        // 类内声明
public:
    Student() { ++count; }
    ~Student() { --count; }
    static int total() { return count; }   // 静态成员函数（无 this）
};

int Student::count = 0;      // 类外定义并初始化
```

静态成员属于**类本身**而不是对象，被所有对象共享，类似 C 的 static 局部变量但是类作用域。

---

## 3.7 友元

```cpp
class Box {
    double w;
    friend double area(const Box& b);      // 友元函数可访问私有
    friend class Helper;                   // 友元类
};
```

友元破坏封装，**只在必要时使用**（如重载 `<<`）：

```cpp
std::ostream& operator<<(std::ostream& os, const Student& s) {
    return os << s.name << "(" << s.score << ")";
}
// 现在可以 std::cout << s;
```

---

## 综合示例：简易字符串类（MyString）

把这个类写出来，你就真正理解了 C++ 的对象模型：

```cpp
class MyString {
    char* data = nullptr;
    size_t len = 0;
public:
    MyString(const char* s = "") {
        len = std::strlen(s);
        data = new char[len + 1];
        std::strcpy(data, s);
    }
    MyString(const MyString& o) : MyString(o.data) {}          // 拷贝构造
    MyString(MyString&& o) noexcept : data(o.data), len(o.len) // 移动构造（C++11）
        { o.data = nullptr; o.len = 0; }
    ~MyString() { delete[] data; }

    size_t size() const { return len; }
    const char* c_str() const { return data ? data : ""; }
};
```

---

## 本讲要点回顾

- class 默认 private，struct 默认 public
- 构造函数用初始化列表；const/引用成员只能在那里初始化
- 析构函数 + RAII = 自动资源管理，C++ 的灵魂
- `this` 指向当前对象；const 成员函数承诺不改对象
- Rule of Three：管理资源要手写拷贝构造、赋值、析构
- static 成员属于类；友元谨慎使用

---

## 课后练习

1. 写 `Date` 类，构造函数校验非法日期，`print()` 输出 `2026-12-01`。
2. 给 Student 类重载 `<<`，支持 cout 直接输出。
3. 用 RAII 写 `FileGuard` 类，构造时 fopen、析构时 fclose。
4. 不写拷贝构造的 Buffer 会发生什么？写测试验证 double free。

---

**下一讲预告**：继承与多态——virtual、抽象类、dynamic_cast，面向对象的核心三件套。

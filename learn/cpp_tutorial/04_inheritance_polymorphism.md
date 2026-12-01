# 第 4 讲　继承与多态：面向对象真正的主力

> 本讲目标：搞懂「继承解决复用，多态解决扩展」，掌握 protected、虚函数的底层机制（vtable/vptr）、纯虚类、虚析构、override/final、多重继承与菱形问题、RTTI，并知道什么时候该用组合而不是继承。
> 学完你能回答：`sizeof` 加了虚函数为什么会变大？构造函数里调虚函数为什么“不虚”？为什么基类析构函数必须是 virtual？`private 继承` 到底是什么意思？

---

## 4.1 为什么需要继承

假设你写图形程序，有 Circle 和 Rectangle，它们都要 `draw()`、`area()`、都有颜色。复制粘贴两份代码的问题：重复、改一处要改多处、无法统一处理“所有形状”。

继承让你把**共同部分提到基类**，派生类只写差异：

```cpp
#include <iostream>
#include <string>

class Shape {
protected:                 // 派生类能访问，外部不能
    std::string color_;
public:
    explicit Shape(std::string c) : color_(std::move(c)) {}
    virtual ~Shape() = default;      // 虚析构，后面详说
    virtual double area() const = 0; // 纯虚函数：我自己不实现，子类必须实现
    void describe() const {          // 普通函数：所有子类共用
        std::cout << "颜色:" << color_ << " 面积:" << area() << "\n";
    }
};
```

`describe()` 里调用了 `area()`——**基类可以调用“子类才实现”的函数**，这正是框架（模板方法模式）的基础。

---

## 4.2 三种访问控制：public / protected / private

| 成员修饰符 | 类内 | 派生类 | 外部 |
|---|---|---|---|
| public | ✅ | ✅ | ✅ |
| protected | ✅ | ✅ | ❌ |
| private | ✅ | ❌ | ❌ |

继承方式还会**改写上限**：

- `class D : public B`：B 的 public 仍是 public（**99% 用这个，表达“是一个”**）
- `class D : protected B`：public/protected 都变 protected
- `class D : private B`：全都变 private（表达“用 B 来实现 D”，即实现复用，现在一般改用组合）

> 面试常考：`class` 默认 private 继承，`struct` 默认 public 继承；类里成员默认 private，struct 默认 public。**除此之外两者完全等价。**

---

## 4.3 构造与析构的顺序（必须背下来）

```cpp
class Base {
public:
    Base()  { std::cout << "Base构造\n"; }
    ~Base() { std::cout << "Base析构\n"; }
};
class Derived : public Base {
public:
    Derived()  { std::cout << "Derived构造\n"; }
    ~Derived() { std::cout << "Derived析构\n"; }
};
```

输出顺序：

```
Base构造
Derived构造
Derived析构
Base析构
```

**构造：先基类 → 再成员 → 最后自己；析构：完全反过来。**

派生类构造函数**必须**通过初始化列表给基类传参：

```cpp
Derived(int x) : Base(x), member_(x * 2) { }
```

> 坑：成员按**声明顺序**初始化，和初始化列表里的书写顺序无关。开 `-Wreorder` 让编译器提醒你。

---

## 4.4 虚函数与多态：最核心的一节

### 没有 virtual 会怎样

```cpp
Base* p = new Derived;
p->f();        // Base 没有 virtual：调用 Base::f()（看指针类型，编译期决定）
p->g();        // Base 有 virtual：调用 Derived::g()（看对象真实类型，运行期决定）
delete p;
```

- **静态绑定**：编译期按指针/引用类型决定调谁（快，但不灵活）
- **动态绑定（多态）**：运行期按对象真实类型决定调谁（虚函数）

> **只有“指针或引用”才有多态。** `Base b = Derived();` 会发生对象切片（slicing）：派生部分被切掉，只剩基类部分。所以多态对象一律用指针/引用（或 `unique_ptr<Base>`）传递。

### 底层原理：vptr 与 vtable

编译器对每个有虚函数的类生成一张 **虚函数表（vtable）**，里面放函数指针；每个对象里偷偷多一个指针 **vptr** 指向它。

```cpp
std::cout << sizeof(Base) << "\n";      // 有 1 个虚函数的类通常多 8 字节（64 位）
```

调用 `p->g()` 实际是：`p->vptr[索引](p)`——查表再调用，多一次间接寻址（几乎可以不计成本）。

派生类重写后，它自己的 vtable 里对应槽位换成了派生类函数地址；没重写的沿用基类地址；纯虚函数的位置放一个 `__cxa_pure_virtual`（调了就 abort）。

**构造函数里调虚函数为什么不虚**：构造 Base 时，对象还是 Base，vptr 指向 Base 的 vtable，Derived 部分还没构造，调 Derived 函数会访问未初始化内存。所以决定调 Base 版本——不是 bug，是保命设计。析构同理（先析构派生，vptr 已回退）。

---

## 4.5 override、final、虚析构

```cpp
class Base {
public:
    virtual void f(int) const;
    virtual ~Base() = default;
};
class Derived : public Base {
public:
    void f(int) const override { }   // ✅ 写错签名编译器直接报错
    // void f(double) override       // ❌ 编译错误：并没有重写任何函数
};
class Leaf final : public Derived {
    // void f(int) const final { }   // 禁止再派生/再重写
};
```

- **`override` 建议每次都写**：最常见的 bug 是签名写错（忘了 `const`、参数类型不同），不写 `override` 就变成“新加了一个同名函数”，多态静默失效。
- **虚析构规则**：只要类有任何一个虚函数，析构函数就必须 `virtual`（或 protected 非虚）。否则 `delete basePtr` 只析构基类部分，派生类资源泄漏（未定义行为）。
- 纯虚也可以有函数体（提供默认实现，子类用 `Base::f()` 调用）。

### 抽象类与接口

有 ≥1 个纯虚函数的类是**抽象类**，不能实例化。C++ 没有 `interface` 关键字，习惯用“全是纯虚 + 虚析构”的类当接口：

```cpp
class Drawable {
public:
    virtual void draw() const = 0;
    virtual ~Drawable() = default;
};
```

---

## 4.6 多重继承与菱形问题

```cpp
class A { public: int x; virtual void f(); };
class B : public A { };
class C : public A { };
class D : public B, public C { };

D d;
// d.x = 1;            // ❌ 歧义：B::x 还是 C::x？
d.B::x = 1;
```

D 里有两份 A（两份 x、两个 vptr），这叫**菱形继承**。解决：**虚继承**，让 B、C 共享同一份 A：

```cpp
class B : virtual public A { };
class C : virtual public A { };
class D : public B, public C { };
D d; d.x = 1;          // ✅ 只有一份 A
```

代价：虚继承的布局更复杂、访问略慢，且**由最派生类（D）负责构造虚基类 A**。

> 实战建议：多重继承只用于“多个接口 + 一个实现基类”（Java 式）。带数据的多重继承能避就避，用组合代替。

---

## 4.7 组合优于继承（“是一个” vs “有一个”）

继承是 C++ 里**耦合最强**的关系之一（白箱复用：子类依赖基类实现细节）。

```cpp
// ❌ 滥用继承：Stack 并不是真正的 Vector（不需要 push 到中间）
class Stack : public std::vector<int> { };

// ✅ 组合
class Stack {
    std::vector<int> data_;
public:
    void push(int v) { data_.push_back(v); }
    int  pop() { int v = data_.back(); data_.pop_back(); return v; }
};
```

经验法则：**“is-a” 用 public 继承，“has-a” 用组合，“implemented-in-terms-of” 用私有继承或组合。**

---

## 4.8 RTTI：dynamic_cast 与 typeid

```cpp
Base* p = new Derived;
if (Derived* d = dynamic_cast<Derived*>(p))   // 成功返回指针
    d->special();
std::cout << typeid(*p).name();               // 需要虚函数才有“真实类型”
```

- `dynamic_cast` 向下转型有运行期开销（查类型信息），频繁使用往往说明设计可以改成虚函数。
- 开启 `-fno-rtti` 后两者不可用。

---

## 4.9 完整示例：一个插件式系统

```cpp
#include <iostream>
#include <memory>
#include <vector>

struct Shape {
    virtual double area() const = 0;
    virtual void draw() const = 0;
    virtual ~Shape() = default;
};

struct Circle : Shape {
    double r;
    explicit Circle(double r) : r(r) {}
    double area() const override { return 3.14159 * r * r; }
    void draw() const override { std::cout << "画圆 r=" << r << "\n"; }
};

struct Rect : Shape {
    double w, h;
    Rect(double w, double h) : w(w), h(h) {}
    double area() const override { return w * h; }
    void draw() const override { std::cout << "画矩形 " << w << "x" << h << "\n"; }
};

int main() {
    std::vector<std::unique_ptr<Shape>> shapes;
    shapes.push_back(std::make_unique<Circle>(2));
    shapes.push_back(std::make_unique<Rect>(3, 4));
    double total = 0;
    for (auto& s : shapes) { s->draw(); total += s->area(); }   // 多态遍历
    std::cout << "总面积:" << total << "\n";
}
```

新增 Triangle 只需加类，**main 里的循环一行不用改**——这就是“对扩展开放、对修改关闭”。

---

## 本讲要点回顾

1. 构造从基类到派生，析构反过来；基类有虚函数就必须有虚析构
2. 多态 = 虚函数 + 指针/引用；值传递会切片
3. vptr/vtable 是虚函数的实现基础，多一次间接调用
4. 每次重写都写 `override`；能 `final` 就 `final`
5. 菱形问题用虚继承；带数据的多重继承尽量避开
6. “is-a 用继承，has-a 用组合”

## 课后练习

1. 给 Shape 加 Triangle 和 `perimeter()`，不改 main 就能工作。
2. 去掉 Shape 的 virtual，观察输出变化；再用 `-Wdelete-non-virtual-dtor` 看警告。
3. 在 Base 构造函数里调虚函数，解释输出。
4. 打印 `sizeof` 一个空类、一个带虚函数的类、多重继承类，解释结果。
5. 用组合重写 Stack，再用私有继承写一遍，比较两者。

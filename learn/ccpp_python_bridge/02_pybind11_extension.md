# 第 2 讲　pybind11：把 C++ 类优雅地变成 Python 类

> 本讲目标：掌握用 pybind11 编写 Python 扩展模块的完整流程——函数绑定、默认参数、重载、类与继承、STL 自动转换、NumPy 零拷贝、异常映射、GIL 控制、智能指针与构建系统。
> 学完你能回答：为什么 pybind11 是纯头文件库？`py::arg` 和 `py::kw_only` 有什么用？`py::buffer` 和 `py::array_t` 差在哪？什么时候必须手动 `py::gil_scoped_release`？

---

## 2.1 为什么不用 Python C API，也不用 ctypes

### 2.1.1 Python C API 的痛

手写扩展模块要自己做：引用计数（`Py_INCREF`/`Py_DECREF`）、参数解析（`PyArg_ParseTuple`）、类型检查、异常设置、模块初始化。一个简单函数要写 50 行样板代码，一个 `DECREF` 忘了就内存泄漏或崩溃。

### 2.1.2 ctypes 的边界

ctypes 只能调 **C 风格函数**。C++ 的类、模板、异常、STL 容器、运算符重载，它一个都不认识，只能手写 `extern "C"` 包装成「不透明句柄 + 一堆自由函数」，写起来丑，用起来也不像 Python。

### 2.1.3 pybind11 的定位

pybind11 是一个**纯头文件（header-only）**库，用 C++11 的模板元编程在**编译期**自动生成「C++ ↔ Python」的转换代码。你只要写：

```cpp
m.def("add", &add);
```

就能在 Python 里 `mod.add(1, 2)`。它是 PyTorch、OpenCV Python 绑定、Transformers tokenizer 等一堆知名项目的底层工具。

> nanobind 是 pybind11 作者的新作，更轻更快，API 高度相似。学会 pybind11，换过去只改几行。

---

## 2.2 环境准备与第一个模块

```bash
pip install pybind11
python -m pybind11 --includes        # 看头文件路径
python3-config --extension-suffix    # 看后缀，如 cpython-311-x86_64-linux-gnu.so
```

### 最小示例

```cpp
#include <pybind11/pybind11.h>

int add(int a, int b) { return a + b; }

PYBIND11_MODULE(example, m) {
    m.doc() = "我的第一个扩展模块";
    m.def("add", &add, "两个整数相加", pybind11::arg("a"), pybind11::arg("b"));
}
```

```bash
g++ -O3 -Wall -shared -std=c++17 -fPIC $(python -m pybind11 --includes) \
    example.cpp -o example$(python3-config --extension-suffix)
```

```python
import example
print(example.add(1, 2))     # 3
print(example.add(a=1, b=2)) # 关键字参数也能用
```

**逐行拆解 `PYBIND11_MODULE(example, m)`**：
- `example` 必须是**模块名**，且输出文件名必须是 `example*.so`，两者不一致会 `ImportError`
- `m` 是 `py::module_` 对象，所有绑定都挂在它上面
- 这个宏会生成 `PyInit_example` 函数——Python `import` 时找的正是这个符号

### 用 CMake 构建（推荐）

```cmake
cmake_minimum_required(VERSION 3.15)
project(example)
find_package(Python COMPONENTS Interpreter Development REQUIRED)
add_subdirectory(pybind11)
pybind11_add_module(example example.cpp)
```

```bash
mkdir build && cd build && cmake .. && make -j
```

---

## 2.3 函数绑定的各种玩法

### 默认参数与关键字参数

```cpp
int add(int a, int b = 3) { return a + b; }
```

```cpp
m.def("add", &add, py::arg("a"), py::arg("b") = 3);
```

```python
add(1)            # 4
add(1, b=10)      # 11
```

> 注意：**默认参数要写在 pybind11 的 `arg` 里**，光在 C++ 签名里写没用（编译期拿不到默认值信息）。

### 只关键字 / 只位置参数

```cpp
m.def("f", &f, py::arg("x"), py::kw_only(), py::arg("y") = 1);
```

### 重载（overload）

```cpp
int f(int i)        { return i; }
double f(double d)  { return d; }
```

```cpp
m.def("f", py::overload_cast<int>(&f),    "int 版本");
m.def("f", py::overload_cast<double>(&f), "double 版本");
```

pybind11 会按 Python 传入参数的类型逐个尝试，实现真正的多分派。

### Lambda 与任意可调用对象

```cpp
m.def("greet", [](const std::string &s) { return "Hi, " + s; });
```

### 返回值策略（return_value_policy）

```cpp
m.def("get_x", &get_x, py::return_value_policy::reference_internal);
```

常用策略：
- `automatic`（默认）：能拷贝就拷贝
- `copy` / `move`：强制拷贝 / 移动
- `reference` / `reference_internal`：返回 C++ 对象的引用，后者把生命周期绑定到父对象（**最常见的坑：返回局部变量的引用会悬垂**）
- `take_ownership`：Python 负责删除裸指针

### STL 容器自动转换

`#include <pybind11/stl.h>` 之后：

| C++ | Python |
|---|---|
| `std::vector<int>` | `list` |
| `std::map<K,V>` | `dict` |
| `std::set<T>` | `set` |
| `std::optional<T>` | `T` 或 `None` |
| `std::variant<A,B>` | 对应类型 |
| `std::tuple<...>` | `tuple` |

```cpp
#include <pybind11/stl.h>
std::vector<int> dup(const std::vector<int> &v) {
    std::vector<int> r = v; r.insert(r.end(), v.begin(), v.end()); return r;
}
```

```python
dup([1, 2])      # [1, 2, 1, 2]
```

> **代价**：每次调用都要做一次完整拷贝。大容器请用 `pybind11/stl_bind.h` 的 `py::bind_vector<std::vector<int>>(m, "IntVec")`，把它绑成「像 list 一样用的 Python 类型」，零拷贝且可原地修改。

---

## 2.4 绑定类：让 C++ class 变成 Python class

### C++ 类

```cpp
class Pet {
public:
    Pet(std::string name, int age) : name_(std::move(name)), age_(age) {}
    void rename(const std::string &n) { name_ = n; }
    int  age() const { return age_; }
    std::string name() const { return name_; }
    static int species_count() { return 1; }
private:
    std::string name_; int age_;
};
```

### 绑定

```cpp
py::class_<Pet>(m, "Pet")
    .def(py::init<std::string, int>(), py::arg("name"), py::arg("age") = 0)
    .def("rename", &Pet::rename)
    .def("age",  &Pet::age)
    .def("name", &Pet::name)
    .def_static("species_count", &Pet::species_count)
    .def_property_readonly("age", &Pet::age)          // p.age 而不是 p.age()
    .def_property("name", &Pet::name,
                          [](Pet &p, const std::string &v) { p.rename(v); })
    .def("__repr__", [](const Pet &p) { return "<Pet " + p.name() + ">"; });
```

```python
p = Pet("Milo", 3)
p.rename("Milo2")
print(p.name, p.age)     # Milo2 3
print(p)                 # <Pet Milo2>
```

### 要点解释

- `py::init<Args...>()`：声明构造函数参数类型，pybind11 自动生成 `__init__`
- `def_property` / `def_property_readonly`：把 getter/setter 变成属性访问，Python 味更足
- `def_readwrite` / `def_readonly`：直接暴露**公有成员变量** `def_readwrite("age", &Pet::age_)`
- `def("__repr__", ...)`、`def("__len__", ...)`、`def("__getitem__", ...)`：实现 Python 魔术方法
- `def_static`：静态方法
- `def("__enter__", ...)` / `"__exit__"`：支持 `with` 语句

### 运算符重载

```cpp
.def(py::self + py::self)
.def(py::self += py::self)
.def("__neg__", [](const Vec &v) { return -v; });
```

### 继承

```cpp
class Dog : public Pet { ... };

py::class_<Dog, Pet>(m, "Dog")          // 第二个参数是基类
    .def(py::init<std::string>())
    .def("bark", &Dog::bark);
```

基类指针多态工作正常：C++ 返回 `Pet*` 指向 `Dog`，Python 拿到的就是 `Dog` 对象。

### 抽象类与「在 Python 里实现 C++ 接口」（trampoline）

```cpp
struct Base { virtual int f() = 0; virtual ~Base() = default; };

struct PyBase : Base {
    int f() override { PYBIND11_OVERRIDE_PURE(int, Base, f); }
};

py::class_<Base, PyBase>(m, "Base").def(py::init<>()).def("f", &Base::f);
```

```python
class Impl(Base):
    def f(self): return 42
```

`PYBIND11_OVERRIDE_PURE` 会尝试调用 Python 端的实现，实现双向多态。

---

## 2.5 异常映射

```cpp
#include <pybind11/stl.h>
m.def("parse", [](const std::string &s) {
    if (s.empty()) throw py::value_error("字符串不能为空");   // → ValueError
    if (s == "?")  throw std::runtime_error(" boom");          // → RuntimeError
    return s.size();
});
```

内置映射：`std::runtime_error→RuntimeError`、`std::invalid_argument→ValueError`、`std::out_of_range→IndexError`、`std::bad_alloc→MemoryError`。

自定义异常：

```cpp
static py::exception<MyErr> ex(m, "MyError", PyExc_RuntimeError);
py::register_exception_translator([](std::exception_ptr p) {
    try { if (p) std::rethrow_exception(p); }
    catch (const MyErr &e) { ex(e.what()); }
});
```

**规则：永远不要让 C++ 异常逃到 Python**，一定要翻译成 Python 异常。

---

## 2.6 NumPy：零拷贝互操作

### 接收数组

```cpp
#include <pybind11/numpy.h>
namespace py = pybind11;

double norm(py::array_t<double> a) {
    auto r = a.unchecked<1>();              // 一维，无边界检查（最快）
    double s = 0;
    for (py::ssize_t i = 0; i < r.shape(0); i++) s += r(i) * r(i);
    return std::sqrt(s);
}
```

### 原地修改（零拷贝）

```cpp
void scale_inplace(py::array_t<double, py::array::c_style> a, double k) {
    auto buf = a.mutable_data();
    for (py::ssize_t i = 0; i < a.size(); i++) buf[i] *= k;
}
```

### 返回 NumPy 数组（不拷贝）

```cpp
py::array_t<double> make_ones(int n) {
    auto out = py::array_t<double>(n);
    std::fill(out.mutable_data(), out.mutable_data() + n, 1.0);
    return out;
}
```

### 把 C++ 裸缓冲包成 NumPy 数组（零拷贝共享内存）

```cpp
py::array_t<double> wrap(double *p, std::vector<py::ssize_t> shape) {
    return py::array_t<double>(shape, p, py::capsule(p, [](void*) { /* 不释放 */ }));
}
```

`py::capsule` 的析构回调决定「谁释放内存」，这是避免双重释放的关键机制。

### 性能对比直觉

| 方式 | 1000 万元素传参 |
|---|---|
| `std::vector<double>` + `stl.h` | 拷贝约 80 MB，慢 |
| `py::array_t<double>` | 零拷贝，微秒级 |

**结论：数值计算一律用 `py::array_t`，别用 `stl.h` 的 vector 转换。**

---

## 2.7 GIL：多线程并行的钥匙

Python 有全局解释器锁（GIL），同一时刻只有一个线程执行 Python 字节码。但 **C++ 代码可以主动释放 GIL**，让多个线程真并行。

```cpp
void heavy(py::array_t<double> a) {
    py::gil_scoped_release release;      // 释放 GIL
    // 这里纯 C++ 计算，可以开 std::thread / OpenMP 并行
    do_parallel_work(a.mutable_data(), a.size());
}                                        // 离开作用域自动重新获取
```

访问 Python 对象时必须重新持有：

```cpp
py::gil_scoped_acquire acquire;
py::print("进度", percent);
```

三条纪律：
1. 释放 GIL 的区段里**不能碰任何 Python 对象**（包括 `py::print`、抛 `py::error`）
2. 释放前要把数据指针、长度都取好
3. 回调 Python 函数前必须 `gil_scoped_acquire`

---

## 2.8 智能指针与生命周期

```cpp
py::class_<Foo, std::shared_ptr<Foo>>(m, "Foo")
    .def(py::init<>());
```

这样 Python 持有 `shared_ptr` 的副本，引用计数跨语言生效，不会出现「C++ 删了 Python 还在用」。

`std::unique_ptr` 对应 Python 的**唯一所有权**，返回时会 move，不能复制。

---

## 2.9 子模块、文档与类型注解

```cpp
auto math = m.def_submodule("math", "数学子模块");
math.def("sq", [](double x) { return x * x; });
```

```python
import example
example.math.sq(3.0)
```

类型注解（PEP 484 stub）：

```bash
pybind11-stubgen example -o stubs/
```

生成 `.pyi`，IDE 自动补全立刻可用——**这是 pybind11 相对 ctypes 的巨大体验优势**。

---

## 2.10 与 ctypes 的选型对照

| 维度 | ctypes | pybind11 |
|---|---|---|
| 需要编译扩展 | 否 | 是 |
| 支持 C++ 类/模板 | 否 | 是 |
| 速度 | 每次调用有转换开销 | 极低开销 |
| NumPy | 手动 `data_as` | 原生 `array_t` |
| 类型提示/补全 | 无 | 可生成 .pyi |
| 崩溃风险 | 高（段错误） | 低（异常可映射） |
| 适合 | 调现成 C 库 | 自研 C++ 库 |

**决策口诀**：调别人家的 C 库 → ctypes；自己写 C++ 高性能模块 → pybind11；只是想加速 Python 循环 → 先试试 Cython / Numba。

---

## 本讲要点回顾

1. pybind11 是头文件库，靠模板在编译期生成绑定；模块名和 `.so` 文件名必须一致
2. 默认参数写在 `py::arg("b") = 3`，重载用 `py::overload_cast`
3. 类用 `py::class_<T>`，属性用 `def_property`，魔术方法用 `def("__repr__", ...)`
4. STL 转换要 `#include <pybind11/stl.h>`，但大容器拷贝贵，数值一律用 `py::array_t`
5. C++ 异常必须翻译成 Python 异常，绝不让异常跨界
6. 重计算用 `py::gil_scoped_release` 释放 GIL 才能真并行
7. 生命周期靠 `return_value_policy` 和 `shared_ptr` 管理

## 课后练习

1. 绑定一个 `Matrix` 类，支持 `__getitem__` 双下标访问、`__add__`、 `__repr__`。
2. 写一个用 OpenMP 并行的矩阵乘法，用 `py::array_t` 传参，释放 GIL，并与 NumPy 的 `@` 比速度。
3. 定义一个抽象基类 `Shape` 和 `area()`，写 trampoline 让 Python 子类实现 `area`，C++ 侧调用它。
4. 用 `py::bind_vector` 绑定 `std::vector<int>`，验证 Python 侧 `append` 后 C++ 侧能看到变化。
5. 用 CMake + scikit-build-core 写出可 `pip install .` 的工程。

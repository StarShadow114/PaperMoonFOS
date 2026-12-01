# 第 1 讲　共享库与 ctypes：让 Python 直接调用 C

> 本讲目标：彻底搞懂「共享库到底是什么」「Python 怎么找到它」「C 的类型怎么一一对应到 ctypes」，并能独立完成：把一段 C 代码编译成 `.so`，从 Python 传整数、浮点数、字符串、数组、结构体进去，再接住 C 的回调函数、处理 C 的返回码与 errno。
> 学完本讲，你能回答：为什么必须加 `-fPIC`？为什么 `cdll` 和 `cdecl` 有关？为什么 Python 传的字符串不能直接被 C 修改？为什么 `c_char_p` 取出来的不是 Python 字符串？

---

## 1.1 为什么要让 Python 和 C 合作

### 1.1.1 两种语言的“性格”

Python 是一门**动态类型、解释执行、内存自动管理**的语言。它的好处是：写三行就能读一个 CSV、发一个 HTTP 请求、画一张图。代价是：每一条 `for i in range(n): x += a[i]*b[i]` 都要经过「解释器读取字节码 → 判断对象类型 → 调用加法函数 → 创建新对象」这一长串流程。一个纯 Python 的百万次循环，大约要 0.05～0.1 秒；同样的运算在 C 里是 0.001 秒量级，差 50～100 倍。

C 是一门**静态类型、编译到机器码、手动管理内存**的语言。它快，但写一个哈希表、做一次 JSON 解析，代码量是 Python 的十倍。

所以工业界的常见分工是：

- **Python 做胶水**：业务流程、配置解析、网络 IO、结果展示、脚本编排
- **C / C++ 做计算**：数值计算、图像/音视频编解码、密码学、数据库引擎、游戏物理

你每天都在用的 NumPy、PyTorch、OpenCV、TensorFlow、llama.cpp、sqlite3，全是「Python 外壳 + C/C++ 内核」。

### 1.1.2 四条合作路线，先有个全局地图

| 路线 | 代表工具 | 适合场景 | 学习成本 |
|---|---|---|---|
| 共享库 + ctypes | ctypes（标准库） | 已有 C 库、简单函数接口 | 低 |
| C 扩展模块 | Python C API / Cython | 追求极致性能、发布轮子 | 高 |
| C++ 绑定 | pybind11 / nanobind | C++ 类、模板、STL | 中 |
| 进程间通信 | subprocess / 消息队列 / gRPC | 需要隔离、跨机器 | 低 |

本讲讲第一条：**ctypes**。它是 Python 标准库，不需要装任何东西，不需要编译 Python 扩展，只要有一个 `.so`（Linux）/ `.dll`（Windows）/ `.dylib`（macOS）文件就能调。

它的最大优点：**C 库和 Python 完全解耦**。C 那边照常开发、照常发版，Python 这边只改一行路径就能换版本。
它的最大缺点：**没有自动类型检查**。你把错误类型的指针传进去，不是报 Python 异常，而是**进程直接段错误崩溃**（`Segmentation fault`），连 traceback 都没有。

> 记住这句话：**ctypes 给你 C 的速度，也给你 C 的危险。**

---

## 1.2 共享库到底是什么

### 1.2.1 静态库 vs 共享库

**静态库（Linux `.a`，Windows `.lib`）**：本质是一堆 `.o` 文件用 `ar` 打包。链接时，用到的函数代码被**复制**进可执行文件。
- 优点：发布单文件，不依赖环境
- 缺点：每个程序都有一份副本，占磁盘和内存；库修 bug 后所有程序都要重新链接

**共享库（Linux `.so`，Windows `.dll`，macOS `.dylib`）**：代码不复制，只在可执行文件里记一个「我需要 libcalc.so 里的 calc_add」。程序启动时（或运行时 `dlopen` 时）由**动态链接器**（`ld.so`）把它映射到进程地址空间。
- 优点：多个进程共享同一份物理内存（只读的代码段）、可热替换、可插件化
- 缺点：存在「依赖地狱」（找不到库 / 版本不对）

### 1.2.2 编译一个共享库：完整拆解

```bash
gcc -fPIC -Wall -O2 -c calc.c -o calc.o   # ① 编译
gcc -shared calc.o -o libcalc.so          # ② 链接成共享库
# 一步写法
gcc -fPIC -shared -O2 calc.c -o libcalc.so
```

逐项解释：

- `-fPIC`（Position Independent Code，位置无关代码）：共享库被映射到哪个虚拟地址是不确定的（而且不同进程还不一样），所以机器码里不能出现绝对地址，必须用「相对当前指令的偏移」访问全局变量和函数。**忘了它，在 x86_64 上会直接报 `relocation R_X86_64_PC32 against symbol can not be used when making a shared object`，链接失败。**
- `-shared`：告诉链接器生成共享库而不是可执行文件。
- `-O2`：优化。给 Python 调用的库一定要开优化，否则你付了跨语言调用的开销却没拿到速度。
- `-Wall`：打开常用警告。跨语言接口最容易出类型不匹配的 bug，编译器警告是你的第一道防线。

### 1.2.3 命名惯例：soname 为什么要带版本号

Linux 上你常看到：

```
libcalc.so        -> libcalc.so.1     （链接时用的名字，无版本号）
libcalc.so.1      -> libcalc.so.1.2.3 （soname，ABI 版本）
libcalc.so.1.2.3                      （真身，含 minor/patch）
```

- **真名**（real name）：`libcalc.so.1.2.3`，实际文件
- **soname**：`libcalc.so.1`，ABI 兼容的主版本号。可执行文件里记录的是它
- **链接名**：`libcalc.so`，只有开发时 `gcc -lcalc` 需要

这样升级到 `1.2.4` 时不用重新编译调用方；一旦 ABI 不兼容就发 `libcalc.so.2`，两套可以共存。

手动做出这套结构：

```bash
gcc -fPIC -shared -Wl,-soname,libcalc.so.1 -o libcalc.so.1.2.3 calc.c
ln -sf libcalc.so.1.2.3 libcalc.so.1
ln -sf libcalc.so.1 libcalc.so
```

`-Wl,-soname,...` 的含义是「把逗号后面的参数传给链接器 ld」。

### 1.2.4 检查库里有什么符号

```bash
nm -D libcalc.so | grep calc      # 看动态符号表
objdump -T libcalc.so             # 看完整动态符号表
readelf -d libcalc.so             # 看依赖和 soname
ldd libcalc.so                    # 看它依赖哪些其他库
```

如果函数名查不到，九成是 **C++ 的名字改编（name mangling）** 问题——见 1.8 节。

### 1.2.5 运行时怎么找到库

`import` 时 `ctypes.CDLL("libcalc.so")` 的查找顺序，本质是 `dlopen` 的规则：

1. 你给的**绝对路径**（最推荐）
2. `LD_LIBRARY_PATH` 环境变量里的目录
3. `/etc/ld.so.cache`（由 `ldconfig` 生成）
4. 默认路径 `/lib`、`/usr/lib`

```bash
export LD_LIBRARY_PATH=/your/path:$LD_LIBRARY_PATH
sudo cp libcalc.so /usr/local/lib && sudo ldconfig
```

> macOS 用 `DYLD_LIBRARY_PATH`（且 SIP 会拦截），Windows 把 dll 放在 exe 同目录或 PATH 里。**最省心的做法：在 Python 里用 `os.path.dirname(__file__)` 拼绝对路径。**

---

## 1.3 第一个 ctypes 程序

### C 侧：calc.c

```c
#include <stdint.h>

int calc_add(int a, int b) { return a + b; }
double calc_scale(double x, double factor) { return x * factor; }
void calc_noop(void) { }
```

### 编译

```bash
gcc -fPIC -shared -O2 calc.c -o libcalc.so
```

### Python 侧

```python
import ctypes, os

lib = ctypes.CDLL(os.path.abspath("libcalc.so"))

lib.calc_add.argtypes = [ctypes.c_int, ctypes.c_int]
lib.calc_add.restype  = ctypes.c_int

print(lib.calc_add(2, 3))          # 5
print(lib.calc_scale(1.5, 2.0))    # 错了！得到一个乱七八糟的数
```

第三行为什么错？因为**没声明 `calc_scale` 的 argtypes/restype**。ctypes 默认假设「参数和返回值都是 C `int`」。于是 Python 的 `1.5` 被当成 int 的位模式压栈，double 的 8 字节又被按 int 的 4 字节解释，结果自然是垃圾值。

正确写法：

```python
lib.calc_scale.argtypes = [ctypes.c_double, ctypes.c_double]
lib.calc_scale.restype  = ctypes.c_double
print(lib.calc_scale(1.5, 2.0))    # 3.0
```

> **铁律：每一个被调用的函数，都要显式写全 argtypes 和 restype。** 不写不是“灵活”，是埋雷。

### 三种加载方式的区别

```python
ctypes.CDLL("libcalc.so")     # cdecl 调用约定，对应 gcc 默认
ctypes.WinDLL("calc.dll")     # Windows 的 stdcall（__stdcall）
ctypes.PyDLL(...)             # 调用期间不释放 GIL，用于 Python C API
```

**调用约定（calling convention）** 规定「参数怎么放、谁负责清栈」。放错了，轻则参数错乱，重则栈失衡直接崩溃。Linux/macOS 上基本只有 cdecl，所以 `CDLL` 就够用。

---

## 1.4 ctypes 类型对照表（背下来）

### 基本类型

| C 类型 | ctypes | 说明 |
|---|---|---|
| `bool` | `c_bool` | 1 字节 |
| `char` / `signed char` | `c_char` / `c_byte` | |
| `unsigned char` | `c_ubyte` | |
| `short` / `unsigned short` | `c_short` / `c_ushort` | |
| `int` / `unsigned int` | `c_int` / `c_uint` | 通常 32 位 |
| `long` | `c_long` | Linux 64 位上是 64 位！ |
| `long long` | `c_longlong` | 64 位 |
| `float` / `double` | `c_float` / `c_double` | |
| `size_t` | `c_size_t` | 无符号，表示长度 |
| `ssize_t` / `ptrdiff_t` | `c_ssize_t` | 有符号长度 |
| `void *` | `c_void_p` | 万能指针 |
| `wchar_t` | `c_wchar` | |
| `int8_t…int64_t` | `c_int8…c_int64` | 推荐用这组，跨平台确定 |

> **大坑**：C 的 `long` 在 Windows 上永远是 32 位，在 Linux/macOS 64 位上是 64 位。所以 C 侧尽量用 `<stdint.h>` 的 `int32_t / int64_t`，Python 侧对应 `c_int32 / c_int64`，永不出错。

### 取地址、取值、改变内容

```python
x = ctypes.c_int(10)
print(x.value)                 # 10
x.value = 20                   # 修改
print(ctypes.addressof(x))     # 这个对象的内存地址（整数）
p = ctypes.pointer(x)          # 真正的指针对象 c_intp
print(p.contents.value)        # 20，解引用
print(p[0])                    # 20，下标方式解引用
```

### 用 byref 传参（输出参数）

C 里常见的「用指针当返回值」写法：

```c
int divide(int a, int b, int *out) {
    if (b == 0) return -1;
    *out = a / b;
    return 0;
}
```

```python
lib.divide.argtypes = [c_int, c_int, ctypes.POINTER(ctypes.c_int)]
lib.divide.restype  = c_int

result = ctypes.c_int(0)
rc = lib.divide(10, 3, ctypes.byref(result))
if rc == 0:
    print(result.value)   # 3
```

- `byref(x)`：**零开销**，只把地址传过去，推荐用于参数传递
- `pointer(x)`：创建一个真正的指针对象（有 Python 对象开销），需要长期持有指针时用

### 指针类型与数组的等价关系

```c
void fill(int *buf, int n);
```

```python
lib.fill.argtypes = [ctypes.POINTER(ctypes.c_int), ctypes.c_int]
arr = (ctypes.c_int * 5)()      # 长度 5 的 C 数组，已清零
lib.fill(arr, 5)
print(list(arr))
```

在 ctypes 里，`c_int * 5` 既是数组类型，也可以隐式当作 `POINTER(c_int)` 传给函数——因为 C 数组本来就会退化成指针。

---

## 1.5 字符串：最容易被坑的地方

### 1.5.1 三种类型，三种语义

- `c_char_p`：指向 **只读** 字节串的指针。传 `b"hello"` 可以；**C 函数不能修改它**（可能崩溃，因为 Python 的 bytes 对象不可变）
- `c_wchar_p`：宽字符（UTF-16/32），对应 `wchar_t *`
- `create_string_buffer(size)`：可写的字符数组，对应 `char buf[N]`

```python
buf = ctypes.create_string_buffer(64)          # char buf[64]，全 0
buf.value = b"hello"                           # 写入（自动补 \0）
print(buf.raw[:5])                             # 原始字节
print(buf.value)                               # b'hello'
```

### 1.5.2 C 修改字符串的正确姿势

```c
void shout(char *buf, int cap) {
    for (int i = 0; i < cap - 1 && buf[i]; i++)
        if (buf[i] >= 'a' && buf[i] <= 'z') buf[i] -= 32;
}
```

```python
lib.shout.argtypes = [ctypes.c_char_p, ctypes.c_int]
lib.shout.restype = None

buf = ctypes.create_string_buffer(b"hello world", 64)
lib.shout(buf, 64)
print(buf.value)      # b'HELLO WORLD'
```

注意：`argtypes` 写 `c_char_p`，但传的是 `create_string_buffer` 的结果，这是允许的（buffer 可以当 `c_char_p` 用）。如果你想让类型更明确，可以写 `ctypes.POINTER(ctypes.c_char)`。

### 1.5.3 C 返回 `char *` 怎么办

```python
lib.get_name.restype = ctypes.c_char_p
print(lib.get_name())     # b'Alice'
```

取出来是 **bytes**，不是 str，要 `.decode('utf-8')`。

> **内存所有权警告**：如果 C 返回的是 `static char[]` 或字符串常量，安全；如果是 `malloc` 出来的，Python 没有办法替你 `free`，**会内存泄漏**。正确做法是 C 侧再提供一个 `void free_str(char *p)`，Python 用完调用它。

### 1.5.4 中文与编码

C 通常用 UTF-8 的 `char *`，Python 侧统一 `bytes` ↔ `str` 转换：

```python
s = "你好"
lib.take_utf8(s.encode("utf-8"))
print(lib.get_utf8().decode("utf-8"))
```

---

## 1.6 数组与多维数组

### 一维数组

```python
IntArray5 = ctypes.c_int * 5
arr = IntArray5(1, 2, 3, 4, 5)
arr[0] = 100
lib.sum_arr(arr, 5)
```

### 从 Python list 快速构造

```python
py = [1, 2, 3, 4, 5]
arr = (ctypes.c_int * len(py))(*py)
```

### 二维数组

```c
double matmul(const double *a, const double *b, double *out, int n);
```

C 侧**强烈建议用一维指针 + 手动算下标** `a[i*n+j]`，因为 ctypes 处理 `double a[3][3]` 要写成：

```python
Row = ctypes.c_double * 3
Mat = Row * 3
m = Mat()
m[1][2] = 7.0
```

而 `double (*)[3]` 这种「指向数组的指针」在 ctypes 里写起来非常别扭。接口设计时能摊平成一维就摊平。

### 与 NumPy 的零拷贝互操作（预览，第 2 讲详述）

```python
import numpy as np
a = np.arange(10, dtype=np.float64)
ptr = a.ctypes.data_as(ctypes.POINTER(ctypes.c_double))
lib.scale_inplace(ptr, a.size, 2.0)
print(a)     # [0 2 4 ... 18]，数组被 C 原地修改
```

前提是 **dtype 和内存布局必须匹配**（`float64` ↔ `double`，C 连续 `order='C'`）。

---

## 1.7 结构体：两边必须一字不差

### C 侧

```c
typedef struct {
    int id;
    double score;
    char name[32];
} Student;

double student_avg(const Student *s, int n);
```

### Python 侧

```python
class Student(ctypes.Structure):
    _fields_ = [
        ("id",    ctypes.c_int),
        ("score", ctypes.c_double),
        ("name",  ctypes.c_char * 32),
    ]

lib.student_avg.argtypes = [ctypes.POINTER(Student), ctypes.c_int]
lib.student_avg.restype  = ctypes.c_double

students = (Student * 2)(
    Student(1, 90.5, b"Ann"),
    Student(2, 88.0, b"Bob"),
)
print(lib.student_avg(students, 2))   # 89.25
print(students[0].name)               # b'Ann'
```

### 三条关键规则

1. **字段顺序必须和 C 完全一致**，ctypes 按 C 的规则做对齐填充，顺序错了偏移就错了
2. **数组成员用 `c_char * 32`，不是 `c_char_p`**：前者是内嵌的 32 字节，后者只是 8 字节指针，大小完全不同
3. 用 `ctypes.sizeof(Student)` 和 C 侧 `printf("%zu", sizeof(Student))` 对比验证，这是最快的排错手段

### 联合体与位域

```python
class U(ctypes.Union):
    _fields_ = [("i", ctypes.c_int), ("f", ctypes.c_float)]

class Flags(ctypes.Structure):
    _fields_ = [("ready", ctypes.c_uint, 1), ("mode", ctypes.c_uint, 3)]
```

### 指针字段：防止对象被回收

```python
class Node(ctypes.Structure):
    pass
Node._fields_ = [("v", c_int), ("next", ctypes.POINTER(Node))]

n1, n2 = Node(1), Node(2)
n1.next = ctypes.pointer(n2)   # 必须保证 n2 在 n1 使用期间活着
```

**Python 对象被 GC 回收后，C 侧持有的指针就变成野指针**。解决：在 Python 侧用列表/属性显式持有引用。

---

## 1.8 C++ 库怎么办：extern "C"

C++ 编译器会把 `int add(int,int)` 改编成类似 `_Z3addii` 的符号（为了支持重载）。ctypes 按原名找，自然找不到。

**C++ 侧必须加：**

```cpp
extern "C" {
    int add(int a, int b) { return a + b; }
    class Foo;   // 类不能直接暴露，需用 C 风格句柄包装
}
```

编译用 `g++`：

```bash
g++ -fPIC -shared -O2 wrap.cpp -o libwrap.so
```

常见包装套路（**不透明句柄**）：

```cpp
extern "C" {
    void* foo_new(int x)          { return new Foo(x); }
    int   foo_get(void* p)        { return static_cast<Foo*>(p)->get(); }
    void  foo_free(void* p)       { delete static_cast<Foo*>(p); }
}
```

```python
lib.foo_new.argtypes = [c_int]; lib.foo_new.restype = c_void_p
lib.foo_get.argtypes = [c_void_p]; lib.foo_get.restype = c_int
h = lib.foo_new(3)
print(lib.foo_get(h))
lib.foo_free(h)     # 别忘了，否则泄漏
```

> 这种手写包装很累。**如果你的库是 C++ 写的，直接用第 2 讲的 pybind11，不要硬用 ctypes。**

---

## 1.9 回调函数：让 C 反过来调 Python

### C 侧

```c
typedef int (*cmp_t)(int, int, void *user);
int find_max(const int *a, int n, cmp_t cmp, void *user);
```

### Python 侧

```python
CMP = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_int, ctypes.c_int, c_void_p)

@CMP
def my_cmp(x, y, user):
    return x - y          # 返回负数/0/正数

lib.find_max.argtypes = [POINTER(c_int), c_int, CMP, c_void_p]
print(lib.find_max(arr, 5, my_cmp, None))
```

### 四条军规

1. **先定义 `CFUNCTYPE(返回类型, 参数类型...)`**，顺序是「返回值在前」
2. **必须用装饰器或构造把 Python 函数包起来**，传裸函数对象必崩
3. **保持引用不释放**：把回调函数存到全局变量或对象属性里，否则 GC 后 C 一调用就段错误
4. **回调里不要抛 Python 异常**：异常穿越 C 栈帧是未定义行为，应该在回调内捕获并返回错误码

```python
@CMP
def safe_cmp(x, y, user):
    try:
        return x - y
    except Exception:
        return 0
```

### 回调与 GIL

C 调用 Python 回调时会重新获取 GIL。如果 C 侧在多线程里并发回调，注意别造成死锁。

---

## 1.10 错误处理：errno、返回码、最后一句错误信息

### errno

```python
lib.do_io.restype = c_int     # 失败返回 -1
rc = lib.do_io()
if rc != 0:
    err = ctypes.get_errno()
    print(err, os.strerror(err))
```

想让 ctypes 自动捕获，用 `use_errno=True` 加载：

```python
lib = ctypes.CDLL("libcalc.so", use_errno=True)
```

Windows 上对应 `use_last_error=True` + `ctypes.get_last_error()`。

### 统一错误封装（工程推荐）

```python
class CLibError(RuntimeError):
    pass

def check(rc):
    if rc != 0:
        raise CLibError(f"C 调用失败，错误码 {rc}")
```

```c
int calc_divide(int a, int b, int *out, char *errbuf, int cap);
```

把错误信息写进 `errbuf`，Python 侧 decode 后抛异常——**永远不要让 C 的细节直接暴露给 Python 使用者**。

---

## 1.11 完整实战：一个图像灰度库

### C 侧（gray.c）

```c
#include <stdint.h>
#include <stdlib.h>

int rgb2gray(const uint8_t *rgb, uint8_t *gray, int w, int h) {
    if (!rgb || !gray || w <= 0 || h <= 0) return -1;
    for (int i = 0; i < w * h; i++) {
        gray[i] = (uint8_t)(0.299f * rgb[3*i] + 0.587f * rgb[3*i+1] + 0.114f * rgb[3*i+2]);
    }
    return 0;
}
```

```bash
gcc -fPIC -shared -O3 -march=native rgb2gray.c -o librgb2gray.so
```

### Python 侧

```python
import ctypes, numpy as np

lib = ctypes.CDLL("./librgb2gray.so")
lib.rgb2gray.argtypes = [ctypes.POINTER(ctypes.c_uint8)] * 2 + [c_int, c_int]
lib.rgb2gray.restype = c_int

img = np.random.randint(0, 256, (1080, 1920, 3), dtype=np.uint8)
out = np.empty((1080, 1920), dtype=np.uint8)
rc = lib.rgb2gray(img.ctypes.data_as(ctypes.POINTER(ctypes.c_uint8)),
                  out.ctypes.data_as(ctypes.POINTER(ctypes.c_uint8)),
                  1920, 1080)
assert rc == 0
```

1080p 图 Python 纯循环要 1 秒以上，这里约 3 毫秒。这就是「Python 拿 C 的速度」的真实收益。

---

## 1.12 调试与排错清单

| 症状 | 最可能的原因 |
|---|---|
| `AttributeError: function not found` | 名字拼错，或 C++ 没加 `extern "C"` |
| `OSError: libcalc.so: cannot open` | 路径错 / 缺依赖，用 `ldd` 查 |
| 返回值是乱七八糟的大数 | 没写 `restype`（默认按 int 解释） |
| `ArgumentError` / 直接崩溃 | argtypes 与 C 签名不一致 |
| `Segmentation fault` | 传了已释放的指针、数组越界、回调被 GC |
| 字符串乱码 | bytes/str 忘了 decode/encode |
| 结构体字段读错 | 字段顺序或对齐与 C 不一致 |
| 内存持续增长 | C 里 malloc 的东西没提供 free |

调试手段：

```bash
gdb --args python3 demo.py        # 单步进 C
catchsegv python3 demo.py         # 崩溃时打印寄存器与栈
valgrind python3 demo.py          # 内存错误（很慢但准）
```

Python 侧可以打补丁打印调用：

```python
lib.calc_add.argtypes = [c_int, c_int]
```

---

## 1.13 性能：调用开销与 GIL

### 单次调用开销

一次 ctypes 调用约 0.5～2 微秒。所以：

- **坏**：循环里调用 `for i in range(10_000_000): lib.step(i)`（光调用就要 10 秒）
- **好**：把整个数组一次传进去 `lib.step_all(arr, n)`

**接口设计原则：粗粒度。** 让 C 函数一次干大活，而不是被 Python 反复“点名”。

### GIL 行为

**ctypes 调用期间会释放 GIL**（`CDLL` 会）。这意味着：

- 好处：C 函数跑的时候，其他 Python 线程能真正并行
- 坏处：C 代码里**绝对不能碰 Python 对象**（除了回调），否则要自己管 GIL

如果要调用 Python C API，用 `ctypes.PyDLL`。

---

## 1.14 发布：让别人能 import 你的库

推荐目录结构：

```
mypkg/
    __init__.py
    _native.py          # 封装 ctypes 细节
    libs/
        libcalc.so
        libcalc.dll
```

```python
import os, sys, ctypes
_here = os.path.dirname(__file__)
name = {"linux": "libcalc.so", "darwin": "libcalc.dylib"}.get(sys.platform, "calc.dll")
lib = ctypes.CDLL(os.path.join(_here, "libs", name))
```

打包时别忘了 `package_data` 把 `.so` 带进去。

---

## 本讲要点回顾

1. 共享库 = 运行时才加载的代码；`-fPIC` 是刚需；soname 管 ABI 版本
2. **每个函数都要写全 argtypes / restype**，这是 90% 崩溃的预防针
3. 类型对照：`int↔c_int`、`double↔c_double`、`char*↔c_char_p`、可写缓冲用 `create_string_buffer`
4. 输出参数用 `byref`；数组用 `c_int * n`；结构体继承 `Structure` 并写 `_fields_`，顺序必须一致
5. 回调用 `CFUNCTYPE`，务必保持引用、别抛异常
6. C++ 库要 `extern "C"`，或者干脆上 pybind11
7. 接口要粗粒度，一次传大数组；ctypes 调用会释放 GIL
8. 内存所有权：谁 malloc 谁 free，Python 不会替你收拾

## 课后练习

1. 写一个 C 函数 `int stats(const double *a, int n, double *mean, double *std)`，用 ctypes 调用并比对 `numpy.mean / numpy.std`。
2. 写一个 `char *reverse_copy(const char *s)` 和配套的 `void free_str(char *)`，在 Python 里用 `try/finally` 保证释放。
3. 定义一个 `Point { double x, y; }` 结构体数组，传给 C 计算重心，并验证 `sizeof` 两边一致。
4. 实现一个 C 排序函数，接受 Python 回调作为比较器，并在回调里故意抛异常，观察进程行为，再用 try/except 包住。
5. 对比「Python 循环逐元素调用」与「一次传数组」的速度差，把数字记录下来。

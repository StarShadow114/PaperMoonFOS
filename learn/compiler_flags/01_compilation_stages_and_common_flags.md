# 第 1 讲　编译流水线与最常用的编译参数

> 本讲目标：把「从 .c 到可执行文件」的四个阶段彻底拆开，理解每个阶段谁在干活、能插什么参数；掌握 `-I -L -l -D -std -Wall` 这组日常 90% 会用的选项，并能读懂链接错误信息。
> 学完你能回答：`gcc` 是编译器吗？`-I` 和 `-L` 差在哪？`#include <x>` 找不到时按什么顺序搜索？`undefined reference` 和 `cannot find -lxxx` 有什么区别？

---

## 1.1 gcc / clang 到底是什么

很多人以为 `gcc` 是「一个编译器」。实际上它是**驱动程序（driver）**：接到你的命令后，按顺序调用真正的工具，再把它们串起来。

| 阶段 | 真正干活的程序 | gcc 的角色 |
|---|---|---|
| 预处理 | `cpp` | 调它 |
| 编译 | `cc1`（C）/ `cc1plus`（C++） | 调它 |
| 汇编 | `as` | 调它 |
| 链接 | `ld`（实际常由 `collect2` 包装） | 调它 |

Clang 架构不同：它的前端是库（`libclang`），`clang` 直接内置了各阶段，并且自带链接器封装。生态上：

- **GCC**：GNU 官方，Linux 默认，对老架构和最诡异的扩展支持最全
- **Clang**：Apple 生态默认，报错信息明显更友好，编译更快，工具链（Sanitizer、clang-tidy、clang-format）更现代
- 两者**命令行参数高度兼容**，这也是本讲能合并讲的原因

```bash
gcc --version
clang --version
gcc -v hello.c          # -v 打印它到底调用了哪些子程序、传了什么参数（超有用）
```

---

## 1.2 四个阶段，逐个拆开

### 阶段 1：预处理（preprocessing）

处理所有 `#` 开头的指令：展开宏、插入头文件内容、处理 `#if`、删除注释。

```bash
gcc -E hello.c -o hello.i      # 只预处理
```

`hello.i` 是纯 C，几千行（因为把 `stdio.h` 全展开了）。

相关参数：

- `-DNAME` ：定义宏，等价 `#define NAME`
- `-DNAME=VALUE` ：带值宏
- `-UNAME` ：取消定义
- `-I dir` ：增加头文件搜索目录
- `-include file` ：隐式在开头 `#include "file"`
- `-C` ：保留注释
- `-M / -MM` ：输出依赖关系（Makefile 用，见 Makefile 教程第 2 讲）

```bash
gcc -E -DDEBUG -DLEVEL=3 hello.c
```

**头文件搜索顺序**（`#include <...>`）：

1. `-I` 指定的目录（按出现顺序）
2. `CPATH` / `C_INCLUDE_PATH` 环境变量
3. 编译器内置目录（`/usr/include`、`/usr/lib/gcc/.../include`）

`#include "..."` 会**先查当前文件所在目录**，再按上面顺序找。所以：

- 自己的头文件用 `""`
- 系统/第三方库用 `<>`
- `-iquote dir` 只影响 `""` 的搜索

### 阶段 2：编译（compilation）

把 C 翻译成汇编。这是最复杂的一阶段（词法分析 → 语法分析 → 语义分析 → 优化 → 代码生成）。

```bash
gcc -S hello.i -o hello.s      # 只到汇编
gcc -S hello.c -O2             # 直接看优化后的汇编
```

相关参数：

- `-std=c17 / -std=gnu17 / -std=c++20`：语言标准
- `-O0 -O1 -O2 -O3 -Os -Ofast -Og`：优化级别（第 2 讲详述）
- `-Wall -Wextra -Werror` 等：警告
- `-fPIC`：位置无关代码
- `-march= / -mtune=`：目标架构
- `-fxxx` 系列：`-fno-omit-frame-pointer`、`-fno-strict-aliasing`…

### 阶段 3：汇编（assembly）

把汇编变成机器码，输出**目标文件**（`.o`）。

```bash
gcc -c hello.s -o hello.o      # 只汇编
```

`.o` 是 ELF（Linux）/ Mach-O（macOS）/ COFF（Windows）格式，包含代码段、数据段、**符号表**、**重定位表**。

查看工具：

```bash
nm hello.o            # 符号表
objdump -d hello.o    # 反汇编
readelf -a hello.o    # ELF 全信息
```

### 阶段 4：链接（linking）

把多个 `.o` 和库拼成可执行文件，解决「这个函数的地址到底在哪」。

```bash
gcc hello.o util.o -o hello    # 链接
```

相关参数：

- `-L dir` ：增加库搜索目录
- `-lxxx` ：链接 `libxxx.so` 或 `libxxx.a`
- `-static` ：静态链接
- `-shared` ：生成共享库
- `-Wl,opt1,opt2` ：把参数传给链接器
- `-rdynamic` ：把符号导出给 `dlopen` 使用

**库搜索顺序**：`-L` 指定目录 → `LIBRARY_PATH` → `/usr/lib` 等默认路径。运行时则看 `LD_LIBRARY_PATH` 和 `rpath`。

### 一步到位与中间产物

```bash
gcc hello.c -o hello           # 全做完
```

加 `-save-temps` 保留所有中间文件（`.i .s .o`），学习时非常好用。

---

## 1.3 语言标准：-std 到底改了什么

```bash
-std=c89      # ANSI C
-std=c99      # 支持 // 注释、for(int i...)、变长数组
-std=c11      # _Static_assert、_Atomic、threads.h
-std=c17      # 缺陷修订（当前主流）
-std=c23      # 最新标准，bool/true/false 成为关键字
-std=gnu17    # 默认：c17 + GNU 扩展
```

```bash
-std=c++11 / c++14 / c++17 / c++20 / c++23
-std=gnu++17  # g++ 默认
```

> **实战建议**：总是显式写 `-std=`，别依赖默认值。换机器、换编译器时默认值可能不同（比如老 gcc 默认是 `gnu89`，连 `for(int i=0;...)` 都不让写）。

配合 `-pedantic`：对使用 GNU 扩展给出警告；`-pedantic-errors` 直接报错。想写可移植代码就开它。

---

## 1.4 头文件与库：-I -L -l 三兄弟

这是新手最容易混的三个参数，一句话记住：

- **`-I`**：编译时找 **`.h`**（头文件）
- **`-L`**：链接时找 **`.so/.a`**（库文件所在目录）
- **`-l`**：链接时指定**库名**（去掉 `lib` 前缀和扩展名）

```bash
# 项目结构
# project/
#   include/mylib.h
#   lib/libmylib.a

gcc -Iinclude main.c -Llib -lmylib -o app
```

`-lmylib` 会在 `lib/` 里找 `libmylib.so`，找不到再找 `libmylib.a`。**两者都存在时优先共享库**；想强制静态：

```bash
gcc main.c -Llib -l:libmylib.a -o app     # 指定全名
gcc main.c lib/libmylib.a -o app          # 直接给文件（最稳）
```

### 链接顺序的坑

**`-l` 必须放在源文件/目标文件后面**：

```bash
gcc -lm main.c -o app      # ❌ 可能 undefined reference
gcc main.c -o app -lm      # ✅
```

原因：ld 是**单遍扫描**的，处理 `-lm` 时如果还没见过任何未解析符号，就直接丢弃这个库。互相依赖的库还可能要写两遍：

```bash
gcc a.o -lfoo -lbar -lfoo     # foo 和 bar 互相依赖时的老办法
```

或交给分组：

```bash
-Wl,--start-group -lfoo -lbar -Wl,--end-group
```

### 常见链接错误对照

| 错误 | 含义 | 解决 |
|---|---|---|
| `fatal error: xxx.h: No such file` | 预处理阶段找不到头文件 | 加 `-I` |
| `cannot find -lxxx` | 链接阶段找不到库文件 | 加 `-L`，或装 `-dev` 包 |
| `undefined reference to 'f'` | 声明了但没实现 / 没链对应库 | 补 `.o` 或 `-l`，C++ 检查 `extern "C"` |
| `multiple definition of 'x'` | 重复定义（头文件里写了变量定义） | 头文件只声明，加 `extern`；或 `inline` |
| `relocation ... can not be used when making a shared object` | 忘了 `-fPIC` | 加 `-fPIC` |

---

## 1.5 宏：-D 的三种用法

```bash
-DDEBUG                  # 定义为空
-DLEVEL=3                # 定义为 3
-D'GREET="hi"'           # 定义为字符串（注意引号）
-D'Arr(x)=((x)*2)'       # 函数式宏
```

查看编译器预定义宏：

```bash
gcc -dM -E - </dev/null        # 全部内置宏
gcc -dM -E -x c++ - </dev/null # C++ 的
echo | gcc -E -dM -            # 同上
```

常用内置宏：

- `__GNUC__`、`__clang__`、`_MSC_VER`：判断编译器
- `__FILE__`、`__LINE__`、`__func__`、`__DATE__`、`__TIME__`
- `__STDC_VERSION__`（C 标准版本）、`__cplusplus`（C++ 标准版本）
- `__x86_64__`、`__APPLE__`、`__linux__`：平台判断

可移植写法：

```c
#if defined(__GNUC__) || defined(__clang__)
    __attribute__((hot))
#endif
```

---

## 1.6 警告选项：你的免费代码审查

### 基础三件套

```bash
-Wall        # 名字叫 all，其实只是一组常用警告
-Wextra      # 追加更多（-W 的遗留项）
-Wpedantic   # 严格遵循标准
```

`-Wall` 包含（部分）：`unused-variable`、`uninitialized`、`return-type`、`switch`、`parentheses`（`if (a = b)` 这种经典 bug）等。

`-Wall` **不**包含的常用警告（强烈建议手动加）：

```bash
-Wshadow           # 变量遮蔽外层同名变量
-Wconversion       # 隐式数值转换可能丢值
-Wsign-conversion  # 有符号/无符号混用
-Wfloat-equal      # 用 == 比较浮点
-Wundef            # #if 用到未定义宏
-Wformat=2         # printf/scanf 格式串检查（比 -Wall 里的更严）
-Wstrict-prototypes# 函数声明无参数类型
-Wmissing-prototypes
-Wcast-align       # 指针转换导致对齐变严
-Wlogical-op       # 可疑的逻辑运算（如 a && a）
-Wnull-dereference # 明显空指针解引用
-Wdouble-promotion # float 被悄悄提成 double
-Werror            # 所有警告当错误
```

> **实战建议**：新项目直接上 `-Wall -Wextra -Wpedantic -Wshadow -Wformat=2`，CI 里加 `-Werror`。老项目先只开 `-Wall`，否则警告能刷几万行。

### 关闭特定警告

```bash
-Wno-unused-parameter
```

或在代码里（GCC/Clang）：

```c
#pragma GCC diagnostic ignored "-Wunused-parameter"
#pragma GCC diagnostic push / pop
```

Clang 的报错更友好，还会给出「你的意思是不是…」的修复建议，学习阶段建议用 clang 编译。

---

## 1.7 输出控制与诊断

```bash
-o file           # 输出文件名
-v                # 显示调用的每个子命令
-###              # 只打印命令不执行
-time             # 显示各阶段耗时
-save-temps       # 保留 .i .s .o
-H                # 打印每个被包含的头文件（排查重复包含神器）
-MMD -MP          # 生成依赖（Makefile 用）
-fdiagnostics-color=always      # 彩色报错
-fdiagnostics-parseable-fixits  # 可解析的修复建议
-ferror-limit=5   # 最多报 5 个错误（clang）
```

`-H` 的输出里缩进层级表示嵌套深度，能一眼看出哪个头文件被拖进来 200 次。

---

## 1.8 gcc 与 clang 的差异速查

| 方面 | GCC | Clang |
|---|---|---|
| 报错信息 | 能用但较朴素 | 极佳，带彩色、插入符、修复建议 |
| 编译速度 | 较慢 | 通常更快 |
| 生成代码性能 | 通常略优（尤其 Fortran/老架构） | 接近，个别场景稍弱 |
| 静态分析 | 弱 | `scan-build` 强 |
| 格式化/重构 | 无 | clang-format / clang-tidy |
| Sanitizer | 支持 | 支持且通常更完整（MSan 仅 clang） |
| OpenMP | 成熟 | 需 libomp |
| 特有选项 | `-fgnu-tm` 等 GNU 扩展 | `-Weverything`、`-fcoverage-mapping` |
| macOS | 其实是 clang 伪装 | 官方工具链 |

想看「所有能开的警告」：clang 有 `-Weverything`（然后按需 `-Wno-xxx` 关掉）。

---

## 1.9 三个完整示例

### 单文件

```bash
gcc -std=c17 -Wall -Wextra -O2 -g hello.c -o hello
```

### 多文件 + 静态库

```bash
gcc -std=c17 -Wall -O2 -Iinclude -c src/*.c        # 生成各 .o
ar rcs libmylib.a *.o
gcc main.c -Iinclude -L. -lmylib -o app
```

### 共享库 + 链接

```bash
gcc -fPIC -shared -O2 -Wl,-soname,libmylib.so.1 -o libmylib.so.1.0 src/*.c
ln -s libmylib.so.1.0 libmylib.so.1 && ln -s libmylib.so.1 libmylib.so
gcc main.c -L. -lmylib -Wl,-rpath,'$ORIGIN' -o app
```

`-Wl,-rpath,'$ORIGIN'` 的意思是「运行时先去可执行文件所在目录找 `.so`」，发布自包含程序时非常实用（`$ORIGIN` 要加单引号防 shell 展开）。

---

## 本讲要点回顾

1. `gcc` 是驱动：`cpp → cc1 → as → ld`，`-E -S -c` 分别停在各阶段
2. `-I` 找头文件（编译期），`-L` 找库目录（链接期），`-l` 指定库名；`-l` 要写在源文件后
3. 永远显式写 `-std=`；`-pedantic` 帮你保持可移植
4. 警告三件套 + `-Wshadow -Wformat=2`，CI 里加 `-Werror`
5. `-H` 排查头文件、`-v`/`-###` 排查命令、`-save-temps` 看中间产物
6. `undefined reference` = 没实现/没链库；`cannot find -l` = 库路径不对

## 课后练习

1. 用 `-E -S -c` 分别生成中间文件，打开看看每个阶段长什么样。
2. 故意写 `if (a = b)`，观察 `-Wall` 是否报警，再去掉 `-Wall` 对比。
3. 建一个 `include/` + `lib/` 项目，练习 `-I -L -l`，并故意把 `-lm` 写在 `.c` 前面观察错误。
4. 用 `-H` 统计一个 `#include <stdio.h>` 的程序一共拉进了多少个头文件。
5. 用 `-Wl,-rpath,'$ORIGIN'` 发布一个自带 `.so` 的程序，把 `.so` 挪到别处验证还能跑。

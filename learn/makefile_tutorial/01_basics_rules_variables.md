# 第 1 讲　Makefile 基础：规则、变量与自动推导

> 本讲目标：理解「为什么要自动化构建」，彻底弄懂一条规则的三个组成部分，掌握变量、自动变量、模式规则、伪目标，能独立为一个多文件 C 项目写出干净的 Makefile。
> 学完你能回答：`make` 凭什么决定要不要重新编译？Tab 和空格为什么不能混？`$@ $< $^` 分别是什么？`.PHONY` 不写会怎样？

---

## 1.1 为什么需要 make

一个 3 文件的 C 项目，手动编译：

```bash
gcc -c main.c -o main.o
gcc -c util.c -o util.o
gcc main.o util.o -o app
```

改了 `util.c`，你只需重编 `util.o` 再链接；改了 `util.h`，所有 include 它的 `.c` 都要重编。**人脑跟踪这个依赖关系，在 100 个文件时是不可能的。**

make 解决两件事：

1. **依赖管理**：谁依赖谁，写清楚后由工具自动推导重编顺序
2. **增量构建**：只重编真正过期的目标，10 万行项目改一行 3 秒编完

> make 不只会编 C。任何「输入文件 → 输出文件」的过程都能用：生成文档、压缩图片、部署前端、跑测试。

### make 的核心世界观

**一切都是文件，一切关系都是「目标 : 依赖」。** make 只比较文件的时间戳：只要任一依赖比目标新（或目标不存在），就执行命令。这就是全部原理，没有魔法。

---

## 1.2 一条规则的三个部分

```makefile
target: prerequisites
	recipe
```

- **target（目标）**：要生成的文件名，或动作名
- **prerequisites（依赖）**：生成目标所需要的文件
- **recipe（配方/命令）**：怎么生成，**每一行前面必须是一个真正的 Tab 字符**

```makefile
app: main.o util.o
	gcc main.o util.o -o app

main.o: main.c util.h
	gcc -c main.c -o main.o

util.o: util.c util.h
	gcc -c util.c -o util.o
```

运行：

```bash
make          # 默认执行第一个目标 app
make util.o   # 只构建指定目标
make -n       # 演习模式：只打印要执行的命令，非常有用的排错手段
make -B       # 无条件全部重编
```

### Tab 陷阱（新手第一大坑）

```makefile
app: main.o
    gcc main.o -o app     # ❌ 4 个空格，报错：missing separator
```

**必须是 Tab。** 更坑的是很多编辑器会把 Tab 自动转成空格。解决：

```bash
# 让 make 报错更明确
$(error 这里不能用空格)
```

VS Code 里对 Makefile 关闭 `editor.insertSpaces`，或用 `.editorconfig`：

```ini
[Makefile]
indent_style = tab
```

### 命令执行细节

- 每行命令在**独立的 shell** 里执行，所以 `cd subdir` 后下一行不在 subdir 里。要连写就用 `\` 接成一行：
```makefile
	cd build && cmake .. && make -j
```
- 命令前加 `@` 不回显命令本身
- 命令前加 `-` 忽略错误（失败了也继续）
- `make -k`：某个目标失败也继续编其他不依赖它的目标
- `make -j8`：8 个任务并行

---

## 1.3 变量：让 Makefile 可维护

### 定义与使用

```makefile
CC = gcc
CFLAGS = -Wall -Wextra -O2 -std=c17
OBJS = main.o util.o
TARGET = app

$(TARGET): $(OBJS)
	$(CC) $(OBJS) -o $(TARGET)
```

- 用 `$(CC)` 或 `${CC}` 取值
- **赋值有四种**，区别很重要：

| 写法 | 含义 |
|---|---|
| `=` | 递归展开，用时才求值（可能引用后面定义的变量） |
| `:=` | 立即展开，定义时就定死（推荐，行为可预测、更快） |
| `?=` | 只有未定义时才赋值（可被环境变量/命令行覆盖） |
| `+=` | 追加 |

```makefile
A = hello
B = $(A) world
A = hi
# B 是 "hi world"（递归）

X := hello
Y := $(X) world
X = hi
# Y 是 "hello world"（立即）
```

> **建议：默认用 `:=`。** 递归变量在变量多的时候会导致意外的递归展开甚至死循环。

### 覆盖变量

```bash
make CC=clang CFLAGS="-O0 -g"     # 命令行覆盖，优先级最高
export CFLAGS=-O3; make           # 环境变量（会被 Makefile 里的普通赋值覆盖，除非用 ?=）
```

### 内置变量（约定俗成）

| 变量 | 含义 | 默认值 |
|---|---|---|
| `CC` | C 编译器 | `cc` |
| `CXX` | C++ 编译器 | `g++` |
| `CFLAGS` | C 编译参数 | 空 |
| `CXXFLAGS` | C++ 编译参数 | 空 |
| `CPPFLAGS` | 预处理器参数（`-I -D`） | 空 |
| `LDFLAGS` | 链接器参数（`-L`） | 空 |
| `LDLIBS` | 链接的库（`-lm`） | 空 |
| `AR` | 归档工具 | `ar` |

用约定变量名，别人一眼就懂，而且能享受 make 的**内置隐式规则**

---

## 1.4 自动变量：写规则的「通配符」

| 变量 | 含义 |
|---|---|
| `$@` | 当前目标名 |
| `$<` | 第一个依赖 |
| `$^` | 所有依赖（去重） |
| `$+` | 所有依赖（保留重复） |
| `$?` | 比目标新的依赖 |
| `$*` | 模式匹配中 `%` 匹配到的那部分 |
| `$(@D)` / `$(@F)` | 目标的目录部分 / 文件名部分 |

用自动变量重写：

```makefile
app: main.o util.o
	$(CC) $^ -o $@

%.o: %.c util.h
	$(CC) $(CFLAGS) -c $< -o $@
```

好处：**改依赖列表时不用改命令**，规则变成通用的。

---

## 1.5 模式规则与隐式规则

### 模式规则

`%` 是通配符（类似 `*`），`$*` 取它匹配的内容：

```makefile
%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@
```

这条规则说：「任何 `x.o` 都可由 `x.c` 编出来」。make 会自动为所有 `.o` 套用它。

### 内置隐式规则

make 本来就内置了：

```makefile
%.o: %.c
	$(CC) $(CFLAGS) $(CPPFLAGS) -c $< -o $@
```

所以最简单的 Makefile 甚至可以只有：

```makefile
OBJS = main.o util.o
app: $(OBJS)
	$(CC) $^ -o $@
```

不加任何 `.o` 规则也能编——这是「隐式规则」在起作用。想看全部内置规则：`make -p`。

想禁用隐式规则（让构建更快更可预测）：`make -r`。

---

## 1.6 伪目标 .PHONY

```makefile
clean:
	rm -f app *.o
```

问题：如果目录里恰好有个叫 `clean` 的文件，make 会认为「目标已存在且无依赖，无需执行」，于是 `make clean` 什么都不做。

**解决：声明为伪目标。**

```makefile
.PHONY: all clean install test

all: app

clean:
	rm -f $(TARGET) $(OBJS)
```

伪目标的含义是「它不对应真实文件，每次都要执行」。常用伪目标名：`all`、`clean`、`install`、`test`、`format`、`run`。

---

## 1.7 条件判断与 include

```makefile
DEBUG ?= 0
ifeq ($(DEBUG),1)
    CFLAGS += -O0 -g -DDEBUG
else
    CFLAGS += -O2 -DNDEBUG
endif

ifeq ($(CC),gcc)
    CFLAGS += -fdiagnostics-color=always
endif
```

判断语法：`ifeq / ifneq / ifdef / ifndef`，配 `else`、`endif`。注意**判断不能缩进**（缩进会被当成命令）。

```makefile
-include config.mk
```

`-` 前缀表示文件不存在也不报错——常用于「可选的本地配置」。

---

## 1.8 一个完整的基础版 Makefile

```makefile
CC      := gcc
CFLAGS  := -Wall -Wextra -Wpedantic -std=c17 -O2
TARGET  := app
SRCS    := main.c util.c
OBJS    := $(SRCS:.c=.o)      # 替换后缀

.PHONY: all clean run
all: $(TARGET)

$(TARGET): $(OBJS)
	$(CC) $^ -o $@

%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@

run: all
	./$(TARGET)

clean:
	rm -f $(OBJS) $(TARGET)
```

`$(SRCS:.c=.o)` 是「替换引用」：`main.c util.c` → `main.o util.o`。

### 这个版本还缺什么

它**没有处理头文件依赖**——改了 `util.h`，`make` 不知道要重编 `main.o`。这是第 2 讲要补的第一件事（`-MMD -MP`）。

---

## 1.9 调试 Makefile 的技巧

```bash
make -n          # 只打印命令不执行（最常用）
make -d          # 打印依赖决策过程（信息爆炸，配合 grep）
make --trace     # 打印每条命令由哪条规则触发
make -p          # 打印全部变量与规则数据库
```

在 Makefile 里打印变量：

```makefile
$(info CC is $(CC))
$(warning 这里有个警告)
$(error 致命错误，停止)
```

> 注意 `$(info)` 在解析阶段执行，位置不同输出顺序不同。

---

## 1.10 常见错误清单

| 现象 | 原因 |
|---|---|
| `missing separator` | 用了空格而不是 Tab |
| 改了头文件却不重编 | 没写头文件依赖 |
| `make clean` 说已是最新 | 没写 `.PHONY` 且有同名文件 |
| `cd a && make` 无效 | 每行独立 shell，要用 `\` 连写或 `$(MAKE) -C a` |
| 变量取不到值 | 用了 `$A` 而不是 `$(A)`（`$A` 被解释为 `$A` = `$(A)` 只在单字符时成立，容易踩坑，一律写括号） |
| 规则里的 `$` 被吃掉 | 想在命令里传 shell 变量要写 `$$VAR` |
| 子目录递归慢且错 | 应该用 `$(MAKE)` 而不是 `make` |

`$$` 的用法示例：

```makefile
test:
	for f in *.c; do echo "$$f"; done
```

---

## 本讲要点回顾

1. make 靠**文件时间戳**决定重编，世界观是「目标 : 依赖 → 命令」
2. 配方的缩进必须是 **Tab**
3. 用 `:=` 立即赋值，用 `?=` 允许覆盖；善用 `CC/CFLAGS/LDFLAGS` 约定变量
4. `$@ $< $^ $? $*` 让规则通用化
5. `%.o: %.c` 模式规则 + 内置隐式规则能省掉大量重复
6. 不对应文件的目标一定要 `.PHONY`
7. `make -n` / `--trace` 是排错第一工具

## 课后练习

1. 为一个 5 文件的 C 项目写 Makefile，支持 `make`、`make clean`、`make run`。
2. 加一个 `DEBUG=1` 开关，命令行 `make DEBUG=1` 切换到 `-O0 -g`。
3. 故意把 Tab 换成空格，观察报错；再用 `make -n` 检查规则是否按预期展开。
4. 用 `$(shell git rev-parse --short HEAD)` 把 git 版本号通过 `-DGIT_HASH=\"...\"` 传进 C 代码并打印。

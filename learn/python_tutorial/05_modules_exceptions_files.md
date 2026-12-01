# 第 5 讲　异常、文件、模块：try / except / with / import 全解

> 本讲目标：彻底掌握 Python 的异常处理体系（这是你特别要求重点讲的部分），学会上下文管理器与模块导入机制。

---

## 5.1 为什么需要异常

看 C 怎么处理错误：

```c
FILE *f = fopen("x.txt", "r");
if (f == NULL) { /* 出错 */ }
int *p = malloc(100);
if (p == NULL) { /* 出错 */ }
```

**每个函数调用后都要查返回值**，忘了查就是隐患。而且像"除以零"这种错误 C 直接让程序崩溃。

Python 的思路：**出错时抛出异常（raise），由能处理的地方捕获（try/except）**。错误处理和正常逻辑分离，代码干净很多。

---

## 5.2 `try` / `except`：最核心的结构

```python
try:
    n = int(input("请输入数字："))
    print(10 / n)
except ValueError:
    print("这不是数字！")
except ZeroDivisionError:
    print("不能除以零！")
```

**执行流程**：

1. 先执行 try 块
2. 如果**没出错**：跳过所有 except
3. 如果**出错**：从第一条 except 往下匹配，找到第一个匹配的异常类型并执行
4. 没有任何 except 匹配 → 异常继续向外抛，最终打印 traceback 并终止程序

### 捕获异常对象（用 `as`）

```python
try:
    x = int("abc")
except ValueError as e:        # as 把异常对象绑定给变量 e
    print(f"出错了：{e}")       # invalid literal for int() with base 10: 'abc'
```

这里的 `as` 是关键字，作用就是"给异常起个名字"。它在 `import` 和 `with` 里也是同样的"起别名/绑定"含义。

### 一次捕获多种

```python
try:
    ...
except (ValueError, TypeError) as e:     # 元组形式
    print("数据问题", e)
```

### 异常继承树（重要的常识）

```
BaseException
 ├── SystemExit          (sys.exit())
 ├── KeyboardInterrupt   (Ctrl+C)
 └── Exception           ← 你该捕获的都是这一支
      ├── ValueError / TypeError / KeyError / IndexError
      ├── ZeroDivisionError / FileNotFoundError
      ├── RuntimeError / StopIteration
      └── ...
```

**三条铁律**：

```python
# ❌ 太宽泛：会连 Ctrl+C、内存错误都吞掉
try:
    ...
except:
    pass

# ❌ 同样太宽泛（Exception 几乎包含一切）
except Exception:
    pass

# ✅ 明确捕获你预期的异常
except (ValueError, ZeroDivisionError) as e:
    logger.error(e)
```

> **`except:` 和 `except BaseException` 几乎永远不该写**。吞掉所有异常 = 把 bug 藏起来，调试时你会痛不欲生。

---

## 5.3 `else` 与 `finally`

完整语法（五部分可以组合）：

```python
try:
    f = open("data.txt", encoding="utf-8")
    data = f.read()
except FileNotFoundError:
    print("文件不存在")
else:
    print("读取成功，长度：", len(data))   # 没异常时才执行
finally:
    print("无论如何都会执行")              # 清理工作
```

- `else`：**没出异常**才执行。把"成功后的逻辑"放这里，避免 try 块过长
- `finally`：**不管出不出异常都执行**，用来做清理（关文件、释放锁、断开连接）

**执行顺序的坑：finally 里的 return 会覆盖 try 里的 return**

```python
def f():
    try:
        return 1
    finally:
        return 2
print(f())      # 2！
```

所以：**finally 里永远不要写 return、break、continue。**

---

## 5.4 `raise`：主动抛异常

```python
def divide(a, b):
    if b == 0:
        raise ValueError("除数不能为零")     # 抛内置异常
    return a / b
```

**异常链（raise ... from）**：

```python
try:
    x = int("abc")
except ValueError as e:
    raise RuntimeError("配置解析失败") from e     # 保留原始原因
```

不加 `from` 时，在 except 里直接 `raise` 会重新抛出当前异常：

```python
try:
    risky()
except ValueError:
    print("记录日志")
    raise        # 原样继续抛出，保留原 traceback
```

---

## 5.5 `assert`：调试用的断言

```python
def sqrt(x):
    assert x >= 0, "x 必须非负"
    return x ** 0.5
```

失败时抛出 `AssertionError`。

**assert 和 raise 的区别**：

| | assert | raise |
|---|---|<!-- -->
| 用途 | 调试时检查"绝不可能发生"的假设 | 正式的错误处理 |
| 能被关闭 | ✅ `python -O` 时全部忽略 | ❌ 永远生效 |
| 该用于 | 内部不变量 | 用户输入、外部数据校验 |

**永远不要用 assert 校验用户输入**——别人用 `-O` 运行你的程序，校验就消失了。

---

## 5.6 自定义异常

```python
class MyAppError(Exception):
    """本项目所有异常的基类"""

class InsufficientBalance(MyAppError):
    def __init__(self, balance, need):
        self.balance, self.need = balance, need
        super().__init__(f"余额 {balance} 不足，需要 {need}")
```

**约定**：自定义异常继承 `Exception`（不是 BaseException），名字以 Error 结尾。

---

## 5.7 `with` 上下文管理器：资源的正确打开方式

没有 with 时：

```python
f = open("a.txt")
try:
    data = f.read()
finally:
    f.close()               # 必须手写关闭
```

用 with：

```python
with open("a.txt", encoding="utf-8") as f:     # as 把打开的文件绑给 f
    data = f.read()
# 离开缩进块，自动关闭（哪怕中间抛异常）
```

**原理：协议方法 `__enter__` 和 `__exit__`**

```python
class Timer:
    def __enter__(self):
        import time
        self.t = time.time()
        return self                     # 这个值绑给 as 后的变量
    def __exit__(self, exc_type, exc, tb):
        import time
        print(f"耗时 {time.time()-self.t:.3f}s")
        return False                    # False=异常继续传播；True=吞掉异常

with Timer():
    sum(range(10**7))
# 耗时 0.3xx s
```

用 `contextlib` 可以一行写出上下文管理器：

```python
from contextlib import contextmanager

@contextmanager
def tag(name):
    print(f"<{name}>")
    yield name                 # yield 之前是 __enter__，之后是 __exit__
    print(f"</{name}>")

with tag("h1") as t:
    print("标题")
```

---

## 5.8 文件读写全攻略

```python
# 读文本
with open("a.txt", "r", encoding="utf-8") as f:
    content = f.read()         # 整个读成字符串
with open("a.txt") as f:
    for line in f:             # 逐行读（大文件首选，不占内存）
        print(line.rstrip())

# 写文本（w 覆盖，a 追加）
with open("out.txt", "w", encoding="utf-8") as f:
    f.write("你好\n")
    print("用 print 也能写", file=f)

# 二进制（图片、压缩包、ctypes/struct 场景）
with open("a.bin", "rb") as f:
    head = f.read(4)                 # 读 4 字节
import struct
n = struct.unpack("<i", f.read(4))[0]   # 按 C 的 int 解析字节
```

模式速查：`r`读 `w`写(清空) `a`追加 `b`二进制 `+`读写 `x`新建（存在则失败）。

**路径操作用 pathlib（现代写法）**：

```python
from pathlib import Path
p = Path("data") / "a.txt"         # 跨平台拼路径
if p.exists():
    print(p.read_text(encoding="utf-8"))
for f in Path(".").glob("*.py"):    # 遍历 .py 文件
    print(f.name)
```

---

## 5.9 `import` / `from` / `as`：模块系统

### 六种导入写法

```python
import math                          # 导入模块，用 math.sqrt()
import math as m                     # as 起别名：m.sqrt()
from math import sqrt, pi            # 直接拿名字：sqrt(4)
from math import sqrt as 开方         # 起别名
from math import *                   # ⚠️ 全部导入，污染命名空间，不推荐
from .utils import helper            # 包内相对导入（点号表示当前包）
```

### 模块是什么

**一个 .py 文件就是一个模块；一个带 `__init__.py` 的文件夹就是一个包。**

```
myproj/
├── main.py
└── utils/
    ├── __init__.py      # 包标识，导入包时先执行它
    └── tools.py
```

```python
from utils.tools import helper
```

### 搜索路径

导入时 Python 按顺序查找：`sys.path` 列表（当前目录 → PYTHONPATH → 标准库 → site-packages）。

```python
import sys
print(sys.path)
```

### `if __name__ == "__main__"`

```python
# tools.py
def helper(): ...

print("tools 被导入了，name =", __name__)
if __name__ == "__main__":
    print("只有直接运行 tools.py 时才执行这里")
```

被 import 时 `__name__` 是模块名；直接运行时是 `"__main__"`。这是模块的"main 入口"。

### 循环导入问题

a 导入 b、b 又导入 a 会报错。解决方法：把导入挪进函数里、延迟导入，或重构抽公共模块。

---

## 本讲要点回顾

- `try` 包围可能出错的代码，`except 类型 as e` 精确捕获
- 别写裸 `except:`；只捕获预期的异常
- `else` 无异常时执行；`finally` 总执行，别在里面 return
- `raise` 主动抛，`raise ... from e` 保留异常链
- `assert` 是调试工具，`-O` 会关闭；用户输入校验用 raise
- `with` 自动管理资源，靠 `__enter__`/`__exit__`
- `open(..., encoding="utf-8")` 永远显式写编码
- `import`/`from`/`as` 的六种写法；`__name__` 区分导入与运行

---

## 课后练习

1. 写 `safe_divide(a,b)`，分别处理零除和类型错误，并给出不同提示。
2. 自定义 `AgeError`，年龄不在 0~150 时 raise。
3. 用 `__enter__/__exit__` 写一个 `FileBackup` 上下文管理器：进入时备份，退出时恢复。
4. 把一个工具函数拆成独立模块，在 main.py 中 import 并使用。
5. 用 pathlib 统计某目录下所有 .py 文件的总行数，跳过无法读取的文件。

---

**下一讲预告**：装饰器与生成器——`yield` 关键字深度解析，以及装饰器工厂的层层套娃。

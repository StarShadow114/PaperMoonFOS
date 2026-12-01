# 第 7 讲　高级语法：类型注解、match、async/await、元类与描述符

> 本讲目标：收尾 Python 剩余关键字 `async` / `await`，讲清现代 Python（3.10+）的核心高级特性。

---

## 7.1 类型注解（Type Hints）

Python 是动态类型，但大型项目没有类型提示会难以维护：

```python
def greet(name: str, age: int = 18) -> str:
    return f"我叫{name}，今年{age}岁"
```

**注解不影响运行**（只是 `__annotations__` 里的信息），但配合 mypy / pyright 静态检查，能在运行前抓出类型 bug：

```bash
$ pip install mypy
$ mypy app.py
error: Argument "age" has incompatible type "str"; expected "int"
```

### 常用类型写法

```python
from typing import Optional, Union, List, Dict, Tuple, Any, Callable

def f(
    a: int | None = None,                  # 3.10+：Optional[int]
    b: int | str = "",                     # 3.10+：Union[int, str]
    items: list[int] = [],                 # 3.9+ 内置泛型，不必写 List[int]
    m: dict[str, tuple[int, ...]] = {},
    cb: Callable[[int, int], str] | None = None,
) -> None: ...
```

`TypedDict` / `Protocol` / `Literal` 进阶：

```python
from typing import TypedDict, Protocol, Literal

class User(TypedDict):
    name: str
    age: int

class Drawable(Protocol):            # 结构化类型：有 draw() 就算数
    def draw(self) -> None: ...

def move(d: Literal["up", "down", "left", "right"]) -> str:
    return d
```

`Protocol` 是"静态鸭子类型"：不要求显式继承，只要方法签名对得上，mypy 就认。

---

## 7.2 `match` / `case`：结构模式匹配（3.10+）

它**不是** C 的 switch，而是"解构 + 匹配"：

```python
def http_status(code):
    match code:
        case 200 | 201 | 204:
            return "成功"
        case 404:
            return "未找到"
        case 500 | 502 | 503:
            return "服务器错误"
        case _:                      # _ 是通配符，等同 default
            return f"未知状态码 {code}"
```

### 匹配结构（switch 做不到的）

```python
def handle(event):
    match event:
        case {"type": "login", "user": str(u), "ip": ip}:
            print(f"用户 {u} 从 {ip} 登录")
        case {"type": "logout", "user": u}:
            print(f"{u} 退出")
        case [1, 2, *rest]:          # 序列解构，rest 收剩余
            print("以 1,2 开头，其余", rest)
        case Point(x=0, y=y):        # 类匹配（关键字形式）
            print(f"在 y 轴上，y={y}")
        case int(n) if n > 100:      # 类 + 守卫条件（guard）
            print("大于100的整数", n)
        case _:
            print("其他事件")
```

**`case _` 不绑定任何变量**（下划线是丢变量的约定），相当于 default。

---

## 7.3 `async` / `await`：协程并发（最后两个关键字）

### 为什么需要 async

普通函数是"跑到底"，生成器能暂停。`async` 让函数**在等待 IO 时暂停**，把 CPU 让给别人，实现单线程高并发（爬虫、Web 服务、WebSocket）。

```python
import asyncio

async def say_after(delay, what):
    await asyncio.sleep(delay)       # 等待时不阻塞线程
    print(what)

async def main():
    await asyncio.gather(            # 并发跑三个协程
        say_after(1, "你好"),
        say_after(1, "Python"),
        say_after(1, "世界"),
    )
    # 总耗时约 1 秒，而不是 3 秒

asyncio.run(main())
```

**规则**：

- `async def` 定义协程函数，调用它**不会执行**，而是返回协程对象
- `await` 只能在 `async def` 里面用，后面跟"可等待对象"（协程、Task、Future）
- `await` 的含义：等这个 IO 完成，期间把控制权交回事件循环

### 对比多线程

| | 线程 | async |
|---|---|---|
| 切换 | 系统抢占 | 主动 await |
| 数量 | 上千就吃力 | 上万轻松 |
| 适合 | 阻塞库、CPU 外 | 网络 IO、大量连接 |

### 异步上下文与迭代

```python
async with aiohttp.ClientSession() as session:    # __aenter__/__aexit__
    async for line in resp.content:               # __aiter__/__anext__
        ...
```

### 常见坑

```python
async def bad():
    await asyncio.sleep(1)
    return 1

# ❌ 忘了 await：什么都不会发生，还会 RuntimeWarning
bad()
# ✅
r = await bad()
```

> **CPU 密集任务不适合 asyncio**，要用 `multiprocessing` 或 `concurrent.futures.ProcessPoolExecutor`（受 GIL 限制，见《C/CPP 与蟒蛇的合作》）。

---

## 7.4 描述符（Descriptor）：property 的底层

实现了 `__get__` / `__set__` / `__delete__` 任一方法的类就是描述符：

```python
class Positive:
    def __set_name__(self, owner, name):   # Python 3.6+，自动拿到属性名
        self.name = name
    def __get__(self, obj, objtype=None):
        return obj.__dict__[self.name]
    def __set__(self, obj, value):
        if value <= 0:
            raise ValueError(f"{self.name} 必须为正")
        obj.__dict__[self.name] = value

class Order:
    price = Positive()      # 描述符实例必须是【类属性】
    count = Positive()

o = Order()
o.price = 10
# o.price = -1             # ValueError: price 必须为正
```

`@property`、类方法、静态方法、`super()` 全都是描述符的应用。**ORM 框架（如 Django）的字段就靠它。**

查找优先级：数据描述符 > 实例 `__dict__` > 非数据描述符 > 类属性。

---

## 7.5 元类（Metaclass）：类的类

```python
print(type(42))          # <class 'int'>
print(type(int))         # <class 'type'>  ← 元类
class A: pass
print(type(A))           # <class 'type'>
```

一句话：**type 造类，类造对象。**

类定义执行流程：读类体 → 收集命名空间 → 调元类（`type` 是默认元类）创建类对象。用 `metaclass=` 可插手这个过程：

```python
class UpperMeta(type):
    def __new__(mcls, name, bases, ns):
        upper = {k.upper(): v for k, v in ns.items() if not k.startswith("__")}
        return super().__new__(mcls, name, bases, upper)

class Foo(metaclass=UpperMeta):
    hello = "world"

print(Foo.HELLO)         # world，属性名被自动大写了
print(hasattr(Foo, "hello"))   # False
```

**元类的常见用途**：自动注册子类（插件系统）、ORM 模型元类、强制接口规范。日常业务代码 99% 用不到，但读框架源码时必须懂。

`__init_subclass__` 是元类的轻量替代（3.6+）：

```python
class Plugin:
    registry = {}
    def __init_subclass__(cls, **kw):
        super().__init_subclass__(**kw)
        Plugin.registry[cls.__name__] = cls
```

---

## 7.6 其他现代特性速览

### 海象运算符 `:=`（3.8，赋值表达式）

```python
if (n := len(items)) > 10:
    print(f"太长了，{n} 个元素")
```

### 位置限定参数 `/` 与关键字限定 `*`

```python
def f(a, b, /, c, *, d): ...
# a、b 只能按位置传；c 随便；d 必须按关键字传
f(1, 2, 3, d=4)      # ✅
# f(a=1, b=2, c=3, d=4)   ❌
```

### f-string 调试（3.8+）与 `=`

```python
x = 10
print(f"{x=}")        # x=10
```

### 异常组（3.11，`except*`）

```python
try:
    ...
except* ValueError as eg:
    print("多个 ValueError", eg.exceptions)
```

### 弱引用与 `__slots__`

见第 4 讲；大内存对象用 `weakref` 可避免循环引用。

---

## 7.7 35 个关键字最终对照表

至此，Python 的全部关键字都已讲过：

| 关键字 | 含义 | 讲次 |
|---|---|---|
| `False` `True` `None` | 字面量 | 1 |
| `and` `or` `not` | 逻辑（返回值） | 1 |
| `is` `in` | 身份 / 成员 | 1、2 |
| `if` `elif` `else` | 分支 | 3 |
| `for` `while` `break` `continue` `pass` | 循环 | 3 |
| `def` `return` `lambda` `global` `nonlocal` | 函数与作用域 | 3 |
| `class` | 类 | 4 |
| `try` `except` `finally` `raise` `assert` | 异常 | 5 |
| `with` | 上下文管理 | 5 |
| `import` `from` `as` | 模块 | 5 |
| `yield` | 生成器 | 6 |
| `async` `await` | 协程 | 7 |

（`del` 见第 2 讲；`match`/`case` 是 3.10 起的"软关键字"，见本讲）

---

## 本讲要点回顾

- 类型注解 + mypy = 动态语言的静态安全感
- `match/case` 能解构字典、序列、对象，还能加守卫
- `async/await` 单线程高并发，只适合 IO 密集
- 描述符是 property/ORM 的底层机制
- 元类是"造类的东西"，框架级工具
- `:=`、`/`、异常组都是现代 Python 的语法糖

---

## 课后练习

1. 用 typing 注解一个函数 `def topn(items, n) -> list[tuple[str,int]]`。
2. 用 `match` 写一个简易计算器，匹配 `("+", a, b)` 这样的元组。
3. 用 asyncio 并发抓取 10 个网页（aiohttp），统计总耗时。
4. 写一个 `RangeValidator` 描述符，限制数值在 min~max 之间。
5. 用元类自动把所有子类注册进一个字典，实现插件系统。

---

## 🎓 总结

从 `print("Hello")` 到元类协程，你已经走完了 Python 的全貌。Python 的哲学写在 `import this` 里：

> **优美胜过丑陋，明确胜过隐晦，简单胜过复杂。**

下一步：读《C/CPP 与蟒蛇的合作》，让 Python 的"快"和 C/C++ 的"快"真正结合。

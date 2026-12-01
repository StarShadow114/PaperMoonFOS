# 第 6 讲　装饰器与生成器：`yield` 与闭包的魔法

> 本讲目标：理解闭包、写出带参装饰器，掌握生成器、迭代协议与 itertools。

---

## 6.1 闭包：装饰器的地基

第 3 讲说过函数是"一等对象"。函数里还能定义函数，并且内层函数能**记住**外层变量：

```python
def make_multiplier(n):
    def inner(x):
        return x * n        # n 是外层变量，被 inner "记住"
    return inner

times3 = make_multiplier(3)
print(times3(10))           # 30
```

`make_multiplier` 都返回很久了，`n=3` 却还活着——这就是闭包。对比 C：要用函数指针 + 全局变量才能勉强模拟。

---

## 6.2 装饰器：不改原函数的增强

### 最简装饰器

```python
def log(func):
    def wrapper():
        print(f"→ 开始 {func.__name__}")
        func()
        print(f"← 结束 {func.__name__}")
    return wrapper

def hello():
    print("Hello")

hello = log(hello)          # 手动装饰
hello()
```

Python 提供 `@` 语法糖：

```python
@log                        # 等价于 hello = log(hello)
def hello():
    print("Hello")
```

### 通用装饰器（保留参数与签名）

```python
import functools

def log(func):
    @functools.wraps(func)              # 保留原函数名和 doc
    def wrapper(*args, **kwargs):
        print(f"{func.__name__} args={args}")
        result = func(*args, **kwargs)  # 调原函数
        print(f"{func.__name__} → {result}")
        return result
    return wrapper

@log
def add(a, b):
    return a + b

add(3, 5)
```

不加 `functools.wraps` 的话 `add.__name__` 会变成 `wrapper`，影响调试和框架反射。

### 带参数的装饰器（三层套娃）

原理：`@retry(3)` 先**调用** `retry(3)`，得到一个装饰器，再去装饰函数。

```python
def retry(times):                       # 第1层：收装饰器参数
    def decorator(func):                # 第2层：收函数
        @functools.wraps(func)
        def wrapper(*a, **kw):          # 第3层：收函数调用参数
            for i in range(times):
                try:
                    return func(*a, **kw)
                except Exception as e:
                    print(f"第{i+1}次失败: {e}")
            raise RuntimeError(f"重试{times}次仍失败")
        return wrapper
    return decorator

@retry(3)
def fetch(url):
    import random
    if random.random() < 0.7:
        raise ConnectionError("网络抖动")
    return "OK"
```

### 常用内置装饰器

| 装饰器 | 作用 |
|---|---|
| `@staticmethod` / `@classmethod` | 第 4 讲已讲 |
| `@property` | 属性化访问 |
| `@functools.lru_cache` | 缓存结果（斐波那契秒算） |
| `@functools.singledispatch` | 单分派泛型函数 |
| `@dataclass` | 自动生成数据类方法 |

```python
@lru_cache(maxsize=None)
def fib(n):
    return n if n < 2 else fib(n-1) + fib(n-2)
print(fib(100))       # 无缓存时 fib(40) 就要等几秒
```

### 装饰器叠放（执行顺序：从下往上）

```python
@a
@b
def f(): ...
# f = a(b(f))  先 b 再 a
```

---

## 6.3 迭代器协议：`iter` 与 `next`

`for x in obj` 背后的机制：

```python
nums = [1, 2, 3]
it = iter(nums)            # 调 __iter__ 拿迭代器
print(next(it))            # 1，调 __next__
print(next(it))            # 2
# 元素耗尽后 next(it) 抛 StopIteration（这个异常是 for 循环停止的信号）
```

手写迭代器（如_RANGE 的复刻）：

```python
class MyRange:
    def __init__(self, n):
        self.n, self.i = n, 0
    def __iter__(self):
        return self
    def __next__(self):
        if self.i >= self.n:
            raise StopIteration
        self.i += 1
        return self.i - 1

for x in MyRange(3):
    print(x)               # 0 1 2
```

---

## 6.4 `yield`：生成器（本讲核心关键字）

手写迭代器要维护状态，很麻烦。`yield` 让函数**自动**变成迭代器：

```python
def my_range(n):
    i = 0
    while i < n:
        yield i            # 返回一个值并"冻住"函数状态
        i += 1

for x in my_range(5):
    print(x)
```

**`yield` 与 `return` 的区别**：

- `return`：返回结果，函数销毁，局部变量全没
- `yield`：返回一个值，函数**暂停**在这里，下次 next() 从暂停处继续

执行过程拆解：

```python
g = my_range(3)      # 调用函数不执行任何代码，只创建生成器对象
next(g)             # 跑到第一个 yield，返回 0，停住
next(g)             # 从停住处继续，返回 1
next(g)             # 2
next(g)             # StopIteration
```

### 生成器的巨大优势：惰性求值，省内存

```python
def read_big(path):
    with open(path, encoding="utf-8") as f:
        for line in f:
            yield line.rstrip()

# 10GB 日志也能一行行处理，内存只占一行
for line in read_big("huge.log"):
    if "ERROR" in line:
        print(line)
```

如果写成 `return lines` 列表，10GB 文件直接把内存撑爆。

### `yield from`：委托子生成器

```python
def chain(*iters):
    for it in iters:
        yield from it      # 把 it 的元素一个个 yield 出来

print(list(chain([1,2], "ab")))   # [1, 2, 'a', 'b']
```

### 生成器的高级用法：`send` / `throw` / `close`

```python
def echo():
    while True:
        v = yield          # 能接收 send 传进来的值
        print("收到", v)

g = echo()
next(g)                    # 必须先启动到第一个 yield
g.send("hello")            # 收到 hello
g.close()                  # 关闭生成器
```

> 协程最早就是这么演化来的：`yield` → `yield from` → `async/await`（第 7 讲）。

---

## 6.5 生成器表达式与 itertools

```python
squares = (x**2 for x in range(10))     # 生成器表达式：圆括号，惰性
print(sum(x**2 for x in range(10)))     # 函数调用里可省一层括号
```

和列表推导的区别：`[]` 立刻算出全部（占内存）；`()` 用多少算多少。

```python
import itertools

list(itertools.count(1, 2)[:0]) if False else None
print(list(itertools.islice(itertools.count(1, 2), 5)))   # [1,3,5,7,9]
print(list(itertools.chain([1,2],[3])))                   # [1,2,3]
print(list(itertools.permutations("ABC", 2)))             # 全排列
print([k for k,g in itertools.groupby([1,1,2,2,2])])      # [1,2]
```

---

## 本讲要点回顾

- 闭包让内层函数记住外层变量
- `@deco` 等价于 `f = deco(f)`；`functools.wraps` 保留元信息
- 带参装饰器是三层函数；多个装饰器从下往上套
- `iter`/`next` 是 for 循环背后的协议，耗尽抛 StopIteration
- `yield` 暂停并记住状态；生成器惰性求值，超省内存
- `yield from` 委托子生成器；`send` 可双向通信
- `lru_cache` 是性价比最高的内置装饰器

---

## 课后练习

1. 写 `@timer` 装饰器打印函数耗时。
2. 写 `@retry(times=3, delay=1)` 带参重试装饰器。
3. 用生成器写 `fib_gen()`，可无限产出斐波那契数。
4. 用生成器逐行读取文件，统计含 "TODO" 的行数。
5. 对比 `[x**2 for x in range(10**7)]` 与 `(x**2 ...)` 的内存占用（`sys.getsizeof`）。

---

**下一讲预告**：Python 高级语法——类型注解、match 模式匹配、`async/await` 协程、元类、描述符、槽位，把剩下的关键字全部收尾。

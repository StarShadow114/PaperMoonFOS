# 第 4 讲　面向对象：`class` 关键字全解

> 本讲目标：吃透 `class`，理解 self、魔术方法、继承链、super()、多态、property 与抽象基类，并把 `isinstance`/`issubclass` 讲清楚。

---

## 4.1 为什么需要类

假如要管理 100 个学生，每人有姓名、成绩，还要算等级。只用字典：

```python
s1 = {"name": "Alice", "score": 95}
```

问题：数据和处理数据的函数散落各处，没有约束，容易写错键名。

**类 = 把数据（属性）和操作数据的函数（方法）打包成一个新类型。**

---

## 4.2 定义第一个类

```python
class Student:
    """学生类"""

    school = "第一中学"          # 类属性：所有实例共享

    def __init__(self, name, score):   # 构造方法
        self.name = name               # 实例属性：每个对象独有
        self.score = score

    def grade(self):                   # 实例方法
        if self.score >= 90: return "A"
        elif self.score >= 80: return "B"
        else: return "C"

    def __str__(self):                 # 魔术方法：print 时调用
        return f"{self.name}（{self.score}分，{self.grade()}等）"
```

使用：

```python
s = Student("Alice", 95)
print(s)                  # Alice（95分，A等）
print(s.name, s.grade())  # Alice A
print(Student.school)     # 第一中学
```

**逐行拆解**：

- `class Student:` 定义一个类。按惯例类名用大驼峰
- `__init__` 不是"构造函数"本身，而是对象创建**之后**的初始化方法；第一个参数 `self` 就是对象自己
- `self.name = name` 把参数绑到对象上，之后用 `s.name` 访问
- `__str__` 决定 `print(s)` 显示什么；没有它你会看到 `<Student object at 0x...>`

> **`self` 是什么？** 调用 `s.grade()` 实际上等价于 `Student.grade(s)`。self 就是那个被自动传入的 `s`。它名字不必须是 self，但这是铁律级惯例，别改。

---

## 4.3 魔术方法（dunder methods）

前后各两个下划线的方法叫"魔术方法"，是 Python 运算符重载的机制。

### 表示类

```python
def __repr__(self):       # 面向开发者，调试显示；str 不存在时的兜底
    return f"Student({self.name!r}, {self.score})"
```

口诀：`__str__` 给人看，`__repr__` 给程序员看（尽量能被 eval 还原）。

### 运算符重载

```python
class Vector:
    def __init__(self, x, y):
        self.x, self.y = x, y
    def __add__(self, other):          # v1 + v2
        return Vector(self.x + other.x, self.y + other.y)
    def __mul__(self, k):              # v * 3
        return Vector(self.x * k, self.y * k)
    def __len__(self):                 # len(v)
        return 2
    def __eq__(self, other):           # v1 == v2
        return self.x == other.x and self.y == other.y
    def __lt__(self, other):           # v1 < v2，排序用
        return self.x**2+self.y**2 < other.x**2+other.y**2
    def __str__(self):
        return f"({self.x}, {self.y})"

print(Vector(1,2) + Vector(3,4))       # (4, 6)
```

常用魔术方法速查：

| 分组 | 方法 |
|---|---|
| 创建/销毁 | `__new__` `__init__` `__del__` |
| 比较 | `__eq__` `__ne__` `__lt__` `__gt__` `__le__` `__ge__` |
| 算术 | `__add__` `__sub__` `__mul__` `__truediv__` |
| 容器 | `__len__` `__getitem__` `__setitem__` `__contains__` `__iter__` |
| 可调用 | `__call__`（对象能像函数一样调用） |

`__getitem__` 让对象支持下标：

```python
class Queue:
    def __init__(self): self.items = []
    def __getitem__(self, i): return self.items[i]
    def __len__(self): return len(self.items)
```

---

## 4.4 三种方法：实例 / 类 / 静态

```python
class Demo:
    def inst(self): ...            # 实例方法，自动收 self
    @classmethod
    def cls_m(cls): ...            # 类方法，自动收 cls
    @staticmethod
    def sta(): ...                 # 静态方法，不自动收任何东西
```

**类方法的典型用途：工厂方法（多种构造方式）**

```python
class Date:
    def __init__(self, y, m, d):
        self.y, self.m, self.d = y, m, d
    @classmethod
    def from_str(cls, s):          # Date.from_str("2026-12-01")
        y, m, d = map(int, s.split("-"))
        return cls(y, m, d)        # cls 而不是 Date，子类调用也成立
    @staticmethod
    def is_leap(y):
        return y % 4 == 0 and y % 100 != 0 or y % 400 == 0
```

---

## 4.5 property：受控的属性访问

对比 Java/C++ 的 getter/setter，Python 用 `@property` 更优雅：

```python
class Circle:
    def __init__(self, r):
        self.r = r                 # 走 setter

    @property
    def r(self):                   # getter
        return self._r

    @r.setter
    def r(self, v):                # setter：带校验
        if v <= 0:
            raise ValueError("半径必须为正数")
        self._r = v

    @property
    def area(self):                # 只读属性
        return 3.14159 * self._r ** 2

c = Circle(3)
print(c.area)      # 28.27，像属性一样访问，不用写 c.area()
# c.r = -1         # ValueError
```

**核心价值**：外部代码一直用 `c.r` 的语法，内部却能在读写时插入校验、计算、日志；以后把属性改成计算逻辑，调用方无感知。

---

## 4.6 继承：`class Dog(Animal):`

```python
class Animal:
    def __init__(self, name):
        self.name = name
    def speak(self):
        raise NotImplementedError("子类必须实现")   # 类似纯虚

class Dog(Animal):
    def __init__(self, name, breed):
        super().__init__(name)     # 调用父类构造
        self.breed = breed
    def speak(self):               # 重写（override）
        return f"{self.name}：汪汪！"

class Cat(Animal):
    def speak(self):
        return f"{self.name}：喵～"
```

**多态**：同一个接口，不同行为。

```python
def animal_speak(a: Animal):
    print(a.speak())               # 不管什么动物，都能叫

for a in [Dog("旺财","柴犬"), Cat("汤姆")]:
    animal_speak(a)
```

这就是"鸭子类型"：**不看你是谁，只看你会不会叫**。

### `super()` 的原理：MRO

Python 支持多继承，方法查找顺序由 **MRO（方法解析顺序）** 决定，使用 C3 线性化算法：

```python
class A: def f(self): print("A")
class B(A): def f(self): super().f(); print("B")
class C(A): def f(self): super().f(); print("C")
class D(B, C): pass

print(D.mro())      # [D, B, C, A, object]
D().f()             # A C B
```

`super()` 不是"调用父类"，而是"按 MRO 调用下一个类"。多继承中的 `super()` 让"菱形继承"的每一环都只执行一次（协作式多重继承）。

---

## 4.7 抽象基类（abc）

想强制子类实现某些方法，用 `ABC` + `@abstractmethod`：

```python
from abc import ABC, abstractmethod

class Shape(ABC):
    @abstractmethod
    def area(self): ...
    @abstractmethod
    def perimeter(self): ...

class Rect(Shape):
    def __init__(self, w, h): self.w, self.h = w, h
    def area(self): return self.w * self.h
    def perimeter(self): return 2*(self.w+self.h)

# s = Shape()          # ❌ TypeError：不能实例化抽象类
```

---

## 4.8 类型相关的关键字与函数：`isinstance` / `issubclass`

```python
print(isinstance(Dog("d","b"), Dog))        # True
print(isinstance(Dog("d","b"), Animal))     # True，子类也算
print(issubclass(Dog, Animal))              # True
print(isinstance(3, int))                   # True
print(isinstance(True, int))                # True！bool 是 int 子类（历史包袱）
```

**为什么用 `isinstance(x, A)` 而不是 `type(x) == A`**：前者认子类，后者不认。做类型判断几乎总该用 isinstance。

**`__slots__`：省内存**

```python
class Point:
    __slots__ = ("x", "y")      # 只允许这两个属性，且不再有 __dict__
    def __init__(self, x, y): self.x, self.y = x, y
```

百万级对象时可省一大半内存；副作用是不能动态加属性。

---

## 4.9 数据类 dataclass：现代写法

Python 3.7+ 写"纯数据容器"不用再手写 `__init__`：

```python
from dataclasses import dataclass, field

@dataclass(order=True)              # order=True 自动生成比较方法
class Student:
    name: str
    score: int = 0
    tags: list = field(default_factory=list)   # 可变默认值正确写法

s = Student("Alice", 95)
print(s)                            # Student(name='Alice', score=95)
```

`@dataclass` 自动生成 `__init__`、`__repr__`、`__eq__` 等，相当于 C++ 的结构体 + 一堆默认函数，但省掉全部样板代码。

---

## 本讲要点回顾

- `class` 定义类；`__init__` 初始化，`self` 是对象自身
- 魔术方法让自定义对象支持 `print`/`+`/`len`/下标等
- `@classmethod` 做工厂，`@staticmethod` 放工具函数
- `@property` 把方法变属性，读写可控
- `super()` 按 MRO 走下一个类，不是简单"父类"
- `abc` 模块定义接口，`isinstance` 做类型判断
- `__slots__` 省内存，`@dataclass` 省样板

---

## 课后练习

1. 写 `BankAccount` 类，余额用 property 保护，不允许透支。
2. 实现 `Fraction(a,b)` 分数类，支持 `+ - * ==` 和 `__str__`。
3. 用 abc 写 `Shape` 抽象基类，派生 `Circle`/`Rect`，放入列表统一求总面积。
4. 写出 `class A`/`B(A)`/`C(A)`/`D(B,C)` 的 MRO 并解释输出。
5. 用 `@dataclass` 重写第 3 讲的学生管理程序。

---

**下一讲预告**：模块、异常处理与文件——把 `import` / `from` / `as` / `try` / `except` / `finally` / `raise` / `assert` / `with` 九个关键字一次讲透。

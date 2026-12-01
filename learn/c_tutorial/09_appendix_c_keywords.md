# 第 9 讲　附录：C 语言全部关键字速查

> C17 共 44 个关键字。本讲逐个给出「一句话解释 + 最小例子」，用于查漏补缺。

## 数据类型类
- `char / int / short / long / signed / unsigned / float / double`：基本类型及其修饰，如 `unsigned long long x;`
- `_Bool`：布尔（`stdbool.h` 里的 `bool` 是它的别名）
- `_Complex / _Imaginary`：复数
- `void`：无类型。三种用法：函数无返回值 `void f()`、无参数 `int f(void)`、通用指针 `void *p`
- `struct / union / enum`：结构体（各字段各有地址）、联合体（所有字段共用同一块内存）、枚举（命名整数）
- `typedef`：给类型起别名 `typedef unsigned char u8;`

## 控制流类
- `if / else / switch / case / default`：分支
- `for / while / do`：循环
- `break / continue / goto / return`：跳转
```c
for (int i = 0; i < 10; i++) { if (i == 3) continue; if (i == 8) break; }
```

## 存储期与作用域类
- `auto`：C 里几乎无用（局部变量默认就是 auto），**与 C++11 的 auto 完全不同**
- `register`：建议放寄存器（编译器早已自动优化，基本废弃）
- `static`：函数内=持久变量；文件内=仅限本文件
- `extern`：声明在别处定义的变量/函数
- `const`：只读（不是常量！`const int *p` 与 `int * const p` 见第 7 讲）
- `volatile`：每次都从内存重读，用于硬件寄存器、信号处理
- `_Atomic`（C11）：原子操作，多线程无锁
- `_Thread_local`（C11）：每个线程一份副本
- `restrict`：承诺指针不重叠，帮编译器优化 `void cp(int *restrict dst, int *restrict src)`

## 其他
- `sizeof`：算字节数（是运算符，不是函数）
- `inline`：建议内联展开，消除函数调用开销

## 课后练习
把每个关键字写一个 3 行以内的小例子，编译运行一遍。

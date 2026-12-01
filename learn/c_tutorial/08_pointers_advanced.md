# 第 8 讲　指针进阶与动态内存：C 语言真正的力量

> 本讲目标：掌握 malloc/free 堆内存管理，理解多级指针、指针数组与数组指针的区别，学会用指针操作字符串和结构体，并认识内存泄漏这个头号杀手。

---

## 8.1 内存四区：先搞清东西都放在哪

一个运行中的 C 程序，内存大致分四块：

```
┌─────────────┐  高地址
│   栈 stack  │  局部变量、函数参数、返回地址（自动管理）
│     ↓       │
│     ↑       │
│   堆 heap   │  malloc 申请的空间（手动管理）
├─────────────┤
│  全局/静态区 │ 全局变量、static 变量
├─────────────┤
│  代码/常量区 │ 程序指令、字符串字面量（只读）
└─────────────┘  低地址
```

| 区域 | 放什么 | 谁管生命周期 | 大小 |
|---|---|---|---|
| 栈 | 局部变量 | 编译器自动 | 小（几 MB） |
| 堆 | malloc 的内存 | **程序员手动** | 大（GB 级） |
| 全局区 | 全局/static | 程序全程 | 固定 |
| 常量区 | `"abc"` 等 | 程序全程 | 只读 |

这个表解释了三件事：

1. 为什么第 7 讲返回局部变量地址是错的（栈上东西函数结束就没了）
2. 为什么需要堆（栈太小、且无法跨函数存活）
3. 为什么 `char *s = "abc"; s[0]='x';` 会崩溃（常量区只读）

---

## 8.2 malloc / calloc / realloc / free

### malloc：申请一块堆内存

```c
#include <stdlib.h>
int main(void)
{
    int n = 5;
    int *a = (int *)malloc(n * sizeof(int));   // 申请 5 个 int 的空间

    if (a == NULL) {          // 必须检查！申请可能失败
        printf("内存分配失败\n");
        return 1;
    }

    for (int i = 0; i < n; i++) a[i] = i * 10;
    for (int i = 0; i < n; i++) printf("%d ", a[i]);

    free(a);                  // 用完必须释放
    a = NULL;                 // 好习惯：释放后把指针置空
    return 0;
}
```

**malloc 的三个铁律**：

1. 参数是**字节数**，所以写 `n * sizeof(类型)`，不要写 `malloc(20)` 这种魔法数字
2. 返回 `void *`，C 里可以不转型，但 **C++ 必须转**，写上更通用
3. 申请的内存**内容随机**，要初始化用 `calloc` 或手动清零

### calloc：申请并清零

```c
int *a = (int *)calloc(5, sizeof(int));   // 5 个元素，全部初始化为 0
```

### realloc：扩容

```c
a = (int *)realloc(a, 10 * sizeof(int));   // 扩到 10 个 int
```

> 正确用法是先用临时变量接，防止失败时把原指针弄丢：
> ```c
> int *tmp = (int *)realloc(a, new_size);
> if (tmp) a = tmp; else free(a);
> ```

### free：释放——以及三条禁令

```c
free(a);
```

- **不能重复 free**（double free → 崩溃/安全漏洞）
- **不能 free 非堆内存**（比如局部变量的地址）
- **free 后不能再访问**（悬空指针）

```c
int x = 5;
free(&x);        // ❌ 灾难
free(a);
free(a);         // ❌ double free
printf("%d", a[0]);  // ❌ use-after-free
```

### 内存泄漏

```c
while (1) {
    int *p = malloc(1024);     // 每次都申请，从不 free
}                              // 内存会被吃光，程序被系统杀死
```

长跑的服务器程序有泄漏就是致命 bug。用 Valgrind 或 AddressSanitizer 检测：

```bash
gcc -fsanitize=address -g leak.c && ./a.out
# LeakSanitizer: detected memory leaks
```

---

## 8.3 多级指针：int **p 到底是什么

指针也是变量，它也有地址。那么"指向指针的指针"就出现了。

```c
int a = 10;
int *p = &a;        // p 指向 a
int **pp = &p;      // pp 指向 p
```

```
pp (0x300) ──→ p (0x200) ──→ a (0x100) = 10
```

```c
printf("%d\n", **pp);    // 10，两次解引用
```

**什么时候真的需要它？**

**场景：在函数里修改一个指针本身**

```c
#include <stdio.h>
#include <stdlib.h>

/* 在函数内分配内存，让外面的 p 拿到地址 */
void alloc_int(int **p, int val)
{
    *p = (int *)malloc(sizeof(int));   // 修改的是 main 里的指针
    **p = val;
}

int main(void)
{
    int *p = NULL;
    alloc_int(&p, 42);
    printf("%d\n", *p);    // 42
    free(p);
    return 0;
}
```

如果只传 `int *p`，函数改的只是副本——和第 6 讲 swap 的道理完全一样。**想改什么，就传什么的地址；想改指针，就传指针的地址。**

另一个经典场景：`main(int argc, char **argv)`。`argv` 是 `char **`——一个"字符串数组"，也就是"指向 char 指针的指针"。

---

## 8.4 指针数组 vs 数组指针（最容易混的一题）

靠**运算符优先级**来读，括号优先：

```c
int *p[10];        // 指针数组：数组，10 个元素，每个是 int*
int (*p)[10];      // 数组指针：指针，指向"长度为10的 int 数组"
```

### 指针数组：一排字符串

```c
char *names[] = {"Alice", "Bob", "Charlie"};
for (int i = 0; i < 3; i++) printf("%s\n", names[i]);
```

这就是 `argv` 的结构。

### 数组指针：操作二维数组的正确姿势

```c
int m[3][4] = {...};
int (*p)[4] = m;         // p 指向"含 4 个 int 的数组"
printf("%d\n", p[1][2]); // 访问第 1 行第 2 列
p++;                     // 前进一整行（4*4=16 字节）
```

传二维数组给函数时，这个写法是刚需：

```c
void print_matrix(int (*m)[4], int rows)   // 列数写死在类型里
{
    for (int i = 0; i < rows; i++)
        for (int j = 0; j < 4; j++)
            printf("%d ", m[i][j]);
}
```

---

## 8.5 结构体与指针

```c
struct Student {
    int id;
    char name[20];
    double score;
};

int main(void)
{
    struct Student s = {1, "张三", 95.5};
    struct Student *p = &s;

    printf("%d\n", (*p).id);      // 写法一：先解引用
    printf("%d\n", p->id);        // 写法二：箭头运算符（推荐）
    p->score = 99.0;              // 通过指针改结构体成员
    return 0;
}
```

`p->member` 完全等价于 `(*p).member`。**只要 p 是指针，就用 `->`。**

### 结构体传参：一定要传指针

```c
/* 好：只复制 8 字节地址 */
void print_stu(const struct Student *s)
{
    printf("%d %s %.1f\n", s->id, s->name, s->score);
}

/* 差：整个结构体复制一遍，浪费且改不动外面 */
void bad_print(struct Student s) { ... }
```

### typedef 让代码变干净

```c
typedef struct Student {
    int id;
    char name[20];
} Student;                 // 现在可以直接写 Student s;

Student s = {1, "李四", 88};
Student *p = &s;
```

这是 Linux 内核和几乎所有 C 项目的通行写法。

---

## 8.6 字符串与指针：两种定义方式的本质区别

```c
char s1[] = "hello";        // 在【栈/可写区】创建数组副本，可以改
char *s2  = "hello";        // s2 指向【常量区】，不可改

s1[0] = 'H';                // ✅ 合法
// s2[0] = 'H';             // ❌ 段错误！
```

这是 C 里最隐蔽的坑之一。**记住：要修改字符串，就用字符数组。**

### 指针版字符串函数（标准库风格）

```c
char *my_strcpy(char *dest, const char *src)
{
    char *ret = dest;                  // 保存起始地址用于返回
    while ((*dest++ = *src++) != '\0') // 边拷贝边前进
        ;
    return ret;                        // 返回 dest，支持链式调用
}
```

返回值是原 dest 指针，所以能写 `strcpy(a, strcpy(b, c));` 这种链式操作。

---

## 8.7 动态二维数组：真正的变长矩阵

```c
int rows = 3, cols = 4;

/* 方式一：指针数组 + 每行单独 malloc */
int **m = (int **)malloc(rows * sizeof(int *));
for (int i = 0; i < rows; i++) {
    m[i] = (int *)malloc(cols * sizeof(int));
}
m[1][2] = 99;
/* 释放：先释放每行，再释放行指针 */
for (int i = 0; i < rows; i++) free(m[i]);
free(m);

/* 方式二（推荐）：一次性连续分配，缓存友好 */
int (*m2)[4] = malloc(rows * sizeof(int[4]));
m2[1][2] = 88;
free(m2);
```

---

## 8.8 综合示例：动态学生管理系统（链表雏形）

```c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct Student {
    int id;
    char name[20];
    double score;
} Student;

int main(void)
{
    int n;
    printf("学生人数：");
    scanf("%d", &n);

    Student *list = (Student *)calloc(n, sizeof(Student));   // 动态数组
    for (int i = 0; i < n; i++) {
        printf("第 %d 个：学号 姓名 成绩 → ", i + 1);
        scanf("%d %19s %lf", &list[i].id, list[i].name, &list[i].score);
    }

    double sum = 0;
    Student *best = &list[0];
    for (int i = 0; i < n; i++) {
        sum += list[i].score;
        if (list[i].score > best->score) best = &list[i];
    }

    printf("平均分：%.2f\n", sum / n);
    printf("最高分：%s（%.1f）\n", best->name, best->score);

    free(list);          // 别忘了
    return 0;
}
```

这里集中用到了：动态内存、结构体、指针遍历、`->` 运算符、格式化输入输出——**C 语言基础部分的总结性程序**。

---

## 本讲要点回顾

- 内存四区：栈（自动）、堆（手动）、全局区、常量区
- `malloc` 申请，`free` 释放；不 free 就是内存泄漏
- 想改什么就传什么的地址；改指针要传 `int **`
- `int *p[10]` 是指针数组；`int (*p)[10]` 是数组指针
- 结构体传参一律传指针，用 `->` 访问
- `char s[]="x"` 可改；`char *s="x"` 指向常量区不可改
- 用 `-fsanitize=address` 抓内存错误

---

## 课后练习

1. 用 malloc 实现一个动态数组，读入 n 个数并排序输出。
2. 写函数 `void get_min_max(int *a, int n, int **min, int **max)`，用指针指向数组中的元素。
3. 用 `int **` 实现一个 5×5 矩阵，求其转置并正确释放。
4. 用链表（malloc 节点）实现一个简单的学生名单增删查。
5. 用 Valgrind 或 ASan 检查一段刻意泄漏的程序，学会看报告。

---

## 🎓 C 语言基础篇完结寄语

到这里，你已经走完了 C 语言最硬核的一段路：**printf → 变量 → 运算符 → 流程控制 → 数组 → 函数 → 指针 → 动态内存**。

如果指针那两讲你看了三遍才懂，恭喜，这很正常——**C 语言是唯一一门"学指针时才真正开始学"的语言**。

接下来建议的路线：
- 数据结构（链表、栈、队列、树）用 C 手写一遍
- 读《C Primer Plus》或《C 和指针》
- 然后进入 C++ 教程，看看这些痛苦是如何被 `std::vector` 和智能指针化解的

---

**下一站**：《CPP 从入门到退坑》——你会看到 C 的每一个痛点，在 C++ 里都有一把专门的解药。

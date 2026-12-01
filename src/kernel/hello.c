#include <stdio.h>
int add(int a, int b);
int main(void){
  printf("Hello, from C\n");
  int rr = add(1,2);
  printf("%d", rr);
  return 0;
}
int add(int a, int b){
  int r;
  r = a + b;
  return r;
}

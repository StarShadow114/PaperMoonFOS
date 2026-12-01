import ctypes
import os,sys

lib = ctypes.CDLL(os.path.abspath("build/outputs/KERNEL.so"))
lib.add.argtypes = [ctypes.c_int, ctypes.c_int]

print(lib.add(1,2))


ifndef SWEET16_DIR
$(error Set SWEET16_DIR to an external Sweet16 checkout)
endif
CC = xcrun clang
CFLAGS = -O2 -std=gnu17 -fno-strict-aliasing -Wno-parentheses -Wno-shift-op-parentheses
CORE_DIR = $(SWEET16_DIR)/src/core
STORE_DIR = $(SWEET16_DIR)/src/store
MACOS_DIR = $(SWEET16_DIR)/src/apps/macos
CORE = $(wildcard $(CORE_DIR)/*.c) $(STORE_DIR)/store.c
MACOS = $(wildcard $(MACOS_DIR)/*.m)
HEADERS = $(wildcard $(CORE_DIR)/*.h $(CORE_DIR)/*.inl $(CORE_DIR)/*.tbl $(MACOS_DIR)/*.h) $(STORE_DIR)/store.h
INCLUDES = -I "$(CORE_DIR)" -I "$(STORE_DIR)"
include firmware/firmware.mk

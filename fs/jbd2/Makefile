# SPDX-License-Identifier: GPL-2.0-only
#
# Makefile for the linux journaling routines.
#
ccflags-y += -O3
obj-$(CONFIG_JBD2) += jbd2.o

jbd2-objs := transaction.o commit.o recovery.o checkpoint.o revoke.o journal.o

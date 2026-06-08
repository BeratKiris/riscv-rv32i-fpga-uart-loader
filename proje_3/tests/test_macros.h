#ifndef _TEST_MACROS_H
#define _TEST_MACROS_H

# Karakter çakışmalarını önlemek için özelleştirilmiş resmi makro şablonu
.macro TEST_CASE testnum, reg, correctval, code:vararg
    .option push
    .option arch, +zbb
    \code
    li x31, \correctval
    bne \reg, x31, test_failed_\testnum
    .option pop
.endm

.macro GENERATE_FAILED_LABELS
test_failed_2:  ebreak
test_failed_3:  ebreak
test_failed_4:  ebreak
.endm

#endif
#ifndef _ENV_PICORV32_TEST_H
#define _ENV_PICORV32_TEST_H

# Kullanıcı modu (User Mode) 32-bit testi simüle etmek için gerekli tanımlamalar
# Koddaki RVTEST_RV32U ve BEGIN/END makrolarını derleyicinin tanımasını sağlar
# Resmi testlerde başlangıç noktasını ve kod kesitini (section) ayarlar.

#define RVTEST_RV32U
#define RVTEST_CODE_BEGIN .section .text; .global _start; _start:
#define RVTEST_CODE_END   j _test_end;

#define RVTEST_DATA_BEGIN .section .data; _test_data_start:
#define RVTEST_DATA_END   _test_end: j _test_end;
#define TEST_DATA

#endif

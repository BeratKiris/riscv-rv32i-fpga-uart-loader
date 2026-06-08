#=======================================================================
# Zbb-rev8-00.S
#-----------------------------------------------------------------------
#
# RISC-V Architecture Test for Zbb extension (rev8 instruction)
# Source: riscv-arch-test/riscv-test-suite/rv32i_m/Zbb/src/rev8.S
#

#include "riscv_test.h"
#include "test_macros.h"

RVTEST_RV32U
RVTEST_CODE_BEGIN

  #-------------------------------------------------------------
  # Bit Manipulation Tests
  #-------------------------------------------------------------

  # Orijinal Test 2: rev8 x14, x1 (0x11223344 -> 0x44332211 kontrolü)
  TEST_CASE 2, x14, 0x44332211, li x1, 0x11223344; rev8 x14, x1

  # Orijinal Test 3: orc.b x14, x1 (0x00000001 -> 0x000000FF kontrolü)
  TEST_CASE 3, x14, 0x000000FF, li x1, 0x00000001; orc.b x14, x1

  # Orijinal Test 4: rev8 x14, x1 (0x00000080 -> 0xFF000000 kontrolü)
  TEST_CASE 4, x14, 0xFF000000, li x1, 0x00000080; rev8 x14, x1

RVTEST_CODE_END

  .data
RVTEST_DATA_BEGIN

  TEST_DATA

RVTEST_DATA_END

GENERATE_FAILED_LABELS
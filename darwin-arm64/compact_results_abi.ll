; Independent LLVM code checks register and indirect aggregate returns in both
; directions, including integer/floating-point register classes and nine flags.
; Ordinary extern declarations use the C bridge's explicit output buffer.
declare { i64, i1, i1 } @compactForABI()
declare { i64, i64, i64 } @wideForABI()
declare { double, i1, i64, double } @mixedForABI()
declare { i1, i1, i1, i1, i1, i1, i1, i1, i1 } @nineForABI()

define void @llvmCompactForABI(ptr %out) {
  store { i64, i1, i1 } { i64 29, i1 false, i1 true }, ptr %out
  ret void
}

define void @llvmMixedForABI(ptr %out) {
  store { double, i1, i64, double } { double 4.5, i1 true, i64 11, double 6.25 }, ptr %out
  ret void
}

define void @llvmNineForABI(ptr %out) {
  store { i1, i1, i1, i1, i1, i1, i1, i1, i1 } { i1 false, i1 true, i1 false, i1 true, i1 false, i1 true, i1 false, i1 true, i1 false }, ptr %out
  ret void
}

define i64 @checkCompactABI() {
  %compact = call { i64, i1, i1 } @compactForABI()
  %value = extractvalue { i64, i1, i1 } %compact, 0
  %first = extractvalue { i64, i1, i1 } %compact, 1
  %second = extractvalue { i64, i1, i1 } %compact, 2
  %valueOK = icmp eq i64 %value, -17
  %secondOK = xor i1 %second, true
  %flagsOK = and i1 %first, %secondOK
  %compactOK = and i1 %valueOK, %flagsOK
  %wide = call { i64, i64, i64 } @wideForABI()
  %a = extractvalue { i64, i64, i64 } %wide, 0
  %b = extractvalue { i64, i64, i64 } %wide, 1
  %c = extractvalue { i64, i64, i64 } %wide, 2
  %aOK = icmp eq i64 %a, 3
  %bOK = icmp eq i64 %b, 5
  %cOK = icmp eq i64 %c, 7
  %abOK = and i1 %aOK, %bOK
  %wideOK = and i1 %abOK, %cOK
  %mixed = call { double, i1, i64, double } @mixedForABI()
  %fraction = extractvalue { double, i1, i64, double } %mixed, 0
  %valid = extractvalue { double, i1, i64, double } %mixed, 1
  %count = extractvalue { double, i1, i64, double } %mixed, 2
  %other = extractvalue { double, i1, i64, double } %mixed, 3
  %fractionOK = fcmp oeq double %fraction, 1.25
  %validOK = xor i1 %valid, true
  %countOK = icmp eq i64 %count, -5
  %otherOK = fcmp oeq double %other, 2.5
  %fvOK = and i1 %fractionOK, %validOK
  %coOK = and i1 %countOK, %otherOK
  %mixedOK = and i1 %fvOK, %coOK
  %nine = call { i1, i1, i1, i1, i1, i1, i1, i1, i1 } @nineForABI()
  %p = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 0
  %q = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 8
  %flag1 = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 1
  %flag2 = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 2
  %flag3 = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 3
  %flag4 = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 4
  %flag5 = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 5
  %flag6 = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 6
  %flag7 = extractvalue { i1, i1, i1, i1, i1, i1, i1, i1, i1 } %nine, 7
  %flag1OK = xor i1 %flag1, true
  %flags1OK = and i1 %p, %flag1OK
  %flags2OK = and i1 %flags1OK, %flag2
  %flag3OK = xor i1 %flag3, true
  %flags3OK = and i1 %flags2OK, %flag3OK
  %flags4OK = and i1 %flags3OK, %flag4
  %flag5OK = xor i1 %flag5, true
  %flags5OK = and i1 %flags4OK, %flag5OK
  %flags6OK = and i1 %flags5OK, %flag6
  %flag7OK = xor i1 %flag7, true
  %flags7OK = and i1 %flags6OK, %flag7OK
  %nineOK = and i1 %flags7OK, %q
  %cwOK = and i1 %compactOK, %wideOK
  %mnOK = and i1 %mixedOK, %nineOK
  %allOK = and i1 %cwOK, %mnOK
  %status = select i1 %allOK, i64 0, i64 7
  ret i64 %status
}

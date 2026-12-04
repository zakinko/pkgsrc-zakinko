#!/bin/sh
# mozc の big endian の測り、単体試験の段。build_mozc.py の木の中で走る。
#
# qemu の user-mode では、別のプロセスの /proc/<pid>/exe が qemu を指し、
# mozc の IPC の client が server の path の照合で落ちるので、helper と
# server の間は測れない。単体試験は一つのプロセスの中で動くので、データの
# 読み書きをそのまま確かめられる。oss_data_manager_test は埋め込んだ OSS の
# 辞書を読み、session_handler_scenario_test は打って変換する筋書きを流す。
set -u
T="data_manager/oss/oss_data_manager_test.gyp:oss_data_manager_test
base/base_test.gyp:embedded_file_test
base/base_test.gyp:serialized_string_array_test
storage/storage_test.gyp:storage_test
converter/converter_test.gyp:connector_test
dictionary/dictionary_test.gyp:dictionary_test
session/session_test.gyp:session_handler_scenario_test"
fail=0
for t in $T; do
	echo "=== 単体試験 $t"
	if python3 build_mozc.py runtests -c Release "$t" -- --jobs="$(nproc)" > /build/ut.log 2>&1; then
		echo "--- 通った: $t"
	else
		echo "--- 落ちた: $t"; fail=1
		grep -E '\[  FAILED  \]|Failure|Expected|Which is|error:|FATAL|Check failed' /build/ut.log | head -40
	fi
	grep -E '\[  PASSED  \]|\[  FAILED  \] [0-9]+ test' /build/ut.log | tail -3
done
exit $fail

#!/bin/sh
# libuv の DragonFly probe を測る。root で走らせる。引数: 作業 dir
set -x
W=${1:-/root/lp}; mkdir -p $W; cd $W
uname -a; sysctl kern.osreldate kern.version 2>/dev/null
grep -n '_SIG_MAXSIG\|i <= _SIG\|i < _SIG' /usr/src/lib/libc/gen/posix_spawn.c 2>/dev/null
command -v cmake git || pkg install -y cmake git
cp ${SRC:-.}/probe.c . 2>/dev/null
cc -pthread -o probe probe.c && ./probe "" && ./probe /nonexistent && ./probe /bin/true
[ -d libuv ] || git clone -q https://github.com/zakinko/libuv.git -b dragonfly-probe libuv
cd libuv; git log --oneline -2
for r in base:HEAD~1 probe:HEAD; do
  n=${r%%:*}; c=${r#*:}
  rm -rf ../src-$n; mkdir ../src-$n; git archive $c | tar -xf - -C ../src-$n
  cmake -S ../src-$n -B ../b-$n -DBUILD_TESTING=ON >/dev/null && cmake --build ../b-$n -j4 >../build-$n.log 2>&1 || { echo BUILD FAIL $n; tail -30 ../build-$n.log; }
done
cd $W
id t >/dev/null 2>&1 || pw useradd t -m
chmod 755 /root $W; chown -R t $W/b-base $W/b-probe
T="spawn_exit_code spawn_stdout spawn_and_kill spawn_stdout_and_stderr_to_file spawn_inherit_streams spawn_fails spawn_detached"
for n in base probe; do
  for t in $T; do
    su -m t -c "cd $W/b-$n && ./uv_run_tests_a $t" > $W/t.log 2>&1; echo "RESULT $n $t rc=$?"; tail -5 $W/t.log
  done
  su -m t -c "cd $W/b-$n && ktrace -i -f $W/b-$n/kt ./uv_run_tests_a spawn_exit_code" >/dev/null 2>&1
  echo "KTRACE $n"; kdump -f $W/b-$n/kt | grep -E 'CALL +(fork|vfork|execve)|RET +(vfork|execve)|NAMI' | grep -v -E '\.so|libexec|/etc/' | head -60
done

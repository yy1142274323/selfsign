#!/bin/sh
echo "===== 1. clone mahee96/AnisetteKit ====="
cd /opt && rm -rf ak-src
timeout 180 git clone --depth 1 https://github.com/mahee96/AnisetteKit.git ak-src 2>&1 | tail -2
ls /opt/ak-src 2>/dev/null | head -10

echo
echo "===== 2. 许可证 ====="
for f in /opt/ssign-src/LICENSE /opt/ssign-src/LICENSE.md /opt/ak-src/LICENSE /opt/ak-src/LICENSE.md; do
  [ -f "$f" ] && { echo "--- $f"; head -5 "$f"; }
done
grep -i "license" /opt/ssign-src/README.md 2>/dev/null | head -5

echo
echo "===== 3. SideSign 登录 API ====="
sed -n '1,60p' /opt/ssign-src/Sources/DeveloperPortal/Authentication.swift

echo
echo "===== 4. Anisette 数据管理器 API ====="
sed -n '1,50p' /opt/ssign-src/Sources/Anisette/AnisetteDataManager.swift

echo
echo "===== 5. SideSign 顶层入口 ====="
sed -n '1,40p' /opt/ssign-src/Sources/SideSign.swift

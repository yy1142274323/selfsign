#!/bin/sh
A=/opt/altsign-src

echo "===== 搜 spim / provisioning 相关 ====="
grep -rn "spim\|SPIM\|provisioning_session\|GiveIdentifier\|adi_pb" "$A/Sources/" "$A/SwiftBridge/" 2>/dev/null | head -20

echo
echo "===== 搜 anisette 服务调用 ====="
grep -rn "anisette\|Anisette" "$A/Sources/" | head -15

echo
echo "===== 是否有内置 anisette 客户端 ====="
find "$A" -iname "*nisette*" -o -iname "*provision*" | head -10

echo
echo "===== SideStore 主仓库里的 anisette 处理 ====="
ls /opt/lc-src 2>/dev/null | head -3
grep -rn "v3/get_headers\|provisioning_session" /opt/lc-src/SideStoreSupport/ 2>/dev/null | head -5

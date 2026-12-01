#!/bin/sh
echo "===== AnisetteDataManager 核心方法实现 ====="
sed -n '270,420p' /opt/ssign-src/Sources/Anisette/AnisetteDataManager.swift

echo
echo "===== RemoteAnisetteDataProvider.getAnisetteHeaders 签名 ====="
sed -n '45,120p' /opt/ssign-src/Sources/Anisette/RemoteAnisetteDataProvider.swift

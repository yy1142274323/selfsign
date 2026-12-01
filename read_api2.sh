#!/bin/sh
echo "===== AnisetteDataManager: fetch / init ====="
grep -n "public func\|public static func\|public init\|func fetch" /opt/ssign-src/Sources/Anisette/AnisetteDataManager.swift | head -20

echo
echo "===== RemoteAnisetteDataProvider ====="
grep -n "public func\|public init\|func fetch" /opt/ssign-src/Sources/Anisette/RemoteAnisetteDataProvider.swift | head -15

echo
echo "===== DeveloperPortal 入口 ====="
grep -n "public init\|public static\|public var\|public func" /opt/ssign-src/Sources/DeveloperPortal/DeveloperPortalAPI.swift | head -25

echo
echo "===== AuthSession / VerificationHandler 定义 ====="
grep -n "public struct AuthSession\|public typealias VerificationHandler\|typealias VerificationHandler" -A8 /opt/ssign-src/Sources/DeveloperPortal/AuthModels.swift /opt/ssign-src/Sources/DeveloperPortal/Authentication.swift 2>/dev/null | head -30

echo
echo "===== SideSign.swift 顶层 ====="
grep -n "public " /opt/ssign-src/Sources/SideSign.swift | head -20

echo
echo "===== AnisetteData 模型字段 ====="
grep -rn "public struct AnisetteData\|public var oneTimePassword\|public let oneTimePassword" /opt/ssign-src/Sources /opt/ak-src/Sources 2>/dev/null | head -10

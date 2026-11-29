#include "SrtService.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QTemporaryDir>
#include <iostream>

#define EXPECT(cond, msg)                                                      \
    do {                                                                       \
        if (!(cond)) {                                                         \
            std::cerr << "FAILED: " << msg << std::endl;                       \
            return 1;                                                          \
        }                                                                      \
    } while (0)

static bool writeTextFile(const QString &path, const QString &content) {
    QFile f(path);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Text)) {
        return false;
    }
    f.write(content.toUtf8());
    return true;
}

int main() {
    QTemporaryDir tmp;
    EXPECT(tmp.isValid(), "Failed to create temporary dir");

    const QDir root(tmp.path());
    EXPECT(root.mkpath(QStringLiteral("a/sub")), "mkpath a/sub");
    EXPECT(root.mkpath(QStringLiteral("b")), "mkpath b");

    const QString f1 = root.filePath(QStringLiteral("a/video1.中文.srt"));
    const QString f2 = root.filePath(QStringLiteral("a/sub/video2.SRT"));
    const QString f3 = root.filePath(QStringLiteral("b/video3.srt"));
    const QString f3Conflict = root.filePath(QStringLiteral("b/video3.txt"));
    const QString ignored = root.filePath(QStringLiteral("b/notes.md"));

    EXPECT(writeTextFile(f1, QStringLiteral("1\n00:00:01,000 --> 00:00:02,000\nhello\n")), "write f1");
    EXPECT(writeTextFile(f2, QStringLiteral("1\n00:00:01,000 --> 00:00:02,000\nworld\n")), "write f2");
    EXPECT(writeTextFile(f3, QStringLiteral("1\n00:00:01,000 --> 00:00:02,000\nconflict\n")), "write f3");
    EXPECT(writeTextFile(f3Conflict, QStringLiteral("existing txt")), "write f3Conflict");
    EXPECT(writeTextFile(ignored, QStringLiteral("ignore me")), "write ignored");

    // 非递归扫描
    const auto nonRecursive = SrtService::scanDirectories({root.filePath(QStringLiteral("a"))}, false);
    EXPECT(nonRecursive.size() == 1, "non-recursive should find 1 srt");

    // 递归扫描 + 重叠目录去重
    const auto recursive = SrtService::scanDirectories(
        {root.filePath(QStringLiteral("a")), root.filePath(QStringLiteral("a/sub")), root.filePath(QStringLiteral("b"))},
        true
    );
    EXPECT(recursive.size() == 3, "recursive deduplicated scan should find 3 srts");

    // 正常重命名（含多点文件名：video1.中文.srt -> video1.中文.txt）
    const RenameResult r1 = SrtService::renameToTxt(f1);
    EXPECT(r1.status == RenameStatus::Renamed, "r1 should succeed");
    EXPECT(!QFileInfo::exists(f1), "original f1 should no longer exist");
    EXPECT(QFileInfo::exists(root.filePath(QStringLiteral("a/video1.中文.txt"))), "target f1 txt should exist");

    // 目标冲突保护
    const RenameResult r3 = SrtService::renameToTxt(f3);
    EXPECT(r3.status == RenameStatus::SkippedTargetExists, "r3 should be skipped due to existing txt");
    EXPECT(QFileInfo::exists(f3), "original f3 should remain untouched");

    std::cout << "ALL_SRT_SERVICE_TESTS_PASSED" << std::endl;
    return 0;
}

#include "SrtService.h"

#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QSet>
#include <algorithm>

QVector<SrtFileEntry> SrtService::scanDirectories(const QStringList &directories, bool recursive) {
    QVector<SrtFileEntry> entries;
    QSet<QString> seenPaths;

    const auto flags = recursive ? QDirIterator::Subdirectories : QDirIterator::NoIteratorFlags;

    for (const QString &dir : directories) {
        if (dir.isEmpty() || !QDir(dir).exists()) {
            continue;
        }
        QDirIterator it(dir, QStringList{QStringLiteral("*.srt")}, QDir::Files | QDir::Readable, flags);
        while (it.hasNext()) {
            it.next();
            const QFileInfo info = it.fileInfo();
            QString canonical = info.canonicalFilePath();
            if (canonical.isEmpty()) {
                canonical = QDir::cleanPath(info.absoluteFilePath());
            }
            const QString dedupKey = canonical.toLower();
            if (seenPaths.contains(dedupKey)) {
                continue;
            }
            seenPaths.insert(dedupKey);

            entries.push_back(SrtFileEntry{
                QDir::toNativeSeparators(info.absoluteFilePath()),
                info.fileName(),
                QDir::toNativeSeparators(info.absolutePath()),
                info.size(),
            });
        }
    }

    std::sort(entries.begin(), entries.end(), [](const SrtFileEntry &a, const SrtFileEntry &b) {
        if (a.dirPath != b.dirPath) {
            return a.dirPath.compare(b.dirPath, Qt::CaseInsensitive) < 0;
        }
        return a.fileName.compare(b.fileName, Qt::CaseInsensitive) < 0;
    });

    return entries;
}

QString SrtService::buildTxtPath(const QString &srtPath) {
    const QFileInfo info(srtPath);
    const QString base = info.completeBaseName();
    return QDir::toNativeSeparators(info.dir().filePath(base + QStringLiteral(".txt")));
}

RenameResult SrtService::renameToTxt(const QString &srtPath) {
    RenameResult result;
    result.sourcePath = srtPath;
    result.targetPath = buildTxtPath(srtPath);

    if (!QFileInfo::exists(srtPath)) {
        result.status = RenameStatus::SkippedSourceMissing;
        result.errorMessage = QStringLiteral("源文件不存在");
        return result;
    }

    if (QFileInfo::exists(result.targetPath)) {
        result.status = RenameStatus::SkippedTargetExists;
        result.errorMessage = QStringLiteral("目标 .txt 已存在");
        return result;
    }

    QFile file(srtPath);
    if (!file.rename(result.targetPath)) {
        result.status = RenameStatus::Failed;
        result.errorMessage = file.errorString();
        return result;
    }

    result.status = RenameStatus::Renamed;
    return result;
}

QString SrtService::formatSize(qint64 bytes) {
    if (bytes < 1024) {
        return QString::number(bytes) + QStringLiteral(" B");
    }
    if (bytes < 1024 * 1024) {
        return QString::number(bytes / 1024.0, 'f', 1) + QStringLiteral(" KB");
    }
    return QString::number(bytes / (1024.0 * 1024.0), 'f', 2) + QStringLiteral(" MB");
}

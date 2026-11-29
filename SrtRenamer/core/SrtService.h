#pragma once

#include <QString>
#include <QStringList>
#include <QVector>

struct SrtFileEntry {
    QString filePath;
    QString fileName;
    QString dirPath;
    qint64 sizeBytes = 0;
};

enum class RenameStatus {
    Renamed,
    SkippedTargetExists,
    SkippedSourceMissing,
    Failed
};

struct RenameResult {
    QString sourcePath;
    QString targetPath;
    RenameStatus status = RenameStatus::Failed;
    QString errorMessage;
};

class SrtService {
public:
    static QVector<SrtFileEntry> scanDirectories(const QStringList &directories, bool recursive);
    static QString buildTxtPath(const QString &srtPath);
    static RenameResult renameToTxt(const QString &srtPath);
    static QString formatSize(qint64 bytes);
};

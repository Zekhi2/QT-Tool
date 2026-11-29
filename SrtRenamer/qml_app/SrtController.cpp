#include "SrtController.h"

#include <QDir>
#include <QFileInfo>

// ===== SrtFileModel =====

SrtFileModel::SrtFileModel(QObject *parent)
    : QAbstractListModel(parent) {}

int SrtFileModel::rowCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : m_items.size();
}

QVariant SrtFileModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_items.size()) {
        return {};
    }
    const SrtRowItem &item = m_items[index.row()];
    switch (role) {
    case FileNameRole:
        return item.fileName;
    case DirPathRole:
        return item.dirPath;
    case SizeTextRole:
        return item.sizeText;
    case StatusTextRole:
        return item.statusText;
    case CheckedRole:
        return item.checked;
    case CheckableRole:
        return item.checkable;
    case FilePathRole:
        return item.filePath;
    default:
        return {};
    }
}

QHash<int, QByteArray> SrtFileModel::roleNames() const {
    return {
        {FileNameRole, "fileName"},
        {DirPathRole, "dirPath"},
        {SizeTextRole, "sizeText"},
        {StatusTextRole, "statusText"},
        {CheckedRole, "isChecked"},
        {CheckableRole, "isCheckable"},
        {FilePathRole, "filePath"},
    };
}

void SrtFileModel::setEntries(const QVector<SrtFileEntry> &entries) {
    beginResetModel();
    m_items.clear();
    m_items.reserve(entries.size());
    for (const auto &entry : entries) {
        m_items.push_back(SrtRowItem{
            entry.filePath,
            entry.fileName,
            entry.dirPath,
            SrtService::formatSize(entry.sizeBytes),
            QStringLiteral("待处理"),
            true,
            true,
        });
    }
    endResetModel();
}

void SrtFileModel::setRowChecked(int row, bool checked) {
    if (row < 0 || row >= m_items.size() || !m_items[row].checkable) {
        return;
    }
    if (m_items[row].checked == checked) {
        return;
    }
    m_items[row].checked = checked;
    const QModelIndex idx = index(row, 0);
    emit dataChanged(idx, idx, {CheckedRole});
}

bool SrtFileModel::isRowChecked(int row) const {
    return row >= 0 && row < m_items.size() && m_items[row].checkable && m_items[row].checked;
}

bool SrtFileModel::isRowCheckable(int row) const {
    return row >= 0 && row < m_items.size() && m_items[row].checkable;
}

QString SrtFileModel::filePathAt(int row) const {
    return (row >= 0 && row < m_items.size()) ? m_items[row].filePath : QString();
}

void SrtFileModel::markRenamed(int row, const QString &newPath) {
    if (row < 0 || row >= m_items.size()) {
        return;
    }
    auto &item = m_items[row];
    item.filePath = newPath;
    item.fileName = QFileInfo(newPath).fileName();
    item.checked = false;
    item.checkable = false;
    item.statusText = QStringLiteral("已重命名");
    const QModelIndex idx = index(row, 0);
    emit dataChanged(idx, idx, {FilePathRole, FileNameRole, CheckedRole, CheckableRole, StatusTextRole});
}

void SrtFileModel::markStatus(int row, const QString &status) {
    if (row < 0 || row >= m_items.size()) {
        return;
    }
    m_items[row].statusText = status;
    const QModelIndex idx = index(row, 0);
    emit dataChanged(idx, idx, {StatusTextRole});
}

int SrtFileModel::checkedCount() const {
    int count = 0;
    for (const auto &item : m_items) {
        if (item.checkable && item.checked) {
            ++count;
        }
    }
    return count;
}

// ===== SrtFilterModel =====

SrtFilterModel::SrtFilterModel(QObject *parent)
    : QSortFilterProxyModel(parent) {}

void SrtFilterModel::setKeyword(const QString &keyword) {
    const QString trimmed = keyword.trimmed();
    if (m_keyword == trimmed) {
        return;
    }
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    beginFilterChange();
    m_keyword = trimmed;
    endFilterChange(QSortFilterProxyModel::Direction::Rows);
#else
    m_keyword = trimmed;
    invalidateFilter();
#endif
}

bool SrtFilterModel::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const {
    if (m_keyword.isEmpty()) {
        return true;
    }
    const QModelIndex idx = sourceModel()->index(sourceRow, 0, sourceParent);
    const QString name = sourceModel()->data(idx, SrtFileModel::FileNameRole).toString();
    const QString dir = sourceModel()->data(idx, SrtFileModel::DirPathRole).toString();
    return name.contains(m_keyword, Qt::CaseInsensitive)
        || dir.contains(m_keyword, Qt::CaseInsensitive);
}

// ===== SrtController =====

SrtController::SrtController(QObject *parent)
    : QObject(parent) {
    const QString defaultDir = QStringLiteral(R"(F:\Appdata\Video_subtitle)");
    const QString startDir = QDir(defaultDir).exists() ? defaultDir : QDir::homePath();
    m_defaultBrowseUrl = QUrl::fromLocalFile(startDir);
    m_proxyModel.setSourceModel(&m_sourceModel);
}

void SrtController::setRecursive(bool value) {
    if (m_recursive == value) {
        return;
    }
    m_recursive = value;
    emit recursiveChanged();
}

void SrtController::setFilterText(const QString &value) {
    if (m_filterText == value) {
        return;
    }
    m_filterText = value;
    m_proxyModel.setKeyword(value);
    emit filterTextChanged();
}

void SrtController::addDirectory(const QUrl &folderUrl) {
    const QString local = folderUrl.isLocalFile() ? folderUrl.toLocalFile() : folderUrl.toString();
    if (local.isEmpty()) {
        return;
    }
    const QString normalized = QDir::toNativeSeparators(QDir::cleanPath(local));
    m_defaultBrowseUrl = QUrl::fromLocalFile(normalized);
    emit defaultBrowseUrlChanged();

    for (const QString &existing : m_directories) {
        if (existing.compare(normalized, Qt::CaseInsensitive) == 0) {
            setStatusMessage(QStringLiteral("目录已存在：%1").arg(normalized));
            return;
        }
    }

    m_directories.push_back(normalized);
    emit directoriesChanged();
}

void SrtController::removeDirectoryAt(int index) {
    if (index < 0 || index >= m_directories.size()) {
        return;
    }
    m_directories.removeAt(index);
    emit directoriesChanged();
    if (m_directories.isEmpty() && m_sourceModel.rowCount() > 0) {
        m_sourceModel.setEntries({});
        emit countsChanged();
        setStatusMessage(QStringLiteral("已清空"));
    }
}

void SrtController::clearDirectories() {
    const bool hadDirs = !m_directories.isEmpty();
    const bool hadFiles = m_sourceModel.rowCount() > 0;
    if (!hadDirs && !hadFiles) {
        return;
    }
    if (hadDirs) {
        m_directories.clear();
        emit directoriesChanged();
    }
    if (hadFiles) {
        m_sourceModel.setEntries({});
        emit countsChanged();
    }
    setStatusMessage(QStringLiteral("已清空"));
}

void SrtController::scan() {
    if (m_directories.isEmpty()) {
        return;
    }
    const auto entries = SrtService::scanDirectories(m_directories, m_recursive);
    m_sourceModel.setEntries(entries);
    emit countsChanged();
    setStatusMessage(QStringLiteral("扫描完成：共找到 %1 个 .srt 文件").arg(entries.size()));
}

void SrtController::toggleVisibleRow(int proxyRow) {
    const QModelIndex proxyIdx = m_proxyModel.index(proxyRow, 0);
    if (!proxyIdx.isValid()) {
        return;
    }
    const int srcRow = m_proxyModel.mapToSource(proxyIdx).row();
    if (!m_sourceModel.isRowCheckable(srcRow)) {
        return;
    }
    m_sourceModel.setRowChecked(srcRow, !m_sourceModel.isRowChecked(srcRow));
    emit countsChanged();
}

void SrtController::setVisibleRowChecked(int proxyRow, bool checked) {
    const QModelIndex proxyIdx = m_proxyModel.index(proxyRow, 0);
    if (!proxyIdx.isValid()) {
        return;
    }
    const int srcRow = m_proxyModel.mapToSource(proxyIdx).row();
    m_sourceModel.setRowChecked(srcRow, checked);
    emit countsChanged();
}

void SrtController::selectAllVisible() {
    setVisibleChecked(true, false);
}

void SrtController::deselectAllVisible() {
    setVisibleChecked(false, false);
}

void SrtController::invertVisible() {
    setVisibleChecked(false, true);
}

void SrtController::setVisibleChecked(bool checked, bool invert) {
    const int visibleRows = m_proxyModel.rowCount();
    for (int i = 0; i < visibleRows; ++i) {
        const int srcRow = m_proxyModel.mapToSource(m_proxyModel.index(i, 0)).row();
        if (!m_sourceModel.isRowCheckable(srcRow)) {
            continue;
        }
        const bool next = invert ? !m_sourceModel.isRowChecked(srcRow) : checked;
        m_sourceModel.setRowChecked(srcRow, next);
    }
    emit countsChanged();
}

void SrtController::renameSelected() {
    int okCount = 0;
    int skipCount = 0;
    int failCount = 0;

    for (int row = 0; row < m_sourceModel.rowCount(); ++row) {
        if (!m_sourceModel.isRowChecked(row)) {
            continue;
        }
        const RenameResult res = SrtService::renameToTxt(m_sourceModel.filePathAt(row));
        switch (res.status) {
        case RenameStatus::Renamed:
            ++okCount;
            m_sourceModel.markRenamed(row, res.targetPath);
            break;
        case RenameStatus::SkippedTargetExists:
        case RenameStatus::SkippedSourceMissing:
            ++skipCount;
            m_sourceModel.markStatus(row, QStringLiteral("已跳过：%1").arg(res.errorMessage));
            break;
        case RenameStatus::Failed:
            ++failCount;
            m_sourceModel.markStatus(row, QStringLiteral("失败：%1").arg(res.errorMessage));
            break;
        }
    }

    emit countsChanged();
    setStatusMessage(
        QStringLiteral("完成：成功 %1，跳过 %2，失败 %3").arg(okCount).arg(skipCount).arg(failCount)
    );
}

void SrtController::setStatusMessage(const QString &msg) {
    if (m_statusMessage == msg) {
        return;
    }
    m_statusMessage = msg;
    emit statusMessageChanged();
}

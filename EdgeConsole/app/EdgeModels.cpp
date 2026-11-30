#include "EdgeModels.h"

#include <QDateTime>

namespace Edge {

namespace {

QString formatTimeMs(qint64 tsMs) {
    return QDateTime::fromMSecsSinceEpoch(tsMs).toString(QStringLiteral("HH:mm:ss.zzz"));
}

} // namespace

BusFrameModel::BusFrameModel(int maxItems, QObject *parent)
    : QAbstractListModel(parent), m_maxItems(qMax(50, maxItems)) {}

int BusFrameModel::rowCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : m_items.size();
}

QVariant BusFrameModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_items.size()) {
        return {};
    }
    const BusFrame &f = m_items.at(index.row());
    switch (role) {
    case TimeTextRole: return formatTimeMs(f.tsMs);
    case ChannelIdRole: return f.channelId;
    case DirectionRole: return f.direction;
    case FrameIdRole: return f.frameId;
    case PayloadHexRole: return f.payloadHex;
    case DlcRole: return f.dlc;
    default: return {};
    }
}

QHash<int, QByteArray> BusFrameModel::roleNames() const {
    return {
        {TimeTextRole, "timeText"},
        {ChannelIdRole, "channelId"},
        {DirectionRole, "direction"},
        {FrameIdRole, "frameId"},
        {PayloadHexRole, "payloadHex"},
        {DlcRole, "dlc"},
    };
}

void BusFrameModel::appendFrame(const BusFrame &frame) {
    if (m_items.size() >= m_maxItems) {
        beginRemoveRows(QModelIndex(), m_items.size() - 1, m_items.size() - 1);
        m_items.removeLast();
        endRemoveRows();
    }
    beginInsertRows(QModelIndex(), 0, 0);
    m_items.prepend(frame);
    endInsertRows();
}

void BusFrameModel::clear() {
    if (m_items.isEmpty()) return;
    beginResetModel();
    m_items.clear();
    endResetModel();
}

BusFrameFilterModel::BusFrameFilterModel(QObject *parent)
    : QSortFilterProxyModel(parent) {}

void BusFrameFilterModel::setChannelFilter(const QString &channelId) {
    const QString norm = channelId.isEmpty() ? QStringLiteral("ALL") : channelId;
    if (m_channelFilter == norm) return;
    m_channelFilter = norm;
    invalidateFilter();
}

bool BusFrameFilterModel::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const {
    if (m_channelFilter == QStringLiteral("ALL")) {
        return true;
    }
    const QModelIndex idx = sourceModel()->index(sourceRow, 0, sourceParent);
    return idx.data(BusFrameModel::ChannelIdRole).toString() == m_channelFilter;
}

LogModel::LogModel(int maxItems, QObject *parent)
    : QAbstractListModel(parent), m_maxItems(qMax(100, maxItems)) {}

int LogModel::rowCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : m_items.size();
}

QVariant LogModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_items.size()) {
        return {};
    }
    const LogEntry &e = m_items.at(index.row());
    switch (role) {
    case TimeTextRole: return formatTimeMs(e.tsMs);
    case LevelRole: return e.level;
    case SourceRole: return e.source;
    case MessageRole: return e.message;
    default: return {};
    }
}

QHash<int, QByteArray> LogModel::roleNames() const {
    return {
        {TimeTextRole, "timeText"},
        {LevelRole, "level"},
        {SourceRole, "source"},
        {MessageRole, "message"},
    };
}

void LogModel::appendLog(const LogEntry &entry) {
    if (m_items.size() >= m_maxItems) {
        beginRemoveRows(QModelIndex(), m_items.size() - 1, m_items.size() - 1);
        m_items.removeLast();
        endRemoveRows();
    }
    beginInsertRows(QModelIndex(), 0, 0);
    m_items.prepend(entry);
    endInsertRows();
}

void LogModel::clear() {
    if (m_items.isEmpty()) return;
    beginResetModel();
    m_items.clear();
    endResetModel();
}

LogFilterModel::LogFilterModel(QObject *parent)
    : QSortFilterProxyModel(parent) {}

void LogFilterModel::setLevelFilter(const QString &level) {
    const QString norm = level.isEmpty() ? QStringLiteral("ALL") : level;
    if (m_levelFilter == norm) return;
    m_levelFilter = norm;
    invalidateFilter();
}

void LogFilterModel::setKeyword(const QString &keyword) {
    const QString trimmed = keyword.trimmed();
    if (m_keyword == trimmed) return;
    m_keyword = trimmed;
    invalidateFilter();
}

bool LogFilterModel::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const {
    const QModelIndex idx = sourceModel()->index(sourceRow, 0, sourceParent);
    if (m_levelFilter != QStringLiteral("ALL")) {
        if (idx.data(LogModel::LevelRole).toString() != m_levelFilter) {
            return false;
        }
    }
    if (m_keyword.isEmpty()) {
        return true;
    }
    const QString src = idx.data(LogModel::SourceRole).toString();
    const QString msg = idx.data(LogModel::MessageRole).toString();
    return src.contains(m_keyword, Qt::CaseInsensitive) || msg.contains(m_keyword, Qt::CaseInsensitive);
}

} // namespace Edge

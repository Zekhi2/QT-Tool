#pragma once

#include "EdgeProtocol.h"

#include <QAbstractListModel>
#include <QSortFilterProxyModel>

namespace Edge {

class BusFrameModel : public QAbstractListModel {
    Q_OBJECT

public:
    enum Roles {
        TimeTextRole = Qt::UserRole + 1,
        ChannelIdRole,
        DirectionRole,
        FrameIdRole,
        PayloadHexRole,
        DlcRole
    };

    explicit BusFrameModel(int maxItems = 300, QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    void appendFrame(const BusFrame &frame);
    void clear();

private:
    int m_maxItems = 300;
    QVector<BusFrame> m_items;
};

class BusFrameFilterModel : public QSortFilterProxyModel {
    Q_OBJECT

public:
    explicit BusFrameFilterModel(QObject *parent = nullptr);
    void setChannelFilter(const QString &channelId);

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;

private:
    QString m_channelFilter = QStringLiteral("ALL");
};

class LogModel : public QAbstractListModel {
    Q_OBJECT

public:
    enum Roles {
        TimeTextRole = Qt::UserRole + 1,
        LevelRole,
        SourceRole,
        MessageRole
    };

    explicit LogModel(int maxItems = 1500, QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    void appendLog(const LogEntry &entry);
    void clear();
    QVector<LogEntry> entries() const { return m_items; }

private:
    int m_maxItems = 1500;
    QVector<LogEntry> m_items;
};

class LogFilterModel : public QSortFilterProxyModel {
    Q_OBJECT

public:
    explicit LogFilterModel(QObject *parent = nullptr);
    void setLevelFilter(const QString &level);
    void setKeyword(const QString &keyword);

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;

private:
    QString m_levelFilter = QStringLiteral("ALL");
    QString m_keyword;
};

} // namespace Edge

#pragma once

#include "SrtService.h"

#include <QAbstractListModel>
#include <QObject>
#include <QSortFilterProxyModel>
#include <QStringList>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

struct SrtRowItem {
    QString filePath;
    QString fileName;
    QString dirPath;
    QString sizeText;
    QString statusText;
    bool checked = true;
    bool checkable = true;
};

class SrtFileModel : public QAbstractListModel {
    Q_OBJECT

public:
    enum Roles {
        FileNameRole = Qt::UserRole + 1,
        DirPathRole,
        SizeTextRole,
        StatusTextRole,
        CheckedRole,
        CheckableRole,
        FilePathRole
    };

    explicit SrtFileModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    void setEntries(const QVector<SrtFileEntry> &entries);
    void setRowChecked(int row, bool checked);
    bool isRowChecked(int row) const;
    bool isRowCheckable(int row) const;
    QString filePathAt(int row) const;
    void markRenamed(int row, const QString &newPath);
    void markStatus(int row, const QString &status);
    int checkedCount() const;

private:
    QVector<SrtRowItem> m_items;
};

class SrtFilterModel : public QSortFilterProxyModel {
    Q_OBJECT

public:
    explicit SrtFilterModel(QObject *parent = nullptr);
    void setKeyword(const QString &keyword);

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;

private:
    QString m_keyword;
};

class SrtController : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QStringList directories READ directories NOTIFY directoriesChanged)
    Q_PROPERTY(bool recursive READ recursive WRITE setRecursive NOTIFY recursiveChanged)
    Q_PROPERTY(QString filterText READ filterText WRITE setFilterText NOTIFY filterTextChanged)
    Q_PROPERTY(int totalCount READ totalCount NOTIFY countsChanged)
    Q_PROPERTY(int checkedCount READ checkedCount NOTIFY countsChanged)
    Q_PROPERTY(QString statusMessage READ statusMessage NOTIFY statusMessageChanged)
    Q_PROPERTY(QUrl defaultBrowseUrl READ defaultBrowseUrl NOTIFY defaultBrowseUrlChanged)
    Q_PROPERTY(QObject *fileModel READ fileModel CONSTANT)

public:
    explicit SrtController(QObject *parent = nullptr);

    QStringList directories() const { return m_directories; }
    bool recursive() const { return m_recursive; }
    void setRecursive(bool value);
    QString filterText() const { return m_filterText; }
    void setFilterText(const QString &value);
    int totalCount() const { return m_sourceModel.rowCount(); }
    int checkedCount() const { return m_sourceModel.checkedCount(); }
    QString statusMessage() const { return m_statusMessage; }
    QUrl defaultBrowseUrl() const { return m_defaultBrowseUrl; }
    QObject *fileModel() { return &m_proxyModel; }

    Q_INVOKABLE void addDirectory(const QUrl &folderUrl);
    Q_INVOKABLE void removeDirectoryAt(int index);
    Q_INVOKABLE void clearDirectories();
    Q_INVOKABLE void scan();
    Q_INVOKABLE void toggleVisibleRow(int proxyRow);
    Q_INVOKABLE void setVisibleRowChecked(int proxyRow, bool checked);
    Q_INVOKABLE void selectAllVisible();
    Q_INVOKABLE void deselectAllVisible();
    Q_INVOKABLE void invertVisible();
    Q_INVOKABLE void renameSelected();

signals:
    void directoriesChanged();
    void recursiveChanged();
    void filterTextChanged();
    void countsChanged();
    void statusMessageChanged();
    void defaultBrowseUrlChanged();

private:
    void setStatusMessage(const QString &msg);
    void setVisibleChecked(bool checked, bool invert);

    QStringList m_directories;
    bool m_recursive = true;
    QString m_filterText;
    QString m_statusMessage = QStringLiteral("就绪");
    QUrl m_defaultBrowseUrl;

    SrtFileModel m_sourceModel;
    SrtFilterModel m_proxyModel;
};

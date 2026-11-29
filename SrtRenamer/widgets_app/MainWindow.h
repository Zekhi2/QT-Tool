#pragma once

#include <QMainWindow>

class QCheckBox;
class QLineEdit;
class QListWidget;
class QProgressBar;
class QPushButton;
class QTableWidget;
class QTableWidgetItem;

class MainWindow : public QMainWindow {
    Q_OBJECT

public:
    explicit MainWindow(QWidget *parent = nullptr);

private slots:
    void onAddDirectory();
    void onRemoveDirectories();
    void onClearDirectories();
    void onScanFiles();
    void onSelectAllVisible();
    void onDeselectAllVisible();
    void onInvertVisibleSelection();
    void onFilterChanged(const QString &text);
    void onTableItemChanged(QTableWidgetItem *item);
    void onRenameSelected();

private:
    void setupUi();
    void connectSignals();
    void setVisibleRowsChecked(Qt::CheckState state, bool invert = false);
    void updateActionState();
    QStringList selectedDirectories() const;

    QListWidget *m_dirList = nullptr;
    QPushButton *m_addDirBtn = nullptr;
    QPushButton *m_removeDirBtn = nullptr;
    QPushButton *m_clearDirBtn = nullptr;
    QCheckBox *m_recursiveCheck = nullptr;
    QPushButton *m_scanBtn = nullptr;

    QPushButton *m_selectAllBtn = nullptr;
    QPushButton *m_deselectAllBtn = nullptr;
    QPushButton *m_invertBtn = nullptr;
    QLineEdit *m_filterEdit = nullptr;

    QTableWidget *m_fileTable = nullptr;
    QProgressBar *m_progressBar = nullptr;
    QPushButton *m_renameBtn = nullptr;

    QString m_lastBrowseDir;
    bool m_updatingTable = false;
};

#include "MainWindow.h"
#include "SrtService.h"

#include <QAbstractItemView>
#include <QCheckBox>
#include <QDir>
#include <QFileDialog>
#include <QHBoxLayout>
#include <QHeaderView>
#include <QLineEdit>
#include <QListWidget>
#include <QMessageBox>
#include <QProgressBar>
#include <QPushButton>
#include <QSplitter>
#include <QStatusBar>
#include <QTableWidget>
#include <QVBoxLayout>

namespace {
constexpr int kColName = 0;
constexpr int kColDir = 1;
constexpr int kColSize = 2;
constexpr int kColStatus = 3;
constexpr int kPathRole = Qt::UserRole;
} // namespace

MainWindow::MainWindow(QWidget *parent)
    : QMainWindow(parent) {
    const QString defaultDir = QStringLiteral(R"(F:\Appdata\Video_subtitle)");
    m_lastBrowseDir = QDir(defaultDir).exists() ? defaultDir : QDir::homePath();

    setupUi();
    connectSignals();
    updateActionState();
}

void MainWindow::setupUi() {
    setWindowTitle(QStringLiteral("SRT → TXT"));
    resize(960, 640);

    auto *central = new QWidget(this);
    auto *rootLayout = new QVBoxLayout(central);
    rootLayout->setContentsMargins(10, 10, 10, 10);
    rootLayout->setSpacing(8);

    // 顶部：目录选择区
    auto *dirPanel = new QWidget(central);
    auto *dirPanelLayout = new QVBoxLayout(dirPanel);
    dirPanelLayout->setContentsMargins(0, 0, 0, 0);
    dirPanelLayout->setSpacing(6);

    auto *dirBar = new QHBoxLayout();
    dirBar->setSpacing(6);
    m_addDirBtn = new QPushButton(QStringLiteral("+ 添加目录"), dirPanel);
    m_removeDirBtn = new QPushButton(QStringLiteral("移除选中"), dirPanel);
    m_clearDirBtn = new QPushButton(QStringLiteral("清空"), dirPanel);
    m_recursiveCheck = new QCheckBox(QStringLiteral("含子目录"), dirPanel);
    m_recursiveCheck->setChecked(true);
    m_scanBtn = new QPushButton(QStringLiteral("扫描 SRT"), dirPanel);
    m_scanBtn->setDefault(true);

    dirBar->addWidget(m_addDirBtn);
    dirBar->addWidget(m_removeDirBtn);
    dirBar->addWidget(m_clearDirBtn);
    dirBar->addSpacing(12);
    dirBar->addWidget(m_recursiveCheck);
    dirBar->addStretch();
    dirBar->addWidget(m_scanBtn);

    m_dirList = new QListWidget(dirPanel);
    m_dirList->setSelectionMode(QAbstractItemView::ExtendedSelection);
    m_dirList->setMinimumHeight(72);

    dirPanelLayout->addLayout(dirBar);
    dirPanelLayout->addWidget(m_dirList);

    // 中部：SRT 文件勾选区
    auto *filePanel = new QWidget(central);
    auto *filePanelLayout = new QVBoxLayout(filePanel);
    filePanelLayout->setContentsMargins(0, 0, 0, 0);
    filePanelLayout->setSpacing(6);

    auto *filterBar = new QHBoxLayout();
    filterBar->setSpacing(6);
    m_selectAllBtn = new QPushButton(QStringLiteral("全选"), filePanel);
    m_deselectAllBtn = new QPushButton(QStringLiteral("全不选"), filePanel);
    m_invertBtn = new QPushButton(QStringLiteral("反选"), filePanel);
    m_filterEdit = new QLineEdit(filePanel);
    m_filterEdit->setPlaceholderText(QStringLiteral("筛选文件名或目录..."));
    m_filterEdit->setClearButtonEnabled(true);

    filterBar->addWidget(m_selectAllBtn);
    filterBar->addWidget(m_deselectAllBtn);
    filterBar->addWidget(m_invertBtn);
    filterBar->addSpacing(12);
    filterBar->addWidget(m_filterEdit, 1);

    m_fileTable = new QTableWidget(0, 4, filePanel);
    m_fileTable->setHorizontalHeaderLabels({
        QStringLiteral("文件名"),
        QStringLiteral("目录"),
        QStringLiteral("大小"),
        QStringLiteral("状态"),
    });
    m_fileTable->setSelectionBehavior(QAbstractItemView::SelectRows);
    m_fileTable->setEditTriggers(QAbstractItemView::NoEditTriggers);
    m_fileTable->setAlternatingRowColors(true);
    m_fileTable->verticalHeader()->setVisible(false);

    auto *header = m_fileTable->horizontalHeader();
    header->setSectionResizeMode(kColName, QHeaderView::Stretch);
    header->setSectionResizeMode(kColDir, QHeaderView::Stretch);
    header->setSectionResizeMode(kColSize, QHeaderView::ResizeToContents);
    header->setSectionResizeMode(kColStatus, QHeaderView::ResizeToContents);

    filePanelLayout->addLayout(filterBar);
    filePanelLayout->addWidget(m_fileTable);

    auto *splitter = new QSplitter(Qt::Vertical, central);
    splitter->addWidget(dirPanel);
    splitter->addWidget(filePanel);
    splitter->setStretchFactor(0, 1);
    splitter->setStretchFactor(1, 4);
    splitter->setSizes({120, 440});

    // 底部：执行栏
    auto *bottomBar = new QHBoxLayout();
    bottomBar->setSpacing(8);
    m_progressBar = new QProgressBar(central);
    m_progressBar->setVisible(false);
    m_progressBar->setTextVisible(true);
    m_renameBtn = new QPushButton(QStringLiteral("重命名为 .txt (0)"), central);
    m_renameBtn->setMinimumHeight(32);

    bottomBar->addWidget(m_progressBar, 1);
    bottomBar->addStretch();
    bottomBar->addWidget(m_renameBtn);

    rootLayout->addWidget(splitter, 1);
    rootLayout->addLayout(bottomBar);

    setCentralWidget(central);
    statusBar()->showMessage(QStringLiteral("就绪"));
}

void MainWindow::connectSignals() {
    connect(m_addDirBtn, &QPushButton::clicked, this, &MainWindow::onAddDirectory);
    connect(m_removeDirBtn, &QPushButton::clicked, this, &MainWindow::onRemoveDirectories);
    connect(m_clearDirBtn, &QPushButton::clicked, this, &MainWindow::onClearDirectories);
    connect(m_scanBtn, &QPushButton::clicked, this, &MainWindow::onScanFiles);

    connect(m_dirList, &QListWidget::itemSelectionChanged, this, &MainWindow::updateActionState);

    connect(m_selectAllBtn, &QPushButton::clicked, this, &MainWindow::onSelectAllVisible);
    connect(m_deselectAllBtn, &QPushButton::clicked, this, &MainWindow::onDeselectAllVisible);
    connect(m_invertBtn, &QPushButton::clicked, this, &MainWindow::onInvertVisibleSelection);
    connect(m_filterEdit, &QLineEdit::textChanged, this, &MainWindow::onFilterChanged);
    connect(m_fileTable, &QTableWidget::itemChanged, this, &MainWindow::onTableItemChanged);

    connect(m_renameBtn, &QPushButton::clicked, this, &MainWindow::onRenameSelected);
}

void MainWindow::onAddDirectory() {
    const QString dir = QFileDialog::getExistingDirectory(
        this,
        QStringLiteral("选择目录"),
        m_lastBrowseDir,
        QFileDialog::ShowDirsOnly | QFileDialog::DontResolveSymlinks
    );
    if (dir.isEmpty()) {
        return;
    }

    const QString normalized = QDir::toNativeSeparators(QDir::cleanPath(dir));
    m_lastBrowseDir = normalized;

    for (int i = 0; i < m_dirList->count(); ++i) {
        if (m_dirList->item(i)->text().compare(normalized, Qt::CaseInsensitive) == 0) {
            statusBar()->showMessage(QStringLiteral("目录已存在：%1").arg(normalized), 3000);
            return;
        }
    }

    m_dirList->addItem(normalized);
    updateActionState();
}

void MainWindow::onRemoveDirectories() {
    const auto selected = m_dirList->selectedItems();
    for (QListWidgetItem *item : selected) {
        delete m_dirList->takeItem(m_dirList->row(item));
    }
    if (m_dirList->count() == 0 && m_fileTable->rowCount() > 0) {
        m_fileTable->setRowCount(0);
        statusBar()->showMessage(QStringLiteral("已清空"));
    }
    updateActionState();
}

void MainWindow::onClearDirectories() {
    m_dirList->clear();
    m_fileTable->setRowCount(0);
    statusBar()->showMessage(QStringLiteral("已清空"));
    updateActionState();
}

void MainWindow::onScanFiles() {
    const QStringList dirs = selectedDirectories();
    if (dirs.isEmpty()) {
        return;
    }

    const QVector<SrtFileEntry> entries = SrtService::scanDirectories(dirs, m_recursiveCheck->isChecked());

    m_updatingTable = true;
    m_fileTable->setRowCount(0);
    m_fileTable->setRowCount(entries.size());

    for (int row = 0; row < entries.size(); ++row) {
        const SrtFileEntry &entry = entries[row];

        auto *nameItem = new QTableWidgetItem(entry.fileName);
        nameItem->setFlags(Qt::ItemIsEnabled | Qt::ItemIsSelectable | Qt::ItemIsUserCheckable);
        nameItem->setCheckState(Qt::Checked);
        nameItem->setData(kPathRole, entry.filePath);

        auto *dirItem = new QTableWidgetItem(entry.dirPath);
        auto *sizeItem = new QTableWidgetItem(SrtService::formatSize(entry.sizeBytes));
        sizeItem->setTextAlignment(Qt::AlignRight | Qt::AlignVCenter);
        auto *statusItem = new QTableWidgetItem(QStringLiteral("待处理"));

        m_fileTable->setItem(row, kColName, nameItem);
        m_fileTable->setItem(row, kColDir, dirItem);
        m_fileTable->setItem(row, kColSize, sizeItem);
        m_fileTable->setItem(row, kColStatus, statusItem);
    }

    m_updatingTable = false;
    onFilterChanged(m_filterEdit->text());
    updateActionState();
    statusBar()->showMessage(QStringLiteral("扫描完成：共找到 %1 个 .srt 文件").arg(entries.size()));
}

void MainWindow::onSelectAllVisible() {
    setVisibleRowsChecked(Qt::Checked, false);
}

void MainWindow::onDeselectAllVisible() {
    setVisibleRowsChecked(Qt::Unchecked, false);
}

void MainWindow::onInvertVisibleSelection() {
    setVisibleRowsChecked(Qt::Unchecked, true);
}

void MainWindow::setVisibleRowsChecked(Qt::CheckState state, bool invert) {
    m_updatingTable = true;
    for (int row = 0; row < m_fileTable->rowCount(); ++row) {
        if (m_fileTable->isRowHidden(row)) {
            continue;
        }
        auto *item = m_fileTable->item(row, kColName);
        if (!item || !(item->flags() & Qt::ItemIsUserCheckable)) {
            continue;
        }
        if (invert) {
            item->setCheckState(item->checkState() == Qt::Checked ? Qt::Unchecked : Qt::Checked);
        } else {
            item->setCheckState(state);
        }
    }
    m_updatingTable = false;
    updateActionState();
}

void MainWindow::onFilterChanged(const QString &text) {
    const QString keyword = text.trimmed();
    for (int row = 0; row < m_fileTable->rowCount(); ++row) {
        if (keyword.isEmpty()) {
            m_fileTable->setRowHidden(row, false);
            continue;
        }
        const QString name = m_fileTable->item(row, kColName)->text();
        const QString dir = m_fileTable->item(row, kColDir)->text();
        const bool matched = name.contains(keyword, Qt::CaseInsensitive)
                          || dir.contains(keyword, Qt::CaseInsensitive);
        m_fileTable->setRowHidden(row, !matched);
    }
}

void MainWindow::onTableItemChanged(QTableWidgetItem *item) {
    if (m_updatingTable || !item || item->column() != kColName) {
        return;
    }
    updateActionState();
}

void MainWindow::onRenameSelected() {
    QVector<int> targetRows;
    for (int row = 0; row < m_fileTable->rowCount(); ++row) {
        auto *item = m_fileTable->item(row, kColName);
        if (item && (item->flags() & Qt::ItemIsUserCheckable) && item->checkState() == Qt::Checked) {
            targetRows.push_back(row);
        }
    }
    if (targetRows.isEmpty()) {
        return;
    }

    const auto reply = QMessageBox::question(
        this,
        QStringLiteral("确认重命名"),
        QStringLiteral("将把已勾选的 %1 个 .srt 文件原地重命名为 .txt，是否继续？").arg(targetRows.size()),
        QMessageBox::Yes | QMessageBox::No,
        QMessageBox::Yes
    );
    if (reply != QMessageBox::Yes) {
        return;
    }

    m_progressBar->setRange(0, targetRows.size());
    m_progressBar->setValue(0);
    m_progressBar->setVisible(true);

    int okCount = 0;
    int skipCount = 0;
    int failCount = 0;

    m_updatingTable = true;
    for (int i = 0; i < targetRows.size(); ++i) {
        const int row = targetRows[i];
        auto *nameItem = m_fileTable->item(row, kColName);
        auto *statusItem = m_fileTable->item(row, kColStatus);
        const QString srcPath = nameItem->data(kPathRole).toString();

        const RenameResult res = SrtService::renameToTxt(srcPath);
        switch (res.status) {
        case RenameStatus::Renamed:
            ++okCount;
            nameItem->setText(QFileInfo(res.targetPath).fileName());
            nameItem->setData(kPathRole, res.targetPath);
            nameItem->setCheckState(Qt::Unchecked);
            nameItem->setFlags(Qt::ItemIsEnabled | Qt::ItemIsSelectable);
            statusItem->setText(QStringLiteral("已重命名"));
            break;
        case RenameStatus::SkippedTargetExists:
        case RenameStatus::SkippedSourceMissing:
            ++skipCount;
            statusItem->setText(QStringLiteral("已跳过：%1").arg(res.errorMessage));
            break;
        case RenameStatus::Failed:
            ++failCount;
            statusItem->setText(QStringLiteral("失败：%1").arg(res.errorMessage));
            break;
        }
        m_progressBar->setValue(i + 1);
    }
    m_updatingTable = false;

    m_progressBar->setVisible(false);
    updateActionState();
    statusBar()->showMessage(
        QStringLiteral("完成：成功 %1，跳过 %2，失败 %3").arg(okCount).arg(skipCount).arg(failCount)
    );
}

void MainWindow::updateActionState() {
    const bool hasDirs = m_dirList->count() > 0;
    m_removeDirBtn->setEnabled(!m_dirList->selectedItems().isEmpty());
    m_clearDirBtn->setEnabled(hasDirs);
    m_scanBtn->setEnabled(hasDirs);

    const bool hasFiles = m_fileTable->rowCount() > 0;
    m_selectAllBtn->setEnabled(hasFiles);
    m_deselectAllBtn->setEnabled(hasFiles);
    m_invertBtn->setEnabled(hasFiles);

    int checkedCount = 0;
    for (int row = 0; row < m_fileTable->rowCount(); ++row) {
        auto *item = m_fileTable->item(row, kColName);
        if (item && (item->flags() & Qt::ItemIsUserCheckable) && item->checkState() == Qt::Checked) {
            ++checkedCount;
        }
    }
    m_renameBtn->setText(QStringLiteral("重命名为 .txt (%1)").arg(checkedCount));
    m_renameBtn->setEnabled(checkedCount > 0);
}

QStringList MainWindow::selectedDirectories() const {
    QStringList dirs;
    dirs.reserve(m_dirList->count());
    for (int i = 0; i < m_dirList->count(); ++i) {
        dirs.push_back(m_dirList->item(i)->text());
    }
    return dirs;
}
